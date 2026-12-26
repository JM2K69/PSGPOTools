<#
    An entry of the directory as LDAP gives it, whatever its class and its partition: its DN and
    its attributes (the values of each, texts or byte arrays). The topology of the sites and the
    Directory Editor read and change the directory as entries (SearchEntries, SaveEntries of the
    directory); a directory in memory keeps the entries of its configuration partition this way.

    GPOToolsLdapFilter: an LDAP filter (RFC 4515) evaluated on the attributes of an entry in memory,
    as a domain controller does: and, or, not, equality, presence, substrings, greater or equal,
    less or equal, and the matching rules of the bits of a number (attribute:rule:=value); the
    values compared without case, objectClass against each class of the entry.
#>

class GPOToolsDirectoryEntry {
    [string]$Name
    [string]$DistinguishedName
    # Its most specific class: the last value of objectClass
    [string]$ObjectClass
    [System.Collections.Generic.Dictionary[string, object[]]]$Attributes

    GPOToolsDirectoryEntry() {
        $this.Attributes = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
    }

    # The values of an attribute (none when it has none).
    [object[]] GetValues([string]$Attribute) {
        $Values = $null
        if ($this.Attributes.TryGetValue($Attribute, [ref]$Values) -and $null -ne $Values) { return $Values }
        return [object[]]@()
    }

    # The first value of an attribute; $null when it has none.
    [object] GetValue([string]$Attribute) {
        $Values = $this.GetValues($Attribute)
        if ($Values.Count) { return $Values[0] }
        return $null
    }

    # Its name, its DN and its class from its attributes (name, distinguishedName, objectClass).
    [void] UpdateIdentity() {
        $Classes = $this.GetValues('objectClass')
        $this.ObjectClass = if ($Classes.Count) { "$($Classes[-1])" } else { '' }
        $Value = $this.GetValue('name')
        $this.Name = if ($Value) { "$Value" } else { [GPOToolsDirectory]::GetRdnValue($this.DistinguishedName) }
    }

    [string] ToString() { return $this.DistinguishedName }
}

class GPOToolsLdapFilter {
    # and, or, not, equality, present, substring, greaterOrEqual, lessOrEqual, bitAnd, bitOr
    [string]$Kind
    [string]$Attribute
    # The value of an item, its escapes decoded
    [byte[]]$Value
    # The parts of a substring item: initial, any..., final (an empty part when there is none)
    [System.Collections.Generic.List[byte[]]]$Parts
    [System.Collections.Generic.List[GPOToolsLdapFilter]]$Children

    # A filter parsed; an error says where it is wrong.
    static [GPOToolsLdapFilter] Parse([string]$Text) {
        $Position = 0
        $Text = $Text.Trim()
        $Filter = [GPOToolsLdapFilter]::ParseFilter($Text, [ref]$Position)
        if ($Position -ne $Text.Length) { throw "The LDAP filter '$Text' has text after its end, at $Position." }
        return $Filter
    }

    hidden static [GPOToolsLdapFilter] ParseFilter([string]$Text, [ref]$Position) {
        if ($Position.Value -ge $Text.Length -or $Text[$Position.Value] -ne '(') { throw "The LDAP filter '$Text' needs a ( at $($Position.Value)." }
        $Position.Value++
        $Filter = [GPOToolsLdapFilter]::new()
        $First = if ($Position.Value -lt $Text.Length) { $Text[$Position.Value] } else { [char]0 }
        if ($First -in [char]'&', [char]'|') {
            $Filter.Kind = if ($First -eq [char]'&') { 'and' } else { 'or' }
            $Filter.Children = [System.Collections.Generic.List[GPOToolsLdapFilter]]::new()
            $Position.Value++
            while ($Position.Value -lt $Text.Length -and $Text[$Position.Value] -eq '(') { $Filter.Children.Add([GPOToolsLdapFilter]::ParseFilter($Text, $Position)) }
        } elseif ($First -eq [char]'!') {
            $Filter.Kind = 'not'
            $Filter.Children = [System.Collections.Generic.List[GPOToolsLdapFilter]]::new()
            $Position.Value++
            $Filter.Children.Add([GPOToolsLdapFilter]::ParseFilter($Text, $Position))
        } else {
            $End = $Position.Value
            while ($End -lt $Text.Length -and $Text[$End] -ne ')') { $End++ }
            if ($End -ge $Text.Length) { throw "The LDAP filter '$Text' has an item without its )." }
            $Item = $Text.Substring($Position.Value, $End - $Position.Value)
            $Match = [regex]::Match($Item, '^([A-Za-z0-9][A-Za-z0-9.;-]*)(:[0-9.]+:=|>=|<=|~=|=)(.*)$')
            if (-not $Match.Success) { throw "The LDAP filter '$Text' has an item that is not one: '$Item'." }
            $Filter.Attribute = $Match.Groups[1].Value
            $Operator = $Match.Groups[2].Value
            $Raw = $Match.Groups[3].Value
            if ($Operator.StartsWith(':')) {
                # The matching rules of Active Directory: every bit of the value set, or one of them.
                $Filter.Kind = switch ($Operator.Trim(':', '=')) { '1.2.840.113556.1.4.803' { 'bitAnd' } '1.2.840.113556.1.4.804' { 'bitOr' } default { throw "The matching rule $_ of the LDAP filter '$Text' is not evaluated in memory: a domain controller does." } }
                if ($Raw -notmatch '^-?\d+$') { throw "The LDAP filter '$Text' compares the bits of $($Filter.Attribute) with '$Raw', which is not a number." }
                $Filter.Value = [GPOToolsLdapFilter]::Unescape($Raw)
            }
            elseif ($Operator -eq '=' -and $Raw -eq '*') { $Filter.Kind = 'present' }
            elseif ($Operator -eq '=' -and $Raw.Contains('*')) {
                $Filter.Kind = 'substring'
                $Filter.Parts = [System.Collections.Generic.List[byte[]]]::new()
                foreach ($Part in $Raw.Split('*')) { $Filter.Parts.Add([GPOToolsLdapFilter]::Unescape($Part)) }
            } else {
                $Filter.Kind = switch ($Operator) { '>=' { 'greaterOrEqual' } '<=' { 'lessOrEqual' } default { 'equality' } }
                $Filter.Value = [GPOToolsLdapFilter]::Unescape($Raw)
            }
            $Position.Value = $End
        }
        if ($Position.Value -ge $Text.Length -or $Text[$Position.Value] -ne ')') { throw "The LDAP filter '$Text' needs a ) at $($Position.Value)." }
        $Position.Value++
        return $Filter
    }

    # The bytes of a value of a filter: \XX a byte, the rest in UTF-8.
    hidden static [byte[]] Unescape([string]$Value) {
        $Bytes = [System.Collections.Generic.List[byte]]::new()
        $i = 0
        while ($i -lt $Value.Length) {
            if ($Value[$i] -eq '\') {
                if ($i + 2 -ge $Value.Length -or $Value.Substring($i + 1, 2) -notmatch '^[0-9A-Fa-f]{2}$') { throw "The value '$Value' of an LDAP filter has a \ that is not followed by two hexadecimal digits." }
                $Bytes.Add([Convert]::ToByte($Value.Substring($i + 1, 2), 16))
                $i += 3
                continue
            }
            $Start = $i
            while ($i -lt $Value.Length -and $Value[$i] -ne '\') { $i++ }
            $Bytes.AddRange([System.Text.Encoding]::UTF8.GetBytes($Value.Substring($Start, $i - $Start)))
        }
        return $Bytes.ToArray()
    }

    # The entry, by its attributes, matches the filter.
    [bool] Test([System.Collections.Generic.Dictionary[string, object[]]]$Attributes) {
        switch ($this.Kind) {
            'and' { foreach ($Child in $this.Children) { if (-not $Child.Test($Attributes)) { return $false } }; return $true }
            'or' { foreach ($Child in $this.Children) { if ($Child.Test($Attributes)) { return $true } }; return $false }
            'not' { return -not $this.Children[0].Test($Attributes) }
        }
        $Values = $null
        if (-not $Attributes.TryGetValue($this.Attribute, [ref]$Values) -or $null -eq $Values -or -not $Values.Count) { return $false }
        if ($this.Kind -eq 'present') { return $true }
        foreach ($Each in $Values) {
            if ($this.TestValue($Each)) { return $true }
        }
        return $false
    }

    hidden [bool] TestValue([object]$Value) {
        if ($this.Kind -in 'bitAnd', 'bitOr') {
            # On 32 bits: groupType is written signed (-2147483646), a filter names its bits unsigned.
            $Number = [long]0
            if (-not [long]::TryParse("$Value", [ref]$Number)) { return $false }
            $Bits = [long][System.Text.Encoding]::UTF8.GetString($this.Value) -band 0xFFFFFFFFL
            if ($this.Kind -eq 'bitAnd') { return ($Number -band $Bits) -eq $Bits }
            return ($Number -band $Bits) -ne 0
        }
        if ($Value -is [byte[]]) {
            if ($this.Kind -ne 'equality') { return $false }
            return [System.Linq.Enumerable]::SequenceEqual([byte[]]$Value, $this.Value)
        }
        $Text = "$Value"
        switch ($this.Kind) {
            'equality' {
                $Wanted = [System.Text.Encoding]::UTF8.GetString($this.Value)
                if ([string]::Equals($Text, $Wanted, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
                # objectCategory holds the DN of a class: (objectCategory=site) names it.
                if ($this.Attribute -eq 'objectCategory' -and $Wanted -notmatch '=') {
                    return [string]::Equals(([GPOToolsDirectory]::GetRdnValue($Text) -replace '-', ''), ($Wanted -replace '-', ''), [System.StringComparison]::OrdinalIgnoreCase)
                }
                return $false
            }
            'substring' {
                $Rest = $Text
                for ($i = 0; $i -lt $this.Parts.Count; $i++) {
                    $Part = [System.Text.Encoding]::UTF8.GetString($this.Parts[$i])
                    if (-not $Part) { continue }
                    if ($i -eq 0) {
                        if (-not $Rest.StartsWith($Part, [System.StringComparison]::OrdinalIgnoreCase)) { return $false }
                        $Rest = $Rest.Substring($Part.Length)
                    } elseif ($i -eq $this.Parts.Count - 1) {
                        return $Rest.EndsWith($Part, [System.StringComparison]::OrdinalIgnoreCase)
                    } else {
                        $At = $Rest.IndexOf($Part, [System.StringComparison]::OrdinalIgnoreCase)
                        if ($At -lt 0) { return $false }
                        $Rest = $Rest.Substring($At + $Part.Length)
                    }
                }
                return $true
            }
            default {
                $Wanted = [System.Text.Encoding]::UTF8.GetString($this.Value)
                $Left = [long]0
                $Right = [long]0
                $Order = if ([long]::TryParse($Text, [ref]$Left) -and [long]::TryParse($Wanted, [ref]$Right)) { $Left.CompareTo($Right) } else { [string]::Compare($Text, $Wanted, [System.StringComparison]::OrdinalIgnoreCase) }
                if ($this.Kind -eq 'greaterOrEqual') { return $Order -ge 0 }
                return $Order -le 0
            }
        }
        return $false
    }
}
