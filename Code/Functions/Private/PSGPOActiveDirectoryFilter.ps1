<#
    The language of the parameter -Filter of the ActiveDirectory module, turned into an LDAP filter
    (RFC 4515) for the domain controller: Get-ADUser -Filter 'Surname -like "Mar*" -and Enabled -eq
    $true'.

    The text is read, never run: it is split into words (ConvertTo-PSGPOFilterToken), read as a tree
    (ConvertFrom-PSGPOActiveDirectoryFilter), and each comparison is written for the kind of its
    property (ConvertTo-PSGPOLdapFilter). The variables it names are those of the caller: their
    values are escaped, so that a name with a parenthesis or a star is only a name.

    As with Microsoft's module, -ne, -notlike, -gt and -lt leave out the objects that have no value
    ("Department -ne 'IT'" does not give the users without a department), and "-not (Department -eq
    'IT')" gives them.
#>

# The matching rules of the bitwise operators and of -recursivematch.
$script:PSGPOFilterRule = @{ band = '1.2.840.113556.1.4.803'; bor = '1.2.840.113556.1.4.804'; recursivematch = '1.2.840.113556.1.4.1941' }
$script:PSGPOFilterOperator = @('eq', 'ne', 'like', 'notlike', 'approx', 'ge', 'gt', 'le', 'lt', 'band', 'bor', 'recursivematch')
# accountExpires of an account that never expires (0 does it too).
$script:PSGPOFileTimeNever = '9223372036854775807'

# An error of a filter, as Microsoft's module says it.
function New-PSGPOFilterException {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An exception made, not thrown.')]
    [OutputType([System.Exception])]
    param([AllowEmptyString()] [string]$Filter, [Parameter(Mandatory)] [string]$Message, [int]$Position = -1)

    $where = if ($Position -ge 0) { " at position: $($Position + 1)" } else { '' }
    New-PSGPOActiveDirectoryException -Type 'ADFilterParsingException' -Message "Error parsing query: '$Filter' Error Message: '$Message'$where."
}

# The error of a comparison with an empty text, or with nothing by another operator than -eq and -ne.
function New-PSGPOFilterEmptyException {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An exception made, not thrown.')]
    [OutputType([System.Exception])]
    param([Parameter(Mandatory)] [hashtable]$Node, [Parameter(Mandatory)] [string]$Name, [AllowEmptyString()] [string]$Filter)

    New-PSGPOFilterException -Filter $Filter -Message "$Name is compared with an empty text by -$($Node.Operator): $Name -eq `$null finds the objects that have no value" -Position $Node.Position
}

# The value of a variable of the caller a filter names, with the properties asked of it
# ($user.Department). A variable that is not set is an error: compared with nothing, the filter
# would give every object, or none.
function Get-PSGPOFilterVariable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Name,
        [string[]]$Property = @(),
        [AllowNull()] [System.Management.Automation.SessionState]$SessionState,
        [string]$Filter,
        [int]$Position = -1
    )

    $value = $null
    if ($Name -match '^env:(.+)$') { $value = [Environment]::GetEnvironmentVariable($Matches[1]) }
    elseif ($SessionState) { $value = $SessionState.PSVariable.GetValue($Name) }
    if ($null -eq $value) { throw (New-PSGPOFilterException -Filter $Filter -Message "Variable: '$Name' found in expression: `$$Name is not defined." -Position $Position) }
    foreach ($each in $Property) {
        $value = $value.$each
        if ($null -eq $value) { throw (New-PSGPOFilterException -Filter $Filter -Message "The property '$each' of the variable: '$Name' has no value." -Position $Position) }
    }
    # Not unrolled: what is several values is refused where it is compared.
    , $value
}

# The text of a string between double quotes, as PowerShell reads it: `" and "" a quote, `$ a
# dollar, the variables of the caller expanded. A subexpression is not run.
function Expand-PSGPOFilterString {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Text,
        [AllowNull()] [System.Management.Automation.SessionState]$SessionState,
        [string]$Filter,
        [int]$Position = -1
    )

    $result = [System.Text.StringBuilder]::new()
    $i = 0
    while ($i -lt $Text.Length) {
        $char = $Text[$i]
        if ($char -eq '`' -and $i + 1 -lt $Text.Length) {
            $null = $result.Append($(switch -CaseSensitive ($Text[$i + 1]) { '0' { "`0" } 'n' { "`n" } 't' { "`t" } 'r' { "`r" } default { $_ } }))
            $i += 2
            continue
        }
        if ($char -eq '"') { $null = $result.Append('"'); $i += 2; continue }
        if ($char -eq '$') {
            $rest = $Text.Substring($i)
            if ($rest.StartsWith('$(')) { throw (New-PSGPOFilterException -Filter $Filter -Message 'A subexpression $(...) is not run in a filter: put its value in a variable first.' -Position ($Position + $i)) }
            $match = [regex]::Match($rest, '^\$(?:\{(?<name>[^}]+)\}|(?<name>(?:(?:env|global|script|local|private|using):)?[A-Za-z_]\w*))', 'IgnoreCase')
            if ($match.Success) {
                $value = switch ($match.Groups['name'].Value) {
                    'true' { 'True' }
                    'false' { 'False' }
                    'null' { '' }
                    default { ConvertTo-PSGPOFilterText -Value (Get-PSGPOFilterVariable -Name $_ -SessionState $SessionState -Filter $Filter -Position ($Position + $i)) }
                }
                $null = $result.Append($value)
                $i += $match.Length
                continue
            }
        }
        $null = $result.Append($char)
        $i++
    }
    $result.ToString()
}

# The words of a filter: Kind (Open, Close, Not, And, Or, Operator, Word, Value), Text, Value (of a
# string or a variable), IsLiteral (written in the filter) and Position.
function ConvertTo-PSGPOFilterToken {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Filter,
        [AllowNull()] [System.Management.Automation.SessionState]$SessionState
    )

    $variable = [regex]::new('\G\$(?:\{(?<name>[^}]+)\}|(?<name>(?:(?:env|global|script|local|private|using):)?[A-Za-z_]\w*))(?:\.(?<property>\w+))*', 'IgnoreCase')
    $i = 0
    while ($i -lt $Filter.Length) {
        $char = $Filter[$i]
        if ([char]::IsWhiteSpace($char)) { $i++; continue }
        $token = @{ Kind = 'Word'; Text = "$char"; Value = $null; IsLiteral = $true; Position = $i }
        if ($char -eq '(') { $token.Kind = 'Open'; $i++; $token; continue }
        if ($char -eq ')') { $token.Kind = 'Close'; $i++; $token; continue }
        if ($char -eq '!') { $token.Kind = 'Not'; $i++; $token; continue }
        if ($char -in "'", '"', [char]0x2018, [char]0x2019, [char]0x201C, [char]0x201D) {
            # The typographic quotes of a text pasted from a document are quotes in PowerShell too.
            $single = $char -in "'", [char]0x2018, [char]0x2019
            $quotes = if ($single) { "'", [char]0x2018, [char]0x2019 } else { '"', [char]0x201C, [char]0x201D }
            $end = $i + 1
            while ($end -lt $Filter.Length) {
                if (-not $single -and $Filter[$end] -eq '`') { $end += 2; continue }
                if ($Filter[$end] -in $quotes) {
                    if ($end + 1 -lt $Filter.Length -and $Filter[$end + 1] -in $quotes) { $end += 2; continue }
                    break
                }
                $end++
            }
            if ($end -ge $Filter.Length) { throw (New-PSGPOFilterException -Filter $Filter -Message 'The string has no closing quote' -Position $i) }
            $text = $Filter.Substring($i + 1, $end - $i - 1)
            $token.Kind = 'Value'
            $token.Value = if ($single) { $text -replace "(['\u2018\u2019])['\u2018\u2019]", '$1' } else { Expand-PSGPOFilterString -Text $text -SessionState $SessionState -Filter $Filter -Position ($i + 1) }
            $i = $end + 1
            $token
            continue
        }
        if ($char -eq '$') {
            $match = $variable.Match($Filter, $i)
            if (-not $match.Success) { throw (New-PSGPOFilterException -Filter $Filter -Message 'An expression is not run in a filter: put its value in a variable first' -Position $i) }
            $name = $match.Groups['name'].Value
            $token.Kind = 'Value'
            $i += $match.Length
            if ($i -lt $Filter.Length -and $Filter[$i] -in '(', '[', '.') { throw (New-PSGPOFilterException -Filter $Filter -Message "What follows `$$name is not run in a filter: put its value in a variable first" -Position $i) }
            if ($name -in 'true', 'false') { $token.Value = $name -eq 'true' }
            elseif ($name -ne 'null') {
                $token.IsLiteral = $false
                $token.Value = Get-PSGPOFilterVariable -Name $name -Property @($match.Groups['property'].Captures | ForEach-Object { $_.Value }) -SessionState $SessionState -Filter $Filter -Position $token.Position
            }
            $token
            continue
        }
        $start = $i
        while ($i -lt $Filter.Length -and -not [char]::IsWhiteSpace($Filter[$i]) -and $Filter[$i] -notin '(', ')', "'", '"') { $i++ }
        $token.Text = $Filter.Substring($start, $i - $start)
        if ($token.Text -match '^-([A-Za-z]+)$') {
            $word = $Matches[1].ToLowerInvariant()
            $token.Kind = switch ($word) { 'and' { 'And' } 'or' { 'Or' } 'not' { 'Not' } default { 'Operator' } }
            $token.Value = $word
            if ($token.Kind -eq 'Operator' -and $word -notin $script:PSGPOFilterOperator) {
                throw (New-PSGPOFilterException -Filter $Filter -Message "Operator Not supported: -$word. The operators are: $(($script:PSGPOFilterOperator | ForEach-Object { "-$_" }) -join ' '), -and, -or, -not" -Position $start)
            }
        } else { $token.Value = $token.Text }
        $token
    }
}

# A filter read as a tree. Kind All (*), And, Or, Not (Children), or Compare (Property, Operator,
# Value, IsLiteral, Position). -not binds more than -and, which binds more than -or.
function ConvertFrom-PSGPOActiveDirectoryFilter {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Filter,
        [AllowNull()] [System.Management.Automation.SessionState]$SessionState
    )

    if ([string]::IsNullOrWhiteSpace($Filter)) { throw (New-PSGPOFilterException -Filter $Filter -Message 'The filter is empty: * gives every object') }
    if ($Filter.Trim() -in '*', '"*"', "'*'") { return @{ Kind = 'All' } }
    $state = @{ Filter = $Filter; Tokens = @(ConvertTo-PSGPOFilterToken -Filter $Filter -SessionState $SessionState); Next = 0 }
    $tree = Read-PSGPOFilterExpression -State $state
    if ($state.Next -lt $state.Tokens.Count) {
        $token = $state.Tokens[$state.Next]
        throw (New-PSGPOFilterException -Filter $Filter -Message "syntax error: '$($token.Text)' was not expected" -Position $token.Position)
    }
    $tree
}

# The expression a filter has at its next word: comparisons joined by -or ($Level Or), by -and
# (And), or one of them, negated or between parentheses (Term).
function Read-PSGPOFilterExpression {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$State, [ValidateSet('Or', 'And', 'Term')] [string]$Level = 'Or')

    if ($Level -ne 'Term') {
        $below = if ($Level -eq 'Or') { 'And' } else { 'Term' }
        $children = [System.Collections.Generic.List[hashtable]]::new()
        $children.Add((Read-PSGPOFilterExpression -State $State -Level $below))
        while ($State.Next -lt $State.Tokens.Count -and $State.Tokens[$State.Next].Kind -eq $Level) {
            $State.Next++
            $children.Add((Read-PSGPOFilterExpression -State $State -Level $below))
        }
        if ($children.Count -eq 1) { return $children[0] }
        return @{ Kind = $Level; Children = $children }
    }
    $take = {
        param([string]$Expected)
        if ($State.Next -ge $State.Tokens.Count) { throw (New-PSGPOFilterException -Filter $State.Filter -Message "syntax error: $Expected is missing at the end") }
        $State.Tokens[$State.Next]
        $State.Next++
    }
    $first = & $take 'a comparison'
    if ($first.Kind -eq 'Not') { return @{ Kind = 'Not'; Children = @(Read-PSGPOFilterExpression -State $State -Level Term) } }
    if ($first.Kind -eq 'Open') {
        $inside = Read-PSGPOFilterExpression -State $State
        $close = & $take 'a closing parenthesis'
        if ($close.Kind -ne 'Close') { throw (New-PSGPOFilterException -Filter $State.Filter -Message "syntax error: a closing parenthesis was expected, not '$($close.Text)'" -Position $close.Position) }
        return $inside
    }
    if ($first.Kind -notin 'Word', 'Value' -or "$($first.Value)" -notmatch '^[A-Za-z][\w;.-]*$') {
        throw (New-PSGPOFilterException -Filter $State.Filter -Message "syntax error: the name of a property was expected, not '$($first.Text)'" -Position $first.Position)
    }
    $operator = & $take "an operator after $($first.Value)"
    if ($operator.Kind -ne 'Operator') { throw (New-PSGPOFilterException -Filter $State.Filter -Message "syntax error: an operator (-eq, -like...) was expected after $($first.Value), not '$($operator.Text)'" -Position $operator.Position) }
    $value = & $take "a value after -$($operator.Value)"
    if ($value.Kind -notin 'Word', 'Value') { throw (New-PSGPOFilterException -Filter $State.Filter -Message "syntax error: a value was expected after -$($operator.Value), not '$($value.Text)'" -Position $value.Position) }
    $compared = $value.Value
    if ($compared -is [System.Collections.ICollection] -and $compared -isnot [byte[]] -and $compared -isnot [System.Collections.IDictionary]) {
        $compared = @($compared)
        if ($compared.Count -ne 1) { throw (New-PSGPOFilterException -Filter $State.Filter -Message "$($first.Value) is compared with $($compared.Count) values: one is expected" -Position $value.Position) }
        $compared = $compared[0]
    }
    @{ Kind = 'Compare'; Property = "$($first.Value)"; Operator = $operator.Value; Value = $compared; IsLiteral = $value.IsLiteral; Position = $value.Position }
}

# A value as the text of a filter: a SID, a GUID or a number as their own, an object of the
# directory as its DN, a date in the order of the invariant culture.
function ConvertTo-PSGPOFilterText {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [object]$Value)

    if ($null -eq $Value) { return '' }
    if ($Value -is [string]) { return $Value }
    if ($Value -is [enum]) { return $Value.ToString() }
    if ($Value -is [System.IFormattable]) { return $Value.ToString($null, [cultureinfo]::InvariantCulture) }
    $dn = $Value.PSObject.Properties['DistinguishedName']
    if ($dn -and "$($dn.Value)") { return "$($dn.Value)" }
    "$Value"
}

# A text as a value of an LDAP filter. A literal of the filter may hold the escapes Microsoft
# documents (\2a a star, \28 and \29 parentheses, \5c a backslash, \2f a slash, \00); any other
# backslash is one. -Wildcard: * stands for any text (-like).
function ConvertTo-PSGPOAdLdapFilterValue {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Text, [switch]$IsLiteral, [switch]$Wildcard)

    if ($IsLiteral) {
        return (@(foreach ($part in [regex]::Split($Text, '(\\(?:2[aA89fF]|5[cC]|00))')) {
                    if ($part -match '^\\(?:2[aA89fF]|5[cC]|00)$') { $part.ToLowerInvariant() } elseif ($part) { ConvertTo-PSGPOAdLdapFilterValue -Text $part -Wildcard:$Wildcard }
                }) -join '')
    }
    if (-not $Wildcard) { return (ConvertTo-PSGPOLdapFilterValue -Value $Text) }
    @($Text.Split('*') | ForEach-Object { ConvertTo-PSGPOLdapFilterValue -Value $_ }) -join '*'
}

# True or false as a filter says it: $true, True, 1.
function ConvertTo-PSGPOFilterBoolean {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$Node, [string]$Filter)

    switch (ConvertTo-PSGPOFilterText -Value $Node.Value) {
        { $_ -in 'true', '1' } { return $true }
        { $_ -in 'false', '0' } { return $false }
    }
    throw (New-PSGPOFilterException -Filter $Filter -Message "$($Node.Property) is `$true or `$false, not '$(ConvertTo-PSGPOFilterText -Value $Node.Value)'" -Position $Node.Position)
}

# A date a filter compares with, as the directory writes it: the 100-nanosecond intervals since
# 1601 (FileTime), or a generalized time (20260131093000.0Z). A date without a zone is in local
# time; a value already in the form of the directory is left as it is.
function ConvertTo-PSGPOFilterTime {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Node, [Parameter(Mandatory)] [ValidateSet('FileTime', 'Time')] [string]$Kind, [string]$Filter)

    $value = $Node.Value
    if ($value -is [datetimeoffset]) { $value = $value.UtcDateTime }
    if ($value -isnot [datetime]) {
        $text = ConvertTo-PSGPOFilterText -Value $value
        if ($Kind -eq 'FileTime' -and $text -match '^-?\d+$') { return $text }
        if ($Kind -eq 'Time' -and $text -match '^\d{14}([.,]\d+)?Z$') { return $text }
        $parsed = [datetime]::MinValue
        # As PowerShell reads a date first (month/day/year), then as the session writes them.
        if (-not [datetime]::TryParse($text, [cultureinfo]::InvariantCulture, 'None', [ref]$parsed) -and -not [datetime]::TryParse($text, [cultureinfo]::CurrentCulture, 'None', [ref]$parsed)) {
            throw (New-PSGPOFilterException -Filter $Filter -Message "$($Node.Property) is compared with a date, not '$text'" -Position $Node.Position)
        }
        $value = $parsed
    }
    if ($Kind -eq 'Time') { return $value.ToUniversalTime().ToString('yyyyMMddHHmmss.0Z', [cultureinfo]::InvariantCulture) }
    try { "$($value.ToFileTime())" } catch { '0' }
}

# A number a filter compares bits with: 0x80000000 is 2147483648, and so is the signed value a
# script may have in a variable.
function ConvertTo-PSGPOFilterNumber {
    [CmdletBinding()]
    [OutputType([long])]
    param([Parameter(Mandatory)] [hashtable]$Node, [string]$Filter)

    $value = $Node.Value
    if ($value -is [enum]) { $value = [long]$value }
    $text = ConvertTo-PSGPOFilterText -Value $value
    $number = [long]0
    $read = if ($text -match '^0[xX]([0-9A-Fa-f]{1,16})$') { [long]::TryParse($Matches[1], 'AllowHexSpecifier', [cultureinfo]::InvariantCulture, [ref]$number) }
    else { [long]::TryParse($text, [ref]$number) }
    if (-not $read) { throw (New-PSGPOFilterException -Filter $Filter -Message "-$($Node.Operator) compares the bits of a number, not '$text'" -Position $Node.Position) }
    if ($number -lt 0 -and $number -ge [int]::MinValue) { $number += 4294967296 }
    $number
}

# A comparison written for LDAP from its attribute and its value, already escaped; -Floor: the
# least value that is one (a date of 0 is never: "before last month" does not give it).
function Format-PSGPOLdapComparison {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$Attribute,
        [Parameter(Mandatory)] [string]$Operator,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Value,
        [string]$Floor
    )

    $present = if ($Floor) { "($Attribute>=$Floor)" } else { "($Attribute=*)" }
    switch ($Operator) {
        { $_ -in 'eq', 'like' } { return "($Attribute=$Value)" }
        { $_ -in 'ne', 'notlike' } { return "(&$present(!($Attribute=$Value)))" }
        'approx' { return "($Attribute~=$Value)" }
        'ge' { return "($Attribute>=$Value)" }
        'le' { if ($Floor) { return "(&$present($Attribute<=$Value))" }; return "($Attribute<=$Value)" }
        'gt' { return "(&$present(!($Attribute<=$Value)))" }
        'lt' { return "(&$present(!($Attribute>=$Value)))" }
    }
}

# A comparison of a filter as an LDAP filter, for the kind of its property.
function ConvertTo-PSGPOLdapComparison {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [hashtable]$Node,
        [Parameter(Mandatory)] [string]$Type,
        [AllowNull()] [GPOToolsDirectory]$Directory,
        [string]$Filter
    )

    $name = $Node.Property
    $operator = $Node.Operator
    $definition = Get-PSGPOActiveDirectoryProperty -Name $name -Type $Type
    $attribute = if ($definition) { $definition.Attribute } else { $name }
    $kind = if ($definition) { $definition.Kind } else { Get-PSGPOActiveDirectoryAttributeKind -Name $name }
    $text = ConvertTo-PSGPOFilterText -Value $Node.Value
    # Named by a friendly name, a date that is not one (0, never) is no date.
    $isDate = $kind -eq 'FileTime' -and $definition
    $negative = $operator -in 'ne', 'notlike'

    # What a site has in its NTDS Site Settings, or an object by where it is
    if ($kind -in 'Setting', 'SettingFlag', 'Place') { return (ConvertTo-PSGPOReplicationComparison -Node $Node -Definition $definition -Type $Type -Directory $Directory -Filter $Filter) }
    if ($kind -in 'None', 'Schedule' -or -not $attribute) { throw (New-PSGPOFilterException -Filter $Filter -Message "The property $name is computed: a domain controller does not search it. Filter what the command returns with Where-Object" -Position $Node.Position) }

    # A value, or none: -like "*", -notlike "*", -eq $null, -ne $null (and -ne ''). -eq '' is refused
    # below: the empty cell of a file would find every object without a value.
    if (($operator -in 'like', 'notlike' -and $text -match '^\*+$') -or ($operator -eq 'eq' -and $null -eq $Node.Value) -or ($operator -eq 'ne' -and $text -eq '')) {
        $present = if ($isDate) { if ($attribute -eq 'accountExpires') { "(&(accountExpires>=1)(!(accountExpires=$script:PSGPOFileTimeNever)))" } else { "($attribute>=1)" } } else { "($attribute=*)" }
        if (($operator -in 'like', 'ne')) { return $present }
        return "(!$present)"
    }
    if ($text -eq '') { throw (New-PSGPOFilterEmptyException -Node $Node -Name $name -Filter $Filter) }

    if ($operator -in 'band', 'bor') { return "(${attribute}:$($script:PSGPOFilterRule[$operator]):=$(ConvertTo-PSGPOFilterNumber -Node $Node -Filter $Filter))" }
    if ($operator -eq 'recursivematch') {
        $dn = Resolve-PSGPOFilterDistinguishedName -Node $Node -Text $text -Directory $Directory -Filter $Filter -Type $(if ($definition) { $definition.Reference } else { 'Principal' })
        return "(${attribute}:$($script:PSGPOFilterRule.recursivematch):=$(ConvertTo-PSGPOAdLdapFilterValue -Text $dn -IsLiteral:$Node.IsLiteral))"
    }

    if ($kind -in 'Flag', 'Computed', 'Scope', 'Category') {
        if ($operator -notin 'eq', 'ne', 'like', 'notlike') { throw (New-PSGPOFilterException -Filter $Filter -Message "$name is compared by -eq or -ne, not by -$operator" -Position $Node.Position) }
        if ($kind -eq 'Computed') {
            # LockedOut: lockoutTime stays after the end of the lockout, until the next logon.
            $wanted = (ConvertTo-PSGPOFilterBoolean -Node $Node -Filter $Filter) -xor $negative
            return $(if ($wanted) { '(lockoutTime>=1)' } else { '(!(lockoutTime>=1))' })
        }
        if ($kind -eq 'Flag') {
            $set = (ConvertTo-PSGPOFilterBoolean -Node $Node -Filter $Filter) -xor $negative -xor $definition.Invert
            $bit = $definition.Bit
        } elseif ($kind -eq 'Category') {
            $category = switch ($text) { { $_ -in 'Security', '1' } { $true } { $_ -in 'Distribution', '0' } { $false } default { throw (New-PSGPOFilterException -Filter $Filter -Message "$name is Security or Distribution, not '$text'" -Position $Node.Position) } }
            $set = $category -xor $negative
            $bit = 2147483648
        } else {
            $bit = switch ($text) { { $_ -in 'DomainLocal', '0' } { 4 } { $_ -in 'Global', '1' } { 2 } { $_ -in 'Universal', '2' } { 8 } default { throw (New-PSGPOFilterException -Filter $Filter -Message "$name is DomainLocal, Global or Universal, not '$text'" -Position $Node.Position) } }
            $set = -not $negative
        }
        $test = "(${attribute}:$($script:PSGPOFilterRule.band):=$bit)"
        if ($set) { return $test }
        # An object without the attribute has no such property: not one more object that is disabled.
        return $(if ($Type -in 'Object', 'Principal') { "(&($attribute=*)(!$test))" } else { "(!$test)" })
    }

    if ($kind -eq 'Interval') { return (ConvertTo-PSGPOIntervalComparison -Node $Node -Attribute $attribute -Filter $Filter) }

    $value = switch ($kind) {
        'Enum' {
            $names = $script:PSGPOActiveDirectoryEnum[$attribute]
            $number = @($names.Keys | Where-Object { $_ -eq $text -or $names[$_] -eq $text })[0]
            if ($null -eq $number) { throw (New-PSGPOFilterException -Filter $Filter -Message "$name is $($names.Values -join ', '), not '$text'" -Position $Node.Position) }
            $number
            break
        }
        { $_ -in 'FileTime', 'Time' } { ConvertTo-PSGPOFilterTime -Node $Node -Kind $kind -Filter $Filter; break }
        { $_ -in 'Guid', 'Sid', 'SidList' } {
            if ($text -match '\*') { throw (New-PSGPOFilterException -Filter $Filter -Message "$name is compared with a whole value, without *" -Position $Node.Position) }
            ConvertTo-PSGPOLdapIdentifier -Kind $(if ($kind -eq 'Guid') { 'Guid' } else { 'Sid' }) -Value $text -Directory $Directory
            break
        }
        { $_ -in 'Dn', 'DnList' } {
            if ($operator -in 'like', 'notlike' -and $text -match '\*') { ConvertTo-PSGPOAdLdapFilterValue -Text $text -IsLiteral:$Node.IsLiteral -Wildcard; break }
            ConvertTo-PSGPOAdLdapFilterValue -Text (Resolve-PSGPOFilterDistinguishedName -Node $Node -Text $text -Directory $Directory -Filter $Filter -Type $definition.Reference) -IsLiteral:$Node.IsLiteral
            break
        }
        default {
            if ($Node.Value -is [bool]) { "$($Node.Value)".ToUpperInvariant(); break }
            if ($Node.Value -is [datetime] -or $Node.Value -is [datetimeoffset]) {
                # An attribute HGPM does not know: the schema says how it writes a time.
                $syntax = if ($Directory) { "$(@(Get-PSGPOActiveDirectorySchema -Directory $Directory -Name $attribute)[0].Syntax)" }
                ConvertTo-PSGPOFilterTime -Node $Node -Kind $(if ($syntax -eq '2.5.5.16') { 'FileTime' } else { 'Time' }) -Filter $Filter
                break
            }
            if ($text -match '^0[xX][0-9A-Fa-f]{1,8}$' -and $attribute -in 'userAccountControl', 'groupType', 'sAMAccountType') { "$([Convert]::ToInt32($text, 16))"; break }
            ConvertTo-PSGPOAdLdapFilterValue -Text $text -IsLiteral:$Node.IsLiteral -Wildcard:($operator -in 'like', 'notlike')
        }
    }
    # An account that must change its password (0) is before any date, as Microsoft's module has it.
    $floor = if ($isDate -and -not ($attribute -eq 'pwdLastSet' -and $operator -in 'lt', 'le')) { '1' } else { '' }
    $comparison = Format-PSGPOLdapComparison -Attribute $attribute -Operator $operator -Value $value -Floor $floor
    # An account that never expires does not expire after a date.
    if ($isDate -and $attribute -eq 'accountExpires' -and $operator -in 'ge', 'gt', 'ne', 'notlike') { return "(&$comparison(!(accountExpires=$script:PSGPOFileTimeNever)))" }
    $comparison
}

# A comparison of a duration (MaxPasswordAge -gt '60.00:00:00'): the directory keeps it as a negative
# number, the longest one the smallest; zero is "never", the least of them.
function ConvertTo-PSGPOIntervalComparison {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Node, [Parameter(Mandatory)] [string]$Attribute, [string]$Filter)

    $value = [timespan]::Zero
    if ($Node.Value -is [timespan]) { $value = $Node.Value }
    elseif (-not [timespan]::TryParse((ConvertTo-PSGPOFilterText -Value $Node.Value), [cultureinfo]::InvariantCulture, [ref]$value)) {
        throw (New-PSGPOFilterException -Filter $Filter -Message "$($Node.Property) is compared with a duration (days.hours:minutes:seconds), not '$($Node.Value)'" -Position $Node.Position)
    }
    if ($value -eq [timespan]::Zero -and $Node.Operator -in 'eq', 'like', 'ne', 'notlike') {
        $never = "(|($Attribute=0)($Attribute=$([long]::MinValue)))"
        return $(if ($Node.Operator -in 'eq', 'like') { $never } else { "(&($Attribute=*)(!$never))" })
    }
    $operator = switch ($Node.Operator) { 'gt' { 'lt' } 'ge' { 'le' } 'lt' { 'gt' } 'le' { 'ge' } default { $_ } }
    Format-PSGPOLdapComparison -Attribute $Attribute -Operator $operator -Value "$(-[Math]::Abs($value.Ticks))"
}

# The DN a filter compares with: as it is, or the one of the object it names (Manager -eq "jdoe",
# SitesIncluded -eq "Paris").
function Resolve-PSGPOFilterDistinguishedName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Node, [Parameter(Mandatory)] [string]$Text, [AllowNull()] [GPOToolsDirectory]$Directory, [string]$Filter, [string]$Type = 'Principal')

    # The name of a class (ObjectCategory -eq "person"): the domain controller knows its category.
    if ($Node.Property -eq 'ObjectCategory' -and $Text -match '^[A-Za-z][\w-]*$') { return $Text }
    if ($Type -eq 'Server' -and $Directory) {
        $server = Find-PSGPOReplicationServer -Directory $Directory -Identity $Text
        if ($server) { return "CN=NTDS Settings,$($server.DistinguishedName)" }
    }
    if ($Text -match '^\s*[A-Za-z][\w.-]*\s*=' -or -not $Directory) { return $Text }
    $found = if ($Type -ne 'Server') { Find-PSGPOActiveDirectoryEntry -Directory $Directory -Identity $Text -Type $Type -Attribute 'objectClass' }
    if (-not $found) {
        $what = switch ($Type) { 'Principal' { 'an account of the domain' } 'Server' { 'a domain controller of the forest' } 'ReplicationSite' { 'a site' } default { 'a site link' } }
        throw (New-PSGPOFilterException -Filter $Filter -Message "$($Node.Property) is compared with '$Text', which is neither a distinguished name nor $what" -Position $Node.Position)
    }
    $found.DistinguishedName
}

# A GUID or a SID as a value of a filter: its bytes for a domain controller, its text in memory.
function ConvertTo-PSGPOLdapIdentifier {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [ValidateSet('Guid', 'Sid')] [string]$Kind, [Parameter(Mandatory)] [string]$Value, [AllowNull()] [GPOToolsDirectory]$Directory)

    if ($Kind -eq 'Guid') {
        $guid = [guid]::Empty
        if (-not [guid]::TryParse($Value, [ref]$guid)) { throw (New-PSGPOActiveDirectoryException -Type 'ADFilterParsingException' -Message "'$Value' is not a GUID.") }
        if ($Directory -and $Directory -isnot [GPOToolsLdapDirectory]) { return $guid.ToString() }
        return (ConvertTo-PSGPOLdapBinaryFilter -Bytes $guid.ToByteArray())
    }
    if ($Value -notmatch '^[Ss]-1-\d+(-\d+)+$') { throw (New-PSGPOActiveDirectoryException -Type 'ADFilterParsingException' -Message "'$Value' is not a SID.") }
    if ($Directory -and $Directory -isnot [GPOToolsLdapDirectory]) { return $Value.ToUpperInvariant() }
    ConvertTo-PSGPOLdapBinaryFilter -Bytes ([GPOToolsSecurityDescriptor]::ConvertSidToBytes($Value.ToUpperInvariant()))
}

# A tree of a filter as an LDAP filter; empty for *.
function Format-PSGPOLdapFilter {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [hashtable]$Tree,
        [Parameter(Mandatory)] [string]$Type,
        [AllowNull()] [GPOToolsDirectory]$Directory,
        [string]$Filter
    )

    switch ($Tree.Kind) {
        'All' { return '' }
        'Compare' { return (ConvertTo-PSGPOLdapComparison -Node $Tree -Type $Type -Directory $Directory -Filter $Filter) }
    }
    $children = @($Tree.Children | ForEach-Object { Format-PSGPOLdapFilter -Tree $_ -Type $Type -Directory $Directory -Filter $Filter })
    switch ($Tree.Kind) {
        'Not' { "(!$children)" }
        'And' { "(&$(-join $children))" }
        'Or' { "(|$(-join $children))" }
    }
}

# The LDAP filter of a -Filter of the ActiveDirectory module, for a type of object; empty for *.
function ConvertTo-PSGPOLdapFilter {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)] [AllowEmptyString()] [string]$Filter,
        # User, Computer, Group, OrganizationalUnit, Account, Principal or Object: what the names mean
        [string]$Type = 'Object',
        # Where the variables the filter names are: the $PSCmdlet.SessionState of the command
        [AllowNull()] [System.Management.Automation.SessionState]$SessionState,
        [AllowNull()] [GPOToolsDirectory]$Directory
    )

    $tree = ConvertFrom-PSGPOActiveDirectoryFilter -Filter $Filter -SessionState $SessionState
    Format-PSGPOLdapFilter -Tree $tree -Type $Type -Directory $Directory -Filter $Filter
}

# An object matches the tree of a filter: for what is not one entry of the directory (a domain
# controller: its site, its roles), tested on the properties of the object.
function Test-PSGPOActiveDirectoryFilter {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$Tree, [Parameter(Mandatory)] [object]$InputObject, [string]$Filter)

    switch ($Tree.Kind) {
        'All' { return $true }
        'Not' { return -not (Test-PSGPOActiveDirectoryFilter -Tree $Tree.Children[0] -InputObject $InputObject -Filter $Filter) }
        'And' { foreach ($child in $Tree.Children) { if (-not (Test-PSGPOActiveDirectoryFilter -Tree $child -InputObject $InputObject -Filter $Filter)) { return $false } }; return $true }
        'Or' { foreach ($child in $Tree.Children) { if (Test-PSGPOActiveDirectoryFilter -Tree $child -InputObject $InputObject -Filter $Filter) { return $true } }; return $false }
    }
    $property = $InputObject.PSObject.Properties[$Tree.Property]
    if (-not $property) { throw (New-PSGPOFilterException -Filter $Filter -Message "The property $($Tree.Property) is not one of this object" -Position $Tree.Position) }
    $values = @($property.Value | Where-Object { $null -ne $_ -and "$_" -ne '' })
    $text = ConvertTo-PSGPOFilterText -Value $Tree.Value
    $operator = $Tree.Operator
    if ($text -eq '' -and $operator -ne 'ne' -and ($operator -ne 'eq' -or $null -ne $Tree.Value)) { throw (New-PSGPOFilterEmptyException -Node $Tree -Name $Tree.Property -Filter $Filter) }
    if ($text -eq '' -or ($operator -in 'like', 'notlike' -and $text -match '^\*+$')) { return $(if ($operator -in 'ne', 'like') { $values.Count -gt 0 } else { $values.Count -eq 0 }) }
    if (-not $values.Count) { return $false }
    foreach ($value in $values) {
        $match = switch ($operator) {
            { $_ -in 'eq', 'ne', 'approx' } { "$value" -eq $text; break }
            { $_ -in 'like', 'notlike' } { "$value" -like ([System.Management.Automation.WildcardPattern]::Escape($text) -replace '`\*', '*'); break }
            'ge' { $value -ge $Tree.Value; break }
            'gt' { $value -gt $Tree.Value; break }
            'le' { $value -le $Tree.Value; break }
            'lt' { $value -lt $Tree.Value; break }
            default { throw (New-PSGPOFilterException -Filter $Filter -Message "-$operator is not one of the operators of $($Tree.Property)" -Position $Tree.Position) }
        }
        if ($match) { return ($operator -notin 'ne', 'notlike') }
    }
    $operator -in 'ne', 'notlike'
}
