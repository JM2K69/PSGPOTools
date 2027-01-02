<#
    The window of a policy of a DHCP server or of a scope, as the policy of the DHCP console of
    Windows: its name, its description, whether it is enabled, its conditions (what the client
    sends: its vendor class, its user class, its MAC address, its identifier, its name, what the
    relay agent adds; each equal to one of its values or to none of them, all of them or one of them
    holding), its ranges of addresses in its scope and the lease duration of its clients. The client
    classes of Kea are its policies; one HMAD did not write keeps its test, shown. OK writes the
    policy (New-PSGPODhcpPolicy, Set-PSGPODhcpPolicy: the add-ons, the audit log); the window stays
    open with the reason when it is refused.
#>

function Get-PSGPODhcpPolicyWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $types = @($script:PSGPODhcpPolicyConditionType.Keys)
    $rows = for ($index = 0; $index -lt $types.Count; $index++) {
        $type = $types[$index]
        @"
            <TextBlock Grid.Row='$index' Grid.Column='0' Name='policy$($type)Label' VerticalAlignment='Center' Margin='0,3'/>
            <ComboBox Grid.Row='$index' Grid.Column='2' Name='policy$($type)OperatorComboBox' HorizontalAlignment='Stretch' Margin='0,3'/>
            <TextBox Grid.Row='$index' Grid.Column='4' Name='policy$($type)TextBox' Margin='0,3'/>
"@
    }
    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Policy' Width='720' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpPolicyWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.filter}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#0F6CBD'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='policyTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='policyLevelTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <Grid ColumnDefinitions='*,12,2*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Policy name:'/>
                <TextBox Name='policyNameTextBox'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Description:'/>
                <TextBox Name='policyDescriptionTextBox'/>
            </StackPanel>
        </Grid>
        <CheckBox Name='policyEnabledCheckBox' Content='Enable this policy'/>
        <Grid ColumnDefinitions='Auto,12,*' Margin='0,4,0,0'>
            <TextBlock Grid.Column='0' Text='Conditions:' FontWeight='SemiBold' VerticalAlignment='Center'/>
            <ComboBox Grid.Column='2' Name='policyConditionComboBox' HorizontalAlignment='Stretch'/>
        </Grid>
        <Grid ColumnDefinitions='Auto,12,140,12,*' RowDefinitions='$((@('Auto') * $types.Count) -join ',')'>
$($rows -join "`n")
        </Grid>
        <TextBlock Name='policyHintTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Name='policyExpressionTextBlock' FontSize='12' TextWrapping='Wrap' IsVisible='False' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <StackPanel Name='policyRangePanel' Spacing='4'>
            <TextBlock Text='Address ranges of the policy (one range a line: 192.168.250.120 - 192.168.250.129):'/>
            <TextBox Name='policyRangeTextBox' AcceptsReturn='True' TextWrapping='Wrap' Height='56'/>
        </StackPanel>
        <CheckBox Name='policyLeaseCheckBox' Content='Set the lease duration for the clients of this policy'/>
        <Grid Name='policyLeasePanel' ColumnDefinitions='*,12,*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Days:' FontSize='12'/>
                <NumericUpDown Name='policyDaysUpDown' Minimum='0' Maximum='999' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Hours:' FontSize='12'/>
                <NumericUpDown Name='policyHoursUpDown' Minimum='0' Maximum='23' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='4' Spacing='4'>
                <TextBlock Text='Minutes:' FontSize='12'/>
                <NumericUpDown Name='policyMinutesUpDown' Minimum='0' Maximum='59' Increment='1' FormatString='0'/>
            </StackPanel>
        </Grid>
        <TextBlock Name='policyErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='policyOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='policyCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of a policy, not shown: the console shows it owned by its window. $Policy: its
# properties; else a new policy of $Scope, or of the server when no scope is given. $OnSaved runs
# with the policy written.
function New-PSGPODhcpPolicyWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer,
        [AllowNull()] [GPOToolsDhcpScope]$Scope,
        [AllowNull()] [GPOToolsDhcpPolicy]$Policy,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODhcpPolicyWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    if ($Policy -and -not $Policy.ScopeId) { $Scope = $null }

    $state = @{ Window = $window; Ui = $ui; DhcpServer = $DhcpServer; Scope = $Scope; Policy = $Policy; OnSaved = $OnSaved; Saved = $null }
    $window.Tag = $state

    $window.Title = if ($Policy) { Get-PSGPOText '{0} Properties' $Policy.Name } else { Get-PSGPOText 'New Policy' }
    $ui.policyTitleTextBlock.Text = $window.Title
    $ui.policyLevelTextBlock.Text = if ($Scope) { "$($DhcpServer.Name) - $(Get-PSGPODhcpScopeHeader -Scope $Scope)" } else { Get-PSGPOText 'Server policy of {0}: it applies in every scope, after the policies of the scope.' $DhcpServer.Name }
    $ui.policyConditionComboBox.ItemsSource = @((Get-PSGPOText 'All the conditions hold (AND)'), (Get-PSGPOText 'One of the conditions holds (OR)'))
    $windows = (Get-PSGPODhcpServerBehavior -DhcpServer $DhcpServer) -eq 'Windows'
    # Examples of values, the same in every language: the classes of Windows by their names, what
    # the clients of Kea send.
    $example = @{
        VendorClass = $(if ($windows) { 'Microsoft Windows 2000 Options' } else { 'PXEClient*' }); UserClass = $(if ($windows) { 'Default BOOTP Class' } else { 'iPXE' })
        MacAddress = '00-15-5d*'; ClientId = '01-00-15-5d-01-02-03'; Fqdn = 'pc01.contoso.com, *.lab.contoso.com'
        RelayAgent = '01-04-00-00-00-01'; CircuitId = '00-04-00-01-00-01'; RemoteId = '00-15-5d-00-00-01'; SubscriberId = '73-75-62-31'
    }
    foreach ($type in $script:PSGPODhcpPolicyConditionType.Keys) {
        $ui["policy$($type)Label"].Text = Get-PSGPODhcpPolicyConditionName -Type $type
        $ui["policy$($type)OperatorComboBox"].ItemsSource = @((Get-PSGPOText 'Equals'), (Get-PSGPOText 'Not equals'))
        $ui["policy$($type)OperatorComboBox"].SelectedIndex = 0
        $ui["policy$($type)TextBox"].Watermark = $example[$type]
    }
    $hint = Get-PSGPOText 'Values separated by commas: a value ending with * holds for what starts so, a name starting with * for what ends so; the bytes in hexadecimal (00-15-5d).'
    if ($windows) {
        $classes = @(try { $DhcpServer.ReadClasses() } catch { Write-PSGPOLogEntry -Level Warning -Source 'DHCP' -Message "The classes of $($DhcpServer.Name) cannot be read." -ErrorRecord $_ })
        $vendor = @($classes | Where-Object Type -EQ 'Vendor' | ForEach-Object { $_.Name }) -join ', '
        $user = @($classes | Where-Object Type -EQ 'User' | ForEach-Object { $_.Name }) -join ', '
        $hint = "$hint $(Get-PSGPOText 'The vendor and user classes by their names: vendor classes {0}; user classes {1}.' $vendor $user)"
    }
    $ui.policyHintTextBlock.Text = $hint
    $ui.policyRangePanel.IsVisible = [bool]$Scope

    if ($Policy) {
        $ui.policyNameTextBox.Text = $Policy.Name
        $ui.policyDescriptionTextBox.Text = $Policy.Description
        $ui.policyEnabledCheckBox.IsChecked = $Policy.Enabled
        $ui.policyConditionComboBox.SelectedIndex = if ($Policy.Condition -eq 'OR') { 1 } else { 0 }
        foreach ($each in @($Policy.Conditions)) {
            if (-not $each -or -not $script:PSGPODhcpPolicyConditionType.Contains($each.Type)) { continue }
            $ui["policy$($each.Type)OperatorComboBox"].SelectedIndex = if ($each.Operator -eq 'NE') { 1 } else { 0 }
            $ui["policy$($each.Type)TextBox"].Text = @($each.Value) -join ', '
        }
        $ui.policyRangeTextBox.Text = @($Policy.Ranges | Where-Object { $_ } | ForEach-Object { "$_" }) -join [Environment]::NewLine
        if ($null -ne $Policy.LeaseDuration) {
            $lease = [timespan]$Policy.LeaseDuration
            $ui.policyLeaseCheckBox.IsChecked = $true
            $ui.policyDaysUpDown.Value = [decimal]$lease.Days
            $ui.policyHoursUpDown.Value = [decimal]$lease.Hours
            $ui.policyMinutesUpDown.Value = [decimal]$lease.Minutes
        }
    } else {
        $ui.policyEnabledCheckBox.IsChecked = $true
        $ui.policyConditionComboBox.SelectedIndex = 0
        $ui.policyDaysUpDown.Value = [decimal]8
    }
    $ui.policyLeasePanel.IsEnabled = [bool]$ui.policyLeaseCheckBox.IsChecked
    $ui.policyLeaseCheckBox.add_IsCheckedChanged({
            param($control)
            $shown = Get-PSGPOWindowState -Control $control
            $shown.Ui.policyLeasePanel.IsEnabled = [bool]$shown.Ui.policyLeaseCheckBox.IsChecked
        })

    # A client class of Kea HMAD did not write: its test as Kea has it, not changed here.
    $foreign = $Policy -and -not @($Policy.Conditions | Where-Object { $_ }).Count -and $Policy.Expression
    if ($foreign) {
        $ui.policyExpressionTextBlock.IsVisible = $true
        $ui.policyExpressionTextBlock.Text = Get-PSGPOText 'Its test in the configuration of the server: {0}' $Policy.Expression
    }
    if ($DhcpServer.IsReadOnly -or $DhcpServer.ReadOnlyParts -contains 'Policies') {
        $ui.policyOkButton.IsEnabled = $false
        $ui.policyErrorTextBlock.Text = Get-PSGPOText 'The policies of {0} are read here, not changed ({1}).' $DhcpServer.Name $DhcpServer.Source
    } elseif ($foreign) {
        $ui.policyOkButton.IsEnabled = $false
        $ui.policyErrorTextBlock.Text = Get-PSGPOText 'The policy {0} was not written by HMAD: it is changed in the configuration of the server.' $Policy.Name
    }
    $ui.policyOkButton.Add_Click({ param($control) Invoke-PSGPODhcpPolicyWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.policyCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.policyNameTextBox.Focus() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DhcpPolicy' -Directory $DhcpServer.Directory -Ui $ui -Action $(if ($Policy) { 'Edit' } else { 'New' }) -Window $window -ErrorBlock $ui.policyErrorTextBlock
    $window
}

# OK: the policy made or changed on its server; a refusal said in the window.
function Invoke-PSGPODhcpPolicyWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.policyErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.policyErrorTextBlock.Text = $problem; return }
    $policy = $State.Policy
    $name = "$($ui.policyNameTextBox.Text)".Trim()
    $enabled = [bool]$ui.policyEnabledCheckBox.IsChecked
    $common = @{
        Description = "$($ui.policyDescriptionTextBox.Text)".Trim()
        Condition = $(if ($ui.policyConditionComboBox.SelectedIndex -eq 1) { 'OR' } else { 'AND' })
        PassThru = $true; ErrorAction = 'Stop'; Confirm = $false
    }
    # A condition given: its operator then its values; one emptied is taken out of the policy.
    foreach ($type in $script:PSGPODhcpPolicyConditionType.Keys) {
        $values = @("$($ui["policy$($type)TextBox"].Text)" -split '[\r\n,;]+' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        $operator = if ($ui["policy$($type)OperatorComboBox"].SelectedIndex -eq 1) { 'NE' } else { 'EQ' }
        if ($values.Count) { $common[$type] = [string[]](@($operator) + $values) }
        elseif ($policy) { $common[$type] = [string[]]@() }
    }
    if ($State.Scope) {
        $ranges = [string[]]@("$($ui.policyRangeTextBox.Text)" -split '\r?\n' | ForEach-Object { $_ -replace '\s', '' } | Where-Object { $_ })
        if ($ranges.Count -or $policy) { $common.Range = $ranges }
    }
    $number = { param($UpDown) if ($null -ne $UpDown.Value) { [int]$UpDown.Value } else { 0 } }
    try {
        if ($ui.policyLeaseCheckBox.IsChecked) {
            $lease = [timespan]::new((& $number $ui.policyDaysUpDown), (& $number $ui.policyHoursUpDown), (& $number $ui.policyMinutesUpDown), 0)
            if ($lease -le [timespan]::Zero) { throw (Get-PSGPOText 'Give the lease duration of the clients of the policy.') }
            $common.LeaseDuration = $lease
        } elseif ($policy -and $null -ne $policy.LeaseDuration) {
            # Zero: the lease duration of the scope again.
            $common.LeaseDuration = [timespan]::Zero
        }
        if ($policy) {
            if ($name -and $name -cne $policy.Name) { $common.NewName = $name }
            $State.Saved = Set-PSGPODhcpPolicy -Policy $policy -Enabled $enabled @common
        } else {
            if (-not $name) { throw (Get-PSGPOText 'The name of the policy is required.') }
            $level = if ($State.Scope) { @{ Scope = $State.Scope } } else { @{ DhcpServer = $State.DhcpServer } }
            $State.Saved = New-PSGPODhcpPolicy @level -Name $name -Disabled:(-not $enabled) @common
        }
    } catch {
        $ui.policyErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The policy $name of $($State.DhcpServer.Name) is not saved." -ErrorRecord $_
        return
    }
    if ($State.OnSaved -and $State.Saved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
