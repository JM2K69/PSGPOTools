function Set-PSGPOReplicationTransport {
    <#
    .SYNOPSIS
        Changes an inter-site transport: whether it bridges all its site links, whether it ignores
        the schedules.
    .DESCRIPTION
        What is given is written, the rest kept, in the options of the transport (IP or SMTP):
        -BridgeAllSiteLinks $false lets the site link bridges say which site links are bridged (for
        a network that is not fully routed); -IgnoreSchedules $true makes its site links replicate
        at any time, whatever their schedule.

        The change is asked first to the add-ons, then written to the audit log
        (SetReplicationTransport). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Identity
        The inter-site transport (IP or SMTP): its name, its distinguished name, or one of
        Get-PSGPOReplicationTransport, piped.
    .PARAMETER BridgeAllSiteLinks
        All its site links bridged, on or off.
    .PARAMETER IgnoreSchedules
        The schedules of its site links ignored, on or off.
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
        Set-PSGPOReplicationTransport -Identity IP -BridgeAllSiteLinks $false
    .OUTPUTS
        GPOToolsReplicationTransport
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgporeplicationtransport/
    .LINK
        Get-PSGPOReplicationTransport
    .LINK
        New-PSGPOReplicationSiteLinkBridge
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationTransport])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [bool]$BridgeAllSiteLinks,

        [bool]$IgnoreSchedules,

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
            foreach ($key in 'BridgeAllSiteLinks', 'IgnoreSchedules') { if ($PSBoundParameters.ContainsKey($key)) { $setting[$key] = $PSBoundParameters[$key] } }
            $what = 'Change the inter-site transport'
            $plan = Get-PSGPOSetReplicationTransportPlan -Transport (Resolve-PSGPOReplicationItem -Topology $topology -Kind Transport -Identity $Identity) -Setting $setting
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                if ($PassThru) { Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Transport -Identity (Get-PSGPOReplicationPlanResult -Plan $plan) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetReplicationTransport', 'WriteError', $null))
        }
    }
}
