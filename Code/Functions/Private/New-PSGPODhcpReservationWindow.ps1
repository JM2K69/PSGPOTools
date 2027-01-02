<#
    The window of a reservation of a scope, as New Reservation and the properties of a reservation
    in the DHCP console of Windows: its name, its IP address, the MAC address of its client, its
    description and the clients it answers (DHCP, BOOTP or both: Windows). From a lease (Add to
    Reservation), its address, client and name are those of the lease. OK checks the reservation,
    then adds or changes it on its server (Add-PSGPODhcpReservation, Set-PSGPODhcpReservation: the
    add-ons, the audit log); the window stays open with the reason when it is refused.
#>

function Get-PSGPODhcpReservationWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='New Reservation' Width='520' SizeToContent='Height' CanResize='False'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DhcpReservationWindow'>

$(Get-PSGPOWindowResourceXaml)

    <StackPanel Margin='20' Spacing='8'>
        <Grid ColumnDefinitions='Auto,*' Margin='0,0,0,8'>
            <PathIcon Grid.Column='0' Data='{StaticResource Icon.lock-closed}' Width='28' Height='28' Margin='0,0,12,0' VerticalAlignment='Center' Foreground='#CA5010'/>
            <StackPanel Grid.Column='1' Spacing='2'>
                <TextBlock Name='reservationTitleTextBlock' FontSize='18' FontWeight='SemiBold' Foreground='{DynamicResource TextBrush}' TextTrimming='CharacterEllipsis'/>
                <TextBlock Name='reservationScopeTextBlock' FontSize='12' TextWrapping='Wrap' Foreground='{DynamicResource SecondaryTextBrush}'/>
            </StackPanel>
        </Grid>
        <TextBlock Text='Reservation name:'/>
        <TextBox Name='reservationNameTextBox'/>
        <TextBlock Text='IP address:'/>
        <TextBox Name='reservationAddressTextBox'/>
        <TextBlock Text='MAC address:'/>
        <TextBox Name='reservationClientTextBox'/>
        <TextBlock Text='Description:'/>
        <TextBox Name='reservationDescriptionTextBox'/>
        <StackPanel Name='reservationTypePanel' Spacing='4'>
            <TextBlock Text='Supported types:'/>
            <StackPanel Orientation='Horizontal' Spacing='16'>
                <RadioButton Name='reservationBothRadio' GroupName='reservationType' Content='Both'/>
                <RadioButton Name='reservationDhcpRadio' GroupName='reservationType' Content='DHCP'/>
                <RadioButton Name='reservationBootpRadio' GroupName='reservationType' Content='BOOTP'/>
            </StackPanel>
        </StackPanel>
        <TextBlock Name='reservationErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C'/>
        <StackPanel Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,8,0,0'>
            <Button Name='reservationOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='reservationCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </StackPanel>
</Window>
"@
}

# The window of a reservation of $Scope, not shown: the console shows it owned by its window.
# $Reservation: its properties; else a new one, from $Lease when given. $OnSaved runs with the
# address of the reservation written.
function New-PSGPODhcpReservationWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope,
        [AllowNull()] [GPOToolsDhcpReservation]$Reservation,
        [AllowNull()] [GPOToolsDhcpLease]$Lease,
        [scriptblock]$OnSaved
    )

    $xaml = Get-PSGPODhcpReservationWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $server = Get-PSGPODhcpObjectServer -InputObject $Scope

    $state = @{ Window = $window; Ui = $ui; Scope = $Scope; Reservation = $Reservation; OnSaved = $OnSaved; Saved = $null }
    $window.Tag = $state

    $ui.reservationClientTextBox.Watermark = '00-15-5d-00-fa-10'
    $ui.reservationScopeTextBlock.Text = "$($server.Name) - $(Get-PSGPODhcpScopeHeader -Scope $Scope)"
    # The types of clients: the DHCP server of Windows only.
    $ui.reservationTypePanel.IsVisible = (Get-PSGPODhcpServerBehavior -DhcpServer $server) -eq 'Windows'
    $type = 'Dhcp'
    if ($Reservation) {
        $window.Title = Get-PSGPOText '{0} Properties' "[$($Reservation.IPAddress)] $($Reservation.Name)".TrimEnd()
        $ui.reservationTitleTextBlock.Text = "[$($Reservation.IPAddress)] $($Reservation.Name)".TrimEnd()
        $ui.reservationNameTextBox.Text = $Reservation.Name
        $ui.reservationAddressTextBox.Text = $Reservation.IPAddress
        $ui.reservationClientTextBox.Text = $Reservation.ClientId
        $ui.reservationDescriptionTextBox.Text = $Reservation.Description
        $type = $Reservation.Type
    } else {
        $window.Title = Get-PSGPOText 'New Reservation'
        $ui.reservationTitleTextBlock.Text = $window.Title
        if ($Lease) {
            $ui.reservationNameTextBox.Text = ("$($Lease.HostName)" -split '\.')[0]
            $ui.reservationAddressTextBox.Text = $Lease.IPAddress
            $ui.reservationClientTextBox.Text = $Lease.ClientId
        } else {
            # The network of the scope, its last part to type.
            $ui.reservationAddressTextBox.Text = ($Scope.ScopeId -replace '\.0$', '.')
        }
    }
    $ui.reservationBothRadio.IsChecked = $type -eq 'Both'
    $ui.reservationDhcpRadio.IsChecked = $type -eq 'Dhcp'
    $ui.reservationBootpRadio.IsChecked = $type -eq 'Bootp'
    if ($server.IsReadOnly -or $server.ReadOnlyParts -contains 'Reservations') {
        $ui.reservationOkButton.IsEnabled = $false
        $ui.reservationErrorTextBlock.Text = Get-PSGPOText 'The reservations of {0} are read here, not changed ({1}).' $server.Name $server.Source
    }
    $ui.reservationOkButton.Add_Click({ param($control) Invoke-PSGPODhcpReservationWindowOk -State ([Avalonia.Controls.TopLevel]::GetTopLevel($control).Tag) })
    $ui.reservationCancelButton.Add_Click({ param($control) [Avalonia.Controls.TopLevel]::GetTopLevel($control).Close() })
    $window.add_Opened({ param($opened) $null = $opened.Tag.Ui.reservationNameTextBox.Focus() })
    # The form as the domain wants it (Forms.json).
    $state.Form = Initialize-PSGPOForm -Name 'DhcpReservation' -Directory $server.Directory -Ui $ui -Action $(if ($Reservation) { 'Edit' } else { 'New' }) -Window $window -ErrorBlock $ui.reservationErrorTextBlock `
        -Keep @(if ($Lease -and -not $Reservation) { if ($ui.reservationNameTextBox.Text) { 'name' }; 'address'; 'macAddress' })
    $window
}

# OK: the reservation added or changed; a refusal said in the window.
function Invoke-PSGPODhcpReservationWindowOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.reservationErrorTextBlock.Text = ''
    $problem = Get-PSGPOFormProblem -Form $State.Form
    if ($problem) { $ui.reservationErrorTextBlock.Text = $problem; return }
    $values = @{
        IPAddress = "$($ui.reservationAddressTextBox.Text)".Trim(); ClientId = "$($ui.reservationClientTextBox.Text)".Trim()
        Name = "$($ui.reservationNameTextBox.Text)".Trim(); Description = "$($ui.reservationDescriptionTextBox.Text)".Trim()
        Type = $(if ($ui.reservationBothRadio.IsChecked) { 'Both' } elseif ($ui.reservationBootpRadio.IsChecked) { 'Bootp' } else { 'Dhcp' })
        ErrorAction = 'Stop'; Confirm = $false
    }
    try {
        if ($State.Reservation) { $null = Set-PSGPODhcpReservation -Reservation $State.Reservation @values }
        else { Add-PSGPODhcpReservation -Scope $State.Scope @values }
    } catch {
        $ui.reservationErrorTextBlock.Text = Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message
        Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The reservation $($values.IPAddress) is not saved." -ErrorRecord $_
        return
    }
    $State.Saved = $values.IPAddress
    if ($State.OnSaved) { & $State.OnSaved $values }
    $State.Window.Close()
}
