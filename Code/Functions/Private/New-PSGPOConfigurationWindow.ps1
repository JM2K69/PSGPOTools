<#
    Window of the configuration of HGPM (Get-PSGPOConfiguration), opened from the console of the
    GPOs, and by Show-ConfigurationAvalonia (Start-PSGPOConfigurationConsole):
    every setting with its value, its default and where the value comes from. A value is set
    (created or changed) for a setting, or removed (the default applies again); Save writes the
    configuration of the domain (SYSVOL\<domain>\PSGPOTools\Configuration.psd1) with the values
    set, once checked: only an administrator of the domain can. Without a domain that can be
    written (a sample directory), the configuration is shown, not saved. Only the settings of the
    module can be set: an unknown one would be refused when the configuration is read. The groups of
    a setting that holds names of groups are chosen in the domain (Add groups...). The roles
    (Delegation.Roles) and the DHCP servers (Dhcp.Servers) are not listed: the consoles Delegation
    and Roles and DHCP define them, and they are kept as they are.

    Returns @{ Window; Controls; State }: the window is shown by the caller (owned by the console).
    In the window of Start-HGPM, it is the page of the tool Configuration, without Close.
#>

function New-PSGPOConfigurationWindow {
    [CmdletBinding()]
    param(
        # The directory of the domain whose configuration is shown and saved.
        [AllowNull()] [GPOToolsDirectory]$Directory
    )

    $xaml = @'
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='GPO Policy Manager - Configuration' Width='960' Height='680' WindowStartupLocation='CenterOwner'>
    <Grid RowDefinitions='Auto,*,Auto,Auto' Margin='20'>
        <StackPanel Grid.Row='0' Spacing='4'>
            <TextBlock Text='Configuration' FontSize='20' FontWeight='SemiBold'/>
            <TextBlock Name='pathTextBlock' TextWrapping='Wrap' FontSize='12' Opacity='0.75'/>
        </StackPanel>

        <Grid Grid.Row='1' RowDefinitions='Auto,*' Margin='0,12,0,12'>
            <!-- The search: the settings whose key, value or description hold every word typed -->
            <Grid ColumnDefinitions='*,Auto' Margin='0,0,0,8'>
                <TextBox Name='searchTextBox' Watermark='Search a setting: Backup, Audit, approvers...'
                         ToolTip.Tip='Finds the settings by their name, their value or their description (Ctrl+F). Enter goes to the value, Escape clears the search.'/>
                <TextBlock Grid.Column='1' Name='searchCountTextBlock' VerticalAlignment='Center' Margin='12,0,0,0' FontSize='12' Opacity='0.75'/>
            </Grid>
            <ListBox Grid.Row='1' Name='settingsList'>
                <ListBox.ItemTemplate>
                    <DataTemplate>
                        <Grid ColumnDefinitions='*,Auto' Margin='0,2'>
                            <StackPanel Spacing='2'>
                                <TextBlock Text='{Binding Key}' FontWeight='SemiBold'/>
                                <TextBlock Text='{Binding Value}' TextWrapping='Wrap'/>
                                <TextBlock Text='{Binding Default}' FontSize='11' Opacity='0.7' TextWrapping='Wrap'/>
                            </StackPanel>
                            <Border Grid.Column='1' Background='{Binding SourceBrush}' CornerRadius='3' Padding='6,1' VerticalAlignment='Top' Margin='12,0,0,0'>
                                <TextBlock Text='{Binding Source}' Foreground='White' FontSize='11' FontWeight='SemiBold'/>
                            </Border>
                        </Grid>
                    </DataTemplate>
                </ListBox.ItemTemplate>
            </ListBox>
        </Grid>

        <!-- The value of the selected setting: set (create or change) or removed -->
        <Border Grid.Row='2' Padding='12' CornerRadius='4' BorderThickness='1' BorderBrush='#0078D4'>
            <StackPanel Spacing='8'>
                <Grid ColumnDefinitions='Auto,*'>
                    <TextBlock Text='Setting' VerticalAlignment='Center' Margin='0,0,12,0' FontWeight='SemiBold'/>
                    <ComboBox Grid.Column='1' Name='keyComboBox' HorizontalAlignment='Stretch'/>
                </Grid>
                <TextBlock Name='descriptionTextBlock' TextWrapping='Wrap' FontSize='12' Opacity='0.8'/>
                <Grid ColumnDefinitions='Auto,*,Auto'>
                    <TextBlock Text='Value' VerticalAlignment='Center' Margin='0,0,12,0' FontWeight='SemiBold'/>
                    <Panel Grid.Column='1'>
                        <TextBox Name='valueTextBox'/>
                        <ComboBox Name='valueComboBox' HorizontalAlignment='Stretch' IsVisible='False'/>
                    </Panel>
                    <Button Grid.Column='2' Name='groupsButton' Content='Add groups...' Margin='8,0,0,0' IsVisible='False'
                            ToolTip.Tip='Chooses groups of the domain and adds their names to the value'/>
                </Grid>
                <StackPanel Orientation='Horizontal' Spacing='8' HorizontalAlignment='Right'>
                    <Button Name='setButton' Content='Set the value' ToolTip.Tip='Adds the setting to the configuration of the domain, or changes its value'/>
                    <Button Name='removeButton' Content='Remove (use the default)'/>
                </StackPanel>
            </StackPanel>
        </Border>

        <Grid Grid.Row='3' ColumnDefinitions='*,Auto' Margin='0,12,0,0'>
            <TextBlock Name='statusTextBlock' TextWrapping='Wrap' VerticalAlignment='Center'/>
            <StackPanel Grid.Column='1' Orientation='Horizontal' Spacing='8'>
                <Button Name='saveButton' Content='Save' Width='100' Classes='accent'/>
                <Button Name='closeButton' Content='Close' Width='100'/>
            </StackPanel>
        </Grid>
    </Grid>
</Window>
'@
    # A window of its own, or the page of the window of Start-HGPM (PSGPOConsoleHost.ps1).
    $Window = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml $xaml)
    Set-PSGPOWindowIcon -Window $Window
    # The theme of the session, followed while the window is open (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $Window
    $Controls = @{ Window = $Window }
    foreach ($Name in 'pathTextBlock', 'searchTextBox', 'searchCountTextBlock', 'settingsList', 'keyComboBox', 'descriptionTextBlock', 'valueTextBox', 'valueComboBox', 'groupsButton', 'setButton', 'removeButton', 'statusTextBlock', 'saveButton', 'closeButton') {
        $Controls[$Name] = Get-PSGPOAvaloniaControl $Window $Name
    }

    # The functions the handlers call, captured: a closure (GetNewClosure) does not see the
    # private functions of the module, only the variables it holds.
    $GetSettings = ${function:Get-PSGPOConfigurationSetting}
    $GetDefaultPath = ${function:Get-PSGPODefaultConfigurationPath}
    $TestConfiguration = ${function:Test-PSGPOConfiguration}
    $MergeConfiguration = ${function:Merge-PSGPOConfiguration}
    $Unflatten = ${function:ConvertFrom-PSGPOFlatConfiguration}
    $GetValueToSave = ${function:Get-PSGPOConfigurationValueToSave}
    $SaveConfiguration = ${function:Save-PSGPODomainConfiguration}
    $NewSelectWindow = ${function:New-PSGPOSelectObjectWindow}
    $T = ${function:Get-PSGPOText}
    $RowType = [AvaloniaConfigurationRow]

    # The values of the configuration of the domain, by key, as edited; Changed: the keys edited, those
    # Save writes over what the domain has then; Problem: why the configuration read is not used.
    $State = @{ Values = @{}; Changed = @{}; Problem = $null; Dirty = $false; CloseAsked = $false; Settings = @(); Rows = @(); Directory = $Directory; Saved = $false; SelectWindow = $null }
    # As the domain has it now: an administrator may have changed it meanwhile.
    Use-PSGPODomainConfiguration -Directory $Directory -Force
    $domainState = $script:PSGPOConfigurationState
    $State.Problem = $domainState.Problem
    foreach ($setting in @(Get-PSGPOConfigurationSetting)) { if ($setting.IsSet) { $State.Values[$setting.Key] = $setting.Value } }
    $canSave = $Directory -and -not $Directory.IsReadOnly -and $Directory.IsDomainAdministrator
    $Controls.pathTextBlock.Text = if ($Directory) {
        (Get-PSGPOText $(if ($domainState.Exists) { 'Configuration of the domain {0}, for every console of the domain: {1}.' } else { 'Configuration of the domain {0}, for every console of the domain: {1} (not created yet).' }) $Directory.DomainName $domainState.Path) +
            $(if ($Directory.IsReadOnly) { Get-PSGPOText ' This directory cannot be written: the configuration is shown, not saved.' }
                elseif (-not $Directory.IsDomainAdministrator) { Get-PSGPOText ' Only the administrators of the domain change it: the configuration is shown, not saved.' })
    } else {
        Get-PSGPOText 'No domain: the defaults of the module apply.'
    }
    $Controls.saveButton.IsEnabled = [bool]$canSave
    $red = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    $Text = { param($Value) if ($Value -is [bool]) { Get-PSGPOText $(if ($Value) { 'True' } else { 'False' }) } elseif ("$Value" -eq '') { Get-PSGPOText '(empty)' } else { "$Value" } }

    $SetStatus = {
        param([string]$Message, [switch]$Problem)
        $Controls.statusTextBlock.Text = $Message
        if ($Problem) { $Controls.statusTextBlock.Foreground = $red } else { $Controls.statusTextBlock.ClearValue([Avalonia.Controls.TextBlock]::ForegroundProperty) }
    }.GetNewClosure()

    # The settings shown: those whose key, value or description hold every word of the search, in
    # any case. The setting chosen stays chosen when it is shown; else the first one shown is
    # chosen while searching, so that its value is at hand.
    $Filter = {
        param([string]$Select)
        $words = @("$($Controls.searchTextBox.Text)".ToLowerInvariant() -split '\s+' | Where-Object { $_ })
        $shown = [object[]]@(foreach ($row in $State.Rows) {
                $kept = $true
                foreach ($word in $words) { if (-not $row.SearchText.Contains($word)) { $kept = $false; break } }
                if ($kept) { $row }
            })
        $Controls.settingsList.ItemsSource = $shown
        $Controls.searchCountTextBlock.Text = if (-not $words.Count) { '' }
        elseif ($shown.Count) { & $T '{0} of {1} settings' $shown.Count $State.Rows.Count }
        else { & $T 'No setting matches.' }
        # A setting just set or removed stays chosen, even when the search does not show it.
        $explicit = [bool]$Select
        if (-not $Select) { $Select = "$($Controls.keyComboBox.SelectedItem)" }
        $row = $shown | Where-Object Key -EQ $Select | Select-Object -First 1
        if (-not $row -and $words.Count -and -not $explicit) {
            # The first whose name holds every word (backup: Backup.Path, not Audit.Path whose
            # description speaks of the backups), else the first shown.
            foreach ($candidate in $shown) {
                $key = $candidate.Key.ToLowerInvariant()
                if (-not @($words | Where-Object { -not $key.Contains($_) }).Count) { $row = $candidate; break }
            }
            if (-not $row) { $row = $shown | Select-Object -First 1 }
        }
        if ($row) { $Controls.settingsList.SelectedItem = $row }
    }.GetNewClosure()

    $Refresh = {
        param([string]$Select)
        $State.Settings = @(& $GetSettings -Override $State.Values | Where-Object Key -NotIn 'Delegation.Roles', 'Dhcp.Servers')
        $State.Rows = [object[]]@(foreach ($setting in $State.Settings) {
                $row = $RowType::new()
                $row.Key = $setting.Key
                $row.Value = & $T 'Value: {0}' (& $Text $setting.Value)
                $row.Default = (& $T 'Default: {0}' (& $Text $setting.Default)) + $(if ($setting.Description) { " - $(& $T $setting.Description)" })
                $row.Source = & $T $(if ($setting.IsSet) { 'Set for the domain' } else { 'Default' })
                $row.SourceBrush = if ($setting.IsSet) { '#0078D4' } else { '#8A8886' }
                $row.Setting = $setting
                $row.SearchText = ($row.Key, $row.Value, $row.Default, $setting.Description -join "`n").ToLowerInvariant()
                $row
            })
        & $Filter $Select
    }.GetNewClosure()

    # The editor of the value of a setting, by its kind.
    $ShowSetting = {
        param([string]$Key)
        $setting = $State.Settings | Where-Object Key -EQ $Key | Select-Object -First 1
        if (-not $setting) { return }
        $Controls.descriptionTextBlock.Text = "$(& $T $setting.Description) $(& $T 'Default: {0}' (& $Text $setting.Default))."
        $choice = $setting.Kind -in 'Bool', 'Choice'
        $Controls.valueComboBox.IsVisible = $choice
        $Controls.valueTextBox.IsVisible = -not $choice
        $Controls.groupsButton.IsVisible = [bool]$setting.IsGroupList
        $Controls.groupsButton.IsEnabled = [bool]$canSave
        if ($setting.Kind -eq 'Bool') {
            # True, False in the language of the interface: read by their index.
            $Controls.valueComboBox.ItemsSource = @((& $T 'True'), (& $T 'False'))
            $Controls.valueComboBox.SelectedIndex = if ($setting.Value) { 0 } else { 1 }
        } elseif ($setting.Kind -eq 'Choice') {
            $Controls.valueComboBox.ItemsSource = @($setting.Choices)
            $Controls.valueComboBox.SelectedItem = "$($setting.Value)"
        } else {
            $Controls.valueTextBox.Text = "$($setting.Value)"
        }
        $Controls.removeButton.IsEnabled = $setting.IsSet
    }.GetNewClosure()

    & $Refresh $null
    $Controls.keyComboBox.ItemsSource = @($State.Settings.Key)

    $Controls.settingsList.add_SelectionChanged({
        $row = $Controls.settingsList.SelectedItem
        if ($row) { $Controls.keyComboBox.SelectedItem = $row.Key }
    }.GetNewClosure())
    $Controls.keyComboBox.add_SelectionChanged({ if ($Controls.keyComboBox.SelectedItem) { & $ShowSetting "$($Controls.keyComboBox.SelectedItem)" } }.GetNewClosure())

    # The search, as it is typed; Enter goes to the value of the setting found, Escape clears it.
    $Controls.searchTextBox.add_PropertyChanged({
        param($control, $Arguments)
        if ($Arguments.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { & $Filter $null }
    }.GetNewClosure())
    $Controls.searchTextBox.add_KeyDown({
        param($control, $Arguments)
        if ($Arguments.Key -eq [Avalonia.Input.Key]::Enter -and $Controls.settingsList.SelectedItem) {
            $editor = if ($Controls.valueComboBox.IsVisible) { $Controls.valueComboBox } else { $Controls.valueTextBox }
            $null = $editor.Focus()
            if ($editor -is [Avalonia.Controls.TextBox]) { $editor.SelectAll() }
            $Arguments.Handled = $true
        } elseif ($Arguments.Key -eq [Avalonia.Input.Key]::Escape -and $Controls.searchTextBox.Text) {
            $Controls.searchTextBox.Text = ''
            $Arguments.Handled = $true
        }
    }.GetNewClosure())
    # Ctrl+F from anywhere in the window; the search has the focus when the window opens.
    (Get-PSGPOKeyTarget -Window $Window).add_KeyDown({
        param($control, $Arguments)
        if ($Arguments.Key -eq [Avalonia.Input.Key]::F -and $Arguments.KeyModifiers -eq [Avalonia.Input.KeyModifiers]::Control) {
            $null = $Controls.searchTextBox.Focus()
            $Controls.searchTextBox.SelectAll()
            $Arguments.Handled = $true
        }
    }.GetNewClosure())
    if (Test-PSGPOHostWindow -Window $Window) { $Controls.closeButton.IsVisible = $false } else { $Window.add_Opened({ $null = $Controls.searchTextBox.Focus() }.GetNewClosure()) }

    # Create or update: the value is checked with the others before it is kept.
    $Controls.setButton.Add_Click({
        $key = "$($Controls.keyComboBox.SelectedItem)"
        $setting = $State.Settings | Where-Object Key -EQ $key | Select-Object -First 1
        if (-not $setting) { & $SetStatus (& $T 'Choose a setting.') -Problem; return }
        $value = switch ($setting.Kind) {
            'Bool' { $Controls.valueComboBox.SelectedIndex -eq 0 }
            'Choice' { "$($Controls.valueComboBox.SelectedItem)" }
            default {
                # A number for a setting whose default is a number.
                $typed = "$($Controls.valueTextBox.Text)"
                $number = 0
                if ($setting.Default -is [int] -and [int]::TryParse($typed.Trim(), [ref]$number)) { $number } else { $typed }
            }
        }
        $values = @{}
        foreach ($name in $State.Values.Keys) { $values[$name] = $State.Values[$name] }
        $values[$key] = $value
        $defaults = Import-PowerShellDataFile -LiteralPath (& $GetDefaultPath)
        $problems = @(& $TestConfiguration -Configuration (& $MergeConfiguration -Base $defaults -Override (& $Unflatten -Flat $values)))
        if ($problems.Count) { & $SetStatus ($problems -join ' ') -Problem; return }
        $State.Values[$key] = $value
        $State.Changed[$key] = $true
        $State.Dirty = $true
        $State.CloseAsked = $false
        & $Refresh $key
        & $SetStatus (& $T '{0} = {1}: not saved yet.' $key (& $Text $value))
    }.GetNewClosure())

    # Add groups...: the groups chosen in the domain added to the names of the text (not twice).
    $Controls.groupsButton.Add_Click({
        $setting = $State.Settings | Where-Object Key -EQ "$($Controls.keyComboBox.SelectedItem)" | Select-Object -First 1
        if (-not $setting -or -not $State.Directory) { return }
        if ($State.SelectWindow -and $State.SelectWindow.IsVisible) { $State.SelectWindow.Activate(); return }
        # What the choice acts on is given: a closure made in a closure would not see it.
        $context = @{ Key = $setting.Key; TextBox = $Controls.valueTextBox; SetStatus = $SetStatus; T = $T }
        $State.SelectWindow = & $NewSelectWindow -Directory $State.Directory -Type Group -Title (& $T 'Select Groups') -Message (& $T 'The groups to add to {0}:' $setting.Key) -Context $context -OnAccept {
            param($Chosen, $Context)
            $names = [System.Collections.Generic.List[string]]::new()
            foreach ($name in @("$($Context.TextBox.Text)" -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) { if (-not $names.Contains($name)) { $names.Add($name) } }
            foreach ($group in $Chosen) { if (-not @($names | Where-Object { $_ -eq $group.Name }).Count) { $names.Add($group.Name) } }
            $Context.TextBox.Text = $names -join ', '
            & $Context.SetStatus (& $Context.T 'Set the value to keep the groups of {0}.' $Context.Key)
        }
        $State.SelectWindow.Show($Window)
    }.GetNewClosure())

    # Delete: the default applies again.
    $Controls.removeButton.Add_Click({
        $key = "$($Controls.keyComboBox.SelectedItem)"
        if (-not $State.Values.ContainsKey($key)) { return }
        $State.Values.Remove($key)
        $State.Changed[$key] = $true
        $State.Dirty = $true
        $State.CloseAsked = $false
        & $Refresh $key
        & $ShowSetting $key
        & $SetStatus (& $T '{0} removed from the configuration of the domain: the default applies. Not saved yet.' $key)
    }.GetNewClosure())

    $Controls.saveButton.Add_Click({
        try {
            $values = & $GetValueToSave -Directory $State.Directory -Values $State.Values -Changed $State.Changed -Problem $State.Problem
            & $SaveConfiguration -Directory $State.Directory -Values $values -Confirm:$false
            $State.Dirty = $false
            $State.Saved = $true
            # What the others changed meanwhile is shown too.
            $State.Values = $values
            $State.Changed = @{}
            $State.Problem = $null
            & $Refresh "$($Controls.keyComboBox.SelectedItem)"
            & $SetStatus (& $T $(if ($State.Values.Count) { 'Saved: {0}.' } else { 'Saved: {0}, every setting with its default.' }) $State.Directory.GetConfigurationPath())
        } catch {
            & $SetStatus (& $T 'Not saved: {0}' $_.Exception.Message) -Problem
        }
    }.GetNewClosure())

    # Closing with changes not saved (Close, or the window frame) asks once more.
    $Window.add_Closing({
        param($control, $Arguments)
        if (-not $Arguments.Cancel -and $State.Dirty -and -not $State.CloseAsked) {
            $Arguments.Cancel = $true
            $State.CloseAsked = $true
            & $SetStatus (& $T 'Your changes are not saved: Save them, or Close again to drop them.') -Problem
        }
    }.GetNewClosure())
    $Controls.closeButton.Add_Click({ $Window.Close() }.GetNewClosure())

    @{ Window = $Window; Controls = $Controls; State = $State }
}
