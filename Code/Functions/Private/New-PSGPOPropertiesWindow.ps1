<#
    The window of the properties of an object (the console of the users and computers), as the
    property sheet of Active Directory Users and Computers: its name and type, a page for each tab
    of its properties (New-PSGPOPropertySheet); with a directory that can be changed, the fields that
    say their attribute are changed there, and the page Attributes edits every attribute (OK, Cancel,
    Apply: PSGPOPropertiesEdit.ps1). The pages are listed on the left, not as
    tabs above: an account has eight or nine, wider in French, which would wrap on several rows. The fields of a page: a label and its
    value, which can be selected and copied; an option of an account: a check box; the objects a
    page lists (Members, Member Of, the direct reports): their name and folder, the primary group
    said under them. Opened beside the console, owned by it: it closes with it.

    With the directory (-Directory) that can be changed, the pages Members and Member Of have Add
    and Remove, as in Active Directory Users and Computers: Add the objects or the groups chosen
    (New-PSGPOSelectObjectWindow), Remove those selected once confirmed; the page is read again,
    a refusal said under the pages. With the directory, the LAPS page of a computer reads its
    password when it is asked for, and Expire now when it can be changed (PSGPOPropertiesLaps.ps1).
    In the advanced view, the Security page reads the permissions of the object when it is first
    shown, and changes them from the menu of its list (PSGPOPropertiesSecurity.ps1). The Delegation
    page of an organizational unit, a container or the domain says what it delegates and to whom,
    read when it is first shown, changed from the menu of its list (PSGPOPropertiesDelegation.ps1).
    The option Protect object from accidental deletion of the page Object is changed when it is
    checked or cleared, as dsa.msc does once applied; a refusal clears it back and is said.
#>

function Get-PSGPOPropertiesWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Properties'
        Width='820' Height='700'
        MinWidth='600' MinHeight='420'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='PropertiesWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto' Margin='16'>
        <!-- The object: its icon, its name and its type -->
        <Grid Grid.Row='0' ColumnDefinitions='Auto,*' Margin='0,0,0,12'>
            <PathIcon Grid.Column='0' Name='propertiesIcon' Width='32' Height='32' Margin='0,0,12,0' VerticalAlignment='Center'/>
            <StackPanel Grid.Column='1' VerticalAlignment='Center'>
                <SelectableTextBlock Name='propertiesNameTextBlock' FontSize='18' FontWeight='SemiBold' TextWrapping='Wrap' Foreground='{DynamicResource TextBrush}'/>
                <TextBlock Name='propertiesTypeTextBlock' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <!-- The pages on the left, their content on the right -->
        <TabControl Grid.Row='1' Name='propertyTabs' TabStripPlacement='Left'/>
        <Grid Grid.Row='2' ColumnDefinitions='*,Auto' Margin='0,12,0,0'>
            <TextBlock Grid.Column='0' Name='propertiesErrorTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,12,0' Foreground='#C42B1C' IsVisible='False'/>
            <StackPanel Grid.Column='1' Orientation='Horizontal' Spacing='8'>
                <Button Name='propertiesOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsVisible='False'/>
                <Button Name='propertiesCloseButton' Content='Close' MinWidth='96' HorizontalContentAlignment='Center'/>
                <Button Name='propertiesApplyButton' Content='Apply' MinWidth='96' HorizontalContentAlignment='Center' IsVisible='False' IsEnabled='False'/>
            </StackPanel>
        </Grid>
    </Grid>
</Window>
"@
}

# The window of the properties of $Sheet, its tabs built, not shown: the console shows it owned by
# its window. $Type, $IconData and $IconBrush: those of the row of the object in the list;
# $Directory: the one of the object, for Add and Remove of its members and groups, and its LAPS
# password; $SelectPage: the page selected (its English name), the first one by default;
# -ReadOnly: shown, never changed.
function New-PSGPOPropertiesWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsPropertySheet]$Sheet,
        [string]$Type,
        [string]$IconData,
        [string]$IconBrush,
        [GPOToolsDirectory]$Directory,
        [string]$SelectPage,
        # Run once a delegation of the container is changed from its Delegation page (the console
        # reads its shields again)
        [scriptblock]$OnDelegationChanged,
        # Nothing changed, whatever the directory allows (the Directory Editor locked, the schema)
        [switch]$ReadOnly
    )

    # The attributes the domain adds to the pages (Forms.json); the controls of the fields, for its form.
    Add-PSGPOFormPropertyField -Sheet $Sheet -Directory $Directory
    $formControls = @{}
    $xaml = Get-PSGPOPropertiesWindowXaml
    $properties = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $properties
    Register-PSGPOThemeWindow -Window $properties
    $ui = Get-PSGPOAvaloniaNamedControl -Root $properties -Xaml $xaml
    $properties.Title = Get-PSGPOText 'Properties of {0}' $Sheet.Name
    $ui.propertiesNameTextBlock.Text = $Sheet.Name
    $ui.propertiesTypeTextBlock.Text = $Type
    if ($IconData) { $ui.propertiesIcon.Data = [Avalonia.Media.Geometry]::Parse($IconData) }
    if ($IconBrush) { $ui.propertiesIcon.Foreground = [Avalonia.Media.Brush]::Parse($IconBrush) }
    $ui.propertiesCloseButton.Add_Click({ $properties.Close() }.GetNewClosure())
    $properties.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Escape) { $control.Close(); $e.Handled = $true }
        })

    $secondary = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($properties, 'SecondaryTextBrush', $null)
    # The state of the window in its Tag and in that of its buttons (no closure): the pages that can
    # be changed, their lists.
    $editable = [bool]($Directory -and -not $Directory.IsReadOnly -and -not $ReadOnly)
    # What the account may write: the domain controller says it (allowedAttributesEffective); in memory, all.
    $effective = $null
    if ($Directory -is [GPOToolsLdapDirectory]) {
        $effective = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        if ($Sheet.Attributes -and $Sheet.Attributes.ContainsKey('allowedAttributesEffective')) { foreach ($name in $Sheet.Attributes['allowedAttributesEffective']) { $null = $effective.Add("$name") } }
    }
    $state = @{
        Window = $properties; Ui = $ui; Directory = $Directory; DistinguishedName = $Sheet.DistinguishedName; Name = $Sheet.Name; Lists = @{}; SelectWindow = $null; ActionWindow = $null; Laps = $null; Protection = $null; ProtectionReverting = $false; Security = $null
        Editable = $editable; Sheet = $Sheet; Effective = $effective; Edits = [System.Collections.Generic.List[hashtable]]::new(); AttributePanel = $null; EditorWindow = $null
        Delegation = $null; OnDelegationChanged = $OnDelegationChanged
    }
    $properties.Tag = $state
    $selected = 0
    foreach ($page in $Sheet.Pages) {
        # The values of the LAPS page said again once its password is read or expired; its grid.
        $lapsValues = @{}
        $grid = $null
        # The page Attributes: its list fills the page and scrolls itself, the page does not.
        $attributesPage = $page.Name -eq 'Attributes' -and $Directory
        if ($attributesPage) {
            $panel = [Avalonia.Controls.Grid]::new()
            $panel.RowDefinitions = [Avalonia.Controls.RowDefinitions]::new('Auto,*')
        } else {
            $panel = [Avalonia.Controls.StackPanel]::new()
            $panel.Spacing = 10
        }
        $panel.Margin = [Avalonia.Thickness]::new(4, 12, 4, 4)
        # The page Attributes: the Attribute Editor.
        if ($page.Name -eq 'Attributes' -and $Directory) { Add-PSGPOPropertiesAttributePanel -State $state -Panel $panel }
        # The fields: a label and its value, the options as check boxes.
        elseif ($page.Fields.Count) {
            $grid = [Avalonia.Controls.Grid]::new()
            $grid.ColumnDefinitions = [Avalonia.Controls.ColumnDefinitions]::new('Auto,*')
            $row = 0
            foreach ($field in $page.Fields) {
                $grid.RowDefinitions.Add([Avalonia.Controls.RowDefinition]::new([Avalonia.Controls.GridLength]::Auto))
                # The page of every attribute shows their names as they are.
                $label = if ($page.Name -eq 'Attributes') { $field.Label } else { Get-PSGPOText $field.Label }
                $formField = if ($page.Name -ne 'Attributes') { ConvertTo-PSGPOFormPropertyField -Field $field -Page $page.Name }
                $editCount = $state.Edits.Count
                if ($field.IsFlag) {
                    $box = [Avalonia.Controls.CheckBox]::new()
                    $box.Content = $label
                    $box.IsChecked = $field.Checked
                    # The protection from accidental deletion can be changed; the other options are read only.
                    $protection = $editable -and $field.Label -eq 'Protect object from accidental deletion'
                    $box.IsHitTestVisible = $protection
                    $box.Focusable = $protection
                    if ($protection) {
                        $box.Tag = $state
                        $state.Protection = $box
                        $box.add_IsCheckedChanged({ param($control) Invoke-PSGPOPropertiesProtection -State $control.Tag })
                    } elseif ($field.Kind -ne 'Text' -and (Test-PSGPOPropertiesAttributeEditable -State $state -Attribute $field.Attribute) -and -not ($field.Kind -eq 'Unlock' -and -not $field.Checked)) {
                        # An option of the account changed by Apply; Unlock only when it is locked out.
                        Add-PSGPOPropertiesFlagEditor -State $state -Page $page.Name -Field $field -Box $box
                    }
                    [Avalonia.Controls.Grid]::SetColumnSpan($box, 2)
                    [Avalonia.Controls.Grid]::SetRow($box, $row)
                    $grid.Children.Add($box)
                    if ($formField) { $formControls[$formField.Name] = Get-PSGPOFormPropertyControl -Field $field -Control $box -Edit $(if ($state.Edits.Count -gt $editCount) { $state.Edits[$editCount] }) }
                } else {
                    $name = [Avalonia.Controls.TextBlock]::new()
                    $name.Text = Get-PSGPOText '{0}:' $label
                    # A long label on two lines, not the values: User logon name (pre-Windows 2000)
                    # is wider than half the page in French.
                    $name.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
                    $name.MaxWidth = 260
                    $name.Margin = [Avalonia.Thickness]::new(0, 4, 16, 4)
                    $null = $name.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
                    [Avalonia.Controls.Grid]::SetRow($name, $row)
                    $grid.Children.Add($name)
                    if (Test-PSGPOPropertiesAttributeEditable -State $state -Attribute $field.Attribute) {
                        Add-PSGPOPropertiesFieldEditor -State $state -Grid $grid -Row $row -Page $page.Name -Field $field
                        $name.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
                        $edit = $state.Edits[$editCount]
                        if ($formField) { $formControls[$formField.Name] = Get-PSGPOFormPropertyControl -Field $field -Control $(if ($edit.Control) { $edit.Control } else { $edit.Holder }) -Label $name -Edit $edit }
                    } else {
                        $value = [Avalonia.Controls.SelectableTextBlock]::new()
                        $value.Text = $(if ($field.Prefix) { "$($field.Prefix)$($field.Value)" } else { $field.Value })
                        $value.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
                        $value.Margin = [Avalonia.Thickness]::new(0, 4, 0, 4)
                        [Avalonia.Controls.Grid]::SetRow($value, $row)
                        [Avalonia.Controls.Grid]::SetColumn($value, 1)
                        $grid.Children.Add($value)
                        $lapsValues[$field.Label] = $value
                        if ($formField) { $formControls[$formField.Name] = Get-PSGPOFormPropertyControl -Field $field -Control $value -Label $name }
                    }
                }
                $row++
            }
            $panel.Children.Add($grid)
        }
        # The objects the page lists: their name and folder.
        if ($page.IsList -or $page.Items.Count) {
            if ($page.Fields.Count) {
                $title = [Avalonia.Controls.TextBlock]::new()
                $title.Text = Get-PSGPOText 'Direct reports'
                $title.FontWeight = [Avalonia.Media.FontWeight]::SemiBold
                $panel.Children.Add($title)
            }
            $list = [Avalonia.Controls.DataGrid]::new()
            $list.IsReadOnly = $true
            $list.HeadersVisibility = [Avalonia.Controls.DataGridHeadersVisibility]::Column
            $list.GridLinesVisibility = [Avalonia.Controls.DataGridGridLinesVisibility]::Horizontal
            $list.MinHeight = 120
            $list.MaxHeight = 380
            foreach ($column in @(@('Name', 'Name', 1.0), @('Folder', 'Folder', 1.5))) {
                $gridColumn = [Avalonia.Controls.DataGridTextColumn]::new()
                $gridColumn.Header = Get-PSGPOText $column[0]
                $gridColumn.Binding = [Avalonia.Data.Binding]::new($column[1])
                $gridColumn.Width = [Avalonia.Controls.DataGridLength]::new($column[2], [Avalonia.Controls.DataGridLengthUnitType]::Star)
                $list.Columns.Add($gridColumn)
            }
            $list.ItemsSource = [object[]]@($page.Items)
            $panel.Children.Add($list)
            # The primary group, and None: there always, shown when they say something (the page
            # can be read again).
            $note = [Avalonia.Controls.TextBlock]::new()
            $null = $note.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
            $panel.Children.Add($note)
            $none = [Avalonia.Controls.TextBlock]::new()
            $none.Text = Get-PSGPOText 'None'
            $null = $none.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
            $panel.Children.Add($none)
            $listed = @{ Grid = $list; Note = $note; None = $none; Add = $null; Remove = $null }
            Update-PSGPOPropertiesList -List $listed -Item @($page.Items)
            if ($editable -and $page.Name -in 'Members', 'Member Of') {
                $list.SelectionMode = [Avalonia.Controls.DataGridSelectionMode]::Extended
                $buttons = [Avalonia.Controls.StackPanel]::new()
                $buttons.Orientation = [Avalonia.Layout.Orientation]::Horizontal
                $buttons.Spacing = 8
                foreach ($action in 'Add', 'Remove') {
                    $button = [Avalonia.Controls.Button]::new()
                    $button.Content = Get-PSGPOText $(if ($action -eq 'Add') { 'Add...' } else { 'Remove' })
                    $button.MinWidth = 96
                    $button.Tag = @{ State = $state; Page = $page.Name }
                    if ($action -eq 'Add') { $button.Add_Click({ param($control) Invoke-PSGPOPropertiesAdd -State $control.Tag.State -Page $control.Tag.Page }) }
                    else { $button.Add_Click({ param($control) Invoke-PSGPOPropertiesRemove -State $control.Tag.State -Page $control.Tag.Page }) }
                    $listed[$action] = $button
                    $buttons.Children.Add($button)
                }
                $panel.Children.Add($buttons)
                $state.Lists[$page.Name] = $listed
            }
        }
        if ($page.Name -eq 'LAPS' -and $Directory) {
            Add-PSGPOPropertiesLapsPanel -State $state -Panel $panel -Grid $grid -Kind $lapsValues['Type'] -Expiration $lapsValues['Current LAPS password expiration'] -Editable $editable
        }
        if ($page.Name -eq 'Security' -and $Directory) { Add-PSGPOPropertiesSecurityPanel -State $state -Panel $panel -Editable $editable }
        if ($page.Name -eq 'Delegation' -and $Directory) { Add-PSGPOPropertiesDelegationPanel -State $state -Panel $panel -Editable $editable }
        if ($SelectPage -and $page.Name -eq $SelectPage) { $selected = $ui.propertyTabs.Items.Count }
        $scroll = [Avalonia.Controls.ScrollViewer]::new()
        $scroll.Content = $panel
        if ($attributesPage) { $scroll.VerticalScrollBarVisibility = [Avalonia.Controls.Primitives.ScrollBarVisibility]::Disabled }
        $tab = [Avalonia.Controls.TabItem]::new()
        $tab.Header = Get-PSGPOText $page.Name
        # The size of a text of the window: a tab of Fluent is written large.
        $tab.FontSize = 14
        $tab.MinHeight = 34
        $tab.Padding = [Avalonia.Thickness]::new(12, 6, 16, 6)
        $tab.Content = $scroll
        # The page it shows, for the tests.
        $tab.Tag = $page
        $null = $ui.propertyTabs.Items.Add($tab)
    }
    $ui.propertyTabs.SelectedIndex = $selected
    # OK, Cancel and Apply when a field can be changed.
    if ($state.Edits.Count) {
        $ui.propertiesOkButton.IsVisible = $true
        $ui.propertiesApplyButton.IsVisible = $true
        $ui.propertiesCloseButton.Content = Get-PSGPOText 'Cancel'
    }
    foreach ($button in $ui.propertiesOkButton, $ui.propertiesApplyButton) { $button.Tag = $state }
    $ui.propertiesApplyButton.Add_Click({ param($control) $null = Invoke-PSGPOPropertiesApply -State $control.Tag })
    $ui.propertiesOkButton.Add_Click({ param($control) if (Invoke-PSGPOPropertiesApply -State $control.Tag) { $control.Tag.Window.Close() } })
    # The permissions, and what a container delegates, read when their page is first shown.
    $ui.propertyTabs.Tag = $state
    $ui.propertyTabs.add_SelectionChanged({ param($tabs) Update-PSGPOPropertiesSecurityShown -State $tabs.Tag; Update-PSGPOPropertiesDelegationShown -State $tabs.Tag })
    Update-PSGPOPropertiesSecurityShown -State $state
    Update-PSGPOPropertiesDelegationShown -State $state
    # The pages as the domain wants them (Forms.json): their fields, their labels, their lists.
    $formName = Get-PSGPOFormPropertyName -Sheet $Sheet
    if ($Directory -and $formName) {
        $state.Form = Initialize-PSGPOForm -Name $formName -Directory $Directory -Controls $formControls -Action Edit -Window $properties -DistinguishedName $Sheet.DistinguishedName -ErrorBlock $ui.propertiesErrorTextBlock
        if ($state.Form) {
            $state.Form.Tabs = $ui.propertyTabs
            $state.Form.OnVisible = { param($Form) Update-PSGPOFormPropertyPage -Form $Form -Tabs $Form.Tabs }
            Update-PSGPOFormPropertyPage -Form $state.Form -Tabs $ui.propertyTabs
        }
    }
    $properties
}

# A list of a page of the properties shown with its objects: the primary group said under it, None
# when it has none.
function Update-PSGPOPropertiesList {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$List,
        [AllowEmptyCollection()] [object[]]$Item = @()
    )

    $List.Grid.ItemsSource = [object[]]@($Item)
    $primary = @($Item | Where-Object IsPrimary)
    $List.Note.Text = if ($primary.Count) { Get-PSGPOText 'Primary group: {0}' $primary[0].Name } else { '' }
    $List.Note.IsVisible = [bool]$primary.Count
    $List.None.IsVisible = -not @($Item).Count
}

# The pages that can be changed read again from the directory.
function Update-PSGPOPropertiesPage {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $sheet = New-PSGPOPropertySheet -Directory $State.Directory -DistinguishedName $State.DistinguishedName
    foreach ($name in $State.Lists.Keys) {
        $page = $sheet.GetPage($name)
        Update-PSGPOPropertiesList -List $State.Lists[$name] -Item @(if ($page) { $page.Items })
    }
}

# What the pages say: why a change was refused; nothing.
function Set-PSGPOPropertiesError {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A text of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State, [AllowEmptyString()] [string]$Text)

    $State.Ui.propertiesErrorTextBlock.Text = $Text
    $State.Ui.propertiesErrorTextBlock.IsVisible = [bool]$Text
}

# The option Protect object from accidental deletion checked or cleared: the object protected, or
# no longer (to the audit log); a refusal clears it back, said under the pages.
function Invoke-PSGPOPropertiesProtection {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    if ($State.ProtectionReverting) { return }
    Set-PSGPOPropertiesError -State $State -Text ''
    $wanted = [bool]$State.Protection.IsChecked
    try {
        $directory = $State.Directory
        $directory.SetDeletionProtection($directory.FindObject($State.DistinguishedName), $wanted)
    } catch {
        $State.ProtectionReverting = $true
        try { $State.Protection.IsChecked = -not $wanted } finally { $State.ProtectionReverting = $false }
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The protection of {0} from accidental deletion cannot be changed: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The protection of $($State.DistinguishedName) from accidental deletion cannot be changed." -ErrorRecord $_
    }
}

# Add of the page Members (the objects to add to the group) or Member Of (the groups to add the
# object to): the window Select, owned by the window of the properties.
function Invoke-PSGPOPropertiesAdd {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [string]$Page)

    Set-PSGPOPropertiesError -State $State -Text ''
    $members = $Page -eq 'Members'
    $select = New-PSGPOSelectObjectWindow -Directory $State.Directory -Type $(if ($members) { 'User', 'Group', 'Computer', 'Contact' } else { 'Group' }) `
        -Title (Get-PSGPOText $(if ($members) { 'Select Users, Contacts, Computers, or Groups' } else { 'Select Groups' })) `
        -Message (Get-PSGPOText $(if ($members) { 'The objects to add to {0}:' } else { 'The groups to add {0} to:' }) $State.Name) `
        -Context @{ State = $State; Page = $Page } -OnAccept {
            param($Chosen, $Context)
            $directory = $Context.State.Directory
            $self = $directory.FindObject($Context.State.DistinguishedName)
            if ($Context.Page -eq 'Members') {
                $null = $directory.AddGroupMember($self, @($Chosen))
            } else {
                $problems = foreach ($group in $Chosen) { try { $null = $directory.AddGroupMember($group, @($self)) } catch { $_.Exception.GetBaseException().Message } }
                if ($problems) { Update-PSGPOPropertiesPage -State $Context.State; throw (@($problems) -join ' ') }
            }
            Update-PSGPOPropertiesPage -State $Context.State
        }
    $State.SelectWindow = $select
    $select.Show($State.Window)
}

# Remove of the page Members (the members selected from the group) or Member Of (the object from
# the groups selected), once confirmed; never the primary group.
function Invoke-PSGPOPropertiesRemove {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [string]$Page)

    Set-PSGPOPropertiesError -State $State -Text ''
    $selected = @($State.Lists[$Page].Grid.SelectedItems | Where-Object { $_ -is [GPOToolsPropertyItem] })
    if (-not $selected.Count) { Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'Select one or more objects in the list.'); return }
    if (@($selected | Where-Object IsPrimary).Count) {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The primary group cannot be removed: set another primary group first.')
        return
    }
    $message = if ($Page -eq 'Members') { Get-PSGPOText 'Do you want to remove the selected member(s) from the group {0}?' $State.Name } else { Get-PSGPOText 'Do you want to remove {0} from the selected group(s)?' $State.Name }
    $confirm = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'people' -Title (Get-PSGPOText 'Remove') -Message $message -Context @{ State = $State; Page = $Page; Selected = $selected } -OnAccept {
        param($Answer, $Context)
        $directory = $Context.State.Directory
        $self = $directory.FindObject($Context.State.DistinguishedName)
        try {
            if ($Context.Page -eq 'Members') {
                $null = $directory.RemoveGroupMember($self, @($Context.Selected | ForEach-Object { $directory.FindObject($_.DistinguishedName) }))
            } else {
                foreach ($item in $Context.Selected) { $null = $directory.RemoveGroupMember($directory.FindObject($item.DistinguishedName), @($self)) }
            }
        } finally {
            Update-PSGPOPropertiesPage -State $Context.State
        }
    }
    $State.ActionWindow = $confirm
    $confirm.Show($State.Window)
}
