function Remove-PSGPODhcpLease {
    <#
    .SYNOPSIS
        Deletes a lease of a scope: the server may give its address to another client.
    .DESCRIPTION
        The deletion is asked to the add-ons of the domain, then made on the server and written to
        the audit log. The client still uses the address until it asks the server again; a
        reservation stays (delete it with Remove-PSGPODhcpReservation). Kea: lease4-del (hook
        lease_cmds). ISC dhcpd: the lease freed over OMAPI.
    .PARAMETER Lease
        The lease (Get-PSGPODhcpLease).
    .EXAMPLE
        $scope | Get-PSGPODhcpLease -State Declined | Remove-PSGPODhcpLease
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpodhcplease/
    .LINK
        Get-PSGPODhcpLease
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpLease]$Lease
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Lease
            if ($Lease.State -eq 'Reserved') { throw "$($Lease.IPAddress) is a reservation no client holds: delete the reservation (Remove-PSGPODhcpReservation)." }
            $scope = Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Lease.ScopeId
            if (-not $PSCmdlet.ShouldProcess("$($server.Name) $($Lease.IPAddress) $($Lease.HostName)".TrimEnd(), 'Delete the lease')) { return }
            $server.RemoveLease($scope, $Lease)
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveDhcpLease', 'WriteError', $Lease))
        }
    }
}
