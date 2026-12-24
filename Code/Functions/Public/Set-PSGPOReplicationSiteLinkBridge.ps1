function Set-PSGPOReplicationSiteLinkBridge {
    <#
    .SYNOPSIS
        Changes a site link bridge: its site links, description, name.
    .DESCRIPTION
        What is given is written, the rest kept: the site links of the bridge (two at least, of its
        transport), its description, its name.

        The change is asked first to the add-ons, then written to the audit log
        (SetReplicationSiteLinkBridge). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Identity
        The site link bridge: its name, its distinguished name, or one of
        Get-PSGPOReplicationSiteLinkBridge, piped.
    .PARAMETER NewName
        Its new name.
    .PARAMETER SiteLink
        Its site links, two at least: those it has replaced.
    .PARAMETER Description
        Its description; empty to clear it.
    .PARAMETER PassThru
        Gives the object changed, read again.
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
        Set-PSGPOReplicationSiteLinkBridge -Identity Paris-Lyon -SiteLink DEFAULTIPSITELINK, Datacenter-Lyon, Paris-Marseille
    .OUTPUTS
        GPOToolsReplicationSiteLinkBridge
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgporeplicationsitelinkbridge/
    .LINK
        Get-PSGPOReplicationSiteLinkBridge
    .LINK
        New-PSGPOReplicationSiteLinkBridge
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSiteLinkBridge])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [string]$NewName,

        [string[]]$SiteLink,

        [string]$Description,

        [switch]$PassThru,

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
            $setting = @{}
            foreach ($key in 'NewName', 'SiteLink', 'Description') { if ($PSBoundParameters.ContainsKey($key)) { $setting[$key] = $PSBoundParameters[$key] } }
            $what = 'Change the site link bridge'
            $plan = Get-PSGPOSetReplicationSiteLinkBridgePlan -Topology $topology -SiteLinkBridge (Resolve-PSGPOReplicationItem -Topology $topology -Kind SiteLinkBridge -Identity $Identity) -Setting $setting
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                if ($PassThru) { Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind SiteLinkBridge -Identity (Get-PSGPOReplicationPlanResult -Plan $plan) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetReplicationSiteLinkBridge', 'WriteError', $null))
        }
    }
}
