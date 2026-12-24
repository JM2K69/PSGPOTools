function Move-PSGPOReplicationServer {
    <#
    .SYNOPSIS
        Moves a server to another site, as Active Directory Sites and Services does.
    .DESCRIPTION
        The server is moved to the Servers container of the site, with its NTDS Settings and its
        connections: a domain controller then serves the computers of that site, and the KCC makes
        its connections again. Its addresses should be in a subnet of the site, else the domain
        controller says that it is in another site.

        The change is asked first to the add-ons, then written to the audit log
        (MoveReplicationServer). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition. -Confirm is asked by default.
    .PARAMETER Identity
        The server: its name, its distinguished name, or one of Get-PSGPOReplicationServer, piped.
    .PARAMETER Site
        The site it is moved to.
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
        Move-PSGPOReplicationServer -Identity DC02 -Site Lyon
    .OUTPUTS
        GPOToolsReplicationServer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/move-psgporeplicationserver/
    .LINK
        Get-PSGPOReplicationServer
    .LINK
        Set-PSGPOReplicationServer
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationServer])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [string]$Site,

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
            $what = "Move the server to the site $Site"
            $plan = Get-PSGPOMoveReplicationServerPlan -Topology $topology -Server (Resolve-PSGPOReplicationItem -Topology $topology -Kind Server -Identity $Identity) -Site $Site
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                if ($PassThru) { Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Server -Identity (Get-PSGPOReplicationPlanResult -Plan $plan) }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOMoveReplicationServer', 'WriteError', $null))
        }
    }
}
