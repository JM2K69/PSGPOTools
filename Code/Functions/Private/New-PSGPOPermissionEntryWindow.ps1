<#
    The window of an entry of the permissions of an object (its Security page, in the properties),
    as Permission Entry of Active Directory Users and Computers: the account (typed, or chosen in
    the window Select), Allow or Deny, what it applies to (the object, its descendants, those of a
    class), and either the general rights (Full control, Read, Write, the rights one by one), or the
    rights for one class (Create, Delete), one property or property set (Read, Write), one extended
    right or one validated write, its name suggested from the schema of the forest. OK gives the
    entry (an GPOToolsAce) to what the console gave (OnAccept); a refusal is said in the window, which
    stays open.
#>

# The general rights of the window, as Active Directory Users and Computers lists them, and the
# rights of Add-PSGPOObjectPermission they set.
$script:PSGPOEntryRight = @(
    @('Full control', 'GenericAll'), @('List contents', 'ListChildren'), @('Read all properties', 'ReadProperty'), @('Write all properties', 'WriteProperty'),
    @('Delete', 'Delete'), @('Delete subtree', 'DeleteTree'), @('Read permissions', 'ReadControl'), @('Modify permissions', 'WriteDacl'),
    @('Modify owner', 'WriteOwner'), @('All validated writes', 'Self'), @('All extended rights', 'ControlAccess'), @('Create all child objects', 'CreateChild'),
    @('Delete all child objects', 'DeleteChild'), @('List object', 'ListObject'), @('Read', 'GenericRead'), @('Write', 'GenericWrite')
)
# The classes the descendants an entry applies to are often of.
$script:PSGPOEntryClass = @('user', 'group', 'computer', 'inetOrgPerson', 'contact', 'organizationalUnit', 'msDS-GroupManagedServiceAccount')

function Get-PSGPOPermissionEntryWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Permission Entry'
        Width='680' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='PermissionEntryWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='10'>
        <Grid ColumnDefinitions='Auto,*,Auto' RowDefinitions='Auto,Auto,Auto' >
            <TextBlock Grid.Row='0' Grid.Column='0' Name='entryPrincipalLabel' Text='Principal:' VerticalAlignment='Center' Margin='0,0,12,8'/>
            <TextBox Grid.Row='0' Grid.Column='1' Name='entryPrincipalTextBox' Margin='0,0,0,8' Watermark='An account, DOMAIN\name, or a well-known name'/>
            <Button Grid.Row='0' Grid.Column='2' Name='entrySelectButton' Content='Select...' Margin='8,0,0,8'/>
            <TextBlock Grid.Row='1' Grid.Column='0' Text='Type:' VerticalAlignment='Center' Margin='0,0,12,8'/>
            <ComboBox Grid.Row='1' Grid.Column='1' Name='entryTypeComboBox' HorizontalAlignment='Stretch' Margin='0,0,0,8'/>
            <TextBlock Grid.Row='2' Grid.Column='0' Text='Applies to:' VerticalAlignment='Center' Margin='0,0,12,0'/>
            <ComboBox Grid.Row='2' Grid.Column='1' Name='entryAppliesComboBox' HorizontalAlignment='Stretch'/>
        </Grid>
        <TextBlock Text='Permissions:' FontWeight='SemiBold' Margin='0,6,0,0'/>
        <WrapPanel Name='entryRightsPanel'/>
        <TextBlock Text='Or the permissions for one class, property, extended right or validated write:' FontWeight='SemiBold' TextWrapping='Wrap' Margin='0,6,0,0'/>
        <Grid ColumnDefinitions='Auto,*'>
            <ComboBox Grid.Column='0' Name='entryKindComboBox' MinWidth='230' Margin='0,0,8,0'/>
            <AutoCompleteBox Grid.Column='1' Name='entryObjectBox' FilterMode='Contains' MinimumPrefixLength='0' Watermark='Its name'/>
        </Grid>
        <StackPanel Orientation='Horizontal' Spacing='16'>
            <CheckBox Name='entryFirstCheckBox'/>
            <CheckBox Name='entrySecondCheckBox'/>
        </StackPanel>
        <TextBlock Name='entryErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' IsVisible='False'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='entryOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='entryCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of an entry of the permissions of $Name, not shown: its owner shows it. $Ace: the entry
# edited, its values filled in; $OnAccept runs with the entry made (an GPOToolsAce) and $Context once
# OK is clicked; what it throws is said. -WithoutPrincipal: a permission of a role, for the account
# the role will be given to (its entry made for Everyone).
function New-PSGPOPermissionEntryWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Name,
        [AllowNull()] [GPOToolsAce]$Ace,
        [Parameter(Mandatory)] [scriptblock]$OnAccept,
        [object]$Context,
        [switch]$WithoutPrincipal
    )

    $xaml = Get-PSGPOPermissionEntryWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $window.Title = Get-PSGPOText 'Permission Entry for {0}' $Name
    $names = $Directory.GetSchemaGuids()
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Names = $names; OnAccept = $OnAccept; Context = $Context; Done = $false; Rights = @{}; Applies = $null; SelectWindow = $null
        WithoutPrincipal = [bool]$WithoutPrincipal }
    $window.Tag = $state
    foreach ($control in 'entryPrincipalLabel', 'entryPrincipalTextBox', 'entrySelectButton') { $ui[$control].IsVisible = -not $WithoutPrincipal }

    $ui.entryTypeComboBox.ItemsSource = @((Get-PSGPOText 'Allow'), (Get-PSGPOText 'Deny'))
    $ui.entryTypeComboBox.SelectedIndex = 0
    # What it applies to: the usual choices, and the descendants of the usual classes.
    $applies = [System.Collections.Generic.List[object]]::new()
    foreach ($choice in @('This', 'ThisAndDescendants', 'Descendants', 'Children', 'ThisAndChildren')) { $applies.Add(@{ AppliesTo = $choice; Class = '' }) }
    foreach ($class in $script:PSGPOEntryClass) {
        try { $null = Find-PSGPOSchemaGuid -Directory $Directory -Name $class -Kind Class; $applies.Add(@{ AppliesTo = 'Descendants'; Class = $class }) } catch { Write-Verbose "The forest has no class $class." }
    }
    foreach ($right in $script:PSGPOEntryRight) {
        $box = [Avalonia.Controls.CheckBox]::new()
        $box.Content = Get-PSGPOText $right[0]
        $box.Width = 300
        $box.Margin = [Avalonia.Thickness]::new(0, 0, 8, 2)
        $state.Rights[$right[1]] = $box
        $ui.entryRightsPanel.Children.Add($box)
    }
    $ui.entryKindComboBox.ItemsSource = @(foreach ($kind in 'None', 'Create or delete objects of a class', 'Read or write a property', 'Extended right', 'Validated write') { Get-PSGPOText $kind })
    $ui.entryKindComboBox.SelectedIndex = 0

    # The entry edited: its values.
    if ($Ace) {
        if (-not $WithoutPrincipal) { $ui.entryPrincipalTextBox.Text = $Directory.ResolveAccountNames(@($Ace.Sid))[$Ace.Sid] }
        $ui.entryTypeComboBox.SelectedIndex = if ($Ace.IsDeny()) { 1 } else { 0 }
        $flags = $Ace.Flags -band 0x0E
        $appliesTo = @($script:PSGPOAppliesTo.Keys | Where-Object { $script:PSGPOAppliesTo[$_] -eq $flags })[0]
        if (-not $appliesTo) { $appliesTo = 'This' }
        $class = if ($Ace.InheritedObjectType -ne [guid]::Empty) { $known = $names[$Ace.InheritedObjectType]; if ($known -and $known.Class) { $known.Class } else { $Ace.InheritedObjectType.ToString() } } else { '' }
        $index = -1
        for ($i = 0; $i -lt $applies.Count; $i++) { if ($applies[$i].AppliesTo -eq $appliesTo -and $applies[$i].Class -eq $class) { $index = $i } }
        if ($index -lt 0) { $applies.Add(@{ AppliesTo = $appliesTo; Class = $class }); $index = $applies.Count - 1 }
        $state.SelectedApplies = $index
        $mask = [long]$Ace.Mask
        if ($Ace.ObjectType -ne [guid]::Empty) {
            $known = $names[$Ace.ObjectType]
            $kind = if ($mask -band 0x3) { 'Class' } elseif ($mask -band 0x100) { 'ExtendedRight' } elseif ($mask -band 0x8) { 'ValidatedWrite' } else { 'Property' }
            $raw = if ($known) {
                switch ($kind) {
                    'Class' { $known.Class }
                    'ExtendedRight' { if ($known.ExtendedRight) { $known.ExtendedRight } else { $known.PropertySet } }
                    'ValidatedWrite' { $known.ValidatedWrite }
                    default { if ($known.Attribute) { $known.Attribute } else { $known.PropertySet } }
                }
            }
            $ui.entryKindComboBox.SelectedIndex = @('Class', 'Property', 'ExtendedRight', 'ValidatedWrite').IndexOf($kind) + 1
            Update-PSGPOPermissionEntryKind -State $state
            $ui.entryObjectBox.Text = if (-not $raw) { $Ace.ObjectType.ToString() } elseif ($kind -in 'Class', 'Property' -and ($known.Class -eq $raw -or $known.Attribute -eq $raw)) { $raw } else { Get-PSGPOText $raw }
            $ui.entryFirstCheckBox.IsChecked = ($kind -eq 'Class' -and ($mask -band 0x1)) -or ($kind -eq 'Property' -and ($mask -band 0x10))
            $ui.entrySecondCheckBox.IsChecked = ($kind -eq 'Class' -and ($mask -band 0x2)) -or ($kind -eq 'Property' -and ($mask -band 0x20))
        } else {
            foreach ($right in $script:PSGPOEntryRight) {
                $value = if ($script:PSGPORightAlias.ContainsKey($right[1])) { $script:PSGPORightAlias[$right[1]] } else { $script:PSGPORight[$right[1]] }
                $state.Rights[$right[1]].IsChecked = ($mask -band $value) -eq $value
            }
        }
    }
    $ui.entryAppliesComboBox.ItemsSource = @(foreach ($choice in $applies) {
            $sample = [GPOToolsAce]::new(5, [byte]$script:PSGPOAppliesTo[$choice.AppliesTo], 0x100, 'S-1-1-0', [guid]::Empty)
            if ($choice.Class) { $sample.InheritedObjectType = try { Find-PSGPOSchemaGuid -Directory $Directory -Name $choice.Class -Kind Class } catch { [guid]::Empty } }
            Get-PSGPOPermissionScopeText -Ace $sample -Names $names
        })
    $ui.entryAppliesComboBox.SelectedIndex = if ($null -ne $state.SelectedApplies) { $state.SelectedApplies } else { 0 }
    $state.Applies = $applies.ToArray()
    Update-PSGPOPermissionEntryKind -State $state

    foreach ($control in 'entryKindComboBox', 'entrySelectButton', 'entryOkButton', 'entryCancelButton') { $ui[$control].Tag = $state }
    $ui.entryKindComboBox.add_SelectionChanged({ param($control) Update-PSGPOPermissionEntryKind -State $control.Tag })
    $ui.entrySelectButton.Add_Click({ param($control) Show-PSGPOPermissionEntrySelect -State $control.Tag })
    $ui.entryOkButton.Add_Click({ param($control) Invoke-PSGPOPermissionEntryOk -State $control.Tag })
    $ui.entryCancelButton.Add_Click({ param($control) $control.Tag.Window.Close() })
    $window
}

# The kind of permission chosen: the general rights for none, else the names of its kind suggested
# and its two rights (Create and Delete, Read and Write), none for an extended right or a validated
# write.
function Update-PSGPOPermissionEntryKind {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $kind = @('', 'Class', 'Property', 'ExtendedRight', 'ValidatedWrite')[[Math]::Max(0, $ui.entryKindComboBox.SelectedIndex)]
    if ($State.Kind -eq $kind) { return }
    $State.Kind = $kind
    $ui.entryRightsPanel.IsEnabled = -not $kind
    $ui.entryObjectBox.IsEnabled = [bool]$kind
    $wanted = switch ($kind) { 'Class' { @('Class') } 'Property' { @('Attribute', 'PropertySet') } 'ExtendedRight' { @('ExtendedRight') } 'ValidatedWrite' { @('ValidatedWrite') } default { @() } }
    # The classes and attributes by their name in the schema, the others in the language of the interface.
    $ui.entryObjectBox.ItemsSource = [string[]]@(foreach ($known in $State.Names.Values) {
            foreach ($each in $wanted) { if ($known.ContainsKey($each)) { if ($each -in 'Class', 'Attribute') { $known[$each] } else { Get-PSGPOText $known[$each] } } }
        }) | Sort-Object -Unique
    $two = $kind -in 'Class', 'Property'
    $ui.entryFirstCheckBox.IsVisible = $two
    $ui.entrySecondCheckBox.IsVisible = $two
    if ($two) {
        $ui.entryFirstCheckBox.Content = Get-PSGPOText $(if ($kind -eq 'Class') { 'Create' } else { 'Read' })
        $ui.entrySecondCheckBox.Content = Get-PSGPOText $(if ($kind -eq 'Class') { 'Delete' } else { 'Write' })
    }
}

# Select...: an account chosen among the users, groups and computers of the domain.
function Show-PSGPOPermissionEntrySelect {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $select = New-PSGPOSelectObjectWindow -Directory $State.Directory -Type User, Group, Computer -Title (Get-PSGPOText 'Select a principal') `
        -Message (Get-PSGPOText 'The account the permission is for:') -Context $State -OnAccept {
            param($Chosen, $Context)
            $account = @($Chosen)[0]
            $name = if ($account.PSObject.Properties['SamAccountName'] -and $account.SamAccountName) { $account.SamAccountName } else { $account.Name }
            $Context.Ui.entryPrincipalTextBox.Text = if ($Context.Directory.NetBiosName) { "$($Context.Directory.NetBiosName)\$name" } else { $name }
        }
    $State.SelectWindow = $select
    $select.Show($State.Window)
}

# OK: the entry made from the window (ConvertTo-PSGPOAce says what is wrong), given to what the
# console gave; closed once it is done, open with why not.
function Invoke-PSGPOPermissionEntryOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.entryErrorTextBlock.IsVisible = $false
    $choice = $State.Applies[[Math]::Max(0, $ui.entryAppliesComboBox.SelectedIndex)]
    $kind = $State.Kind
    $rights = switch ($kind) {
        'Class' { @(if ($ui.entryFirstCheckBox.IsChecked) { 'CreateChild' }; if ($ui.entrySecondCheckBox.IsChecked) { 'DeleteChild' }) }
        'Property' { @(if ($ui.entryFirstCheckBox.IsChecked) { 'ReadProperty' }; if ($ui.entrySecondCheckBox.IsChecked) { 'WriteProperty' }) }
        'ExtendedRight' { @('ControlAccess') }
        'ValidatedWrite' { @('Self') }
        default { @($State.Rights.Keys | Where-Object { $State.Rights[$_].IsChecked }) }
    }
    $problem = if (-not $State.WithoutPrincipal -and -not "$($ui.entryPrincipalTextBox.Text)".Trim()) { Get-PSGPOText 'Type the account the permission is for, or select it.' }
    elseif (-not @($rights).Count) { Get-PSGPOText 'Check at least one permission.' }
    elseif ($kind -and -not "$($ui.entryObjectBox.Text)".Trim()) { Get-PSGPOText 'Type the name of the class, property, extended right or validated write.' }
    if ($problem) {
        $ui.entryErrorTextBlock.Text = $problem
        $ui.entryErrorTextBlock.IsVisible = $true
        return
    }
    try {
        $ace = ConvertTo-PSGPOAce -Directory $State.Directory -Permission @{
            principal = $(if ($State.WithoutPrincipal) { 'S-1-1-0' } else { "$($ui.entryPrincipalTextBox.Text)".Trim() }); type = $(if ($ui.entryTypeComboBox.SelectedIndex -eq 1) { 'Deny' } else { 'Allow' }); rights = $rights
            objectType = $(if ($kind) { "$($ui.entryObjectBox.Text)".Trim() } else { '' }); appliesTo = $choice.AppliesTo; inheritedObjectType = $choice.Class
        }
        & $State.OnAccept $ace $State.Context
    } catch {
        $ui.entryErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        $ui.entryErrorTextBlock.IsVisible = $true
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message 'The permission entry is refused.' -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
