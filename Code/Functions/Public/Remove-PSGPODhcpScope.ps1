function Remove-PSGPODhcpScope {
    <#
    .SYNOPSIS
        Deletes a scope of a DHCP server, with its reservations, leases and options.
    .DESCRIPTION
        The deletion is asked to the add-ons of the domain, then made on the server and written to
        the audit log. Windows deletes the scope even when clients hold leases in it (they keep
        their address until it ends, then ask another server). Kea: the subnet is taken out of its
        configuration, written (config-write).
    .PARAMETER Scope
        The scope (Get-PSGPODhcpScope).
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope 192.168.250.0 | Remove-PSGPODhcpScope -WhatIf
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpodhcpscope/
    .LINK
        New-PSGPODhcpScope
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpScope]$Scope
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Scope
            $found = Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Scope.ScopeId
            if (-not $PSCmdlet.ShouldProcess("$($server.Name) $($found.ScopeId) $($found.Name)".TrimEnd(), 'Delete the scope with its reservations and leases')) { return }
            $server.RemoveScope($found)
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveDhcpScope', 'WriteError', $Scope))
        }
    }
}
