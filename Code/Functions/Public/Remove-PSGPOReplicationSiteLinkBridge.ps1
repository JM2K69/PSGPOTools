function Remove-PSGPOReplicationSiteLinkBridge {
    <#
    .SYNOPSIS
        Deletes a site link bridge.
    .DESCRIPTION
        The bridge is deleted; its site links are kept.

        The change is asked first to the add-ons, then written to the audit log
        (RemoveReplicationSiteLinkBridge). -WhatIf says what would be done. It reaches the other
        domain controllers by the replication of the configuration partition. -Confirm is asked by
        default.
    .PARAMETER Identity
        The site link bridge: its name, its distinguished name, or one of
        Get-PSGPOReplicationSiteLinkBridge, piped.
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
        Remove-PSGPOReplicationSiteLinkBridge -Identity Paris-Lyon -Confirm:$false
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgporeplicationsitelinkbridge/
    .LINK
        New-PSGPOReplicationSiteLinkBridge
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
            $what = 'Delete the site link bridge'
            $plan = Get-PSGPORemoveReplicationSiteLinkBridgePlan -SiteLinkBridge (Resolve-PSGPOReplicationItem -Topology $topology -Kind SiteLinkBridge -Identity $Identity)
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) { Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveReplicationSiteLinkBridge', 'WriteError', $null))
        }
    }
}
