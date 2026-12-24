function Remove-PSGPOReplicationConnection {
    <#
    .SYNOPSIS
        Deletes a connection of a domain controller.
    .DESCRIPTION
        The connection is deleted: the domain controller no longer replicates from the other one by
        it. One the KCC made, it makes again when it needs it.

        The change is asked first to the add-ons, then written to the audit log
        (RemoveReplicationConnection). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition. -Confirm is asked by default.
    .PARAMETER Identity
        The connection: its name, its distinguished name, or one of Get-PSGPOReplicationConnection,
        piped.
    .PARAMETER ReplicatingServer
        The domain controller of the connection, when its name is that of connections of other ones.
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
        Remove-PSGPOReplicationConnection -Identity 'From DC01 (by hand)' -ReplicatingServer DC02 -Confirm:$false
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgporeplicationconnection/
    .LINK
        New-PSGPOReplicationConnection
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Identity,

        [Alias('DomainController')]
        [string]$ReplicatingServer,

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
            $what = 'Delete the connection'
            $plan = Get-PSGPORemoveReplicationConnectionPlan -Connection (Resolve-PSGPOReplicationItem -Topology $topology -Kind Connection -Identity $Identity -ReplicatingServer $ReplicatingServer)
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) { Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveReplicationConnection', 'WriteError', $null))
        }
    }
}
