function Remove-PSGPOReplicationSubnet {
    <#
    .SYNOPSIS
        Deletes a subnet of the forest.
    .DESCRIPTION
        The subnet is deleted: the computers of its addresses no longer belong to its site.

        The change is asked first to the add-ons, then written to the audit log
        (RemoveReplicationSubnet). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition. -Confirm is asked by default.
    .PARAMETER Identity
        The subnet: its name, its distinguished name, or one of Get-PSGPOReplicationSubnet, piped.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the forest from and write to: its DNS name. By default, the
        domain of the computer.
    .PARAMETER Credential
        Account to write with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Remove-PSGPOReplicationSubnet -Identity 10.0.9.0/24 -Confirm:$false
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgporeplicationsubnet/
    .LINK
        New-PSGPOReplicationSubnet
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin { $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters }
    process {
        try {
            $topology = $Directory.ReadReplicationTopology()
            $what = 'Delete the subnet'
            $plan = Get-PSGPORemoveReplicationSubnetPlan -Subnet (Resolve-PSGPOReplicationItem -Topology $topology -Kind Subnet -Identity $Identity)
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) { Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveReplicationSubnet', 'WriteError', $null))
        }
    }
}
