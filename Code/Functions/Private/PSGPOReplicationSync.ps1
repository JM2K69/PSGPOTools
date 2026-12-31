<#
    The replication forced: a domain controller takes now the changes of its partners, instead of
    waiting for their notification or for its schedule, as Replicate Now of Active Directory Sites
    and Services and repadmin /syncall do. What is asked for is worked out from the topology of the
    forest (Get-PSGPOReplicationRequest): for each destination, its sources (its connections) and
    the naming contexts they share; each one is a request of its own, whose answer is known. The
    domain controllers do the work: HGPM asks them (PSGPOServerRpc.ps1).
#>

# The NTDS Settings of the domain controllers of the forest: the GUID the replication names each
# one by, and the naming contexts it has. By the DN of the NTDS Settings.
function Read-PSGPOReplicationAgent {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $topology = $Directory.GetReplicationTopology()
    $agents = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    $contexts = $Directory.GetNamingContexts()
    $entries = @{}
    foreach ($entry in @($Directory.SearchEntries($topology.SitesDistinguishedName, 'Subtree', '(objectClass=nTDSDSA)', [string[]]@('objectClass', 'objectGUID', 'hasMasterNCs', 'msDS-hasMasterNCs', 'hasPartialReplicaNCs', 'msDS-hasFullReplicaNCs'), [string[]]@('objectGUID')))) {
        $entries[$entry.DistinguishedName.ToLowerInvariant()] = $entry
    }
    foreach ($server in $topology.Servers) {
        if (-not $server.IsDomainController -or -not $server.NtdsSettingsDistinguishedName) { continue }
        $entry = $entries[$server.NtdsSettingsDistinguishedName.ToLowerInvariant()]
        $list = { param([string]$Name) if ($entry) { @($entry.GetValues($Name) | Where-Object { $_ } | ForEach-Object { "$_" }) } }
        $guid = [guid]::Empty
        $raw = $null
        if ($entry) { $raw = $entry.GetValue('objectGUID') }
        if ($raw -is [byte[]] -and $raw.Length -eq 16) { $guid = [guid]::new($raw) } elseif ($raw) { $null = [guid]::TryParse("$raw", [ref]$guid) }
        # msDS-hasMasterNCs has the application partitions too, hasMasterNCs those of Windows 2000.
        $master = @(@(& $list 'msDS-hasMasterNCs') + @(& $list 'hasMasterNCs') | Sort-Object -Unique)
        $full = @(& $list 'msDS-hasFullReplicaNCs')
        # In memory, the description says none: every one of them.
        if ($Directory -isnot [GPOToolsLdapDirectory] -and -not $master.Count) { $master = @($contexts.All) }
        # The source is named by its GUID: never asked for without it.
        if ($Directory -is [GPOToolsLdapDirectory] -and $guid -eq [guid]::Empty) { throw "The GUID of the NTDS Settings of $($server.Name) cannot be read." }
        $agents[$server.NtdsSettingsDistinguishedName] = @{ Server = $server; Guid = $guid; Master = $master; Full = $full; Partial = @(& $list 'hasPartialReplicaNCs') }
    }
    $agents
}

# The naming contexts in the order the replication needs them: the schema, the configuration, the
# domains, then the application partitions.
function Get-PSGPONamingContextOrder {
    [CmdletBinding()]
    [OutputType([int])]
    param([Parameter(Mandatory)] [string]$Partition)

    if ($Partition -like 'CN=Schema,CN=Configuration,*') { 0 } elseif ($Partition -like 'CN=Configuration,*') { 1 } elseif ($Partition -match '^DC=(DomainDnsZones|ForestDnsZones),') { 3 } else { 2 }
}

# What to ask for, so that $Destination (domain controllers; all those of the forest when not
# given) take the changes of $Source (domain controllers; the partners of each destination when
# not given: the ones its connections name, else every other one) for $Partition (every naming
# context they share when not given). One request by destination, source and naming context.
function Get-PSGPOReplicationRequest {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationRequest])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [AllowEmptyCollection()] [GPOToolsReplicationServer[]]$Destination = @(),
        [AllowEmptyCollection()] [GPOToolsReplicationServer[]]$Source = @(),
        [AllowEmptyCollection()] [string[]]$Partition = @()
    )

    $topology = $Directory.GetReplicationTopology()
    $agents = Read-PSGPOReplicationAgent -Directory $Directory
    foreach ($server in @($Destination) + @($Source)) {
        if (-not $agents.ContainsKey("$($server.NtdsSettingsDistinguishedName)")) { throw (Get-PSGPOText '{0} is not a domain controller: it has no NTDS Settings, it replicates nothing.' $server.Name) }
    }
    if (-not $Destination.Count) { $Destination = [GPOToolsReplicationServer[]]@($agents.Values | ForEach-Object { $_.Server } | Sort-Object Site, Name) }
    $known = @($agents.Values | ForEach-Object { @($_.Master) + @($_.Full) + @($_.Partial) } | Sort-Object -Unique)
    foreach ($context in $Partition) { if ($context -notin $known) { throw (Get-PSGPOText '{0} is not a naming context the domain controllers of the forest replicate.' $context) } }

    $hostNameOf = { param($Server) if ($Server.DnsHostName) { $Server.DnsHostName } else { "$($Server.Name).$($Directory.DomainName)" } }
    foreach ($server in $Destination) {
        $agent = $agents[$server.NtdsSettingsDistinguishedName]
        $from = if ($Source.Count) { @($Source | ForEach-Object { $agents[$_.NtdsSettingsDistinguishedName] }) } else {
            $settings = "CN=NTDS Settings,$($server.DistinguishedName)"
            $connected = @($topology.Connections | Where-Object { $_.Enabled -and [string]::Equals([GPOToolsDirectory]::GetParentDistinguishedName($_.DistinguishedName), $settings, [System.StringComparison]::OrdinalIgnoreCase) } |
                    ForEach-Object { "$($_.FromServerDistinguishedName)" } | Sort-Object -Unique | Where-Object { $_ -and $agents.ContainsKey($_) } | ForEach-Object { $agents[$_] })
            # A new domain controller whose connections are not made yet: every other one that may be a source.
            if ($connected.Count) { $connected } else { @($agents.Values | Where-Object { -not $_.Server.IsReadOnly } | Sort-Object { $_.Server.Site -ne $server.Site }, { $_.Server.Name }) }
        }
        foreach ($other in $from) {
            if ([string]::Equals($other.Server.NtdsSettingsDistinguishedName, $server.NtdsSettingsDistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
            $contexts = @(@($agent.Master) + @($agent.Full) + @($agent.Partial) | Select-Object -Unique | Where-Object {
                    # A partial copy (a global catalog) is taken from any copy; a full one from a full one.
                    ($_ -in $other.Master -or $_ -in $other.Full -or ($_ -in $agent.Partial -and $_ -in $other.Partial)) -and (-not $Partition.Count -or $_ -in $Partition)
                } | Sort-Object { Get-PSGPONamingContextOrder -Partition $_ }, { $_ })
            foreach ($context in $contexts) {
                [GPOToolsReplicationRequest]@{
                    Destination = $server.Name; DestinationHostName = & $hostNameOf $server
                    Source = $other.Server.Name; SourceHostName = & $hostNameOf $other.Server; SourceSite = $other.Server.Site; SourceGuid = $other.Guid; Partition = $context; Writable = ($context -in $agent.Master)
                }
            }
        }
    }
}

# Replications asked over the RPC of each destination, one destination after the other; what came
# of each one.
function Invoke-PSGPOLdapReplicationSync {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationResult])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsReplicationRequest[]]$Request)

    $credential = Get-PSGPOServerRpcCredential -Directory $Directory
    foreach ($group in @($Request | Group-Object DestinationHostName)) {
        $asked = [hashtable[]]@($group.Group | ForEach-Object { @{ Partition = $_.Partition; Source = $_.SourceGuid; Writable = $_.Writable } })
        try { $answers = @(Invoke-PSGPOReplicaSync -Server $group.Name -Credential $credential -Request $asked) }
        catch {
            $why = $_.Exception.GetBaseException().Message
            $answers = @($asked | ForEach-Object { @{ Ok = $false; Code = 0; Message = $why; Seconds = 0 } })
        }
        for ($i = 0; $i -lt $asked.Count; $i++) {
            $each = $group.Group[$i]
            $answer = $answers[$i]
            [GPOToolsReplicationResult]@{
                Destination = $each.Destination; Source = $each.Source; DestinationHostName = $each.DestinationHostName; SourceHostName = $each.SourceHostName; Partition = $each.Partition; ErrorCode = $answer.Code; Message = $answer.Message; Seconds = $answer.Seconds
                # ERROR_DS_DRA_NO_REPLICA
                Status = $(if ($answer.Ok) { 'Success' } elseif ($answer.Code -eq 8452) { 'NotReplicated' } else { 'Failed' })
            }
        }
    }
}

# The replications of a run in the audit log and in the technical log: a line by destination.
function Write-PSGPOReplicationAudit {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [AllowEmptyCollection()] [GPOToolsReplicationResult[]]$Result)

    $topology = $Directory.GetReplicationTopology()
    foreach ($group in @($Result | Group-Object Destination, DestinationHostName)) {
        $name = $group.Group[0].Destination
        $hostName = $group.Group[0].DestinationHostName
        $server = @($topology.Servers | Where-Object { $_.Name -eq $name } | Sort-Object { $_.DnsHostName -ne $hostName })[0]
        $failed = @($group.Group | Where-Object Status -EQ 'Failed')
        $details = [ordered]@{
            Source = @($group.Group.Source | Select-Object -Unique) -join ', '
            Partitions = @($group.Group.Partition | Select-Object -Unique) -join ' ; '
            Succeeded = @($group.Group | Where-Object Status -EQ 'Success').Count
            Failed = $failed.Count
        }
        if ($failed.Count) { Write-PSGPOLogEntry -Level Warning -Source 'Replication' -Message "$name did not replicate everything: $($failed.Count) of $($group.Count) failed." -Detail ([ordered]@{ Errors = @($failed | ForEach-Object { "$($_.Source), $($_.Partition): $($_.Message)" }) -join [Environment]::NewLine }) }
        Write-PSGPOAuditEntry -Directory $Directory -Action 'SyncReplication' -Target "$(if ($server) { $server.NtdsSettingsDistinguishedName } else { $name })" -ObjectClass 'nTDSDSA' -ObjectName $name -Details $details
    }
}

# The domain controllers a command names (their name, their DNS name, the DN of their server
# object, or objects of Get-PSGPOReplicationServer).
function Resolve-PSGPOReplicationDestination {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationServer])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [AllowEmptyCollection()] [object[]]$Identity = @())

    $topology = $Directory.GetReplicationTopology()
    foreach ($each in @($Identity | Where-Object { $null -ne $_ -and "$_" })) {
        $text = if ($each -is [string]) { $each.Trim().TrimEnd('.') } else { $null }
        $named = if ($text) { @($topology.Servers | Where-Object { [string]::Equals($_.DnsHostName, $text, [System.StringComparison]::OrdinalIgnoreCase) }) } else { @() }
        if ($named.Count -eq 1) { $named[0]; continue }
        Resolve-PSGPOReplicationItem -Topology $topology -Kind Server -Identity $each
    }
}

# One object replicated now to the domain controller of $Directory from another one ($Source),
# for Sync-ADObject. Windows does it alone (the operation replicateSingleObject of its rootDSE,
# [MS-ADTS] 3.1.1.3.3.18; -SecretsOnly: the passwords, to a read-only domain controller). Samba has
# no such operation: its whole naming context is replicated, the object with it.
function Sync-PSGPOLdapObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsReplicationServer]$Destination,
        [Parameter(Mandatory)] [GPOToolsReplicationServer]$Source,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [switch]$SecretsOnly
    )

    if (-not (Test-PSGPOWindowsDnsServer -Directory $Directory)) {
        if ($SecretsOnly) { throw 'Samba does not replicate the passwords alone of an object this way: use samba-tool rodc preload on the read-only domain controller.' }
        $context = Get-PSGPONamingContextOf -Directory $Directory -DistinguishedName $DistinguishedName
        $request = [GPOToolsReplicationRequest[]]@(Get-PSGPOReplicationRequest -Directory $Directory -Destination $Destination -Source $Source -Partition $context)
        if (-not $request.Count) { throw "$($Destination.Name) and $($Source.Name) do not both have the naming context $context." }
        $result = @($Directory.SyncReplication($request))[0]
        if ($result.Status -ne 'Success') { throw "$context is not replicated from $($Source.Name) to $($Destination.Name): $($result.Message)" }
        return
    }
    $Directory.AssertWritable()
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $request = [System.DirectoryServices.Protocols.ModifyRequest]::new()
        # The rootDSE: an empty name. Without one ($null), the LDAP library of Linux stops PowerShell.
        $request.DistinguishedName = ''
        $modification = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'replicateSingleObject'; Operation = 'Replace' }
        [void]$modification.Add("$($Source.NtdsSettingsDistinguishedName):$DistinguishedName$(if ($SecretsOnly) { ':SECRETS_ONLY' })")
        [void]$request.Modifications.Add($modification)
        Send-PSGPOLdapChange -Connection $connection -Request $request
    } catch {
        throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "The replication of $DistinguishedName from $($Source.Name) to $($Destination.Name)" -Directory $Directory)
    } finally {
        $connection.Dispose()
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action 'SyncReplication' -Target $DistinguishedName -ObjectClass '' -ObjectName ([GPOToolsDirectory]::GetRdnValue($DistinguishedName)) -Details ([ordered]@{ Destination = $Destination.Name; Source = $Source.Name; SecretsOnly = [bool]$SecretsOnly })
}
