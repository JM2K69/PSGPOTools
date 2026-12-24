function Set-PSGPOReplicationSiteLink {
    <#
    .SYNOPSIS
        Changes a site link: its sites, cost, interval, schedule, change notification, name.
    .DESCRIPTION
        What is given is written, the rest kept: the sites of the site link (two at least), its
        cost, its interval of replication, its schedule (UTC; $null: always), the notification of
        the changes, its description, its name (its bridges follow it).

        The change is asked first to the add-ons, then written to the audit log
        (SetReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Identity
        The site link: its name, its distinguished name, or one of Get-PSGPOReplicationSiteLink,
        piped.
    .PARAMETER NewName
        Its new name.
    .PARAMETER Site
        Its sites, two at least: those it has replaced.
    .PARAMETER Cost
        Its cost, 1 to 32767.
    .PARAMETER ReplicationInterval
        How often its sites replicate, in minutes: 15 to 10080, by 15.
    .PARAMETER ChangeNotification
        The changes notified at once, on or off.
    .PARAMETER Schedule
        When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink,
        changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or
        a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from =
        7; to = 17; value = 0 }) }. $null: always.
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
        Set-PSGPOReplicationSiteLink -Identity DEFAULTIPSITELINK -Cost 50 -ReplicationInterval 15 -ChangeNotification $true
    .EXAMPLE
        $schedule = (Get-PSGPOReplicationSiteLink -Name Datacenter-Lyon).Schedule
        $schedule.SetHour(0, 3, 0)   # Sunday 3:00 UTC: no replication
        Set-PSGPOReplicationSiteLink -Identity Datacenter-Lyon -Schedule $schedule
    .OUTPUTS
        GPOToolsReplicationSiteLink
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgporeplicationsitelink/
    .LINK
        Get-PSGPOReplicationSiteLink
    .LINK
        New-PSGPOReplicationSiteLink
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSiteLink])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [string]$NewName,

        [string[]]$Site,

        [ValidateRange(1, 32767)]
        [int]$Cost,

        [ValidateRange(15, 10080)]
        [int]$ReplicationInterval,

        [bool]$ChangeNotification,

        [AllowNull()]
        [object]$Schedule,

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
            foreach ($key in 'NewName', 'Site', 'Cost', 'ReplicationInterval', 'ChangeNotification', 'Schedule', 'Description') { if ($PSBoundParameters.ContainsKey($key)) { $setting[$key] = $PSBoundParameters[$key] } }
            $what = 'Change the site link'
            $plan = Get-PSGPOSetReplicationSiteLinkPlan -Topology $topology -SiteLink (Resolve-PSGPOReplicationItem -Topology $topology -Kind SiteLink -Identity $Identity) -Setting $setting
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                if ($PassThru) { Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind SiteLink -Identity (Get-PSGPOReplicationPlanResult -Plan $plan) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetReplicationSiteLink', 'WriteError', $null))
        }
    }
}
