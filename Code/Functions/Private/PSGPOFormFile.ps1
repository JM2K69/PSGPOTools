<#
    What the commands on Forms.json share (Get-PSGPOForm, Test-PSGPOForm, Export-PSGPOForm,
    Import-PSGPOForm).
#>

# The full path of a file given to a command; an error when there is none.
function Get-PSGPOFormFile {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Path)

    $file = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if ($file -isnot [System.IO.FileInfo]) { throw "There is no file '$Path'." }
    $file.FullName
}

# A field as Get-PSGPOForm gives it: $Field of the catalog, $Change of Forms.json (alone: an attribute
# added).
function ConvertTo-PSGPOFormFieldObject {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([AllowNull()] [hashtable]$Field, [AllowNull()] [hashtable]$Change)

    $object = [ordered]@{
        PSTypeName = 'PSGPOTools.FormField'; Name = $(if ($Field) { $Field.Name } else { $Change.Name }); Label = $(if ($Field) { $Field.Label } else { $Change.Name }); Kind = $(if ($Field) { $Field.Kind } else { $Change.Kind })
        IsAttribute = $(if ($Field) { $Field.IsAttribute } else { $true }); IsAdded = -not $Field; Values = [string[]]@(if ($Field) { $Field.Values })
    }
    if ($Change) {
        $say = { param([string]$Type, $Value) if ($Change.Rules.Contains($Type)) { $Change.Rules[$Type].Command } else { $Value } }
        $object.Change = [pscustomobject][ordered]@{
            Label = $(if ($Change.Label) { Select-PSGPOFormLabel -Label $Change.Label }); Visible = & $say 'visible' $Change.Visible; ReadOnly = & $say 'readOnly' $Change.ReadOnly; Required = $Change.Required
            Default = & $say 'default' $Change.Default; List = $(if ($Change.List) { if ($Change.List.Command) { $Change.List.Command } else { [string[]]@($Change.List.Items.Value) } }); Recalculate = $Change.Recalculate; Page = $Change.Page
        }
    }
    [pscustomobject]$object
}

# The attributes an object of $Class can have, from the schema of a domain: those of the class, of the classes
# above it and of their auxiliary ones. Nothing when it is not known (a directory in memory).
function Get-PSGPOFormClassAttribute {
    [CmdletBinding()]
    [OutputType([System.Collections.Generic.HashSet[string]])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string[]]$Class)

    if ($Directory -isnot [GPOToolsLdapDirectory]) { return }
    $found = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $may = [string[]]@('mayContain', 'systemMayContain', 'mustContain', 'systemMustContain')
    $above = [string[]]@('subClassOf', 'auxiliaryClass', 'systemAuxiliaryClass')
    try {
        $schema = $Directory.GetNamingContexts().Schema
        $queue = [System.Collections.Generic.Queue[string]]::new([string[]]$Class)
        while ($queue.Count) {
            $name = $queue.Dequeue()
            if (-not $seen.Add($name)) { continue }
            $entry = @($Directory.SearchEntries($schema, 'OneLevel', ('(&(objectClass=classSchema)(lDAPDisplayName={0}))' -f (ConvertTo-PSGPOLdapFilterValue -Value $name)), [string[]]($may + $above), [string[]]@()))[0]
            # A class that cannot be read: nothing is refused for it.
            if (-not $entry) { return }
            foreach ($attribute in $may) { foreach ($value in @($entry.GetValues($attribute))) { if ($value) { $null = $found.Add("$value") } } }
            foreach ($attribute in $above) { foreach ($value in @($entry.GetValues($attribute))) { if ($value) { $queue.Enqueue("$value") } } }
        }
    } catch { Write-Verbose "The class $Class is not read: $($_.Exception.GetBaseException().Message)"; return }
    , $found
}

# Why an attribute added to a form would not be written: the forest, or the class of the object, does not have
# it, it cannot be typed, or a value the file gives it is not one of its values. Empty when it can.
function Get-PSGPOFormAttributeProblem {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Change, [AllowNull()] [hashtable]$Schema, [AllowNull()] [System.Collections.Generic.HashSet[string]]$Allowed, [string]$Title)

    $name = $Change.Name
    if (-not $Schema) { return "the forest has no attribute '$name'." }
    if ($Schema.SystemOnly -or (Test-PSGPOBinaryAttributeSyntax -Schema $Schema)) { return "the attribute '$name' cannot be typed." }
    if ($Allowed -and $Allowed.Count -and -not $Allowed.Contains($name)) { return "an object of this form ($Title) cannot have the attribute '$name'." }
    $values = @(if ($null -ne $Change.Default) { "$($Change.Default)" }; if ($Change.List) { $Change.List.Items | ForEach-Object { "$($_.Value)" } })
    foreach ($value in $values) {
        $problem = Test-PSGPOAttributeValue -Schema $Schema -Value @($value)
        if ($problem) { return $problem }
    }
    ''
}

# One object by form of a Forms.json: Name, IsValid, Problem.
function Test-PSGPOFormByte {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [byte[]]$Bytes, [AllowNull()] [GPOToolsDirectory]$Directory)

    $say = { param([string]$Name, [string]$Problem) [pscustomobject]@{ PSTypeName = 'PSGPOTools.FormTest'; Name = $Name; IsValid = -not $Problem; Problem = $Problem } }
    $read = try { ConvertFrom-PSGPOFormJson -Json (ConvertFrom-PSGPOFormByte -Bytes $Bytes) } catch { @{ Problem = $_.Exception.Message } }
    if ($read.Problem) { & $say '' $read.Problem; return }
    $schema = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    $added = [string[]]@($read.Forms.Values | ForEach-Object { $_.Fields.Values } | Where-Object { $_.IsAdded } | ForEach-Object { $_.Name } | Sort-Object -Unique)
    if ($Directory -and $added.Count) { foreach ($each in @(Get-PSGPOActiveDirectorySchema -Directory $Directory -Name $added)) { $schema[$each.Name] = $each } }
    foreach ($form in $read.Forms.Values) {
        $problem = ''
        $changes = @(if ($Directory) { $form.Fields.Values | Where-Object { $_.IsAdded } })
        if ($changes.Count) {
            $spec = (Get-PSGPOFormCatalog)[$form.Name]
            # The properties of a user are those of an inetOrgPerson too.
            $allowed = if ($spec.Class) { Get-PSGPOFormClassAttribute -Directory $Directory -Class @($spec.Class; if ($spec.Class -eq 'user' -and $spec.Mode -eq 'Edit') { 'inetOrgPerson' }) }
            foreach ($change in $changes) {
                $problem = Get-PSGPOFormAttributeProblem -Change $change -Schema $schema[$change.Name] -Allowed $allowed -Title $spec.Title
                if ($problem) { break }
            }
        }
        & $say $form.Name $problem
    }
    foreach ($name in $read.Problems.Keys) { & $say $name $read.Problems[$name] }
}

# A Forms.json that has the forms as HMAD makes them.
function ConvertTo-PSGPOFormJson {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [object[]]$Form)

    $before = @($script:PSGPOLanguage, $script:PSGPOTexts, $script:PSGPOLanguage, $script:PSGPOTexts)
    $null = Set-PSGPOLanguage -Language 'fr-FR'
    $forms = [ordered]@{}
    try {
        foreach ($each in $Form) {
            $forms[$each.Name] = [ordered]@{
                fields = @(foreach ($field in $each.Fields) {
                        $entry = [ordered]@{}
                        $entry[$(if ($field.IsAttribute) { 'attribute' } else { 'field' })] = $field.Name
                        # The window writes some labels itself, by the type of a record: one of Forms.json would stay.
                        $of = @((Get-PSGPOFormCatalog)[$each.Name].Fields | Where-Object { $_.Name -eq $field.Name })[0]
                        if ($field.Label -and -not $of.LabelVaries) {
                            $label = [ordered]@{ en = $field.Label }
                            $label.fr = Get-PSGPOFormSpecLabel -Label $field.Label
                            $entry.label = if ($label.fr -cne $label.en) { $label } else { $label.en }
                        }
                        $entry.visible = $true
                        if ($field.Kind -ne 'Password') { $entry.readOnly = $false }
                        if ($field.Kind -notin 'Check', 'Radio', 'Other') { $entry.required = $false }
                        $entry
                    })
            }
        }
    } finally { $script:PSGPOLanguage, $script:PSGPOTexts, $script:PSGPOLanguage, $script:PSGPOTexts = $before }
    [ordered]@{ '$schema' = $script:PSGPOFormSchemaUri; version = 1; forms = $forms } | ConvertTo-Json -Depth 8
}
