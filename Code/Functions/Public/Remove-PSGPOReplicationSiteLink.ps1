function Remove-PSGPOReplicationSiteLink {
    <#
    .SYNOPSIS
        Deletes a site link.
    .DESCRIPTION
        The site link is taken out of its bridges, then deleted: its sites no longer replicate
        through it (a site in no site link no longer replicates with the others).

        The change is asked first to the add-ons, then written to the audit log
        (RemoveReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition. -Confirm is asked by default.
    .PARAMETER Identity
        The site link: its name, its distinguished name, or one of Get-PSGPOReplicationSiteLink,
        piped.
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
        Remove-PSGPOReplicationSiteLink -Identity Paris-Lyon -Confirm:$false
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgporeplicationsitelink/
    .LINK
        New-PSGPOReplicationSiteLink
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
            $what = 'Delete the site link, out of its bridges'
            $plan = Get-PSGPORemoveReplicationSiteLinkPlan -Topology $topology -SiteLink (Resolve-PSGPOReplicationItem -Topology $topology -Kind SiteLink -Identity $Identity)
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) { Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveReplicationSiteLink', 'WriteError', $null))
        }
    }
}
