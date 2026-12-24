function Get-PSGPODhcpLease {
    <#
    .SYNOPSIS
        The leases of a scope: the addresses a DHCP server gave, to which client, until when.
    .DESCRIPTION
        The leases read from the server, by their address: the MAC address and the host name of
        the client, the state (Active, Expired, Declined: a client found the address in use), when
        it ends; and the reservations no client holds yet (Reserved), as the DHCP console of Windows
        lists them. Kea: with its hook lease_cmds. ISC dhcpd: dhcpd.leases, the last record of an
        address.
    .PARAMETER Scope
        The scope (Get-PSGPODhcpScope).
    .PARAMETER State
        Only the leases in these states: Active, Expired, Declined, Reserved.
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope | Get-PSGPODhcpLease -State Active
    .OUTPUTS
        GPOToolsDhcpLease
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodhcplease/
    .LINK
        Remove-PSGPODhcpLease
    .LINK
        Add-PSGPODhcpReservation
    #>
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpLease])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpScope]$Scope,

        [ValidateSet('Active', 'Expired', 'Declined', 'Reserved')]
        [string[]]$State
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Scope
            foreach ($lease in $server.ReadLeases($Scope)) {
                if ($State -and $lease.State -notin $State) { continue }
                $lease
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetDhcpLease', 'ReadError', $Scope))
        }
    }
}
