<#
    The window of a scope of a DHCP server, as New Scope and the properties of a scope in the DHCP
    console of Windows: its name and description, the range of addresses it gives (its network and
    mask from the start address and the length, for a new scope; not changed once made), the
    addresses excluded, its lease duration and its state (Windows and the servers in memory; the
    scopes of Kea and ISC dhcpd are always active). OK checks the scope, then makes or changes it on
    its server (New-PSGPODhcpScope, Set-PSGPODhcpScope: the add-ons, the audit log); the window
    stays open with the reason when it is refused.
#>

function Get-PSGPODhcpScopeWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Scope' Width='560' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpScopeWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.folder}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#E8A93A'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='scopeTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='scopeServerTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TextBlock Text='Name:'/>
        <TextBox Name='scopeNameTextBox'/>
        <TextBlock Text='Description:'/>
        <TextBox Name='scopeDescriptionTextBox'/>
        <Grid ColumnDefinitions='*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Start IP address:'/>
                <TextBox Name='scopeStartTextBox'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='End IP address:'/>
                <TextBox Name='scopeEndTextBox'/>
            </StackPanel>
        </Grid>
        <Grid ColumnDefinitions='*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Length:'/>
                <NumericUpDown Name='scopeLengthUpDown' Minimum='8' Maximum='30' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Subnet mask:'/>
                <TextBox Name='scopeMaskTextBox' IsReadOnly='True' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TextBlock Name='scopeNetworkTextBlock' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
        <TextBlock Text='Excluded addresses (one range a line: 192.168.250.150 - 192.168.250.159):'/>
        <TextBox Name='scopeExclusionTextBox' AcceptsReturn='True' TextWrapping='Wrap' Height='72'/>
        <TextBlock Text='Lease duration for DHCP clients:'/>
        <Grid ColumnDefinitions='*,12,*,12,*'>
            <StackPanel Grid.Column='0' Spacing='4'>
                <TextBlock Text='Days:' FontSize='12'/>
                <NumericUpDown Name='scopeDaysUpDown' Minimum='0' Maximum='999' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='2' Spacing='4'>
                <TextBlock Text='Hours:' FontSize='12'/>
                <NumericUpDown Name='scopeHoursUpDown' Minimum='0' Maximum='23' Increment='1' FormatString='0'/>
            </StackPanel>
            <StackPanel Grid.Column='4' Spacing='4'>
                <TextBlock Text='Minutes:' FontSize='12'/>
                <NumericUpDown Name='scopeMinutesUpDown' Minimum='0' Maximum='59' Increment='1' FormatString='0'/>
            </StackPanel>
        </Grid>
        <CheckBox Name='scopeActiveCheckBox' Content='Activate this scope'/>
        <TextBlock Name='scopeErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='scopeOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='scopeCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of a scope, not shown: the console shows it owned by its window. $Scope: its
# properties; else a new scope of $DhcpServer. $OnSaved runs with the scope written.
function New-PSGPODhcpScopeWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer,
        [AllowNull()] [GPOToolsDhcpScope]$Scope,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODhcpScopeWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml

    # The state of the window in its Tag: the handlers find it from the control they are called by.
    $state = @{ Window = $window; Ui = $ui; DhcpServer = $DhcpServer; Scope = $Scope; OnSaved = $OnSaved; Saved = $null }
    $window.Tag = $state

    # Examples of addresses, the same in every language.
    $ui.scopeStartTextBox.Watermark = '192.168.250.100'
    $ui.scopeEndTextBox.Watermark = '192.168.250.200'
    $ui.scopeServerTextBlock.Text = "$(Get-PSGPODhcpServerKindText -DhcpServer $DhcpServer) $($DhcpServer.Name)"
    # Only the DHCP server of Windows (and the one in memory) has inactive scopes.
    $states = (Get-PSGPODhcpServerBehavior -DhcpServer $DhcpServer) -eq 'Windows'
    $ui.scopeActiveCheckBox.IsVisible = $states
    if ($Scope) {
        $window.Title = Get-PSGPOText '{0} Properties' (Get-PSGPODhcpScopeHeader -Scope $Scope)
        $ui.scopeTitleTextBlock.Text = Get-PSGPODhcpScopeHeader -Scope $Scope
        $ui.scopeNameTextBox.Text = $Scope.Name
        $ui.scopeDescriptionTextBox.Text = $Scope.Description
        $ui.scopeStartTextBox.Text = $Scope.StartRange
        $ui.scopeEndTextBox.Text = $Scope.EndRange
        $ui.scopeLengthUpDown.Value = [decimal]$Scope.PrefixLength
        # The network and its mask are those of the scope: another scope for another network.
        $ui.scopeLengthUpDown.IsEnabled = $false
        $ui.scopeExclusionTextBox.Text = @($Scope.Exclusions | ForEach-Object { "$_" }) -join [Environment]::NewLine
        $ui.scopeDaysUpDown.Value = [decimal]$Scope.LeaseDuration.Days
        $ui.scopeHoursUpDown.Value = [decimal]$Scope.LeaseDuration.Hours
        $ui.scopeMinutesUpDown.Value = [decimal]$Scope.LeaseDuration.Minutes
        $ui.scopeActiveCheckBox.IsChecked = $Scope.State -ne 'Inactive'
    } else {
        $window.Title = Get-PSGPOText 'New Scope'
        $ui.scopeTitleTextBlock.Text = $window.Title
        $ui.scopeLengthUpDown.Value = [decimal]24
        $ui.scopeDaysUpDown.Value = [decimal]8
        $ui.scopeHoursUpDown.Value = [decimal]0
        $ui.scopeMinutesUpDown.Value = [decimal]0
        $ui.scopeActiveCheckBox.IsChecked = $true
    }
    $ui.scopeActiveCheckBox.Content = Get-PSGPOText $(if ($Scope) { 'Active: the scope gives addresses' } else { 'Activate this scope now' })
    Update-PSGPODhcpScopeWindowNetwork -State $state
    if ($DhcpServer.IsReadOnly -or $DhcpServer.ReadOnlyParts -contains 'Scopes') {
        $ui.scopeOkButton.IsEnabled = $false
        $ui.scopeErrorTextBlock.Text = Get-PSGPOText 'The scopes of {0} are read here, not changed ({1}).' $DhcpServer.Name $DhcpServer.Source
    }
    foreach ($box in $ui.scopeStartTextBox, $ui.scopeLengthUpDown) {
        $box.add_PropertyChanged({
                param($control, $e)
                if ($e.Property.Name -in 'Text', 'Value') { Update-PSGPODhcpScopeWindowNetwork -State (Get-PSGPOWindowState -Control $control) }
            })
    }
    $ui.scopeOkButton.Add_Click({ param($control) Invoke-PSGPODhcpScopeWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.scopeCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.scopeNameTextBox.Focus() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DhcpScope' -Directory $DhcpServer.Directory -Ui $ui -Action $(if ($Scope) { 'Edit' } else { 'New' }) -Window $window -ErrorBlock $ui.scopeErrorTextBlock
    $window
}

# The mask of the length, and the network of the start address with it.
function Update-PSGPODhcpScopeWindowNetwork {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $length = if ($null -ne $ui.scopeLengthUpDown.Value) { [int]$ui.scopeLengthUpDown.Value } else { 24 }
    $mask = Get-PSGPODhcpSubnetMask -PrefixLength $length
    $ui.scopeMaskTextBox.Text = $mask
    $network = Get-PSGPODhcpScopeWindowNetwork -Start "$($ui.scopeStartTextBox.Text)" -Mask $mask
    $ui.scopeNetworkTextBlock.Text = if ($State.Scope) { Get-PSGPOText 'Network: {0}/{1}' $State.Scope.ScopeId $State.Scope.PrefixLength }
    elseif ($network) { Get-PSGPOText 'Network: {0}/{1}' $network $length } else { '' }
}

# The network of an address with a mask; $null when it is no address.
function Get-PSGPODhcpScopeWindowNetwork {
    [CmdletBinding()]
    [OutputType([string])]
    param([string]$Start, [string]$Mask)

    $number = ConvertTo-PSGPODhcpAddressNumber -Address $Start.Trim()
    if ($null -eq $number) { return $null }
    ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]($number -band (ConvertTo-PSGPODhcpAddressNumber -Address $Mask)))
}

# OK: the scope made or changed on its server; a refusal said in the window.
function Invoke-PSGPODhcpScopeWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.scopeErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.scopeErrorTextBlock.Text = $problem; return }
    $number = { param($UpDown) if ($null -ne $UpDown.Value) { [int]$UpDown.Value } else { 0 } }
    $lease = [timespan]::new((& $number $ui.scopeDaysUpDown), (& $number $ui.scopeHoursUpDown), (& $number $ui.scopeMinutesUpDown), 0)
    $exclusions = [string[]]@("$($ui.scopeExclusionTextBox.Text)" -split '\r?\n' | ForEach-Object { ($_ -replace '\s', '') } | Where-Object { $_ })
    $common = @{
        Name = "$($ui.scopeNameTextBox.Text)".Trim(); Description = "$($ui.scopeDescriptionTextBox.Text)".Trim()
        StartRange = "$($ui.scopeStartTextBox.Text)".Trim(); EndRange = "$($ui.scopeEndTextBox.Text)".Trim()
        Exclusion = $exclusions; LeaseDuration = $lease; ErrorAction = 'Stop'; Confirm = $false
    }
    $active = [bool]$ui.scopeActiveCheckBox.IsChecked -or -not $ui.scopeActiveCheckBox.IsVisible
    try {
        if ($State.Scope) {
            if ($ui.scopeActiveCheckBox.IsVisible) { $common.State = if ($active) { 'Active' } else { 'Inactive' } }
            $State.Saved = Set-PSGPODhcpScope -Scope $State.Scope @common -PassThru
        } else {
            if (-not $common.Name) { throw (Get-PSGPOText 'The name of the scope is required.') }
            $length = & $number $ui.scopeLengthUpDown
            $network = Get-PSGPODhcpScopeWindowNetwork -Start $common.StartRange -Mask (Get-PSGPODhcpSubnetMask -PrefixLength $length)
            if (-not $network) { throw (Get-PSGPOText 'The start and end addresses of the range are required.') }
            $State.Saved = New-PSGPODhcpScope -DhcpServer $State.DhcpServer -ScopeId $network -PrefixLength $length @common -Inactive:(-not $active)
        }
    } catch {
        $ui.scopeErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The scope of $($State.DhcpServer.Name) is not saved." -ErrorRecord $_
        return
    }
    if ($State.OnSaved) { & $State.OnSaved $State.Saved }
    $State.Window.Close()
}
