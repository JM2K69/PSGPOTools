function New-PSGPOReplicationConnection {
    <#
    .SYNOPSIS
        Creates a connection by hand: a domain controller replicates from another one.
    .DESCRIPTION
        The connection is created in the NTDS Settings of the domain controller that replicates,
        from the NTDS Settings of the other one; by the transport IP when they are in different
        sites. The KCC leaves it as it is (made by hand). Enabled, replicating once per hour by
        default (UTC), named as the server it replicates from.

        The change is asked first to the add-ons, then written to the audit log
        (NewReplicationConnection). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER ReplicatingServer
        The domain controller that replicates.
    .PARAMETER FromServer
        The domain controller it replicates from.
    .PARAMETER Name
        The name of the connection; that of -FromServer by default.
    .PARAMETER Enabled
        Enabled (by default), or not.
    .PARAMETER Schedule
        When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink,
        changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or
        a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from =
        7; to = 17; value = 0 }) }. Once per hour by default.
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
        New-PSGPOReplicationConnection -ReplicatingServer DC02 -FromServer DC01 -Schedule 15
    .OUTPUTS
        GPOToolsReplicationConnection
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgporeplicationconnection/
    .LINK
        Get-PSGPOReplicationConnection
    .LINK
        Set-PSGPOReplicationConnection
    .LINK
        Remove-PSGPOReplicationConnection
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationConnection])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [Alias('DomainController')]
        [string]$ReplicatingServer,

        [Parameter(Mandatory, Position = 1)]
        [string]$FromServer,

        [string]$Name,

        [bool]$Enabled = $true,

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
            $what = "Create the connection from $FromServer"
            $plan = Get-PSGPONewReplicationConnectionPlan -Topology $topology -Server $ReplicatingServer -FromServer $FromServer -Name $Name -Setting @{ Enabled = $Enabled; Schedule = $Schedule; Description = $Description }
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Connection -Identity (Get-PSGPOReplicationPlanResult -Plan $plan)
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewReplicationConnection', 'WriteError', $null))
        }
    }
}
