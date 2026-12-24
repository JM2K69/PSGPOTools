function Remove-PSGPOReplicationSite {
    <#
    .SYNOPSIS
        Deletes a site of the forest, as Active Directory Sites and Services does.
    .DESCRIPTION
        The site is deleted with its NTDS Site Settings and its Servers container; it is taken out
        of its site links first, and its subnets are left in no site. A site with domain controllers
        is not deleted: move them to another site first (Move-PSGPOReplicationServer); nor the last
        site of the forest.

        The change is asked first to the add-ons, then written to the audit log
        (RemoveReplicationSite). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition. -Confirm is asked by default.
    .PARAMETER Identity
        The site: its name, its distinguished name, or one of Get-PSGPOReplicationSite, piped.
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
        Remove-PSGPOReplicationSite -Identity Lyon -Confirm:$false
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgporeplicationsite/
    .LINK
        New-PSGPOReplicationSite
    .LINK
        Move-PSGPOReplicationServer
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
            $what = 'Delete the site, out of its site links, its subnets in no site'
            $plan = Get-PSGPORemoveReplicationSitePlan -Topology $topology -Site (Resolve-PSGPOReplicationItem -Topology $topology -Kind Site -Identity $Identity)
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) { Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveReplicationSite', 'WriteError', $null))
        }
    }
}
