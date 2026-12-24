function New-PSGPOReplicationSiteLink {
    <#
    .SYNOPSIS
        Creates a site link between sites, as Active Directory Sites and Services does.
    .DESCRIPTION
        The site link is created in its inter-site transport (IP by default): the domain controllers
        of its sites replicate through it, at its cost (the lowest path wins), every interval (15 to
        10080 minutes, by 15), when its schedule (UTC) lets them; with -ChangeNotification as soon
        as a change is made, as within a site.

        The change is asked first to the add-ons, then written to the audit log
        (NewReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Name
        The name of the site link.
    .PARAMETER Site
        Its sites, two at least, by name.
    .PARAMETER Transport
        Its inter-site transport: IP (by default) or SMTP.
    .PARAMETER Cost
        Its cost, 1 to 32767: 100 by default.
    .PARAMETER ReplicationInterval
        How often its sites replicate, in minutes: 15 to 10080, by 15; 180 by default.
    .PARAMETER ChangeNotification
        The changes notified at once, as within a site (option USE_NOTIFY).
    .PARAMETER Schedule
        When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink,
        changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or
        a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from =
        7; to = 17; value = 0 }) }. Always by default.
    .PARAMETER Description
        Its description.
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
        New-PSGPOReplicationSiteLink -Name Paris-Lyon -Site Paris, Lyon -Cost 200 -ReplicationInterval 60
    .EXAMPLE
        # Not during the working hours (UTC), Monday to Friday
        New-PSGPOReplicationSiteLink -Name Paris-Lyon -Site Paris, Lyon -Schedule @{ hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }
    .OUTPUTS
        GPOToolsReplicationSiteLink
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgporeplicationsitelink/
    .LINK
        Get-PSGPOReplicationSiteLink
    .LINK
        Set-PSGPOReplicationSiteLink
    .LINK
        Remove-PSGPOReplicationSiteLink
    .LINK
        New-PSGPOReplicationSiteLinkBridge
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSiteLink])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory, Position = 1)]
        [string[]]$Site,

        [ValidateSet('IP', 'SMTP')]
        [string]$Transport = 'IP',

        [ValidateRange(1, 32767)]
        [int]$Cost = 100,

        [ValidateRange(15, 10080)]
        [int]$ReplicationInterval = 180,

        [switch]$ChangeNotification,

        [object]$Schedule,

        [string]$Description,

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
            $what = 'Create the site link'
            $setting = @{ Cost = $Cost; ReplicationInterval = $ReplicationInterval; ChangeNotification = [bool]$ChangeNotification; Schedule = $Schedule; Description = $Description }
            $plan = Get-PSGPONewReplicationSiteLinkPlan -Topology $topology -Name $Name -Transport $Transport -Site $Site -Setting $setting
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind SiteLink -Identity (Get-PSGPOReplicationPlanResult -Plan $plan)
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewReplicationSiteLink', 'WriteError', $null))
        }
    }
}
