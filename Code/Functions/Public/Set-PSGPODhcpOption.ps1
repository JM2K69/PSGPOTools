function Set-PSGPODhcpOption {
    <#
    .SYNOPSIS
        Sets an option a DHCP server gives its clients: of the server, of a scope, of a
        reservation, of a policy; for the clients of a user or vendor class (Windows).
    .DESCRIPTION
        The values are checked as the server defines the option (addresses for Router or DNS
        Servers, a number for a number, true or false, bytes in hexadecimal, the fields of a
        record), the change asked to the add-ons of the domain, written to the server and to the
        audit log. The values given replace those the option had there. Windows: the option must be
        defined on the server (the standard options are; Add-PSGPODhcpOptionDefinition defines
        others). Kea: the configuration written (config-write); the options of a policy are those
        of its client class. The lease duration is changed with Set-PSGPODhcpScope -LeaseDuration,
        that of a policy with Set-PSGPODhcpPolicy -LeaseDuration.
        ISC dhcpd: its options are those of dhcpd.conf, changed in the file.
    .PARAMETER DhcpServer
        An option of the server, for every scope (Get-PSGPODhcpServer).
    .PARAMETER Scope
        An option of a scope (Get-PSGPODhcpScope).
    .PARAMETER Reservation
        An option of a reservation (Get-PSGPODhcpReservation).
    .PARAMETER Policy
        An option of a policy, given to the clients its conditions choose (Get-PSGPODhcpPolicy).
    .PARAMETER OptionId
        The code of the option: 3 (Router), 6 (DNS Servers), 15 (DNS Domain Name), 42 (NTP
        Servers)...
    .PARAMETER Value
        Its values: several addresses for the options that take a list; the fields of a record
        separated by commas.
    .PARAMETER VendorClass
        Windows: an option of this vendor class (Microsoft Windows 2000 Options...), given to its
        clients.
    .PARAMETER UserClass
        Windows: given only to the clients of this user class.
    .PARAMETER PassThru
        Gives the option set.
    .EXAMPLE
        $scope | Set-PSGPODhcpOption -OptionId 6 -Value 10.0.0.10, 10.0.0.11
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Set-PSGPODhcpOption -OptionId 15 -Value corp.contoso.com
    .EXAMPLE
        $scope | Get-PSGPODhcpPolicy -Name Phones | Set-PSGPODhcpOption -OptionId 66 -Value tftp.contoso.com
    .EXAMPLE
        $server | Set-PSGPODhcpOption -OptionId 1 -Value 1 -VendorClass 'Microsoft Windows 2000 Options'
    .OUTPUTS
        GPOToolsDhcpOption
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodhcpoption/
    .LINK
        Remove-PSGPODhcpOption
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Server')]
    [OutputType([GPOToolsDhcpOption])]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Server')]
        [GPOToolsDhcpServer]$DhcpServer,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Scope')]
        [GPOToolsDhcpScope]$Scope,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Reservation')]
        [GPOToolsDhcpReservation]$Reservation,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Policy')]
        [GPOToolsDhcpPolicy]$Policy,

        [Parameter(Mandatory, Position = 0)]
        [ValidateRange(1, 254)]
        [int]$OptionId,

        [Parameter(Mandatory, Position = 1)]
        [string[]]$Value,

        [string]$VendorClass,

        [string]$UserClass,

        [switch]$PassThru
    )

    process {
        try {
            $option = [GPOToolsDhcpOption]::new()
            $option.OptionId = $OptionId
            $option.VendorClass = "$VendorClass".Trim()
            $option.UserClass = "$UserClass".Trim()
            $found = $null
            switch ($PSCmdlet.ParameterSetName) {
                'Server' { $server = $DhcpServer; $option.Level = 'Server'; $target = $server.Name }
                'Scope' {
                    $server = Get-PSGPODhcpObjectServer -InputObject $Scope
                    $found = Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Scope.ScopeId
                    $option.Level = 'Scope'; $option.ScopeId = $found.ScopeId; $target = "$($server.Name) $($found.ScopeId)"
                }
                'Reservation' {
                    $server = Get-PSGPODhcpObjectServer -InputObject $Reservation
                    $found = Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Reservation.ScopeId
                    $option.Level = 'Reservation'; $option.ScopeId = $found.ScopeId; $option.ReservationAddress = $Reservation.IPAddress; $target = "$($server.Name) $($Reservation.IPAddress)"
                }
                'Policy' {
                    $server = Get-PSGPODhcpObjectServer -InputObject $Policy
                    $option.PolicyName = $Policy.Name
                    if ($Policy.ScopeId) {
                        $found = Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Policy.ScopeId
                        $option.Level = 'Scope'; $option.ScopeId = $found.ScopeId; $target = "$($server.Name) $($found.ScopeId) $($Policy.Name)"
                    } else { $option.Level = 'Server'; $target = "$($server.Name) $($Policy.Name)" }
                }
            }
            if ($OptionId -eq 51 -and $option.PolicyName) { throw 'The lease duration is a property of the policy: Set-PSGPODhcpPolicy -LeaseDuration.' }
            if ($OptionId -eq 51 -and $option.Level -ne 'Server') { throw 'The lease duration is a property of the scope: Set-PSGPODhcpScope -LeaseDuration.' }
            $definition = Get-PSGPODhcpServerOptionCheck -DhcpServer $server -OptionId $OptionId -VendorClass $option.VendorClass
            $values = if ($definition.Known) { ConvertTo-PSGPODhcpOptionValue -Definition $definition -Value $Value } else { [string[]]@($Value | ForEach-Object { "$_".Trim() } | Where-Object { $_ }) }
            if (-not @($values).Count) { throw "The option $OptionId needs a value." }
            $option.Name = $definition.Name
            $option.Type = $definition.Type
            $option.Value = [string[]]$values
            if (-not $PSCmdlet.ShouldProcess($target, "Set the option $OptionId ($($definition.Name)) to $($values -join ', ')")) { return }
            $server.SetOption($found, $option, $false)
            if ($PassThru) {
                @($server.ReadOptions($found, $option.ReservationAddress) | Where-Object { $_.OptionId -eq $OptionId -and "$($_.PolicyName)" -eq "$($option.PolicyName)" -and "$($_.VendorClass)" -eq "$($option.VendorClass)" -and "$($_.UserClass)" -eq "$($option.UserClass)" })
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDhcpOption', 'WriteError', $null))
        }
    }
}
