<#
    The window of a record of a DNS zone, as New Host, New Resource Record and the properties of a
    record in the DNS Manager: its name (below the zone or the folder it is made in; not changed
    once made), its data as its type asks (an address, a host, a mail server and its priority, a
    service and its priority, weight and port, a text of several strings), its TTL, its aging
    ("Delete this record when it becomes stale") and, for a host, its pointer (PTR); for a record
    made, the Security page of its node (the permissions of all the records of its name). OK checks the
    record, then adds or changes it over LDAP (the serial of the zone incremented, the add-ons, the
    audit log); the window stays open with the reason when it is refused.
#>

function Get-PSGPODnsRecordWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Resource Record' Width='560' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DnsRecordWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.document}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#0078D4'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='recordTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='recordZoneTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TabControl Name='recordTabs'>
        <TabItem Name='recordGeneralTab' Header='General'>
        <StackPanel Spacing='8' Margin='0,8,0,0'>
        <StackPanel Name='recordTypePanel' Spacing='4'>
            <TextBlock Text='Select a resource record type:'/>
            <ComboBox Name='recordTypeComboBox' HorizontalAlignment='Stretch'/>
        </StackPanel>
        <TextBlock Name='recordNameLabel' Text='Name (uses parent domain name if blank):'/>
        <TextBox Name='recordNameTextBox'/>
        <TextBlock Text='Fully qualified domain name (FQDN):'/>
        <TextBox Name='recordFqdnTextBox' IsReadOnly='True' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <Grid Name='recordServicePanel' ColumnDefinitions='*,12,*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Priority:'/>
                <NumericUpDown Name='recordPriorityUpDown' Minimum='0' Maximum='65535' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Weight:'/>
                <NumericUpDown Name='recordWeightUpDown' Minimum='0' Maximum='65535' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='4' Spacing='4'>
                <TextBlock Text='Port number:'/>
                <NumericUpDown Name='recordPortUpDown' Minimum='0' Maximum='65535' Increment='1' FormatString='0'/>
            </StackPanel>
        </Grid>
        <TextBlock Name='recordDataLabel' Text='IP address:'/>
        <TextBox Name='recordDataTextBox'/>
        <StackPanel Name='recordPreferencePanel' Spacing='4'>
            <TextBlock Text='Mail server priority:'/>
            <NumericUpDown Name='recordPreferenceUpDown' Minimum='0' Maximum='65535' Increment='1' FormatString='0' HorizontalAlignment='Left' Width='180'/>
        </StackPanel>
        <CheckBox Name='recordPtrCheckBox' Content='Create associated pointer (PTR) record'/>
        <CheckBox Name='recordAgeCheckBox' Content='Delete this record when it becomes stale'/>
        <TextBlock Name='recordTimeStampTextBlock' FontSize='12' Margin='28,0,0,0' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <Grid ColumnDefinitions='*,Auto'>
            <TextBlock Text='Time to live (TTL), in seconds:' VerticalAlignment='Center' Margin='0,0,8,0'/>
            <NumericUpDown Grid.Column='1' Name='recordTtlUpDown' Minimum='0' Maximum='2147483647' Increment='60' FormatString='0' Width='180'/>
        </Grid>
        </StackPanel>
        </TabItem>
        <!-- Security: the permissions of the node of the record (PSGPOPropertiesSecurity.ps1) -->
        <TabItem Name='recordSecurityTab' Header='Security'>
            <StackPanel Name='recordSecurityPanel' Spacing='8' Margin='0,8,0,0'/>
        </TabItem>
        </TabControl>
        <TextBlock Name='recordDelayTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Name='recordErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='recordOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='recordCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The types a record window makes, in the order of Other New Records of the DNS Manager.
$script:PSGPODnsWritableType = @('A', 'AAAA', 'CNAME', 'MX', 'NS', 'PTR', 'SRV', 'TXT')

# The window of a record, not shown: the console shows it owned by its window. $Record: its
# properties; else a new record of $Type (none: the type is chosen, as Other New Records) in $Zone,
# below $Folder (relative to the zone). $OnSaved runs with the record saved and what to say of its
# pointer (PTR), if anything.
function New-PSGPODnsRecordWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone,
        [AllowNull()] [GPOToolsDnsRecord]$Record,
        [string]$Type,
        [string]$Folder,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODnsRecordWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    # The state of the window in its Tag: the handlers run once this function has returned, and find
    # it from the control they are called by (no closure: it would not see the functions of the module).
    $state = @{
        Window = $window; Ui = $ui; Directory = $Directory; Zone = $Zone; Record = $Record; Folder = $(if ($Record) { '' } else { "$Folder".Trim('.') })
        Type = $(if ($Record) { $Record.Type } elseif ($Type) { $Type } else { 'A' }); OnSaved = $OnSaved; Saved = $null; Problem = $null
    }
    $window.Tag = $state

    # The type: chosen in Other New Records only.
    $ui.recordTypePanel.IsVisible = -not $Record -and -not $Type
    $ui.recordTypeComboBox.ItemsSource = @(foreach ($each in $script:PSGPODnsWritableType) { Get-PSGPOText $script:PSGPODnsTypeText[$each] })
    $ui.recordTypeComboBox.SelectedIndex = [Math]::Max(0, $script:PSGPODnsWritableType.IndexOf($state.Type))
    $ui.recordTypeComboBox.add_SelectionChanged({
            param($control)
            $current = Get-PSGPOWindowState -Control $control
            if ($control.SelectedIndex -ge 0) { $current.Type = $script:PSGPODnsWritableType[$control.SelectedIndex]; Update-PSGPODnsRecordWindowType -State $current }
        })

    if ($Record) {
        $ui.recordNameTextBox.Text = if ($Record.Name -eq '@') { '' } else { $Record.Name }
        $ui.recordNameTextBox.IsReadOnly = $true
        $ui.recordDataTextBox.Text = switch ($Record.Type) { { $_ -in 'A', 'AAAA' } { $Record.Address } 'TXT' { @($Record.Text) -join [Environment]::NewLine } default { $Record.Target } }
        $ui.recordPreferenceUpDown.Value = [decimal]$Record.Preference
        $ui.recordPriorityUpDown.Value = [decimal]$Record.Priority
        $ui.recordWeightUpDown.Value = [decimal]$Record.Weight
        $ui.recordPortUpDown.Value = [decimal]$Record.Port
        $ui.recordTtlUpDown.Value = [decimal]$Record.TimeToLive
        $ui.recordAgeCheckBox.IsChecked = [bool]$Record.TimeStamp
        $ui.recordTimeStampTextBlock.Text = if ($Record.TimeStamp) { Get-PSGPOText 'Record time stamp: {0}' ([datetime]$Record.TimeStamp).ToLocalTime().ToString('g') } else { '' }
        $window.Title = Get-PSGPOText '{0} Properties' $Record.HostName
        $ui.recordTitleTextBlock.Text = $Record.HostName
    } else {
        $ui.recordPreferenceUpDown.Value = [decimal]10
        $ui.recordPriorityUpDown.Value = [decimal]0
        $ui.recordWeightUpDown.Value = [decimal]100
        $ui.recordPortUpDown.Value = [decimal]0
        $ui.recordTtlUpDown.Value = [decimal]3600
        $ui.recordPtrCheckBox.IsChecked = $false
        $window.Title = if ($state.Type -in 'A', 'AAAA' -and $Type) { Get-PSGPOText 'New Host' } else { Get-PSGPOText 'New Resource Record' }
    }
    $ui.recordTimeStampTextBlock.IsVisible = [bool]$ui.recordTimeStampTextBlock.Text
    # The Security page of its node, for a record made.
    $ui.recordSecurityTab.IsVisible = [bool]$Record
    if ($Record) {
        $node = if ($Record.NodeDistinguishedName) { $Record.NodeDistinguishedName } else { "DC=$([GPOToolsDirectory]::EscapeRdnValue($Record.Name)),$($Zone.DistinguishedName)" }
        Add-PSGPODnsSecurityPage -State $state -Name $Record.HostName -DistinguishedName $node -Tabs $ui.recordTabs -Tab $ui.recordSecurityTab -Panel $ui.recordSecurityPanel -ErrorText $ui.recordErrorTextBlock
    }
    $ui.recordDelayTextBlock.Text = if (Test-PSGPOWindowsDnsServer -Directory $Directory) { Get-PSGPOText 'The DNS servers of Windows answer the change once they read the directory again, within 3 minutes by default.' } else { '' }
    $ui.recordDelayTextBlock.IsVisible = [bool]$ui.recordDelayTextBlock.Text
    Update-PSGPODnsRecordWindowType -State $state

    if ($Directory.IsReadOnly) {
        $ui.recordOkButton.IsEnabled = $false
        $ui.recordErrorTextBlock.Text = Get-PSGPOText 'The directory is read only: nothing is changed.'
    }
    $ui.recordNameTextBox.add_PropertyChanged({
            param($control, $e)
            if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { Update-PSGPODnsRecordWindowFqdn -State (Get-PSGPOWindowState -Control $control) }
        })
    $ui.recordOkButton.Add_Click({ param($control) Invoke-PSGPODnsRecordWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.recordCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({
            param($opened)
            $box = if ($opened.Tag.Record) { $opened.Tag.Ui.recordDataTextBox } else { $opened.Tag.Ui.recordNameTextBox }
            $null = $box.Focus()
        })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DnsRecord' -Directory $Directory -Ui $ui -Action $(if ($Record) { 'Edit' } else { 'New' }) -Window $window -Container $Zone.Name -DistinguishedName $(if ($Record) { $Record.NodeDistinguishedName }) -ErrorBlock $ui.recordErrorTextBlock `
        -Keep @(if ($Type) { 'type' })
    $window
}

# The labels and the fields the type of the record asks, as the DNS Manager shows them.
function Update-PSGPODnsRecordWindowType {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $type = $State.Type
    $isHost = $type -in 'A', 'AAAA'
    $ui.recordNameLabel.Text = Get-PSGPOText $(if ($isHost) { 'Name (uses parent domain name if blank):' } else { switch ($type) {
            'CNAME' { 'Alias name (uses parent domain if left blank):' }
            'MX' { 'Host or child domain:' }
            'SRV' { 'Service and protocol (_service._protocol):' }
            'PTR' { 'Host IP address, in the reverse zone:' }
            default { 'Record name (uses parent domain if left blank):' }
        } })
    $ui.recordDataLabel.Text = Get-PSGPOText $(if ($isHost) { 'IP address:' } else { switch ($type) {
            'CNAME' { 'Fully qualified domain name (FQDN) for target host:' }
            'MX' { 'Fully qualified domain name (FQDN) of mail server:' }
            'SRV' { 'Host offering this service:' }
            'PTR' { 'Host name:' }
            'NS' { 'Server fully qualified domain name (FQDN):' }
            'TXT' { 'Text (one string a line):' }
        } })
    $ui.recordNameTextBox.Watermark = switch ($type) { 'SRV' { '_ldap._tcp' } 'PTR' { '10' } default { '' } }
    $ui.recordDataTextBox.Watermark = switch ($type) { 'A' { '10.0.0.10' } 'AAAA' { 'fd00::10' } 'TXT' { 'v=spf1 -all' } default { '' } }
    $ui.recordDataTextBox.AcceptsReturn = $type -eq 'TXT'
    $ui.recordDataTextBox.TextWrapping = if ($type -eq 'TXT') { [Avalonia.Media.TextWrapping]::Wrap } else { [Avalonia.Media.TextWrapping]::NoWrap }
    $ui.recordDataTextBox.Height = if ($type -eq 'TXT') { 80 } else { [double]::NaN }
    $ui.recordPreferencePanel.IsVisible = $type -eq 'MX'
    $ui.recordServicePanel.IsVisible = $type -eq 'SRV'
    $ui.recordPtrCheckBox.IsVisible = $type -in 'A', 'AAAA'
    $ui.recordPtrCheckBox.Content = Get-PSGPOText $(if ($State.Record) { 'Update associated pointer (PTR) record' } else { 'Create associated pointer (PTR) record' })
    # The title: the window, or the name of the record; below it, its type and its zone.
    if (-not $State.Record) { $ui.recordTitleTextBlock.Text = $State.Window.Title }
    $ui.recordZoneTextBlock.Text = Get-PSGPOText '{0}, zone {1}' (Get-PSGPOText $script:PSGPODnsTypeText[$type]) $State.Zone.Name
    Update-PSGPODnsRecordWindowFqdn -State $State
}

# The name of the record relative to its zone, from the name typed below the folder it is made in.
function Get-PSGPODnsRecordWindowName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$State)

    if ($State.Record) { return $State.Record.Name }
    $typed = "$($State.Ui.recordNameTextBox.Text)".Trim().TrimEnd('.')
    if ($typed -and $State.Folder) { return "$typed.$($State.Folder)" }
    if ($typed) { return $typed }
    if ($State.Folder) { return $State.Folder }
    '@'
}

# The full name of the record as it is typed.
function Update-PSGPODnsRecordWindowFqdn {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $State.Ui.recordFqdnTextBox.Text = (Get-PSGPODnsHostName -Zone $State.Zone.Name -Name (Get-PSGPODnsRecordWindowName -State $State)) + '.'
}

# OK: the record checked, then added or changed, its pointer (PTR) with it; a refusal said in the window.
function Invoke-PSGPODnsRecordWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.recordErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.recordErrorTextBlock.Text = $problem; return }
    $type = $State.Type
    $text = "$($ui.recordDataTextBox.Text)"
    $data = if ($type -eq 'TXT') { [string[]]@($text -split '\r?\n' | Where-Object { $_ }) } else { [string[]]@($text.Trim()) }
    if (-not @($data).Count) { $data = [string[]]@('') }
    $number = { param($UpDown, [int]$Default) if ($null -ne $UpDown.Value) { [int]$UpDown.Value } else { $Default } }
    try {
        $new = New-PSGPODnsRecordObject -Zone $State.Zone -Name (Get-PSGPODnsRecordWindowName -State $State) -Type $type -Data $data `
            -Preference (& $number $ui.recordPreferenceUpDown 10) -Priority (& $number $ui.recordPriorityUpDown 0) -Weight (& $number $ui.recordWeightUpDown 0) `
            -Port (& $number $ui.recordPortUpDown 0) -TimeToLive (& $number $ui.recordTtlUpDown 3600) -AgeRecord:([bool]$ui.recordAgeCheckBox.IsChecked)
    } catch {
        $ui.recordErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        return
    }
    $old = $State.Record
    # Its time stamp kept when its aging is not changed.
    if ($old -and $old.TimeStamp -and $ui.recordAgeCheckBox.IsChecked) { $new.TimeStamp = $old.TimeStamp }
    try {
        $State.Saved = if ($old) { $State.Directory.SetDnsRecord($State.Zone, $old, $new) } else { $State.Directory.AddDnsRecord($State.Zone, $new) }
    } catch {
        $ui.recordErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DNS' -Message "The record $($new.HostName) $($new.Type) is not saved." -ErrorRecord $_
        return
    }
    if ($ui.recordPtrCheckBox.IsChecked -and $type -in 'A', 'AAAA') {
        try {
            if ($old -and $old.Address -ne $State.Saved.Address) { $null = Remove-PSGPODnsPointerRecord -Directory $State.Directory -Record $old }
            $reverse = Find-PSGPODnsReverseZone -Directory $State.Directory -Address $State.Saved.Address
            $there = $reverse -and @($State.Directory.ReadDnsRecords($reverse.Zone) | Where-Object {
                    $_.Type -eq 'PTR' -and [string]::Equals($_.Name, $reverse.Name, [System.StringComparison]::OrdinalIgnoreCase) -and
                    [string]::Equals($_.Target, $State.Saved.HostName, [System.StringComparison]::OrdinalIgnoreCase) }).Count
            if (-not $there) { $State.Problem = (Add-PSGPODnsPointerRecord -Directory $State.Directory -Record $State.Saved).Problem }
        } catch {
            $State.Problem = $_.Exception.GetBaseException().Message
        }
    }
    if ($State.OnSaved) { & $State.OnSaved $State.Saved $State.Problem }
    $State.Window.Close()
}
