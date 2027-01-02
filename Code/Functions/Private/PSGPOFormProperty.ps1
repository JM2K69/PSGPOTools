<#
    Forms.json applied to the properties of an object (New-PSGPOPropertiesWindow), a window made from
    its pages: the attributes the domain adds are fields of a page before the window is made, and the
    controls of the window are given to Initialize-PSGPOForm by field.
#>

# The form of the properties of an object, from its class; '' for a class without one.
function Get-PSGPOFormPropertyName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsPropertySheet]$Sheet)

    $names = @{ user = 'UserProperties'; inetOrgPerson = 'UserProperties'; group = 'GroupProperties'; computer = 'ComputerProperties'; contact = 'ContactProperties'; organizationalUnit = 'OrganizationalUnitProperties' }
    if ($names.ContainsKey($Sheet.ObjectClass)) { $names[$Sheet.ObjectClass] } else { '' }
}

# Adds to the pages of $Sheet the attributes the domain adds to its form, with the values the object
# has: on the page Forms.json names (a new one when the object has no such page), else on General.
function Add-PSGPOFormPropertyField {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsPropertySheet]$Sheet, [AllowNull()] [GPOToolsDirectory]$Directory)

    $name = Get-PSGPOFormPropertyName -Sheet $Sheet
    if (-not $Directory -or -not $name) { return }
    $state = Get-PSGPOFormState -Directory $Directory
    if (-not $state.Forms.Contains($name)) { return }
    $added = @($state.Forms[$name].Fields.Values | Where-Object { $_.IsAdded })
    if (-not $added.Count) { return }
    $schema = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    # What is wrong is said by Initialize-PSGPOForm, in the window.
    try { foreach ($each in @(Get-PSGPOActiveDirectorySchema -Directory $Directory -Name ([string[]]@($added.Name)))) { $schema[$each.Name] = $each } } catch { Write-Verbose $_.Exception.Message }
    foreach ($change in $added) {
        $known = $schema[$change.Name]
        if (-not $known -or $known.SystemOnly -or (Test-PSGPOBinaryAttributeSyntax -Schema $known)) { continue }
        $values = [string[]]@(if ($Sheet.Attributes.ContainsKey($known.Name)) { $Sheet.Attributes[$known.Name] | ForEach-Object { "$_" } })
        $kind = Get-PSGPOFormAttributeKind -Schema $known -HasList:([bool]$change.List) -Count $values.Count
        $field = [GPOToolsPropertyField]@{
            Label = $known.Name; Attribute = $known.Name; Kind = $kind; Raw = $(if ($values.Count) { $values[0] } else { '' })
            Value = $(if ($kind -eq 'Values') { $values -join [Environment]::NewLine } elseif (-not $values.Count) { '' } elseif ($kind -eq 'Reference') { [GPOToolsDirectory]::GetRdnValue($values[0]) } else { $values[0] })
        }
        $wanted = if ($change.Page) { $change.Page } else { 'General' }
        $page = @($Sheet.Pages | Where-Object { $_.Name -eq $wanted })[0]
        if (-not $page) {
            $page = [GPOToolsPropertyPage]::new($wanted)
            # Before the pages that are not of its own values.
            $pages = [System.Collections.Generic.List[GPOToolsPropertyPage]]::new($Sheet.Pages)
            $index = $pages.FindIndex([Predicate[GPOToolsPropertyPage]] { param($each) $each.IsList -or $each.Name -in 'Object', 'Attributes', 'LAPS', 'Security', 'Delegation' })
            if ($index -lt 0) { $pages.Add($page) } else { $pages.Insert($index, $page) }
            $Sheet.Pages = $pages.ToArray()
        }
        $page.Fields.Add($field)
    }
}

# What a field of an attribute added is: Text, Values (several, one a line) or Reference (the DN of an
# object). One value is chosen in a list for an attribute that can have several, unless the object has
# several: choosing one would remove the others.
function Get-PSGPOFormAttributeKind {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Schema, [switch]$HasList, [int]$Count)

    # The schema gives several values to description, the directory keeps one for a user, a group or a computer.
    $single = $Schema.IsSingleValued -or ($Schema.Name -eq 'description' -and $Count -le 1) -or ($HasList -and $Count -le 1)
    if (-not $single) { return 'Values' }
    if ($Schema.Syntax -eq '2.5.5.1') { 'Reference' } else { 'Text' }
}

# The controls of a field of the window for Initialize-PSGPOForm: $Edit, what the window keeps of a field
# that can be changed ($State.Edits); none for one that is only shown.
function Get-PSGPOFormPropertyControl {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsPropertyField]$Field, [Parameter(Mandatory)] $Control, [AllowNull()] $Label, [AllowNull()] [hashtable]$Edit)

    $kind = switch ($Field.Kind) { 'Expires' { 'Date' } { $_ -in 'Reference', 'Values' } { $_ } default { if ($Field.IsFlag) { 'Check' } else { 'Text' } } }
    $given = @{ Control = $Control; Label = $(if ($Label) { $Label } else { $Control }); Kind = $kind; Edit = $null; With = @(); IsFixed = $false; Value = $null }
    if (-not $Edit) {
        # Shown only: a command can still ask its value.
        $given.IsFixed = $true
        $given.Value = if ($Field.IsFlag) { $Field.Checked } elseif ($kind -eq 'Reference') { $Field.Raw } elseif ($kind -eq 'Values') { , [string[]]@($Field.Value -split '\r?\n' | Where-Object { $_ }) } else { $Field.Value }
        return $given
    }
    if ($Edit.Holder) { $given.With = @($Edit.Holder) }
    if ($kind -eq 'Reference') { $given.Edit = $Edit }
    $given
}

# The tabs without a field left are hidden too; shown again when one of their fields is.
function Update-PSGPOFormPropertyPage {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Form, [Parameter(Mandatory)] $Tabs)

    foreach ($tab in $Tabs.Items) {
        $page = $tab.Tag
        if ($page -isnot [GPOToolsPropertyPage] -or -not $page.Fields.Count -or $page.IsList -or $page.Items.Count -or $page.Name -in 'Object', 'Attributes', 'LAPS', 'Security', 'Delegation') { continue }
        $shown = @(foreach ($field in $page.Fields) {
                $known = ConvertTo-PSGPOFormPropertyField -Field $field -Page $page.Name
                if (-not $known -or -not $Form.Fields.Contains($known.Name) -or $Form.Fields[$known.Name].Visible) { $field }
            })
        $tab.IsVisible = [bool]$shown.Count
    }
    if ($Tabs.SelectedItem -and -not $Tabs.SelectedItem.IsVisible) { $Tabs.SelectedItem = @($Tabs.Items | Where-Object { $_.IsVisible })[0] }
}
