<#
    Forms.json: what an administrator changes in the forms of HMAD, without changing its code. One
    file for every console of the domain, SYSVOL\<domain>\PSGPOTools\Forms.json on the domain controller;
    Start-HMAD -FormPath takes a local file instead, to try one.

        { "version": 1,
          "forms": {
            "NewUser": { "fields": [
                { "attribute": "l", "label": "Site", "required": true, "list": [ "Paris", "Lyon" ], "recalculate": true },
                { "attribute": "department", "label": { "en": "Department", "fr": "Service" },
                  "list": { "command": "Get-MyDepartment -Site $Request.l" } },
                { "attribute": "employeeType", "visible": { "command": "$Request.l -eq 'Paris'" } },
                { "attribute": "mail", "readOnly": true, "default": { "command": "\"$($Request.givenName).$($Request.sn)@contoso.com\"" } },
                { "field": "passwordNeverExpires", "visible": false } ] } } }

    Its values are data; its commands are run (a list, a default, visible, readOnly): with the rights of
    the account that opens the form, in a runspace of its own (PSGPOFormRule.ps1). Who can write
    Forms.json runs code in the session of each administrator who uses HMAD, as with a logon script:
    SYSVOL lets the administrators of the domain write it, nobody else. The commands of a domain
    that is not the one of the computer nor of the account are not run.

    Forms.json is not a security control: the directory decides what an account may write, whatever
    the form it used. A form whose description is wrong is shown as HMAD makes it, and says why.
#>

# The definitions in use, by directory: a console that reads its directory again (F5) has a new one,
# and the definitions are read again with it. Nothing keeps those of a directory no console uses.
$script:PSGPOFormStateTable = [System.Runtime.CompilerServices.ConditionalWeakTable[object, hashtable]]::new()
# Those of the local file: Key (its path, its date and its size).
$script:PSGPOFormFileState = $null
# The local file of Start-HMAD -FormPath, used instead of the one of the domain.
$script:PSGPOFormPath = ''

# The keys a form, a field and a list can have.
$script:PSGPOFormSchemaUri = 'https://raw.githubusercontent.com/JM2K69/HMAD/master/HMAD/Resources/Forms.schema.json'
$script:PSGPOFormKey = @{
    File = @('$schema', 'version', 'forms')
    Form = @('fields')
    Field = @('attribute', 'field', 'label', 'visible', 'readOnly', 'required', 'default', 'list', 'recalculate', 'page')
    Command = @('command', 'timeout', 'dependsOn')
    List = @('values', 'command', 'timeout', 'dependsOn')
    Value = @('value', 'label')
}

# A JSON as PowerShell values: its objects as ordered tables (a key twice is refused), its arrays, its
# texts as they are written (ConvertFrom-Json would make a date of 2027-01-01T08:00:00Z). Comments
# and a last comma are accepted: an administrator writes this file.
function ConvertFrom-PSGPOFormText {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Json)

    $options = [System.Text.Json.JsonDocumentOptions]@{ AllowTrailingCommas = $true; CommentHandling = [System.Text.Json.JsonCommentHandling]::Skip; MaxDepth = 32 }
    $document = [System.Text.Json.JsonDocument]::Parse($Json, $options)
    try { ConvertFrom-PSGPOFormElement -Element $document.RootElement } finally { $document.Dispose() }
}

function ConvertFrom-PSGPOFormElement {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [System.Text.Json.JsonElement]$Element)

    switch ("$($Element.ValueKind)") {
        'Object' {
            $table = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
            foreach ($property in $Element.EnumerateObject()) {
                if ($table.Contains($property.Name)) { throw "the key '$($property.Name)' is twice in the same object." }
                $table[$property.Name] = ConvertFrom-PSGPOFormElement -Element $property.Value
            }
            return $table
        }
        'Array' { return , [object[]]@(foreach ($each in $Element.EnumerateArray()) { , (ConvertFrom-PSGPOFormElement -Element $each) }) }
        'String' { return $Element.GetString() }
        'Number' { $number = [long]0; if ($Element.TryGetInt64([ref]$number)) { return $number } else { return $Element.GetDecimal() } }
        'True' { return $true }
        'False' { return $false }
    }
}

# An object of the JSON as a table whose keys are found whatever their case; a key written twice, or
# one that is not known, is refused.
function Get-PSGPOFormTable {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Data, [Parameter(Mandatory)] [string]$What, [Parameter(Mandatory)] [string[]]$Key)

    if ($Data -isnot [System.Collections.IDictionary]) { throw "$What must be an object ({ ... })." }
    $table = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($name in $Data.Keys) {
        if ($name -notin $Key) { throw "$What has an unknown key '$name': the known ones are $(@($Key | Where-Object { $_ -ne '$schema' }) -join ', ')." }
        if ($table.ContainsKey($name)) { throw "$What has the key '$name' twice." }
        $table[$name] = $Data[$name]
    }
    $table
}

# A true or false of the JSON.
function Get-PSGPOFormFlag {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] $Value, [Parameter(Mandatory)] [string]$What)

    if ($Value -isnot [bool]) { throw "$What must be true or false." }
    $Value
}

# A label of the JSON: a text, or one by language ({ "en": "...", "fr": "..." }); by language here,
# '' for a text of every language.
function Get-PSGPOFormLabel {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Value, [Parameter(Mandatory)] [string]$What)

    $label = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    if ($Value -is [string]) { $label[''] = $Value.Trim() }
    elseif ($Value -is [System.Collections.IDictionary] -and $Value.Count) {
        foreach ($language in $Value.Keys) {
            if ($language -notmatch '^[A-Za-z]{2}(-[A-Za-z]{2})?$' -or $Value[$language] -isnot [string]) { throw "$What must be a text, or a text by language ({ `"en`": `"...`", `"fr`": `"...`" })." }
            $label[$language] = $Value[$language].Trim()
        }
    } else { throw "$What must be a text, or a text by language ({ `"en`": `"...`", `"fr`": `"...`" })." }
    if (@($label.Values | Where-Object { -not $_ }).Count) { throw "$What is empty." }
    $label
}

# The text of a label in the language of the interface, else in English, else its first one.
function Select-PSGPOFormLabel {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [hashtable]$Label)

    if (-not $Label -or -not $Label.Count) { return '' }
    $language = "$script:PSGPOLanguage"
    foreach ($key in $language, $language.Split('-')[0], '', 'en', 'en-US') { if ($Label.ContainsKey($key)) { return $Label[$key] } }
    $Label[@($Label.Keys | Sort-Object)[0]]
}

# A value of a list: a text, or a value and what the list shows for it. What a command returns can
# be an object with the properties Value and Label too.
function ConvertTo-PSGPOFormItem {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Value, [string]$What = 'A value of the list')

    if ($null -eq $Value) { return }
    $base = $Value.PSObject.BaseObject
    if ($base -is [string] -or $base -is [ValueType]) {
        $text = [string]::Format([cultureinfo]::InvariantCulture, '{0}', $base).Trim()
        return @{ Value = $text; Label = $text }
    }
    $found = @{ Value = $null; Label = $null }
    foreach ($name in 'Value', 'Label') {
        if ($base -is [System.Collections.IDictionary]) { foreach ($key in $base.Keys) { if ("$key" -eq $name) { $found[$name] = $base[$key] } } }
        elseif ($Value.PSObject.Properties[$name]) { $found[$name] = $Value.PSObject.Properties[$name].Value }
    }
    if ($null -eq $found.Value) { throw "$What is an object of type $($base.GetType().Name) without a property Value: give texts, or objects with Value and Label." }
    $text = [string]::Format([cultureinfo]::InvariantCulture, '{0}', $found.Value).Trim()
    @{ Value = $text; Label = $(if ("$($found.Label)".Trim()) { "$($found.Label)".Trim() } else { $text }) }
}

# A number as it is compared in a list: 300 and 300.0 are the same one; nothing for what is not a number.
function ConvertTo-PSGPOFormNumber {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()] [string]$Text)

    $number = [decimal]0
    if ([decimal]::TryParse($Text, [System.Globalization.NumberStyles]::Number, [cultureinfo]::InvariantCulture, [ref]$number)) { $number.ToString('G29', [cultureinfo]::InvariantCulture) } else { '' }
}

# What a command of a list reads of the form, from its text: the names of the values it takes from
# $Request ($Request.l, $Request.Values.l; Direct: those without Values); All when it takes $Request whole.
# Error: why it is not PowerShell.
function Get-PSGPOFormCommandUse {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$Command)

    $tokens = $null
    $errors = $null
    $tree = [System.Management.Automation.Language.Parser]::ParseInput($Command, [ref]$tokens, [ref]$errors)
    $use = @{ Name = [System.Collections.Generic.List[string]]::new(); Direct = [System.Collections.Generic.List[string]]::new(); All = $false; Error = '' }
    if ($errors) { $use.Error = "$($errors[0].Message) (line $($errors[0].Extent.StartLineNumber), column $($errors[0].Extent.StartColumnNumber))"; return $use }
    # The name of a member written as it is, not computed.
    $member = { param($Node) if ($Node -is [System.Management.Automation.Language.MemberExpressionAst] -and $Node -isnot [System.Management.Automation.Language.InvokeMemberExpressionAst] -and $Node.Member -is [System.Management.Automation.Language.StringConstantExpressionAst]) { $Node.Member.Value } }
    foreach ($variable in $tree.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.VariableExpressionAst] -and $Node.VariablePath.UserPath -match '^(\w+:)?Request$' }, $true)) {
        $parent = $variable.Parent
        $name = & $member $parent
        if ($name -and $parent.Expression -eq $variable -and $name -ne 'Values') { $use.Direct.Add($name) }
        if ($name -and $parent.Expression -eq $variable -and $name -eq 'Values') { $name = & $member $parent.Parent; if ($parent.Parent.Expression -ne $parent) { $name = $null } }
        elseif ($parent.PSObject.Properties['Expression'] -and $parent.Expression -ne $variable) { $name = $null }
        # Its list of members is the form whole.
        if ($name -and $name -notin 'PSObject', 'PSBase', 'PSAdapted', 'PSExtended') { $use.Name.Add($name) } else { $use.All = $true }
    }
    # param($Form): $Request by another name.
    if ($tree.ParamBlock -and $tree.ParamBlock.Parameters.Count -and $tree.ParamBlock.Parameters[0].Name.VariablePath.UserPath -ne 'Request') { $use.All = $true }
    $use
}

# A command of the JSON: Command, Timeout (seconds), DependsOn (the names of the fields it reads),
# DependsOnAll (it reads $Request whole), Declared (those the file names itself).
function ConvertTo-PSGPOFormCommand {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$Table, [Parameter(Mandatory)] [string]$What)

    # A command of several lines: an array of texts, as JSON has no text of several lines.
    $text = if ($Table.command -is [string]) { $Table.command } elseif ($Table.command -is [System.Collections.IList] -and -not @($Table.command | Where-Object { $_ -isnot [string] }).Count) { @($Table.command) -join "`n" }
    else { throw "The command of $What must be a text, or an array of texts (its lines)." }
    if (-not $text.Trim()) { throw "The command of $What is empty." }
    $use = Get-PSGPOFormCommandUse -Command $text
    if ($use.Error) { throw "The command of $What is not PowerShell: $($use.Error)." }
    $rule = @{ Command = $text; Timeout = 30; DependsOn = [string[]]@($use.Name | Sort-Object -Unique); DependsOnAll = $use.All; Declared = [string[]]@(); Direct = [string[]]@($use.Direct | Select-Object -Unique) }
    if ($Table.ContainsKey('timeout')) {
        if ($Table.timeout -isnot [ValueType] -or $Table.timeout -is [bool] -or $Table.timeout % 1 -or $Table.timeout -lt 1 -or $Table.timeout -gt 300) { throw "The timeout of $What must be a number of seconds from 1 to 300." }
        $rule.Timeout = [int]$Table.timeout
    }
    if ($Table.ContainsKey('dependsOn')) {
        if ($Table.dependsOn -is [string] -or $Table.dependsOn -isnot [System.Collections.IList] -or @($Table.dependsOn | Where-Object { $_ -isnot [string] -or -not $_.Trim() }).Count) { throw "'dependsOn' of $What must be an array of names of fields." }
        # Those it reads where HMAD does not see it, with those HMAD sees.
        $rule.Declared = [string[]]@($Table.dependsOn | ForEach-Object { $_.Trim() })
        $rule.DependsOn = [string[]]@(@($use.Name) + $rule.Declared | Where-Object { $_ } | Sort-Object -Unique)
        $rule.DependsOnAll = $false
    }
    $rule
}

# The list of a field: Items (fixed), or Command (ConvertTo-PSGPOFormCommand).
function ConvertTo-PSGPOFormList {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Data, [Parameter(Mandatory)] [string]$What)

    $table = if ($Data -is [System.Collections.IDictionary]) { Get-PSGPOFormTable -Data $Data -What $What -Key $script:PSGPOFormKey.List } else { @{ values = $Data } }
    if ($table.ContainsKey('values') -eq $table.ContainsKey('command')) { throw "$What has either values or a command." }
    if ($table.ContainsKey('command')) {
        $list = ConvertTo-PSGPOFormCommand -Table $table -What $What
        $list.Items = [hashtable[]]@()
        return $list
    }
    foreach ($key in 'timeout', 'dependsOn') { if ($table.ContainsKey($key)) { throw "$What has '$key', which goes with a command." } }
    if ($table.values -is [string] -or $table.values -isnot [System.Collections.IList] -or -not $table.values.Count) { throw "$What must hold values ([ `"Paris`", `"Lyon`" ]), or a command ({ `"command`": `"...`" })." }
    $items = [hashtable[]]@(foreach ($value in $table.values) {
            if ($value -is [System.Collections.IDictionary]) {
                $pair = Get-PSGPOFormTable -Data $value -What "A value of $What" -Key $script:PSGPOFormKey.Value
                if ($null -eq $pair.value) { throw "A value of $What has no 'value'." }
                $item = ConvertTo-PSGPOFormItem -Value @{ Value = $pair.value } -What "A value of $What"
                if ($pair.ContainsKey('label')) { $item.Label = Get-PSGPOFormLabel -Value $pair.label -What "The label of a value of $What" }
                $item
            } elseif ($value -is [string] -or ($value -is [ValueType] -and $value -isnot [bool])) { ConvertTo-PSGPOFormItem -Value $value } else { throw "A value of $What must be a text, a number, or { `"value`": ..., `"label`": ... }." }
        })
    if (@($items | Where-Object { -not $_.Value }).Count) { throw "$What has an empty value: a field that is not required can be left empty without it." }
    $twice = @($items | Group-Object -Property { $_.Value } | Where-Object Count -GT 1 | ForEach-Object { $_.Name })
    if ($twice.Count) { throw "$What has the value '$($twice[0])' twice." }
    @{ Items = $items; Command = '' }
}

# True, false, or a command that says it (visible, readOnly): Value, Rule ($null without a command).
function ConvertTo-PSGPOFormState {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Data, [Parameter(Mandatory)] [string]$What)

    if ($Data -is [bool]) { return @{ Value = $Data; Rule = $null } }
    if ($Data -isnot [System.Collections.IDictionary]) { throw "$What must be true, false, or a command that gives one of them ({ `"command`": `"...`" })." }
    $table = Get-PSGPOFormTable -Data $Data -What $What -Key $script:PSGPOFormKey.Command
    if (-not $table.ContainsKey('command')) { throw "$What has no command." }
    @{ Value = $true; Rule = ConvertTo-PSGPOFormCommand -Table $table -What $What }
}

# A field of Forms.json checked with the one of the catalog ($Known; $null: an attribute added):
# what it changes. Throws what is wrong.
function ConvertTo-PSGPOFormFieldChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Data, [Parameter(Mandatory)] [hashtable]$Form)

    $table = Get-PSGPOFormTable -Data $Data -What "A field of $($Form.Name)" -Key $script:PSGPOFormKey.Field
    if ($table.ContainsKey('attribute') -eq $table.ContainsKey('field')) { throw "A field of $($Form.Name) has either 'attribute' (an attribute of the directory) or 'field' (another field of the form)." }
    $isAttribute = $table.ContainsKey('attribute')
    $name = $table[$(if ($isAttribute) { 'attribute' } else { 'field' })]
    if ($name -isnot [string] -or -not $name.Trim()) { throw "A field of $($Form.Name) has no name." }
    $name = $name.Trim()
    $what = "The field '$name' of $($Form.Name)"
    $known = @($Form.Fields | Where-Object { $_.Name -eq $name })[0]
    # One the form has: by 'field' or by 'attribute', whatever it is.
    if ($known) { $isAttribute = $known.IsAttribute }
    if (-not $known) {
        if (-not $isAttribute -or -not $Form.Class) {
            $names = @($Form.Fields | ForEach-Object { $_.Name }) -join ', '
            throw "$($Form.Name) has no field '$name': it has $names$(if ($Form.Class) { ', and any attribute of the object ("attribute")' })."
        }
        if ($name -notmatch '^[A-Za-z][A-Za-z0-9-]*$') { throw "'$name' is not the name of an attribute." }
        $refused = Test-PSGPONewAttributeName -Name $name
        if ($refused) { throw "$what cannot be added: $refused" }
    }
    $kind = if ($known) { $known.Kind } else { 'Text' }
    $of = $what.Substring(0, 1).ToLowerInvariant() + $what.Substring(1)
    $change = @{
        Name = $(if ($known) { $known.Name } else { $name }); IsAttribute = $isAttribute; IsAdded = -not $known; Kind = $kind; Label = $null; Visible = $true; ReadOnly = $false; Required = $false
        Default = $null; List = $null; Recalculate = $null; Page = ''; Rules = [ordered]@{}
    }
    if ($table.ContainsKey('label')) { $change.Label = Get-PSGPOFormLabel -Value $table.label -What "The label of $of" }
    foreach ($key in 'visible', 'readOnly') {
        if (-not $table.ContainsKey($key)) { continue }
        $state = ConvertTo-PSGPOFormState -Data $table[$key] -What "'$key' of $of"
        $change[$key] = $state.Value
        if ($state.Rule) { $change.Rules[$key] = $state.Rule }
    }
    if (($change.ReadOnly -or $change.Rules.Contains('readOnly')) -and $kind -eq 'Password') { throw "$what cannot be read only: a password is typed." }
    if ($table.ContainsKey('required')) { $change.Required = Get-PSGPOFormFlag -Value $table.required -What "'required' of $of" }
    if ($change.Required -and $kind -in 'Check', 'Radio', 'Other') { throw "$what cannot be required: it always has a value." }
    if ($table.ContainsKey('recalculate')) {
        $change.Recalculate = Get-PSGPOFormFlag -Value $table.recalculate -What "'recalculate' of $of"
        if ($change.Recalculate -and $kind -in 'Password', 'Other') { throw "$what cannot calculate the others again: the commands do not get its value." }
    }
    if ($table.ContainsKey('page')) {
        if (-not $change.IsAdded -or $Form.Mode -ne 'Edit') { throw "$what has a 'page', which is for an attribute added to the properties of an object." }
        if ($table.page -isnot [string] -or -not $table.page.Trim()) { throw "'page' of $of must be a text." }
        $change.Page = $table.page.Trim()
        if ($change.Page -in 'Attributes', 'Object', 'Members', 'Member Of', 'LAPS', 'Security', 'Delegation', 'Direct reports') { throw "$what cannot be on the page $($change.Page)." }
    }
    if ($table.ContainsKey('list')) {
        if ($kind -in 'Check', 'Password', 'Other', 'Date', 'Values') { throw "$what cannot have a list." }
        $change.List = ConvertTo-PSGPOFormList -Data $table.list -What "the list of '$name' of $($Form.Name)"
        if ($kind -eq 'Radio' -and $change.List.Command) { throw "$what has buttons: its list is of fixed values." }
        if ($kind -eq 'Number') {
            foreach ($item in $change.List.Items) {
                $number = ConvertTo-PSGPOFormNumber -Text $item.Value
                if (-not $number) { throw "$what is a number: its list has '$($item.Value)'." }
                if ("$($item.Label)" -ceq $item.Value) { $item.Label = $number }
                $item.Value = $number
            }
        }
        if ($known -and $known.Values.Count) {
            foreach ($item in $change.List.Items) {
                if ($item.Value -notin $known.Values) { throw "$what does not take the value '$($item.Value)': it takes $($known.Values -join ', ')." }
            }
        }
    }
    if ($table.ContainsKey('default')) {
        $default = $table.default
        if ($Form.Mode -eq 'Edit') { throw "$what has no default: the form changes an object, which has its values." }
        if ($kind -in 'Password', 'Other') { throw "$what cannot have a default." }
        if ($known -and $known.EditOnly) { throw "$what has no default: only the properties of the object have this field." }
        $where = "The default of '$name' of $($Form.Name)"
        if ($default -is [System.Collections.IDictionary]) {
            $state = ConvertTo-PSGPOFormState -Data $default -What $where
            $change.Rules['default'] = $state.Rule
        } elseif ($kind -eq 'Reference') { throw "$where must be a command: it names an object." }
        elseif ($kind -eq 'Check') { $change.Default = Get-PSGPOFormFlag -Value $default -What $where }
        elseif ($kind -eq 'Number') {
            if ($default -isnot [long] -and $default -isnot [decimal]) { throw "$where must be a number." }
            $change.Default = [decimal]$default
            if ($change.List -and $change.List.Items.Count -and (ConvertTo-PSGPOFormNumber -Text ([string]::Format([cultureinfo]::InvariantCulture, '{0}', $default))) -notin @($change.List.Items | ForEach-Object { $_.Value })) { throw "$where is not in its list." }
        } else {
            # An attribute that is yes or no: as the directory writes it.
            if ($default -is [bool] -and $change.IsAdded) { $default = "$default".ToUpperInvariant() }
            if ($default -isnot [string] -and $default -isnot [long] -and $default -isnot [decimal]) { throw "$where must be a text, or a command ({ `"command`": `"...`" })." }
            $change.Default = [string]::Format([cultureinfo]::InvariantCulture, '{0}', $default)
            if (-not $change.Default.Trim()) { throw "$where is empty." }
            if ($known -and $known.Values.Count -and $change.Default -notin $known.Values) { throw "$what does not take the value '$($change.Default)': it takes $($known.Values -join ', ')." }
            if ($change.List -and $change.List.Items.Count -and $change.Default -notin @($change.List.Items | ForEach-Object { $_.Value })) { throw "$where is not in its list." }
        }
    }
    # A field nobody can fill, hidden or read only, that needs a value would be a form nobody can use.
    $filled = $null -ne $change.Default -or $change.Rules.Contains('default') -or ($known -and $known.Filled)
    $never = -not $change.Visible
    $locked = $change.ReadOnly -and -not $change.Rules.Contains('readOnly')
    if ($Form.Mode -eq 'Edit') {
        if (($never -or $change.Rules.Contains('visible')) -and $known -and $known.Needed) { throw "$what cannot be hidden: the form cannot do without it." }
        if ($never -and $change.IsAdded) { throw "$what is added and hidden: leave it out." }
    } elseif (-not $filled) {
        $how = if ($never) { 'hidden' } elseif ($locked) { 'read only' } else { '' }
        if ($how -and $change.Required) { throw "$what is required and ${how}: give it a default, or let it be filled." }
        if ($how -and $change.IsAdded) { throw "$what is added and ${how}: give it a default, or let it be filled." }
        if (($how -or $change.Rules.Count) -and $known -and $known.Needed) { throw "$what can be $(if ($how) { $how } else { 'hidden or read only' }), and the form cannot do without it: give it a default." }
    }
    $change
}

# Forms.json read: Forms (by name: Name, Fields, by name), Problems (by form, its first problem),
# Problem (why nothing of the file is used).
function ConvertFrom-PSGPOFormJson {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Json)

    $result = @{ Forms = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase); Problems = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase); Problem = '' }
    try {
        $data = try { ConvertFrom-PSGPOFormText -Json $Json } catch { throw "it is not JSON: $($_.Exception.GetBaseException().Message)" }
        $file = Get-PSGPOFormTable -Data $data -What 'Forms.json' -Key $script:PSGPOFormKey.File
        if (-not $file.ContainsKey('version')) { throw 'Forms.json has no version: write "version": 1.' }
        if (($file.version -as [decimal]) -ne 1) { throw "Forms.json is of version $($file.version): this console reads the version 1. Update HMAD (https://github.com/JM2K69/HMAD/releases)." }
        if (-not $file.ContainsKey('forms')) { throw 'Forms.json has no forms: write "forms": { }.' }
        if ($file.forms -isnot [System.Collections.IDictionary]) { throw 'The forms of Forms.json must be an object ({ ... }), a form by its name.' }
    } catch {
        $result.Problem = $_.Exception.Message
        return $result
    }
    $catalog = Get-PSGPOFormCatalog
    foreach ($name in $file.forms.Keys) {
        try {
            if (-not $catalog.Contains($name)) { throw "HMAD has no form '$name': Get-PSGPOForm shows their names." }
            $form = $catalog[$name]
            if ($result.Forms.Contains($name) -or $result.Problems.Contains($name)) { throw "The form '$name' is twice in Forms.json." }
            $table = Get-PSGPOFormTable -Data $file.forms[$name] -What "The form $($form.Name)" -Key $script:PSGPOFormKey.Form
            if ($table.fields -isnot [System.Collections.IList]) { throw "The form $($form.Name) has no fields: write `"fields`": [ ... ]." }
            $fields = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
            foreach ($entry in $table.fields) {
                $change = ConvertTo-PSGPOFormFieldChange -Data $entry -Form $form
                if ($fields.Contains($change.Name)) { throw "The field '$($change.Name)' is twice in $($form.Name)." }
                $fields[$change.Name] = $change
            }
            # The fields a command says it depends on: those of the form.
            foreach ($change in $fields.Values) {
                $commands = @($change.Rules.Values) + @($change.List) | Where-Object { $_ -and $_.Command }
                # A name $Request has of its own hides the field of that name: $Request.Action is the one of the form,
                # $Request.action was meant to be the field.
                foreach ($direct in @($commands | ForEach-Object { $_.Direct } | Where-Object { $_ -in $script:PSGPOFormReservedName -and $_ -cnotin $script:PSGPOFormReservedName } | Select-Object -Unique)) {
                    if (@($form.Fields | Where-Object { $_.Name -eq $direct }).Count) { throw "A command of '$($change.Name)' of $($form.Name) reads `$Request.$direct, which is not the field '$direct' of this form: write `$Request.Values.$direct." }
                }
                foreach ($other in @($commands | ForEach-Object { $_.Declared } | Where-Object { $_ })) {
                    if (-not $fields.Contains($other) -and -not @($form.Fields | Where-Object { $_.Name -eq $other }).Count) { throw "'dependsOn' of '$($change.Name)' of $($form.Name) names '$other', which the form does not have." }
                }
            }
            $result.Forms[$form.Name] = @{ Name = $form.Name; Fields = $fields }
        } catch {
            $key = if ($catalog.Contains($name)) { $catalog[$name].Name } else { "$name" }
            $null = $result.Forms.Remove($key)
            if (-not $result.Problems.Contains($key)) { $result.Problems[$key] = $_.Exception.Message }
        }
    }
    $result
}

# The text of a Forms.json from its bytes: UTF-8, with or without its mark, or UTF-16 with it.
function ConvertFrom-PSGPOFormByte {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [byte[]]$Bytes)

    # Bytes that are not UTF-8 are an error, not another character in the values of the directory.
    $reader = [System.IO.StreamReader]::new([System.IO.MemoryStream]::new($Bytes), [System.Text.UTF8Encoding]::new($false, $true), $true)
    try { $reader.ReadToEnd() } catch [System.Text.DecoderFallbackException] { throw 'Forms.json is not in UTF-8: save it in this encoding.' } finally { $reader.Dispose() }
}

# The definitions in use for $Directory (of the users and computers, or of the Group Policy): Path, Exists,
# Forms (by name), Problems (by form), Problem (why none is used). Read once by directory. A local
# file is read again when it has changed: an administrator who tries one sees its changes in the
# next form opened.
function Get-PSGPOFormState {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowNull()] $Directory)

    $state = $null
    if ($script:PSGPOFormPath) {
        $file = Get-Item -LiteralPath $script:PSGPOFormPath -ErrorAction SilentlyContinue
        $key = "$script:PSGPOFormPath|$(if ($file) { "$($file.LastWriteTimeUtc.Ticks)|$($file.Length)" })"
        if ($script:PSGPOFormFileState -and $script:PSGPOFormFileState.Key -eq $key) { return $script:PSGPOFormFileState }
        $state = Read-PSGPOFormState -Path $script:PSGPOFormPath
        $state.Key = $key
        $script:PSGPOFormFileState = $state
        return $state
    }
    if (-not $Directory) { return New-PSGPOFormState }
    # What cannot be read is not kept for the session: a domain controller that did not answer, a
    # file being corrected. Without an answer, the wait is longer: each try can hold the window.
    if ($script:PSGPOFormStateTable.TryGetValue($Directory, [ref]$state) -and ((-not $state.Problem -and -not $state.Problems.Count) -or [datetime]::UtcNow -lt $state.Until)) { return $state }
    $before = $state
    $state = Read-PSGPOFormState -Directory $Directory
    # A domain whose SYSVOL this computer does not read, and that showed no file yet, is said once:
    # it may have none.
    if ($state.Unread -and $before) { $state.Exists = $before.Exists; $state.Said = $before.Said -and -not $before.Exists }
    $script:PSGPOFormStateTable.AddOrUpdate($Directory, $state)
    $state
}

function New-PSGPOFormState {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Makes an object in memory.')]
    [OutputType([hashtable])]
    param([string]$Path)

    @{ Key = ''; Path = $Path; Exists = $false; Forms = [ordered]@{}; Problems = [ordered]@{}; Problem = ''; Unread = $false; Said = $false; Until = [datetime]::UtcNow.AddSeconds(60) }
}

# Reads the definitions of a local file or of the domain; what is wrong goes to the log too.
function Read-PSGPOFormState {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path, [AllowNull()] $Directory)

    $state = New-PSGPOFormState -Path $Path
    try {
        $state.Unread = $true
        $bytes = if ($Path) { , [System.IO.File]::ReadAllBytes($Path) } else { $state.Path = $Directory.GetFormPath(); , $Directory.ReadFormFile() }
        $state.Unread = $false
        if ($null -ne $bytes) {
            $state.Exists = $true
            $read = ConvertFrom-PSGPOFormJson -Json (ConvertFrom-PSGPOFormByte -Bytes $bytes)
            foreach ($name in 'Forms', 'Problems', 'Problem') { $state[$name] = $read[$name] }
        }
    } catch {
        $state.Problem = $_.Exception.GetBaseException().Message
        if ($state.Unread -and -not $Path) { $state.Until = [datetime]::UtcNow.AddMinutes(10) }
    }
    if ($state.Problem) { Write-PSGPOLogEntry -Level Warning -Source 'Forms' -Message "$($state.Path) is not used: $($state.Problem)" }
    foreach ($name in $state.Problems.Keys) { Write-PSGPOLogEntry -Level Warning -Source 'Forms' -Message "The form $name of $($state.Path) is not used: $($state.Problems[$name])" }
    $state
}

# The definitions read again the next time a form opens.
function Clear-PSGPOFormState {
    [CmdletBinding()]
    param()

    $script:PSGPOFormStateTable.Clear()
    $script:PSGPOFormFileState = $null
}
