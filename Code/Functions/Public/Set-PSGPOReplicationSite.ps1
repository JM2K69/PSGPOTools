function Set-PSGPOReplicationSite {
    <#
    .SYNOPSIS
        Changes a site of the forest: its name, description, location, the caching of the universal
        groups.
    .DESCRIPTION
        What is given is written, the rest kept: the description and the location of the site, the
        caching of the membership of the universal groups (the option of its NTDS Site Settings: the
        domain controllers of the site that are no global catalogs keep the universal groups of the
        users that log on), its name (the site links, the subnets and the servers follow it).

        The change is asked first to the add-ons, then written to the audit log
        (SetReplicationSite). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Identity
        The site: its name, its distinguished name, or one of Get-PSGPOReplicationSite, piped.
    .PARAMETER NewName
        Its new name: letters, digits and hyphens, 63 at most.
    .PARAMETER Description
        Its description; empty to clear it.
    .PARAMETER Location
        Its location; empty to clear it.
    .PARAMETER UniversalGroupCaching
        The caching of the membership of the universal groups, on or off.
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
        Set-PSGPOReplicationSite -Identity Lyon -Location FR/Lyon -UniversalGroupCaching $true
    .EXAMPLE
        Set-PSGPOReplicationSite -Identity Lyon -NewName Lyon-Part-Dieu
    .OUTPUTS
        GPOToolsReplicationSite
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgporeplicationsite/
    .LINK
        Get-PSGPOReplicationSite
    .LINK
        New-PSGPOReplicationSite
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSite])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [string]$NewName,

        [string]$Description,

        [string]$Location,

        [bool]$UniversalGroupCaching,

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
            foreach ($key in 'NewName', 'Description', 'Location', 'UniversalGroupCaching') { if ($PSBoundParameters.ContainsKey($key)) { $setting[$key] = $PSBoundParameters[$key] } }
            $what = 'Change the site'
            $plan = Get-PSGPOSetReplicationSitePlan -Topology $topology -Site (Resolve-PSGPOReplicationItem -Topology $topology -Kind Site -Identity $Identity) -Setting $setting
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                if ($PassThru) { Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Site -Identity (Get-PSGPOReplicationPlanResult -Plan $plan) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetReplicationSite', 'WriteError', $null))
        }
    }
}
