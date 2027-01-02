<#
    The changes of the window of the properties of an object (New-PSGPOPropertiesWindow), as the
    property sheet of Active Directory Users and Computers: the fields of the pages that say their
    attribute are text boxes, check boxes (the options of the account, a bit of userAccountControl,
    User must change password at next logon, Unlock account), a date (Account expires) or an object
    chosen (Manager, Managed By: Change..., Clear); Apply writes what changed in one change of the
    directory (the add-ons, the audit log), OK too then closes, Cancel forgets it. What the account may
    not write (allowedAttributesEffective of the domain controller) stays read only. The page
    Attributes, as the Attribute Editor: every attribute, its name and its values in words, those it
    has only by default; a double-click or Edit... opens the editor of its values
    (New-PSGPOAttributeEditorWindow), written at once.
#>

# The attribute can be changed in the window: a directory that can be changed, an attribute the
# window changes, and one the account may write (allowedAttributesEffective; in memory, all).
function Test-PSGPOPropertiesAttributeEditable {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$State, [AllowEmptyString()] [string]$Attribute)

    if (-not $State.Editable -or -not $Attribute) { return $false }
    if (Test-PSGPOAttributeChangeable -Name $Attribute) { return $false }
    if ($null -ne $State.Effective -and -not $State.Effective.Contains($Attribute)) { return $false }
    $true
}

# The control of a field that can be changed, added to the grid of its page at $Row (column 1): a
# text box (with its prefix), a date, an object chosen; its change kept in $State.Edits.
function Add-PSGPOPropertiesFieldEditor {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$State,
        [Parameter(Mandatory)] $Grid,
        [Parameter(Mandatory)] [int]$Row,
        [Parameter(Mandatory)] [string]$Page,
        [Parameter(Mandatory)] [GPOToolsPropertyField]$Field
    )

    $edit = @{ Page = $Page; Label = $Field.Label; Attribute = $Field.Attribute; Kind = $Field.Kind; Original = $Field.Value; Raw = $Field.Raw; Pending = $Field.Raw; Control = $null; Name = $null; Holder = $null; State = $State; Changed = $null }
    $holder = [Avalonia.Controls.Grid]::new()
    $edit.Holder = $holder
    $holder.ColumnDefinitions = [Avalonia.Controls.ColumnDefinitions]::new('Auto,*,Auto,Auto')
    $holder.Margin = [Avalonia.Thickness]::new(0, 2, 0, 2)
    if ($Field.Kind -eq 'Reference') {
        $name = [Avalonia.Controls.TextBlock]::new()
        $name.Text = $Field.Value
        $name.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        $name.TextTrimming = [Avalonia.Media.TextTrimming]::CharacterEllipsis
        [Avalonia.Controls.Grid]::SetColumn($name, 1)
        $holder.Children.Add($name)
        $edit.Name = $name
        # An object given by a list of the form (Forms.json).
        $edit.Changed = { param($Changed) Update-PSGPOPropertiesDirty -State $Changed.State }
        foreach ($action in 'Change', 'Clear') {
            $button = [Avalonia.Controls.Button]::new()
            $button.Content = Get-PSGPOText $(if ($action -eq 'Change') { 'Change...' } else { 'Clear' })
            $button.Margin = [Avalonia.Thickness]::new(8, 0, 0, 0)
            $button.Tag = @{ State = $State; Edit = $edit }
            if ($action -eq 'Change') { $button.Add_Click({ param($control) Show-PSGPOPropertiesReference -State $control.Tag.State -Edit $control.Tag.Edit }) }
            else { $button.Add_Click({ param($control) Set-PSGPOFormReference -Edit $control.Tag.Edit -Value '' -Text ''; Update-PSGPOPropertiesDirty -State $control.Tag.State }) }
            [Avalonia.Controls.Grid]::SetColumn($button, $(if ($action -eq 'Change') { 2 } else { 3 }))
            $holder.Children.Add($button)
        }
    } else {
        if ($Field.Prefix) {
            $prefix = [Avalonia.Controls.TextBlock]::new()
            $prefix.Text = $Field.Prefix
            $prefix.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
            $prefix.Margin = [Avalonia.Thickness]::new(0, 0, 4, 0)
            $holder.Children.Add($prefix)
        }
        $box = [Avalonia.Controls.TextBox]::new()
        $box.Text = $Field.Value
        if ($Field.Kind -eq 'Values') {
            $box.AcceptsReturn = $true
            $box.MinHeight = 56
            $box.MaxHeight = 120
            $box.Watermark = Get-PSGPOText 'One value a line'
        }
        if ($Field.Kind -eq 'Expires') { $box.Watermark = Get-PSGPOText 'Never, or a date: 2026-12-31' }
        $box.Tag = $State
        $box.add_PropertyChanged({
                param($control, $e)
                if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { Update-PSGPOPropertiesDirty -State $control.Tag }
            })
        [Avalonia.Controls.Grid]::SetColumn($box, 1)
        [Avalonia.Controls.Grid]::SetColumnSpan($box, 3)
        $holder.Children.Add($box)
        $edit.Control = $box
    }
    [Avalonia.Controls.Grid]::SetRow($holder, $Row)
    [Avalonia.Controls.Grid]::SetColumn($holder, 1)
    $Grid.Children.Add($holder)
    $State.Edits.Add($edit)
}

# An option of the account that can be changed: its check box kept in $State.Edits.
function Add-PSGPOPropertiesFlagEditor {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [string]$Page, [Parameter(Mandatory)] [GPOToolsPropertyField]$Field, [Parameter(Mandatory)] $Box)

    $Box.IsHitTestVisible = $true
    $Box.Focusable = $true
    $Box.Tag = $State
    $Box.add_IsCheckedChanged({ param($control) Update-PSGPOPropertiesDirty -State $control.Tag })
    $State.Edits.Add(@{ Page = $Page; Label = $Field.Label; Attribute = $Field.Attribute; Kind = $Field.Kind; Bit = $Field.Bit; Original = [bool]$Field.Checked; Control = $Box })
}

# The changes the fields of the pages make, as the attributes they write: @{ attribute = values }.
function Get-PSGPOPropertiesChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $replace = @{}
    $control = [long]0
    $attributes = $State.Sheet.Attributes
    if ($attributes.ContainsKey('userAccountControl')) { $control = [long]"$($attributes['userAccountControl'][0])" }
    $newControl = $control
    foreach ($edit in $State.Edits) {
        switch ($edit.Kind) {
            'Text' {
                $typed = "$($edit.Control.Text)".Trim()
                # A change of case only is a change too.
                if ($typed -cne "$($edit.Original)".Trim()) { $replace[$edit.Attribute] = [string[]]@($typed | Where-Object { $_ }) }
            }
            'Values' {
                $typed = [string[]]@("$($edit.Control.Text)" -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
                if (($typed -join "`n") -cne ((@("$($edit.Original)" -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) -join "`n")) { $replace[$edit.Attribute] = $typed }
            }
            'Expires' {
                $typed = "$($edit.Control.Text)".Trim()
                if ($typed -eq "$($edit.Original)".Trim()) { continue }
                if (-not $typed -or $typed -eq (Get-PSGPOText 'Never') -or $typed -eq 'Never') { $replace['accountExpires'] = [string[]]@('0'); continue }
                $date = [datetime]::MinValue
                if (-not ([datetime]::TryParse($typed, [cultureinfo]::CurrentCulture, [System.Globalization.DateTimeStyles]::AssumeLocal, [ref]$date) -or
                        [datetime]::TryParse($typed, [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::AssumeLocal, [ref]$date))) {
                    throw (Get-PSGPOText 'Account expires: Never, or a date (2026-12-31), not {0}.' $typed)
                }
                $replace['accountExpires'] = [string[]]@("$($date.ToUniversalTime().ToFileTimeUtc())")
            }
            'Reference' { if ("$($edit.Pending)" -ne "$($edit.Raw)") { $replace[$edit.Attribute] = [string[]]@($edit.Pending | Where-Object { $_ }) } }
            'Flag' {
                $checked = [bool]$edit.Control.IsChecked
                if ($checked) { $newControl = $newControl -bor $edit.Bit } else { $newControl = $newControl -band (-bnot $edit.Bit) }
            }
            'MustChange' { if ([bool]$edit.Control.IsChecked -ne $edit.Original) { $replace['pwdLastSet'] = [string[]]@($(if ($edit.Control.IsChecked) { '0' } else { '-1' })) } }
            'Unlock' { if ($edit.Original -and -not $edit.Control.IsChecked) { $replace['lockoutTime'] = [string[]]@('0') } }
        }
    }
    if ($newControl -ne $control) { $replace['userAccountControl'] = [string[]]@("$newControl") }
    $replace
}

# Apply enabled once a field changed.
function Update-PSGPOPropertiesDirty {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    if (-not $State.Ui.propertiesApplyButton) { return }
    $changed = try { (Get-PSGPOPropertiesChange -State $State).Count -gt 0 } catch { $true }
    $State.Ui.propertiesApplyButton.IsEnabled = $changed
}

# Apply: what the fields changed written in one change of the directory, then the pages read
# again; $false when it is refused (said under the pages).
function Invoke-PSGPOPropertiesApply {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$State)

    Set-PSGPOPropertiesError -State $State -Text ''
    try {
        $replace = Get-PSGPOPropertiesChange -State $State
        if (-not $replace.Count) { return $true }
        # What the form of the domain requires (Forms.json).
        $problem = Get-PSGPOFormProblem -Form $State.Form
        if ($problem) { Set-PSGPOPropertiesError -State $State -Text $problem; return $false }
        $directory = $State.Directory
        $directory.SetAttributes($directory.FindObject($State.DistinguishedName), $replace, @{}, @{})
    } catch {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The changes of {0} are not saved: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The changes of $($State.DistinguishedName) are not saved." -ErrorRecord $_
        return $false
    }
    Update-PSGPOPropertiesValue -State $State
    $true
}

# The values of the pages read again from the directory: the fields not being changed, the page
# Attributes, Apply.
function Update-PSGPOPropertiesValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $sheet = New-PSGPOPropertySheet -Directory $State.Directory -DistinguishedName $State.DistinguishedName
    Add-PSGPOFormPropertyField -Sheet $sheet -Directory $State.Directory
    $State.Sheet = $sheet
    foreach ($edit in $State.Edits) {
        $page = $sheet.GetPage($edit.Page)
        $field = if ($page) { @($page.Fields | Where-Object { $_.Label -eq $edit.Label -and $_.Attribute -eq $edit.Attribute })[0] }
        if (-not $field) { continue }
        switch ($edit.Kind) {
            { $_ -in 'Text', 'Values', 'Expires' } { $edit.Original = $field.Value; $edit.Control.Text = $field.Value; if ($edit.Kind -eq 'Expires') { $edit.Raw = $field.Raw } }
            'Reference' { $edit.Raw = $field.Raw; $edit.Pending = $field.Raw; $edit.Name.Text = $field.Value }
            default { $edit.Original = [bool]$field.Checked; $edit.Control.IsChecked = [bool]$field.Checked }
        }
    }
    Update-PSGPOFormStart -Form $State.Form
    if ($State.AttributePanel) { Update-PSGPOPropertiesAttributeList -State $State }
    Update-PSGPOPropertiesDirty -State $State
}

# Change... of Manager or Managed By: the window Select, one user or contact (a group too for Managed
# By), kept until Apply.
function Show-PSGPOPropertiesReference {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [hashtable]$Edit)

    Set-PSGPOPropertiesError -State $State -Text ''
    # An attribute the domain adds to the form can name any object; its label is the one of the form.
    $field = if ($State.Form) { $State.Form.Fields[$Edit.Attribute] }
    $added = $field -and $field.IsAdded
    $types = if ($added) { 'User', 'Group', 'Contact', 'Computer' } elseif ($Edit.Attribute -eq 'managedBy') { 'User', 'Group', 'Contact' } else { 'User', 'Contact' }
    $label = if ($field) { Get-PSGPOFormFieldName -Field $field } else { Get-PSGPOText $Edit.Label }
    $select = New-PSGPOSelectObjectWindow -Directory $State.Directory -Type $types -Title (Get-PSGPOText $(if ($added) { 'Select Users, Contacts, Computers, or Groups' } else { 'Select User or Contact' })) `
        -Message (Get-PSGPOText '{0} of {1}:' $label $State.Name) -Context @{ State = $State; Edit = $Edit } -OnAccept {
            param($Chosen, $Context)
            $first = @($Chosen)[0]
            if (-not $first) { return }
            Set-PSGPOFormReference -Edit $Context.Edit -Value $first.DistinguishedName -Text $first.Name
            Update-PSGPOPropertiesDirty -State $Context.State
        }
    $State.SelectWindow = $select
    $select.Show($State.Window)
}

# The page Attributes, as the Attribute Editor: Show only attributes that have values, a filter,
# the list (Attribute, Value), Edit...; its state in $State.AttributePanel.
function Add-PSGPOPropertiesAttributePanel {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] $Panel)

    $top = [Avalonia.Controls.Grid]::new()
    $top.ColumnDefinitions = [Avalonia.Controls.ColumnDefinitions]::new('*,Auto,Auto')
    $filter = [Avalonia.Controls.TextBox]::new()
    $filter.Watermark = Get-PSGPOText 'Filter the attributes'
    $filter.Tag = $State
    $filter.add_PropertyChanged({ param($control, $e) if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { Update-PSGPOPropertiesAttributeList -State $control.Tag } })
    $top.Children.Add($filter)
    $only = [Avalonia.Controls.CheckBox]::new()
    $only.Content = Get-PSGPOText 'Show only attributes that have values'
    $only.IsChecked = $true
    $only.Margin = [Avalonia.Thickness]::new(12, 0, 0, 0)
    $only.Tag = $State
    $only.add_IsCheckedChanged({ param($control) Update-PSGPOPropertiesAttributeList -State $control.Tag })
    [Avalonia.Controls.Grid]::SetColumn($only, 1)
    $top.Children.Add($only)
    $Panel.Children.Add($top)

    $grid = [Avalonia.Controls.DataGrid]::new()
    $grid.IsReadOnly = $true
    $grid.SelectionMode = [Avalonia.Controls.DataGridSelectionMode]::Single
    $grid.HeadersVisibility = [Avalonia.Controls.DataGridHeadersVisibility]::Column
    $grid.GridLinesVisibility = [Avalonia.Controls.DataGridGridLinesVisibility]::Horizontal
    $grid.MinHeight = 200
    $grid.Margin = [Avalonia.Thickness]::new(0, 10, 0, 0)
    # In the rows of the page (a grid): the list below the filter, as high as the page.
    [Avalonia.Controls.Grid]::SetRow($grid, 1)
    foreach ($column in @(@('Attribute', 'Name', 1.0), @('Value', 'Value', 2.0))) {
        $gridColumn = [Avalonia.Controls.DataGridTextColumn]::new()
        $gridColumn.Header = Get-PSGPOText $column[0]
        $gridColumn.Binding = [Avalonia.Data.Binding]::new($column[1])
        $gridColumn.Width = [Avalonia.Controls.DataGridLength]::new($column[2], [Avalonia.Controls.DataGridLengthUnitType]::Star)
        $grid.Columns.Add($gridColumn)
    }
    $grid.Tag = $State
    $grid.add_DoubleTapped({ param($control) Show-PSGPOPropertiesAttributeEditor -State $control.Tag })
    $Panel.Children.Add($grid)
    $edit = [Avalonia.Controls.Button]::new()
    $edit.Content = Get-PSGPOText 'Edit...'
    $edit.MinWidth = 96
    $edit.Tag = $State
    $edit.IsVisible = [bool]$State.Editable
    $edit.Add_Click({ param($control) Show-PSGPOPropertiesAttributeEditor -State $control.Tag })
    # Beside the filter: below the list, it would scroll out of the page.
    $edit.Margin = [Avalonia.Thickness]::new(12, 0, 0, 0)
    [Avalonia.Controls.Grid]::SetColumn($edit, 2)
    $top.Children.Add($edit)
    $State.AttributePanel = @{ Filter = $filter; Only = $only; Grid = $grid; Edit = $edit }
    Update-PSGPOPropertiesAttributeList -State $State
}

# The rows of the page Attributes: the attributes of the object (those it may have too unless Show
# only attributes that have values), filtered by the text typed.
function Update-PSGPOPropertiesAttributeList {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $panel = $State.AttributePanel
    $attributes = $State.Sheet.Attributes
    $names = Get-PSGPOAttributeNameMap -Attributes $attributes
    $all = [System.Collections.Generic.SortedSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($name in $attributes.Keys) { if ($name -notin 'allowedAttributes', 'allowedAttributesEffective') { $null = $all.Add($(if ($names.ContainsKey($name)) { $names[$name] } else { $name })) } }
    if (-not $panel.Only.IsChecked) {
        # Those it may have: the schema of the domain controller says them; in memory, those the pages show.
        if ($attributes.ContainsKey('allowedAttributes')) { foreach ($name in $attributes['allowedAttributes']) { $null = $all.Add("$name") } }
        else { foreach ($page in $State.Sheet.Pages) { foreach ($field in $page.Fields) { if ($field.Attribute -and $page.Name -ne 'Attributes') { $null = $all.Add($field.Attribute) } } } }
    }
    $typed = "$($panel.Filter.Text)".Trim()
    $notSet = Get-PSGPOText '<not set>'
    $panel.Grid.ItemsSource = [AvaloniaAttributeRow[]]@(foreach ($name in $all) {
            if ($typed -and $name -notlike "*$typed*") { continue }
            $set = $attributes.ContainsKey($name)
            [AvaloniaAttributeRow]@{ Name = $name; IsSet = $set; Value = $(if ($set) { @($attributes[$name] | ForEach-Object { Format-PSGPOAttributeValue -Name $name -Value "$_" }) -join '; ' } else { $notSet }) }
        })
}

# Edit... of the page Attributes: the editor of the values of the attribute selected, written at
# once; why it cannot be changed, said under the pages.
function Show-PSGPOPropertiesAttributeEditor {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    Set-PSGPOPropertiesError -State $State -Text ''
    $row = $State.AttributePanel.Grid.SelectedItem
    if ($row -isnot [AvaloniaAttributeRow]) { return }
    if (-not $State.Editable) { return }
    $why = Test-PSGPOAttributeChangeable -Name $row.Name
    if (-not $why -and $null -ne $State.Effective -and -not $State.Effective.Contains($row.Name)) { $why = Get-PSGPOText 'The account may not change {0}.' $row.Name }
    if (-not $why) {
        try {
            $schema = Get-PSGPOAttributeSchema -Directory $State.Directory -Name $row.Name
            if (Test-PSGPOBinaryAttributeSyntax -Schema $schema) { $why = Get-PSGPOText '{0} holds bytes: it is not changed here.' $row.Name }
        } catch { $why = $_.Exception.GetBaseException().Message }
    }
    if ($why) { Set-PSGPOPropertiesError -State $State -Text $why; return }
    $values = [string[]]@(if ($State.Sheet.Attributes.ContainsKey($row.Name)) { $State.Sheet.Attributes[$row.Name] | ForEach-Object { "$_" } })
    $editor = New-PSGPOAttributeEditorWindow -Schema $schema -Value $values -Context @{ State = $State; Name = $row.Name } -OnAccept {
        param($Values, $Context)
        $directory = $Context.State.Directory
        $directory.SetAttributes($directory.FindObject($Context.State.DistinguishedName), @{ $Context.Name = [string[]]@($Values) }, @{}, @{})
        Update-PSGPOPropertiesValue -State $Context.State
    }
    $State.EditorWindow = $editor
    $editor.Show($State.Window)
}
