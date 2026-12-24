function New-PSGPOReplicationSite {
    <#
    .SYNOPSIS
        Creates a site of the forest, as Active Directory Sites and Services does.
    .DESCRIPTION
        The site is created in CN=Sites of the configuration partition with its NTDS Site Settings
        and its Servers container, as the domain controllers expect them, and added to the site
        links given (a site in no site link does not replicate with the others). Its name is a label
        of the DNS: the domain controllers register their records under it.

        The change is asked first to the add-ons, then written to the audit log
        (NewReplicationSite). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Name
        The name of the site: letters, digits and hyphens, 63 at most.
    .PARAMETER SiteLink
        The site links the site is added to, by name (DEFAULTIPSITELINK).
    .PARAMETER Description
        Its description.
    .PARAMETER Location
        Its location (FR/Lyon).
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
        New-PSGPOReplicationSite -Name Lyon -SiteLink DEFAULTIPSITELINK -Description 'Lyon - office'
    .OUTPUTS
        GPOToolsReplicationSite
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgporeplicationsite/
    .LINK
        Get-PSGPOReplicationSite
    .LINK
        Set-PSGPOReplicationSite
    .LINK
        Remove-PSGPOReplicationSite
    .LINK
        New-PSGPOReplicationSubnet
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSite])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Position = 1)]
        [string[]]$SiteLink,

        [string]$Description,

        [string]$Location,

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
            $what = 'Create the site'
            $plan = Get-PSGPONewReplicationSitePlan -Topology $topology -Name $Name -Description $Description -Location $Location -SiteLink $SiteLink
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Site -Identity (Get-PSGPOReplicationPlanResult -Plan $plan)
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewReplicationSite', 'WriteError', $null))
        }
    }
}
