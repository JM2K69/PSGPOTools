function Sync-PSGPOReplication {
    <#
    .SYNOPSIS
        Forces the replication of Active Directory now, as Replicate Now of Active Directory Sites
        and Services and repadmin do.
    .DESCRIPTION
        Asks domain controllers to take the changes of their partners at once, instead of waiting
        for their notification or for the schedule of a connection, for Windows and Samba AD
        domains alike. Each request (a destination, a source, a naming context) is made of its own,
        and answers once its changes are there: the command returns one result by request.

        By default every domain controller of the forest replicates from all its partners, every
        naming context they share: -DomainController, -Source and -Partition ask for less. The
        partners of a domain controller are those its enabled connections name; a domain controller
        that has no connection yet replicates from every other writable one.

        The domain controllers are asked over their own RPC ([MS-DRSR] DsReplicaSync): with
        python3-samba from Linux, with ntdsapi.dll from Windows (nothing to install). The account
        needs the right Replication Synchronization on the naming contexts: the administrators of
        the domain have it. The ports TCP 135 and 49152-65535 of each destination must be open.

        A change that crosses several sites goes one hop by replication: run the command again to
        take it further. The run is asked first to the add-ons, then written to the audit log
        (SyncReplication). -WhatIf says what would be asked.
    .PARAMETER DomainController
        The domain controllers that take the changes (the destinations): their name, their DNS name,
        or servers of Get-PSGPOReplicationServer, piped. By default, all those of the forest.
    .PARAMETER Source
        The domain controllers the changes are taken from. By default, the partners of each
        destination.
    .PARAMETER Partition
        The naming contexts to replicate, by their distinguished name. By default, all those the
        destination and the source share.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the topology of the forest from: its DNS name. By default, the
        domain of the computer.
    .PARAMETER Credential
        Account to read the forest and to ask for the replication with, instead of the current
        identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Sync-PSGPOReplication | Format-Table Destination, Source, Partition, Status, Message
    .EXAMPLE
        Sync-PSGPOReplication -DomainController DC02 -Source DC01
    .EXAMPLE
        Sync-PSGPOReplication -Partition 'DC=corp,DC=contoso,DC=com' | Where-Object Status -eq Failed
    .INPUTS
        GPOToolsReplicationServer
    .OUTPUTS
        GPOToolsReplicationResult: Destination, Source, Partition, Status (Success, Failed,
        NotReplicated), ErrorCode, Message, Seconds, When
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/sync-psgporeplication/
    .LINK
        Get-PSGPOReplicationConnection
    .LINK
        Show-SitesAndServicesAvalonia
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationResult])]
    param(
        [Parameter(Position = 0, ValueFromPipeline)]
        [Alias('Destination', 'ReplicatingServer')]
        [object[]]$DomainController,

        [Alias('FromServer')]
        [object[]]$Source,

        [string[]]$Partition,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        $named = [System.Collections.Generic.List[object]]::new()
    }
    process {
        foreach ($each in @($DomainController | Where-Object { $null -ne $_ })) { $named.Add($each) }
    }
    end {
        # Every domain controller is meant when none is given, not when what was given is empty: a
        # filter or a variable that found nothing.
        if ($MyInvocation.ExpectingInput -and -not $named.Count) { return }
        try {
            foreach ($name in 'DomainController', 'Source', 'Partition') {
                if ($PSBoundParameters.ContainsKey($name) -and -not @(Get-Variable -Name $name -ValueOnly | Where-Object { $_ }).Count) { throw (Get-PSGPOText 'The parameter -{0} is empty: leave it out for all of them.' $name) }
            }
            $request = [GPOToolsReplicationRequest[]]@(Get-PSGPOReplicationRequest -Directory $Directory -Destination @(Resolve-PSGPOReplicationDestination -Directory $Directory -Identity $named) -Source @(Resolve-PSGPOReplicationDestination -Directory $Directory -Identity @($Source)) -Partition @($Partition | Where-Object { $_ }))
            if (-not $request.Count) {
                Write-Warning (Get-PSGPOText 'There is nothing to replicate: no other domain controller has the same naming contexts.')
                return
            }
            # A question by destination, a call by destination: what one answers is given at once.
            foreach ($group in @($request | Group-Object DestinationHostName)) {
                $from = @($group.Group.Source | Select-Object -Unique) -join ', '
                $contexts = @($group.Group.Partition | Select-Object -Unique) -join ' ; '
                if ($PSCmdlet.ShouldProcess($group.Group[0].Destination, "Replicate now from $from ($contexts)")) { $Directory.SyncReplication([GPOToolsReplicationRequest[]]@($group.Group)) }
            }
        } catch {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSyncReplication', 'InvalidOperation', $Directory.DomainName))
        }
    }
}
