<#
    The window of an option of a DHCP server, of a scope, of a reservation or of a policy, as
    Configure Options of the DHCP console of Windows: the vendor class (the standard options, or
    those a vendor class defines), the user class (Windows), the option among those the server
    defines (Router, DNS Servers, DNS Domain Name... and those of its administrator), the type of
    its value and its values, one per line. The options set there are shown with their values; the
    lease (option 51) is the lease duration of the scope or of the policy, not an option here. OK
    writes the option (Set-PSGPODhcpOption: the add-ons, the audit log); the window stays open with
    the reason when it is refused.
#>

function Get-PSGPODhcpOptionWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Configure Options' Width='560' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpOptionWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.settings}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#0078D4'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='optionTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='optionLevelTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <Grid Name='optionClassPanel' ColumnDefinitions='*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4' Name='optionVendorPanel'>
                <TextBlock Text='Vendor class:'/>
                <ComboBox Name='optionVendorComboBox' HorizontalAlignment='Stretch'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4' Name='optionUserPanel'>
                <TextBlock Text='User class:'/>
                <ComboBox Name='optionUserComboBox' HorizontalAlignment='Stretch'/>
            </StackPanel>
        </Grid>
        <TextBlock Text='Option:'/>
        <ComboBox Name='optionComboBox' HorizontalAlignment='Stretch' MaxDropDownHeight='360'/>
        <TextBlock Name='optionTypeTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Text='Values (one per line):'/>
        <TextBox Name='optionValueTextBox' AcceptsReturn='True' TextWrapping='NoWrap' Height='110'/>
        <TextBlock Name='optionErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='optionOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='optionCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The type of the value of an option, in words: of a definition of the server or of the catalog.
function Get-PSGPODhcpOptionTypeText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [object]$Definition)

    $type = switch ($Definition.Type) {
        'IPv4Address' { Get-PSGPOText 'IP address' }
        'IPv6Address' { Get-PSGPOText 'IPv6 address' }
        'String' { Get-PSGPOText 'Text' }
        'Fqdn' { Get-PSGPOText 'DNS name' }
        'Boolean' { Get-PSGPOText 'True or false' }
        { $_ -in 'Binary', 'Encapsulated' } { Get-PSGPOText 'Bytes in hexadecimal' }
        'Record' { Get-PSGPOText 'Fields separated by commas' }
        'UInt8' { Get-PSGPOText 'Number from 0 to 255' }
        'UInt16' { Get-PSGPOText 'Number from 0 to 65535' }
        default { Get-PSGPOText 'Number' }
    }
    if ($Definition.Multiple) { Get-PSGPOText '{0}, one or more' $type } else { $type }
}

# The window of the options of a level: $Policy, $Scope (and $Reservation) or the server. $Option:
# its properties; else the first option the level has not. $Current: the options set at the level
# (those of its policies too), shown when one is chosen. $OnSaved runs with the option written.
function New-PSGPODhcpOptionWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer,
        [AllowNull()] [GPOToolsDhcpScope]$Scope,
        [AllowNull()] [GPOToolsDhcpReservation]$Reservation,
        [AllowNull()] [GPOToolsDhcpPolicy]$Policy,
        [AllowNull()] [GPOToolsDhcpOption]$Option,
        [AllowEmptyCollection()] [GPOToolsDhcpOption[]]$Current = @(),
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODhcpOptionWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    # The options the server defines but the lease, and the one shown; the vendor classes that
    # define options; the user classes (Windows, not for a policy).
    $definitions = [System.Collections.Generic.List[GPOToolsDhcpOptionDefinition]]::new()
    foreach ($each in @($DhcpServer.ReadOptionDefinitions())) { if ($each.OptionId -ne 51 -or $each.VendorClass) { $definitions.Add($each) } }
    if ($Option -and -not @($definitions | Where-Object { $_.OptionId -eq $Option.OptionId -and "$($_.VendorClass)" -eq "$($Option.VendorClass)" }).Count) {
        $definitions.Add([GPOToolsDhcpOptionDefinition]@{ OptionId = $Option.OptionId; Name = $Option.Name; Type = $Option.Type; Multiple = $true; VendorClass = $Option.VendorClass })
    }
    $vendors = [System.Collections.Generic.List[string]]::new()
    $vendors.Add('')
    foreach ($each in $definitions) { if ($each.VendorClass -and -not $vendors.Contains($each.VendorClass)) { $vendors.Add($each.VendorClass) } }
    $users = [System.Collections.Generic.List[string]]::new()
    $users.Add('')
    if (-not $Policy -and (Get-PSGPODhcpServerBehavior -DhcpServer $DhcpServer) -eq 'Windows') {
        foreach ($each in @($DhcpServer.ReadClasses())) { if ($each.Type -eq 'User') { $users.Add($each.Name) } }
    }
    if ($Option -and $Option.UserClass -and -not $users.Contains($Option.UserClass)) { $users.Add($Option.UserClass) }
    # The values set: those of the policy, else those given to every client; by vendor class, user
    # class and code.
    $values = @{}
    foreach ($each in $Current) {
        if ("$($each.PolicyName)" -ne "$(if ($Policy) { $Policy.Name })") { continue }
        $values["$($each.VendorClass)|$($each.UserClass)|$($each.OptionId)"] = @($each.Value)
    }

    $state = @{
        Window = $window; Ui = $ui; DhcpServer = $DhcpServer; Scope = $Scope; Reservation = $Reservation; Policy = $Policy; Option = $Option
        Definitions = $definitions; Shown = @(); Vendors = $vendors; Users = $users; Values = $values; OnSaved = $OnSaved; Saved = $null; Filling = $false
    }
    $window.Tag = $state

    $ui.optionLevelTextBlock.Text = if ($Policy -and $Scope) { Get-PSGPOText 'Policy {0} of {1}' $Policy.Name (Get-PSGPODhcpScopeHeader -Scope $Scope) }
    elseif ($Policy) { Get-PSGPOText 'Policy {0} of the server {1}' $Policy.Name $DhcpServer.Name }
    elseif ($Reservation) { Get-PSGPOText 'Reservation {0} of {1}' "[$($Reservation.IPAddress)] $($Reservation.Name)".TrimEnd() (Get-PSGPODhcpScopeHeader -Scope $Scope) }
    elseif ($Scope) { "$($DhcpServer.Name) - $(Get-PSGPODhcpScopeHeader -Scope $Scope)" }
    else { Get-PSGPOText 'Server options of {0}' $DhcpServer.Name }
    $ui.optionVendorComboBox.ItemsSource = @(foreach ($each in $vendors) { if ($each) { $each } else { Get-PSGPOText 'DHCP Standard Options' } })
    # Their names for Forms.json, the same in every language.
    $ui.optionVendorComboBox.Tag = [string[]]@(foreach ($each in $vendors) { if ($each) { $each } else { 'DHCP Standard Options' } })
    $ui.optionUserComboBox.ItemsSource = @(foreach ($each in $users) { if ($each) { $each } else { Get-PSGPOText 'Default User Class' } })
    $ui.optionUserComboBox.Tag = [string[]]@(foreach ($each in $users) { if ($each) { $each } else { 'Default User Class' } })
    $ui.optionVendorPanel.IsVisible = $vendors.Count -gt 1
    $ui.optionUserPanel.IsVisible = $users.Count -gt 1
    $ui.optionClassPanel.IsVisible = $vendors.Count -gt 1 -or $users.Count -gt 1
    $ui.optionVendorComboBox.SelectedIndex = if ($Option) { [Math]::Max(0, $vendors.IndexOf("$($Option.VendorClass)")) } else { 0 }
    $ui.optionUserComboBox.SelectedIndex = if ($Option) { [Math]::Max(0, $users.IndexOf("$($Option.UserClass)")) } else { 0 }
    $ui.optionVendorComboBox.IsEnabled = $ui.optionUserComboBox.IsEnabled = $ui.optionComboBox.IsEnabled = -not $Option
    $window.Title = if ($Option) { Get-PSGPOText '{0} Properties' ('{0:000} {1}' -f $Option.OptionId, (Get-PSGPOText $Option.Name)) } else { Get-PSGPOText 'Configure Options' }
    $ui.optionTitleTextBlock.Text = $window.Title
    Update-PSGPODhcpOptionWindowList -State $state
    $ui.optionVendorComboBox.add_SelectionChanged({ param($control) Update-PSGPODhcpOptionWindowList -State (Get-PSGPOWindowState -Control $control) })
    $ui.optionUserComboBox.add_SelectionChanged({ param($control) Update-PSGPODhcpOptionWindowChoice -State (Get-PSGPOWindowState -Control $control) })
    $ui.optionComboBox.add_SelectionChanged({ param($control) Update-PSGPODhcpOptionWindowChoice -State (Get-PSGPOWindowState -Control $control) })
    if ($DhcpServer.IsReadOnly -or $DhcpServer.ReadOnlyParts -contains 'Options') {
        $ui.optionOkButton.IsEnabled = $false
        $ui.optionErrorTextBlock.Text = Get-PSGPOText 'The options of {0} are read here, not changed ({1}).' $DhcpServer.Name $DhcpServer.Source
    }
    $ui.optionOkButton.Add_Click({ param($control) Invoke-PSGPODhcpOptionWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.optionCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.optionValueTextBox.Focus() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DhcpOption' -Directory $DhcpServer.Directory -Ui $ui -Action $(if ($Option) { 'Edit' } else { 'New' }) -Window $window -ErrorBlock $ui.optionErrorTextBlock
    $window
}

# The vendor class chosen: the options it defines in the list, the one of the properties or the
# first one not set chosen.
function Update-PSGPODhcpOptionWindowList {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The controls of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $vendor = $State.Vendors[[Math]::Max(0, $ui.optionVendorComboBox.SelectedIndex)]
    $user = $State.Users[[Math]::Max(0, $ui.optionUserComboBox.SelectedIndex)]
    $State.Shown = @($State.Definitions | Where-Object { "$($_.VendorClass)" -eq $vendor })
    $State.Filling = $true
    try {
        $ui.optionComboBox.Tag = [string[]]@(foreach ($each in $State.Shown) { '{0:000} {1}' -f $each.OptionId, $each.Name })
        $ui.optionComboBox.ItemsSource = @(foreach ($each in $State.Shown) { '{0:000} {1}' -f $each.OptionId, (Get-PSGPOText $each.Name) })
        $ids = @($State.Shown | ForEach-Object { $_.OptionId })
        $index = if ($State.Option) { [Math]::Max(0, [array]::IndexOf($ids, $State.Option.OptionId)) }
        else {
            $free = @($State.Shown | Where-Object { -not $State.Values.ContainsKey("$vendor|$user|$($_.OptionId)") })
            if ($free.Count) { [array]::IndexOf($State.Shown, $free[0]) } else { 0 }
        }
        $ui.optionComboBox.SelectedIndex = if ($State.Shown.Count) { $index } else { -1 }
    } finally { $State.Filling = $false }
    Reset-PSGPOFormChoice -Form $State.Form -Name 'option'
    Update-PSGPODhcpOptionWindowChoice -State $State
}

# The option chosen: the type of its value, and its values at the level when it has some.
function Update-PSGPODhcpOptionWindowChoice {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The controls of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State)

    if ($State.Filling) { return }
    $ui = $State.Ui
    $ui.optionErrorTextBlock.Text = ''
    if (-not $State.Shown.Count -or $ui.optionComboBox.SelectedIndex -lt 0) {
        $ui.optionTypeTextBlock.Text = ''
        $ui.optionValueTextBox.Text = ''
        return
    }
    $definition = $State.Shown[$ui.optionComboBox.SelectedIndex]
    $user = $State.Users[[Math]::Max(0, $ui.optionUserComboBox.SelectedIndex)]
    $key = "$($definition.VendorClass)|$user|$($definition.OptionId)"
    $ui.optionTypeTextBlock.Text = Get-PSGPOText 'Value: {0}' (Get-PSGPODhcpOptionTypeText -Definition $definition)
    $ui.optionValueTextBox.Text = if ($State.Values.ContainsKey($key)) { @($State.Values[$key]) -join [Environment]::NewLine } else { '' }
}

# OK: the option written at its level; a refusal said in the window.
function Invoke-PSGPODhcpOptionWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.optionErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.optionErrorTextBlock.Text = $problem; return }
    if (-not $State.Shown.Count -or $ui.optionComboBox.SelectedIndex -lt 0) { $ui.optionErrorTextBlock.Text = Get-PSGPOText 'Choose an option.'; return }
    $definition = $State.Shown[$ui.optionComboBox.SelectedIndex]
    $user = $State.Users[[Math]::Max(0, $ui.optionUserComboBox.SelectedIndex)]
    # A record (Kea) is one value of fields separated by commas: a line each.
    $split = if ($definition.Type -eq 'Record') { '[\r\n;]+' } else { '[\r\n,;]+' }
    $values = @("$($ui.optionValueTextBox.Text)" -split $split | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (-not $values.Count) { $ui.optionErrorTextBlock.Text = Get-PSGPOText 'Give a value to the option.'; return }
    $level = if ($State.Policy) { @{ Policy = $State.Policy } } elseif ($State.Reservation) { @{ Reservation = $State.Reservation } } elseif ($State.Scope) { @{ Scope = $State.Scope } } else { @{ DhcpServer = $State.DhcpServer } }
    if ($definition.VendorClass) { $level.VendorClass = $definition.VendorClass }
    if ($user) { $level.UserClass = $user }
    try {
        $saved = Set-PSGPODhcpOption @level -OptionId $definition.OptionId -Value $values -PassThru -ErrorAction Stop -Confirm:$false
    } catch {
        $ui.optionErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The option $($definition.OptionId) is not saved." -ErrorRecord $_
        return
    }
    $State.Saved = $saved
    if ($State.OnSaved) { & $State.OnSaved $saved }
    $State.Window.Close()
}
