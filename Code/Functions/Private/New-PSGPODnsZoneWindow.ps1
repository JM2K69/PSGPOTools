<#
    The window of a DNS zone, as the New Zone Wizard and the properties of a zone in the DNS
    Manager. New: a primary zone stored in Active Directory, forward (its name) or reverse (its
    network ID, its name shown), where it is replicated, its dynamic updates. Properties: its type
    and where it is replicated, its dynamic updates, the aging of its records and its intervals
    (Aging...), its start of authority (SOA: serial, primary server, responsible person, intervals)
    and its name servers; its Security page, as that of the properties of an object. OK creates the zone, or writes what changed (the add-ons, the audit log);
    the window stays open with the reason when it is refused.
#>

function Get-PSGPODnsZoneWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Zone' Width='720' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DnsZoneWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.globe}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#0078D4'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='zoneTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='zoneSubtitleTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>

        <TabControl Name='zoneTabs'>
        <TabItem Name='zoneGeneralTab' Header='General'>
        <StackPanel Spacing='8' Margin='0,8,0,0'>
        <!-- New Zone -->
        <StackPanel Name='zoneNewPanel' Spacing='8'>
            <TextBlock Text='Zone type: a primary zone, stored in Active Directory.' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            <StackPanel Orientation='Horizontal' Spacing='16'>
                <RadioButton Name='zoneForwardRadio' GroupName='zoneKind' Content='Forward lookup zone' IsChecked='True'/>
                <RadioButton Name='zoneReverseRadio' GroupName='zoneKind' Content='Reverse lookup zone'/>
            </StackPanel>
            <StackPanel Name='zoneForwardPanel' Spacing='4'>
                <TextBlock Text='Zone name:'/>
                <TextBox Name='zoneNameTextBox'/>
            </StackPanel>
            <StackPanel Name='zoneReversePanel' Spacing='4' IsVisible='False'>
                <TextBlock Text='Network ID (10.0.2.0/24, or an IPv6 prefix fd00:10::/64):' TextWrapping='Wrap'/>
                <TextBox Name='zoneNetworkTextBox'/>
                <TextBlock Text='Reverse lookup zone name:'/>
                <TextBox Name='zoneReverseNameTextBox' IsReadOnly='True' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
            <TextBlock Text='Active Directory Zone Replication Scope:'/>
            <ComboBox Name='zonePartitionComboBox' HorizontalAlignment='Stretch'/>
        </StackPanel>

        <!-- General: the zone shown -->
        <StackPanel Name='zoneGeneralPanel' Spacing='4'>
            <Grid ColumnDefinitions='*,Auto'>
                <TextBlock Name='zoneTypeTextBlock' TextWrapping='Wrap' VerticalAlignment='Center'/>
                <Button Grid.Column='1' Name='zoneChangeTypeButton' Content='Change...' Margin='8,0,0,0' IsVisible='False'/>
            </Grid>
            <Grid ColumnDefinitions='*,Auto'>
                <TextBlock Name='zoneReplicationTextBlock' TextWrapping='Wrap' VerticalAlignment='Center'/>
                <Button Grid.Column='1' Name='zoneChangeScopeButton' Content='Change...' Margin='8,0,0,0' IsVisible='False'/>
            </Grid>
        </StackPanel>

        <TextBlock Text='Dynamic updates:'/>
        <ComboBox Name='zoneUpdateComboBox' HorizontalAlignment='Stretch'/>

        <!-- Aging -->
        <Border Name='zoneAgingBorder' Padding='12' CornerRadius='6' BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}'>
            <StackPanel Spacing='8'>
                <CheckBox Name='zoneAgingCheckBox' Content='Scavenge stale resource records'/>
                <Grid ColumnDefinitions='*,Auto' Margin='28,0,0,0'>
                    <TextBlock Text='No-refresh interval (hours):' VerticalAlignment='Center' Margin='0,0,8,0'/>
                    <NumericUpDown Grid.Column='1' Name='zoneNoRefreshUpDown' Minimum='1' Maximum='8760' Increment='1' FormatString='0' Width='160'/>
                </Grid>
                <Grid ColumnDefinitions='*,Auto' Margin='28,0,0,0'>
                    <TextBlock Text='Refresh interval (hours):' VerticalAlignment='Center' Margin='0,0,8,0'/>
                    <NumericUpDown Grid.Column='1' Name='zoneRefreshIntervalUpDown' Minimum='1' Maximum='8760' Increment='1' FormatString='0' Width='160'/>
                </Grid>
            </StackPanel>
        </Border>

        <!-- Start of Authority (SOA) -->
        <Border Name='zoneSoaBorder' Padding='12' CornerRadius='6' BorderThickness='1' BorderBrush='{DynamicResource BorderBrush}'>
            <StackPanel Spacing='6'>
                <TextBlock Text='Start of Authority (SOA)' FontSize='15' FontWeight='SemiBold'/>
                <TextBlock Name='zoneSerialTextBlock'/>
                <TextBlock Text='Primary server:'/>
                <TextBox Name='zonePrimaryTextBox'/>
                <TextBlock Text='Responsible person:'/>
                <TextBox Name='zoneResponsibleTextBox'/>
                <Grid ColumnDefinitions='*,12,*'>
                    <StackPanel Grid.Column='0' Spacing='4'>
                        <TextBlock Text='Refresh interval (seconds):' TextWrapping='Wrap'/>
                        <NumericUpDown Name='zoneSoaRefreshUpDown' Minimum='0' Maximum='2147483647' Increment='60' FormatString='0'/>
                        <TextBlock Text='Expires after (seconds):' TextWrapping='Wrap'/>
                        <NumericUpDown Name='zoneSoaExpireUpDown' Minimum='0' Maximum='2147483647' Increment='3600' FormatString='0'/>
                    </StackPanel>
                    <StackPanel Grid.Column='2' Spacing='4'>
                        <TextBlock Text='Retry interval (seconds):' TextWrapping='Wrap'/>
                        <NumericUpDown Name='zoneSoaRetryUpDown' Minimum='0' Maximum='2147483647' Increment='60' FormatString='0'/>
                        <TextBlock Text='Minimum (default) TTL (seconds):' TextWrapping='Wrap'/>
                        <NumericUpDown Name='zoneSoaMinimumUpDown' Minimum='0' Maximum='2147483647' Increment='60' FormatString='0'/>
                    </StackPanel>
                </Grid>
                <TextBlock Name='zoneNameServersTextBlock' FontSize='12' TextWrapping='Wrap' Margin='0,4,0,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Border>

        </StackPanel>
        </TabItem>
        <!-- Security: the permissions of the zone (PSGPOPropertiesSecurity.ps1) -->
        <TabItem Name='zoneSecurityTab' Header='Security'>
            <StackPanel Name='zoneSecurityPanel' Spacing='8' Margin='0,8,0,0'/>
        </TabItem>
        </TabControl>

        <TextBlock Name='zoneDelayTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Name='zoneErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='zoneOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='zoneCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The choices of the window, as the DNS Manager words them: where a zone is replicated, its dynamic updates.
$script:PSGPODnsPartitionChoice = [ordered]@{
    Forest = 'To all DNS servers running on domain controllers in this forest'
    Domain = 'To all DNS servers running on domain controllers in this domain'
    Legacy = 'To all domain controllers in this domain (for Windows 2000 compatibility)'
}
$script:PSGPODnsUpdateChoice = [ordered]@{
    Secure             = 'Allow only secure dynamic updates (recommended for Active Directory)'
    NonsecureAndSecure = 'Allow both nonsecure and secure dynamic updates'
    None               = 'Do not allow dynamic updates'
}

# The window of a zone, not shown: the console shows it owned by its window. $Zone: its properties;
# else New Zone ($Reverse: a reverse lookup zone first). $OnSaved runs with the zone created or changed;
# $OnStorage, once the window is closed, when the user asks to change where the zone is stored (with
# the zone and Type or Scope: New-PSGPODnsZoneStorageWindow).
function New-PSGPODnsZoneWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [AllowNull()] [GPOToolsDnsZone]$Zone,
        [switch]$Reverse,
        [scriptblock]$OnSaved,
        [scriptblock]$OnStorage
    )

    $xaml = Get-PSGPODnsZoneWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    $soa = if ($Zone) { @($Directory.ReadDnsRecords($Zone) | Where-Object { $_.Type -eq 'SOA' -and $_.Name -eq '@' })[0] }
    $servers = if ($Zone) { @($Directory.ReadDnsRecords($Zone) | Where-Object { $_.Type -eq 'NS' -and $_.Name -eq '@' } | ForEach-Object { $_.Target }) } else { @() }
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Zone = $Zone; Soa = $soa; OnSaved = $OnSaved; OnStorage = $OnStorage; Saved = $null }
    $window.Tag = $state

    $ui.zonePartitionComboBox.ItemsSource = @(foreach ($key in $script:PSGPODnsPartitionChoice.Keys) { Get-PSGPOText $script:PSGPODnsPartitionChoice[$key] })
    $ui.zoneUpdateComboBox.ItemsSource = @(foreach ($key in $script:PSGPODnsUpdateChoice.Keys) { Get-PSGPOText $script:PSGPODnsUpdateChoice[$key] })
    $isNew = -not $Zone
    # Examples, not texts to translate.
    $ui.zoneNameTextBox.Watermark = 'apps.contoso.com'
    $ui.zoneNetworkTextBox.Watermark = '10.0.2.0/24'
    $ui.zoneNewPanel.IsVisible = $isNew
    $ui.zoneGeneralPanel.IsVisible = -not $isNew
    $ui.zoneAgingBorder.IsVisible = -not $isNew
    $ui.zoneSoaBorder.IsVisible = [bool]$soa
    if ($isNew) {
        $window.Title = Get-PSGPOText 'New Zone'
        $ui.zoneTitleTextBlock.Text = Get-PSGPOText 'New Zone'
        $ui.zoneSubtitleTextBlock.Text = Get-PSGPOText 'In {0}, stored in Active Directory' $Directory.DomainName
        $ui.zonePartitionComboBox.SelectedIndex = 1
        $ui.zoneUpdateComboBox.SelectedIndex = 0
        $ui.zoneReverseRadio.IsChecked = [bool]$Reverse
        $ui.zoneForwardRadio.IsChecked = -not $Reverse
    } else {
        $window.Title = Get-PSGPOText '{0} Properties' $Zone.Name
        $ui.zoneTitleTextBlock.Text = $Zone.Name
        $ui.zoneSubtitleTextBlock.Text = $Zone.DistinguishedName
        $ui.zoneTypeTextBlock.Text = Get-PSGPOText 'Type: {0}' (Get-PSGPODnsZoneTypeText -Zone $Zone)
        $ui.zoneReplicationTextBlock.Text = Get-PSGPOText 'Replication: {0}' (Get-PSGPODnsPartitionText -Partition $Zone.Partition)
        $ui.zoneUpdateComboBox.SelectedIndex = [Math]::Max(0, @($script:PSGPODnsUpdateChoice.Keys).IndexOf("$($Zone.DynamicUpdate)"))
        $ui.zoneAgingCheckBox.IsChecked = [bool]$Zone.AgingEnabled
        $ui.zoneNoRefreshUpDown.Value = [decimal]$(if ($Zone.NoRefreshInterval) { $Zone.NoRefreshInterval } else { 168 })
        $ui.zoneRefreshIntervalUpDown.Value = [decimal]$(if ($Zone.RefreshInterval) { $Zone.RefreshInterval } else { 168 })
        if ($soa) {
            $ui.zoneSerialTextBlock.Text = Get-PSGPOText 'Serial number: {0}' $soa.SerialNumber
            $ui.zonePrimaryTextBox.Text = $soa.PrimaryServer
            $ui.zoneResponsibleTextBox.Text = $soa.ResponsiblePerson
            $ui.zoneSoaRefreshUpDown.Value = [decimal]$soa.Refresh
            $ui.zoneSoaRetryUpDown.Value = [decimal]$soa.Retry
            $ui.zoneSoaExpireUpDown.Value = [decimal]$soa.Expire
            $ui.zoneSoaMinimumUpDown.Value = [decimal]$soa.MinimumTimeToLive
            $ui.zoneNameServersTextBlock.Text = Get-PSGPOText 'Name servers: {0}' $(if ($servers.Count) { $servers -join ', ' } else { '-' })
        }
    }
    # Its Security page: the permissions of the zone, read when the page is first shown.
    $ui.zoneSecurityTab.IsVisible = -not $isNew
    if (-not $isNew) { Add-PSGPODnsSecurityPage -State $state -Name $Zone.Name -DistinguishedName $Zone.DistinguishedName -Tabs $ui.zoneTabs -Tab $ui.zoneSecurityTab -Panel $ui.zoneSecurityPanel -ErrorText $ui.zoneErrorTextBlock }
    $ui.zoneDelayTextBlock.Text = if (Test-PSGPOWindowsDnsServer -Directory $Directory) { Get-PSGPOText 'The DNS servers of Windows answer the change once they read the directory again, within 3 minutes by default.' } else { '' }
    $ui.zoneDelayTextBlock.IsVisible = [bool]$ui.zoneDelayTextBlock.Text
    Update-PSGPODnsZoneWindowState -State $state
    if ($Directory.IsReadOnly) {
        $ui.zoneOkButton.IsEnabled = $false
        $ui.zoneErrorTextBlock.Text = Get-PSGPOText 'The directory is read only: nothing is changed.'
    }

    $changeable = -not $isNew -and $OnStorage -and -not $Directory.IsReadOnly
    $ui.zoneChangeScopeButton.IsVisible = $changeable
    $ui.zoneChangeTypeButton.IsVisible = $changeable -and $Zone.ZoneType -eq 'Primary'
    $ui.zoneChangeScopeButton.Tag = 'Scope'
    $ui.zoneChangeTypeButton.Tag = 'Type'
    foreach ($button in $ui.zoneChangeScopeButton, $ui.zoneChangeTypeButton) {
        $button.Add_Click({
                param($control)
                $changed = [Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag
                # What was typed is not lost without a word.
                if ((Get-PSGPODnsZoneWindowChange -State $changed).Count) { $changed.Ui.zoneErrorTextBlock.Text = Get-PSGPOText 'You changed the properties of the zone: save them first with OK, or close this window with Cancel.'; return }
                $changed.Window.Close()
                & $changed.OnStorage $changed.Zone $control.Tag
            })
    }
    foreach ($box in $ui.zoneForwardRadio, $ui.zoneReverseRadio, $ui.zoneAgingCheckBox) {
        $box.add_IsCheckedChanged({ param($control) Update-PSGPODnsZoneWindowState -State (Get-PSGPOWindowState -Control $control) })
    }
    $ui.zoneNetworkTextBox.add_PropertyChanged({
            param($control, $e)
            if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { Update-PSGPODnsZoneWindowState -State (Get-PSGPOWindowState -Control $control) }
        })
    $ui.zoneOkButton.Add_Click({ param($control) Invoke-PSGPODnsZoneWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.zoneCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DnsZone' -Directory $Directory -Ui $ui -Action $(if ($Zone) { 'Edit' } else { 'New' }) -Window $window -DistinguishedName $(if ($Zone) { $Zone.DistinguishedName }) -ErrorBlock $ui.zoneErrorTextBlock `
        -Keep @(if ($Reverse) { 'direction' })
    $window
}

# The fields of a forward or a reverse zone; the name of the reverse zone of the network typed; the
# intervals of the aging when it is on.
function Update-PSGPODnsZoneWindowState {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $reverse = [bool]$ui.zoneReverseRadio.IsChecked
    $ui.zoneForwardPanel.IsVisible = -not $reverse
    $ui.zoneReversePanel.IsVisible = $reverse
    $network = "$($ui.zoneNetworkTextBox.Text)".Trim()
    $ui.zoneReverseNameTextBox.Text = if ($network) { try { Get-PSGPODnsReverseZoneName -NetworkId $network } catch { '' } } else { '' }
    $ui.zoneNoRefreshUpDown.IsEnabled = [bool]$ui.zoneAgingCheckBox.IsChecked
    $ui.zoneRefreshIntervalUpDown.IsEnabled = [bool]$ui.zoneAgingCheckBox.IsChecked
}

# What changed in the window of a zone: its settings (Set-PSGPODnsZone).
function Get-PSGPODnsZoneWindowChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $zone = $State.Zone
    $change = @{}
    $update = @($script:PSGPODnsUpdateChoice.Keys)[[Math]::Max(0, $ui.zoneUpdateComboBox.SelectedIndex)]
    if ($update -ne "$($zone.DynamicUpdate)") { $change.DynamicUpdate = $update }
    $aging = [bool]$ui.zoneAgingCheckBox.IsChecked
    if ($aging -ne [bool]$zone.AgingEnabled) { $change.AgingEnabled = $aging }
    if ($aging) {
        foreach ($pair in @(@('NoRefreshInterval', $ui.zoneNoRefreshUpDown), @('RefreshInterval', $ui.zoneRefreshIntervalUpDown))) {
            if ($null -ne $pair[1].Value -and [int]$pair[1].Value -ne [int]$zone.($pair[0])) { $change[$pair[0]] = [int]$pair[1].Value }
        }
    }
    $soa = $State.Soa
    if ($soa) {
        foreach ($pair in @(@('PrimaryServer', $ui.zonePrimaryTextBox), @('ResponsiblePerson', $ui.zoneResponsibleTextBox))) {
            $typed = "$($pair[1].Text)".Trim().TrimEnd('.')
            if (-not [string]::Equals($typed, "$($soa.($pair[0]))".TrimEnd('.'), [System.StringComparison]::OrdinalIgnoreCase)) { $change[$pair[0]] = $typed }
        }
        foreach ($pair in @(@('Refresh', $ui.zoneSoaRefreshUpDown), @('Retry', $ui.zoneSoaRetryUpDown), @('Expire', $ui.zoneSoaExpireUpDown), @('MinimumTimeToLive', $ui.zoneSoaMinimumUpDown))) {
            if ($null -ne $pair[1].Value -and [long]$pair[1].Value -ne [long]$soa.($pair[0])) { $change[$pair[0]] = [int]$pair[1].Value }
        }
    }
    $change
}

# OK: the zone created, or what changed written; a refusal said in the window.
function Invoke-PSGPODnsZoneWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.zoneErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.zoneErrorTextBlock.Text = $problem; return }
    $directory = $State.Directory
    try {
        if (-not $State.Zone) {
            $reverse = [bool]$ui.zoneReverseRadio.IsChecked
            $name = if ($reverse) {
                $network = "$($ui.zoneNetworkTextBox.Text)".Trim()
                if (-not $network) { throw (Get-PSGPOText 'Type the network ID of the reverse lookup zone.') }
                Get-PSGPODnsReverseZoneName -NetworkId $network
            } else { "$($ui.zoneNameTextBox.Text)".Trim().TrimEnd('.') }
            if (-not $name) { throw (Get-PSGPOText 'Type the name of the zone.') }
            foreach ($label in $name -split '\.') { if (-not $label -or $label.Length -gt 63 -or $label -match '[\s,;"<>\\]') { throw (Get-PSGPOText '{0} is not a name of a zone.' $name) } }
            $zone = [GPOToolsDnsZone]@{
                Name = $name; Kind = Get-PSGPODnsZoneKind -Name $name; Partition = @($script:PSGPODnsPartitionChoice.Keys)[[Math]::Max(0, $ui.zonePartitionComboBox.SelectedIndex)]
                DynamicUpdate = @($script:PSGPODnsUpdateChoice.Keys)[[Math]::Max(0, $ui.zoneUpdateComboBox.SelectedIndex)]
            }
            $State.Saved = $directory.NewDnsZone($zone, (Get-PSGPODnsPrimaryServer -Directory $directory))
        } else {
            $change = Get-PSGPODnsZoneWindowChange -State $State
            if ($change.Count) {
                $problems = @(Test-PSGPODnsZoneChange -Change $change)
                if ($problems.Count) { throw ($problems -join ' ') }
                $State.Saved = $directory.SetDnsZone($State.Zone, $change)
            } else { $State.Saved = $State.Zone }
        }
    } catch {
        $ui.zoneErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DNS' -Message 'The DNS zone is not saved.' -ErrorRecord $_
        return
    }
    if ($State.OnSaved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
