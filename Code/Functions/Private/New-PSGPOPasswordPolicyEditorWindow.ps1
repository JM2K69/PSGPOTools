<#
    The window of a fine-grained password policy (PSO), as "Create Password Settings" and the
    properties of a PSO in the Active Directory Administrative Center: its name and precedence, the
    password settings ("Enforce..." boxes: unchecked, no minimum, no history, a password that never
    expires, no lockout), the protection from accidental deletion, the description, and the users and
    groups it directly applies to (searched in the domain). OK checks the settings, then creates or
    changes the PSO (the store of the directory: the domain controller, the add-ons, the audit log);
    the window stays open with the reason when it is refused.
#>

function Get-PSGPOPasswordPolicyEditorXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Password Settings' Width='1000' Height='860' MinWidth='760' MinHeight='560'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='PasswordPolicyEditorWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,*,Auto' Margin='20'>
        <Grid Grid.Row='0' ColumnDefinitions='Auto,*'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.key}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#CA5010'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='editorTitleTextBlock' FontSize='20' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}'/>
                <TextBlock Name='editorContainerTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>

        <ScrollViewer Grid.Row='1' Margin='0,12,0,12'>
            <StackPanel Spacing='16' Margin='0,0,16,0'>
                <Grid ColumnDefinitions='*,24,*'>
                    <!-- Password Settings -->
                    <StackPanel Grid.Column='0' Spacing='8'>
                        <TextBlock Text='Password Settings' FontSize='15' FontWeight='SemiBold'/>
                        <TextBlock Text='Name:'/>
                        <TextBox Name='editorNameTextBox'/>
                        <TextBlock Text='Precedence:'/>
                        <NumericUpDown Name='editorPrecedenceUpDown' Minimum='1' Maximum='2147483647' Increment='1' FormatString='0' HorizontalAlignment='Left' Width='180'/>
                        <CheckBox Name='editorEnforceLengthCheckBox' Content='Enforce minimum password length'/>
                        <Grid ColumnDefinitions='*,Auto' Margin='28,0,0,0'>
                            <TextBlock Text='Minimum password length (characters):' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,8,0'/>
                            <NumericUpDown Grid.Column='1' Name='editorMinLengthUpDown' Minimum='1' Maximum='255' Increment='1' FormatString='0' Width='130'/>
                        </Grid>
                        <CheckBox Name='editorEnforceHistoryCheckBox' Content='Enforce password history'/>
                        <Grid ColumnDefinitions='*,Auto' Margin='28,0,0,0'>
                            <TextBlock Text='Number of passwords remembered:' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,8,0'/>
                            <NumericUpDown Grid.Column='1' Name='editorHistoryUpDown' Minimum='1' Maximum='1024' Increment='1' FormatString='0' Width='130'/>
                        </Grid>
                        <CheckBox Name='editorComplexityCheckBox'><TextBlock Text='Password must meet complexity requirements' TextWrapping='Wrap'/></CheckBox>
                        <CheckBox Name='editorReversibleCheckBox'><TextBlock Text='Store password using reversible encryption' TextWrapping='Wrap'/></CheckBox>
                        <CheckBox Name='editorProtectCheckBox' Content='Protect from accidental deletion'/>
                        <TextBlock Text='Description:'/>
                        <TextBox Name='editorDescriptionTextBox' AcceptsReturn='True' TextWrapping='Wrap' Height='64'/>
                    </StackPanel>

                    <!-- Password age and lockout -->
                    <StackPanel Grid.Column='2' Spacing='8'>
                        <TextBlock Text='Password age options:' FontSize='15' FontWeight='SemiBold'/>
                        <CheckBox Name='editorEnforceMinAgeCheckBox' Content='Enforce minimum password age'/>
                        <Grid ColumnDefinitions='*,Auto' Margin='28,0,0,0'>
                            <TextBlock Text='User cannot change the password within (days):' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,8,0'/>
                            <NumericUpDown Grid.Column='1' Name='editorMinAgeUpDown' Minimum='1' Maximum='998' Increment='1' FormatString='0' Width='130'/>
                        </Grid>
                        <CheckBox Name='editorEnforceMaxAgeCheckBox' Content='Enforce maximum password age'/>
                        <Grid ColumnDefinitions='*,Auto' Margin='28,0,0,0'>
                            <TextBlock Text='User must change the password after (days):' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,8,0'/>
                            <NumericUpDown Grid.Column='1' Name='editorMaxAgeUpDown' Minimum='1' Maximum='999' Increment='1' FormatString='0' Width='130'/>
                        </Grid>
                        <CheckBox Name='editorEnforceLockoutCheckBox' Content='Enforce account lockout policy:' Margin='0,8,0,0'/>
                        <StackPanel Name='editorLockoutPanel' Spacing='8' Margin='28,0,0,0'>
                            <Grid ColumnDefinitions='*,Auto'>
                                <TextBlock Text='Number of failed logon attempts allowed:' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,8,0'/>
                                <NumericUpDown Grid.Column='1' Name='editorThresholdUpDown' Minimum='1' Maximum='65535' Increment='1' FormatString='0' Width='130'/>
                            </Grid>
                            <Grid ColumnDefinitions='*,Auto'>
                                <TextBlock Text='Reset failed logon attempts count after (mins):' TextWrapping='Wrap' VerticalAlignment='Center' Margin='0,0,8,0'/>
                                <NumericUpDown Grid.Column='1' Name='editorObservationUpDown' Minimum='1' Maximum='99999' Increment='1' FormatString='0' Width='130'/>
                            </Grid>
                            <TextBlock Text='Account will be locked out'/>
                            <Grid ColumnDefinitions='*,Auto'>
                                <RadioButton Name='editorLockForDurationRadio' GroupName='lockout' Content='For a duration of (mins):' Margin='0,0,8,0'/>
                                <NumericUpDown Grid.Column='1' Name='editorDurationUpDown' Minimum='1' Maximum='99999' Increment='1' FormatString='0' Width='130'/>
                            </Grid>
                            <RadioButton Name='editorLockUntilUnlockRadio' GroupName='lockout'>
                                <TextBlock Text='Until an administrator manually unlocks the account' TextWrapping='Wrap'/>
                            </RadioButton>
                        </StackPanel>
                    </StackPanel>
                </Grid>

                <!-- Directly Applies To -->
                <Border Padding='12' CornerRadius='6' BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}'>
                    <StackPanel Spacing='8'>
                        <TextBlock Text='Directly Applies To' FontSize='15' FontWeight='SemiBold'/>
                        <TextBlock Name='editorGroupRuleTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
                        <Grid ColumnDefinitions='*,16,*'>
                            <StackPanel Grid.Column='0' Spacing='6'>
                                <ListBox Name='editorSubjectsList' Height='170' SelectionMode='Multiple'>
                                    <ListBox.ItemTemplate>
                                        <DataTemplate>
                                            <StackPanel>
                                                <TextBlock Text='{Binding Name}' FontWeight='SemiBold'/>
                                                <TextBlock Text='{Binding Kind}' FontSize='11' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </ListBox.ItemTemplate>
                                </ListBox>
                                <Button Name='editorSubjectRemoveButton' Content='Remove'/>
                            </StackPanel>
                            <StackPanel Grid.Column='2' Spacing='6'>
                                <Grid ColumnDefinitions='*,Auto'>
                                    <TextBox Grid.Column='0' Name='editorSubjectSearchTextBox' Watermark='Search a user or a group...'/>
                                    <Button Grid.Column='1' Name='editorSubjectSearchButton' Content='Search' Margin='8,0,0,0'/>
                                </Grid>
                                <ListBox Name='editorSubjectResultsList' Height='128' SelectionMode='Multiple'>
                                    <ListBox.ItemTemplate>
                                        <DataTemplate>
                                            <StackPanel>
                                                <TextBlock Text='{Binding Name}' FontWeight='SemiBold'/>
                                                <TextBlock Text='{Binding Kind}' FontSize='11' Foreground='{DynamicResource SecondaryTextBrush}'/>
                                            </StackPanel>
                                        </DataTemplate>
                                    </ListBox.ItemTemplate>
                                </ListBox>
                                <Button Name='editorSubjectAddButton' Content='Add'/>
                            </StackPanel>
                        </Grid>
                    </StackPanel>
                </Border>
            </StackPanel>
        </ScrollViewer>

        <Grid Grid.Row='2' ColumnDefinitions='*,Auto'>
            <TextBlock Name='editorErrorTextBlock' TextWrapping='Wrap' VerticalAlignment='Center' Foreground='#C42B1C' Margin='0,0,12,0'/>
            <StackPanel Grid.Column='1' Orientation='Horizontal' Spacing='8'>
                <Button Name='editorOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center'/>
                <Button Name='editorCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
            </StackPanel>
        </Grid>
    </Grid>
</Window>
"@
}

# The window of $Policy (Properties), or of a new PSO ($null: Create Password Settings), not shown:
# the console shows it owned by its window. $OnSaved runs with the PSO once created or changed.
function New-PSGPOPasswordPolicyEditorWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsPasswordPolicyStore]$Store,
        [AllowNull()] [GPOToolsPasswordPolicy]$Policy,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPOPasswordPolicyEditorXaml
    $editor = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $editor
    Register-PSGPOThemeWindow -Window $editor
    $ui = Get-PSGPOAvaloniaNamedControl -Root $editor -Xaml $xaml

    $isNew = -not $Policy
    $source = if ($Policy) { $Policy } else { [GPOToolsPasswordPolicy]::NewDefault() }
    # The state of the window in its Tag: the handlers run once this function has returned, and find
    # it from the control they are called by (no closure: it would not see the functions of the
    # module). Subjects: the rows of the users and groups it applies to, as edited.
    $state = @{
        Window = $editor; Ui = $ui; Store = $Store; Policy = $Policy; Source = $source; OnSaved = $OnSaved; Saved = $null
        Subjects = [System.Collections.Generic.List[object]]::new()
    }
    $editor.Tag = $state
    foreach ($row in @(Get-PSGPOPasswordSubjectRow -Store $Store -DistinguishedName ([string[]]@($source.AppliesTo)))) { $state.Subjects.Add($row) }
    $ui.editorSubjectsList.ItemsSource = @($state.Subjects)

    $editor.Title = if ($isNew) { Get-PSGPOText 'Create Password Settings' } else { Get-PSGPOText 'Password Settings: {0}' $source.Name }
    $ui.editorTitleTextBlock.Text = if ($isNew) { Get-PSGPOText 'Create Password Settings' } else { $source.Name }
    $ui.editorContainerTextBlock.Text = Get-PSGPOText 'Password Settings Container of {0}: {1}' $Store.DomainName $Store.GetContainer()
    $ui.editorGroupRuleTextBlock.Text = if ($Store.GroupRule -eq 'Security') {
        Get-PSGPOText 'Users and groups. With Samba AD, a group passes the password settings on to its members when it is a security group that is not built-in.'
    } else {
        Get-PSGPOText 'Users and groups. A group passes the password settings on to its members when it is a global security group.'
    }

    # The settings of the PSO in the controls; a setting not enforced shows the default of the
    # Administrative Center, ready to be enforced.
    $ui.editorNameTextBox.Text = $source.Name
    $ui.editorPrecedenceUpDown.Value = if ($isNew) { $null } else { [decimal]$source.Precedence }
    $ui.editorEnforceLengthCheckBox.IsChecked = $source.MinPasswordLength -gt 0
    $ui.editorMinLengthUpDown.Value = [decimal]$(if ($source.MinPasswordLength -gt 0) { $source.MinPasswordLength } else { 7 })
    $ui.editorEnforceHistoryCheckBox.IsChecked = $source.PasswordHistoryCount -gt 0
    $ui.editorHistoryUpDown.Value = [decimal]$(if ($source.PasswordHistoryCount -gt 0) { $source.PasswordHistoryCount } else { 24 })
    $ui.editorComplexityCheckBox.IsChecked = $source.ComplexityEnabled
    $ui.editorReversibleCheckBox.IsChecked = $source.ReversibleEncryptionEnabled
    $ui.editorProtectCheckBox.IsChecked = if ($isNew) { $true } else { $source.ProtectedFromAccidentalDeletion }
    $ui.editorDescriptionTextBox.Text = $source.Description
    $ui.editorEnforceMinAgeCheckBox.IsChecked = $source.MinPasswordAge -gt [TimeSpan]::Zero
    $ui.editorMinAgeUpDown.Value = [decimal]$(if ($source.MinPasswordAge -gt [TimeSpan]::Zero) { [Math]::Max(1, [Math]::Round($source.MinPasswordAge.TotalDays)) } else { 1 })
    $ui.editorEnforceMaxAgeCheckBox.IsChecked = $source.MaxPasswordAge -gt [TimeSpan]::Zero
    $ui.editorMaxAgeUpDown.Value = [decimal]$(if ($source.MaxPasswordAge -gt [TimeSpan]::Zero) { [Math]::Max(1, [Math]::Round($source.MaxPasswordAge.TotalDays)) } else { 42 })
    $ui.editorEnforceLockoutCheckBox.IsChecked = $source.LockoutThreshold -gt 0
    $ui.editorThresholdUpDown.Value = [decimal]$(if ($source.LockoutThreshold -gt 0) { $source.LockoutThreshold } else { 5 })
    $ui.editorObservationUpDown.Value = [decimal][Math]::Max(1, [Math]::Round($source.LockoutObservationWindow.TotalMinutes))
    $ui.editorLockForDurationRadio.IsChecked = $source.LockoutDuration -gt [TimeSpan]::Zero
    $ui.editorLockUntilUnlockRadio.IsChecked = $source.LockoutDuration -eq [TimeSpan]::Zero
    $ui.editorDurationUpDown.Value = [decimal]$(if ($source.LockoutDuration -gt [TimeSpan]::Zero) { [Math]::Max(1, [Math]::Round($source.LockoutDuration.TotalMinutes)) } else { 30 })
    Update-PSGPOPasswordPolicyEditorEnabled -State $state

    # Who may save: an account that may create PSOs, or change this one; nothing in a directory read only.
    $readOnly = $Store.Directory -and $Store.Directory.IsReadOnly
    $canSave = -not $readOnly -and $(if ($isNew) { $Store.CanCreate } else { $source.CanEdit })
    if (-not $canSave) {
        $ui.editorOkButton.IsEnabled = $false
        $ui.editorErrorTextBlock.Text = if ($readOnly) { Get-PSGPOText 'The directory is read only: nothing is changed.' }
        elseif ($isNew) { Get-PSGPOText 'The account {0} cannot create password settings objects in {1}.' $Store.Account $Store.DomainName }
        else { Get-PSGPOText 'The account {0} cannot change this password settings object.' $Store.Account }
    }

    # A value is entered only for a setting enforced, as in the Administrative Center.
    foreach ($box in $ui.editorEnforceLengthCheckBox, $ui.editorEnforceHistoryCheckBox, $ui.editorEnforceMinAgeCheckBox, $ui.editorEnforceMaxAgeCheckBox,
        $ui.editorEnforceLockoutCheckBox, $ui.editorLockForDurationRadio, $ui.editorLockUntilUnlockRadio) {
        $box.add_IsCheckedChanged({ param($control) Update-PSGPOPasswordPolicyEditorEnabled -State (Get-PSGPOWindowState -Control $control) })
    }
    $ui.editorSubjectSearchButton.Add_Click({ param($control) Invoke-PSGPOPasswordPolicyEditorSearch -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.editorSubjectSearchTextBox.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Enter) { Invoke-PSGPOPasswordPolicyEditorSearch -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag); $e.Handled = $true }
        })
    $ui.editorSubjectAddButton.Add_Click({ param($control) Add-PSGPOPasswordPolicyEditorSubject -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.editorSubjectRemoveButton.Add_Click({ param($control) Remove-PSGPOPasswordPolicyEditorSubject -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.editorOkButton.Add_Click({ param($control) Invoke-PSGPOPasswordPolicyEditorOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.editorCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'PasswordSettings' -Directory $Store.Directory -Ui $ui -Action $(if ($Policy) { 'Edit' } else { 'New' }) -Window $editor -ErrorBlock $ui.editorErrorTextBlock
    $editor
}

# The values of the settings enforced only.
function Update-PSGPOPasswordPolicyEditorEnabled {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.editorMinLengthUpDown.IsEnabled = [bool]$ui.editorEnforceLengthCheckBox.IsChecked
    $ui.editorHistoryUpDown.IsEnabled = [bool]$ui.editorEnforceHistoryCheckBox.IsChecked
    $ui.editorMinAgeUpDown.IsEnabled = [bool]$ui.editorEnforceMinAgeCheckBox.IsChecked
    $ui.editorMaxAgeUpDown.IsEnabled = [bool]$ui.editorEnforceMaxAgeCheckBox.IsChecked
    $ui.editorLockoutPanel.IsEnabled = [bool]$ui.editorEnforceLockoutCheckBox.IsChecked
    $ui.editorDurationUpDown.IsEnabled = [bool]$ui.editorLockForDurationRadio.IsChecked
}

# The PSO the controls describe. A duration shown rounded keeps its exact value when it is not
# changed: opening and saving a PSO changes nothing.
function Get-PSGPOPasswordPolicyEditorPolicy {
    [CmdletBinding()]
    [OutputType([GPOToolsPasswordPolicy])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $source = $State.Source
    $keep = {
        param([TimeSpan]$Original, $Value, [switch]$Minutes)
        $shown = if ($Minutes) { [Math]::Round($Original.TotalMinutes) } else { [Math]::Round($Original.TotalDays) }
        if ($Original -gt [TimeSpan]::Zero -and $shown -eq [double]$Value) { return $Original }
        if ($Minutes) { [TimeSpan]::FromMinutes([double]$Value) } else { [TimeSpan]::FromDays([double]$Value) }
    }
    $changed = $source.Clone()
    $changed.Name = "$($ui.editorNameTextBox.Text)".Trim()
    $changed.Precedence = if ($null -ne $ui.editorPrecedenceUpDown.Value) { [int]$ui.editorPrecedenceUpDown.Value } else { 0 }
    $changed.MinPasswordLength = if ($ui.editorEnforceLengthCheckBox.IsChecked) { [int]$ui.editorMinLengthUpDown.Value } else { 0 }
    $changed.PasswordHistoryCount = if ($ui.editorEnforceHistoryCheckBox.IsChecked) { [int]$ui.editorHistoryUpDown.Value } else { 0 }
    $changed.ComplexityEnabled = [bool]$ui.editorComplexityCheckBox.IsChecked
    $changed.ReversibleEncryptionEnabled = [bool]$ui.editorReversibleCheckBox.IsChecked
    $changed.ProtectedFromAccidentalDeletion = [bool]$ui.editorProtectCheckBox.IsChecked
    $changed.Description = "$($ui.editorDescriptionTextBox.Text)".Trim()
    $changed.MinPasswordAge = if ($ui.editorEnforceMinAgeCheckBox.IsChecked) { & $keep $source.MinPasswordAge $ui.editorMinAgeUpDown.Value } else { [TimeSpan]::Zero }
    $changed.MaxPasswordAge = if ($ui.editorEnforceMaxAgeCheckBox.IsChecked) { & $keep $source.MaxPasswordAge $ui.editorMaxAgeUpDown.Value } else { [TimeSpan]::Zero }
    if ($ui.editorEnforceLockoutCheckBox.IsChecked) {
        $changed.LockoutThreshold = [int]$ui.editorThresholdUpDown.Value
        $changed.LockoutObservationWindow = & $keep $source.LockoutObservationWindow $ui.editorObservationUpDown.Value -Minutes
        $changed.LockoutDuration = if ($ui.editorLockForDurationRadio.IsChecked) { & $keep $source.LockoutDuration $ui.editorDurationUpDown.Value -Minutes } else { [TimeSpan]::Zero }
    } else {
        # No lockout: the durations stay as they are, used again once a threshold is set.
        $changed.LockoutThreshold = 0
    }
    $changed.AppliesTo.Clear()
    foreach ($row in $State.Subjects) { $changed.AppliesTo.Add($row.DistinguishedName) }
    $changed
}

# The users and groups whose name begins with the text of the search.
function Invoke-PSGPOPasswordPolicyEditorSearch {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    try {
        $ui.editorSubjectResultsList.ItemsSource = @($State.Store.FindAccounts("$($ui.editorSubjectSearchTextBox.Text)".Trim()) | ForEach-Object { ConvertTo-PSGPOPasswordAccountRow -Account $_ })
        $ui.editorErrorTextBlock.Text = if (@($ui.editorSubjectResultsList.ItemsSource).Count) { '' } else { Get-PSGPOText 'No user or group found.' }
    } catch {
        $ui.editorErrorTextBlock.Text = Get-PSGPOText 'The domain is not searched: {0}' $_.Exception.GetBaseException().Message
    }
}

# The users and groups selected in the results, added to those it applies to (once each).
function Add-PSGPOPasswordPolicyEditorSubject {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    foreach ($row in @($State.Ui.editorSubjectResultsList.SelectedItems)) {
        if (-not @($State.Subjects | Where-Object { [string]::Equals($_.DistinguishedName, $row.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase) }).Count) { $State.Subjects.Add($row) }
    }
    $State.Ui.editorSubjectsList.ItemsSource = @($State.Subjects)
}

# The users and groups selected, no longer among those it applies to.
function Remove-PSGPOPasswordPolicyEditorSubject {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The list of a window; OK saves it.')]
    param([Parameter(Mandatory)] [hashtable]$State)

    foreach ($row in @($State.Ui.editorSubjectsList.SelectedItems)) { [void]$State.Subjects.Remove($row) }
    $State.Ui.editorSubjectsList.ItemsSource = @($State.Subjects)
}

# OK: the settings checked, then the PSO created or changed; a refusal said in the window.
function Invoke-PSGPOPasswordPolicyEditorOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.editorErrorTextBlock.Text = $problem; return }
    $changed = Get-PSGPOPasswordPolicyEditorPolicy -State $State
    $problems = @(Test-PSGPOPasswordPolicy -Policy $changed -Localized)
    if ($problems.Count) { $ui.editorErrorTextBlock.Text = $problems -join ' '; return }
    try {
        $State.Saved = if ($State.Policy) { $State.Store.SetPolicy($State.Policy, $changed) } else { $State.Store.NewPolicy($changed) }
    } catch {
        $ui.editorErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'Password Settings' -Message "The password settings object '$($changed.Name)' is not saved." -ErrorRecord $_
        return
    }
    if ($State.OnSaved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
