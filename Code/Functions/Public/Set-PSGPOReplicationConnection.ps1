function Set-PSGPOReplicationConnection {
    <#
    .SYNOPSIS
        Changes a connection: the server it replicates from, enabled, its schedule, its name.
    .DESCRIPTION
        What is given is written, the rest kept: the domain controller it replicates from, whether
        it is enabled, its schedule (UTC), its description, its name. A connection the KCC made
        becomes one made by hand, which the KCC leaves as it is.

        The change is asked first to the add-ons, then written to the audit log
        (SetReplicationConnection). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Identity
        The connection: its name, its distinguished name, or one of Get-PSGPOReplicationConnection,
        piped.
    .PARAMETER ReplicatingServer
        The domain controller of the connection, when its name is that of connections of other ones.
    .PARAMETER NewName
        Its new name.
    .PARAMETER FromServer
        The domain controller it replicates from.
    .PARAMETER Enabled
        Enabled, or not.
    .PARAMETER Schedule
        When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink,
        changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or
        a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from =
        7; to = 17; value = 0 }) }.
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
        Set-PSGPOReplicationConnection -Identity 'From DC01 (by hand)' -Enabled $false
    .EXAMPLE
        Get-PSGPOReplicationConnection -ReplicatingServer DC02 | Set-PSGPOReplicationConnection -Schedule 15
    .OUTPUTS
        GPOToolsReplicationConnection
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgporeplicationconnection/
    .LINK
        Get-PSGPOReplicationConnection
    .LINK
        New-PSGPOReplicationConnection
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationConnection])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [Alias('DomainController')]
        [string]$ReplicatingServer,

        [string]$NewName,

        [string]$FromServer,

        [bool]$Enabled,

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
            foreach ($key in 'NewName', 'FromServer', 'Enabled', 'Schedule', 'Description') { if ($PSBoundParameters.ContainsKey($key)) { $setting[$key] = $PSBoundParameters[$key] } }
            $what = 'Change the connection'
            $plan = Get-PSGPOSetReplicationConnectionPlan -Topology $topology -Connection (Resolve-PSGPOReplicationItem -Topology $topology -Kind Connection -Identity $Identity -ReplicatingServer $ReplicatingServer) -Setting $setting
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                if ($PassThru) { Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Connection -Identity (Get-PSGPOReplicationPlanResult -Plan $plan) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetReplicationConnection', 'WriteError', $null))
        }
    }
}
