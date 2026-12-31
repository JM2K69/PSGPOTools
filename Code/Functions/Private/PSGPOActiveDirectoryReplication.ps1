<#
    The state of the replication for Get-ADReplicationPartnerMetadata and
    Get-ADReplicationUpToDatenessVectorTable of HMAD. Microsoft's module asks it to the web services
    of a domain controller; it is also in the head of each naming context, in attributes that are not
    replicated: repsFrom and repsTo (REPS_FROM and REPS_TO of [MS-ADTS] and [MS-DRSR], one value per
    partner) and replUpToDateVector (UPTODATE_VECTOR). Windows and Samba write them the same way.
    Each domain controller has its own: it is the one to ask.
#>

# A time of the replication: seconds since 1601 (DSTIME); $null for none.
function ConvertFrom-PSGPOReplicationTime {
    [CmdletBinding()]
    [OutputType([datetime])]
    param([long]$Seconds)

    if ($Seconds -le 0 -or $Seconds -gt 922337203685) { return $null }
    [datetime]::FromFileTimeUtc($Seconds * 10000000).ToLocalTime()
}

# A partner of a naming context, from a value of repsFrom or repsTo; an error when it is not one.
function ConvertFrom-PSGPOReplicationPartner {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    if ($Bytes.Length -lt 208) { throw "A value of $($Bytes.Length) bytes is not a replication partner." }
    $version = [BitConverter]::ToUInt32($Bytes, 0)
    if ($version -notin 1, 2) { throw "A replication partner of the version $version is not known." }
    $guid = { param([int]$Offset) $value = [guid]::new([byte[]]$Bytes[$Offset..($Offset + 15)]); if ($value -ne [guid]::Empty) { $value } }
    # The address of the partner: its size, then its name (version 1).
    $address = ''
    $offset = [int][BitConverter]::ToUInt32($Bytes, 36)
    if ($version -eq 1 -and $offset -ge 208 -and $offset + 4 -lt $Bytes.Length) {
        $length = [Math]::Min([int][BitConverter]::ToUInt32($Bytes, $offset), $Bytes.Length - $offset - 4)
        if ($length -gt 0) { $address = [System.Text.Encoding]::ASCII.GetString($Bytes, $offset + 4, $length).Trim([char]0) }
    }
    @{
        Failures = [int][BitConverter]::ToUInt32($Bytes, 12)
        LastSuccess = ConvertFrom-PSGPOReplicationTime -Seconds ([BitConverter]::ToInt64($Bytes, 16))
        LastAttempt = ConvertFrom-PSGPOReplicationTime -Seconds ([BitConverter]::ToInt64($Bytes, 24))
        LastResult = [long][BitConverter]::ToUInt32($Bytes, 32)
        Flags = [long][BitConverter]::ToUInt32($Bytes, 44)
        # USN_VECTOR: the last object received, a reserved number, the last complete cycle
        LastChangeUsn = [BitConverter]::ToInt64($Bytes, 136)
        UsnFilter = [BitConverter]::ToInt64($Bytes, 152)
        PartnerGuid = & $guid 160
        InvocationId = & $guid 176
        TransportGuid = & $guid 192
        Address = $address
    }
}

# The cursors of a naming context, from the value of replUpToDateVector: InvocationId, Usn, LastSync.
function ConvertFrom-PSGPOReplicationVector {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [byte[]]$Bytes)

    if ($Bytes.Length -lt 16) { throw "A value of $($Bytes.Length) bytes is not an up-to-dateness vector." }
    $version = [BitConverter]::ToUInt32($Bytes, 0)
    if ($version -notin 1, 2) { throw "An up-to-dateness vector of the version $version is not known." }
    $size = if ($version -eq 2) { 32 } else { 24 }
    $count = [BitConverter]::ToUInt32($Bytes, 8)
    if (16 + $count * $size -gt $Bytes.Length) { throw "An up-to-dateness vector of $count cursors is longer than its $($Bytes.Length) bytes." }
    for ($i = 0; $i -lt $count; $i++) {
        $offset = 16 + $i * $size
        [pscustomobject]@{
            InvocationId = [guid]::new([byte[]]$Bytes[$offset..($offset + 15)])
            Usn = [BitConverter]::ToInt64($Bytes, $offset + 16)
            LastSync = $(if ($version -eq 2) { ConvertFrom-PSGPOReplicationTime -Seconds ([BitConverter]::ToInt64($Bytes, $offset + 24)) })
        }
    }
}

# The domain controllers -Target and -Scope ask for, by their DNS names: those named, those of the
# sites, of the domains or of the forest named (the ones of -EnumerationServer without a name).
function Get-PSGPOReplicationTarget {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [AllowNull()] [object[]]$Target, [string]$Scope = 'Server')

    $scopeName = switch ($Scope) { '0' { 'Server' } '1' { 'Domain' } '2' { 'Forest' } '3' { 'Site' } default { $Scope } }
    $given = @($Target | Where-Object { $null -ne $_ -and "$_" -ne '' })
    $names = [System.Collections.Generic.List[string]]::new()
    $add = {
        param($Server)
        $hostName = $Server.GetFirst('dNSHostName')
        if (-not $hostName) { Write-Warning "$($Server.DistinguishedName) has no DNS name: it is not asked." } elseif ($hostName -notin $names) { $names.Add($hostName) }
    }
    if ($scopeName -eq 'Server') {
        if (-not $given.Count) { throw [System.ArgumentException]::new('Give -Target: the domain controllers to ask.', 'Target') }
        foreach ($each in $given) { & $add (Resolve-PSGPOReplicationServer -Directory $Directory -Identity $each) }
        return , $names.ToArray()
    }
    $contexts = $Directory.GetNamingContexts()
    $sites = "CN=Sites,$($contexts.Configuration)"
    $attributes = 'objectClass', 'hasMasterNCs', 'msDS-hasMasterNCs', 'msDS-hasFullReplicaNCs'
    $bases = @(if ($scopeName -eq 'Site') {
            if ($given.Count) { foreach ($each in $given) { (Resolve-PSGPOActiveDirectoryIdentity -Directory $Directory -Identity $each -Type ReplicationSite).DistinguishedName } } else { Get-PSGPOLocalSite -Directory $Directory }
        } else { $sites })
    $domains = @(if ($scopeName -eq 'Domain') {
            if (-not $given.Count) { $Directory.Domain.DistinguishedName }
            foreach ($each in $given) {
                $text = ConvertTo-PSGPOFilterText -Value $each
                $known = @(Get-PSGPOActiveDirectoryPartition -Directory $Directory | Where-Object { $_.IsDomain -and $text -in $_.Name, $_.DnsRoot, $_.NetBiosName })[0]
                if (-not $known) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "Cannot find a domain with identity: '$text' in the forest of '$($Directory.DomainName)'.") }
                $known.Name
            }
        })
    if ($scopeName -eq 'Forest') {
        $forest = (ConvertTo-PSGPOCanonicalName -DistinguishedName $contexts.RootDomain).TrimEnd('/')
        foreach ($each in $given) { if ((ConvertTo-PSGPOFilterText -Value $each) -notin $forest, $contexts.RootDomain) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "'$each' is not the forest '$forest': name one of its domain controllers with -EnumerationServer to ask another one.") } }
    }
    foreach ($base in $bases) {
        foreach ($settings in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $base -Filter '(objectClass=nTDSDSA)' -Attribute $attributes -AllowMissing)) {
            $held = @($settings.GetText('msDS-hasMasterNCs') + $settings.GetText('hasMasterNCs') + $settings.GetText('msDS-hasFullReplicaNCs'))
            if ($domains.Count -and -not @($domains | Where-Object { $_ -in $held }).Count) { continue }
            & $add (Resolve-PSGPOReplicationServer -Directory $Directory -Identity ([GPOToolsDirectory]::GetParentDistinguishedName($settings.DistinguishedName)))
        }
    }
    , $names.ToArray()
}

# The heads of the naming contexts -Partition asks for, on one domain controller.
function Get-PSGPOReplicationHead {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [string[]]$Partition = @('Default'), [Parameter(Mandatory)] [string[]]$Attribute)

    $contexts = $Directory.GetNamingContexts()
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($each in $Partition) {
        $found = switch ($each) { { $_ -in 'Default', 'Domain' } { $contexts.Default } 'Configuration' { $contexts.Configuration } 'Schema' { $contexts.Schema } '*' { $contexts.All } default { $each } }
        foreach ($name in $found) { if ($name -notin $names) { $names.Add($name) } }
    }
    foreach ($name in $names) {
        if ($name -notin $contexts.All) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "$($Directory.Server) has no naming context '$name' (Default, Schema, Configuration, * or a distinguished name).") }
        @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $name -Scope Base -Attribute (@('objectGUID') + $Attribute))[0]
    }
}

# The NTDS Settings of the forest by objectGUID and by invocationId, to name a partner.
function Get-PSGPOReplicationSource {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $sources = @{}
    foreach ($settings in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase "CN=Sites,$($Directory.GetNamingContexts().Configuration)" -Filter '(objectClass=nTDSDSA)' -Attribute 'objectGUID', 'invocationId' -AllowMissing)) {
        foreach ($name in 'objectGUID', 'invocationId') {
            $raw = $settings.GetRaw($name)
            if ($raw.Count -and $raw[0] -is [byte[]]) { $sources["$([guid]::new([byte[]]$raw[0]))"] = $settings.DistinguishedName }
        }
    }
    $sources
}

# The partners of the naming contexts of one domain controller, as Get-ADReplicationPartnerMetadata
# returns them.
function Get-PSGPOReplicationPartner {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$HostName, [string[]]$Partition = @('Default'), [string]$PartnerType = 'Inbound')

    $kinds = switch ($PartnerType) { { $_ -in 'Outbound', '1' } { 'Outbound' } { $_ -in 'Both', '2' } { 'Inbound', 'Outbound' } default { 'Inbound' } }
    $sources = Get-PSGPOReplicationSource -Directory $Directory
    foreach ($head in @(Get-PSGPOReplicationHead -Directory $Directory -Partition $Partition -Attribute 'repsFrom', 'repsTo')) {
        $headGuid = $head.GetRaw('objectGUID')
        foreach ($kind in $kinds) {
            foreach ($value in $head.GetRaw($(if ($kind -eq 'Inbound') { 'repsFrom' } else { 'repsTo' }))) {
                try { $partner = ConvertFrom-PSGPOReplicationPartner -Bytes $value }
                catch { Write-Warning "A partner of $($head.DistinguishedName) on $HostName is not read: $($_.Exception.GetBaseException().Message)"; continue }
                $flag = { param([long]$Bit) ($partner.Flags -band $Bit) -ne 0 }
                $name = $sources["$($partner.PartnerGuid)"]
                New-PSGPOActiveDirectoryResult -TypeName 'ADReplicationPartnerMetadata', 'ADEntity' -Text $(if ($name) { $name } else { "$($partner.PartnerGuid)" }) -Property @{
                    CompressChanges = & $flag 0x10000000
                    ConsecutiveReplicationFailures = $partner.Failures
                    DisableScheduledSync = & $flag 0x8000000
                    IgnoreChangeNotifications = & $flag 0x4000000
                    IntersiteTransportGuid = $partner.TransportGuid
                    # DRS_MAIL_REP: by messages
                    IntersiteTransportType = $(if (& $flag 0x80) { 'SMTP' } else { 'IP' })
                    LastChangeUsn = $partner.LastChangeUsn
                    LastReplicationAttempt = $partner.LastAttempt
                    LastReplicationResult = $partner.LastResult
                    LastReplicationSuccess = $partner.LastSuccess
                    Partition = $head.DistinguishedName
                    PartitionGuid = $(if ($headGuid.Count -and $headGuid[0] -is [byte[]]) { [guid]::new([byte[]]$headGuid[0]) })
                    Partner = $name
                    PartnerAddress = $partner.Address
                    PartnerGuid = $partner.PartnerGuid
                    PartnerInvocationId = $partner.InvocationId
                    PartnerType = $kind
                    ScheduledSync = & $flag 0x40
                    Server = $HostName
                    SyncOnStartup = & $flag 0x20
                    TwoWaySync = & $flag 0x200
                    UsnFilter = $partner.UsnFilter
                    Writable = & $flag 0x10
                }
            }
        }
    }
}

# How far one domain controller has the changes of each of the others, as
# Get-ADReplicationUpToDatenessVectorTable returns it.
function Get-PSGPOReplicationUpToDateness {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$HostName, [string[]]$Partition = @('Default'))

    $sources = Get-PSGPOReplicationSource -Directory $Directory
    foreach ($head in @(Get-PSGPOReplicationHead -Directory $Directory -Partition $Partition -Attribute 'replUpToDateVector')) {
        $headGuid = $head.GetRaw('objectGUID')
        foreach ($value in $head.GetRaw('replUpToDateVector')) {
            try { $cursors = @(ConvertFrom-PSGPOReplicationVector -Bytes $value) }
            catch { Write-Warning "The up-to-dateness vector of $($head.DistinguishedName) on $HostName is not read: $($_.Exception.GetBaseException().Message)"; continue }
            foreach ($cursor in $cursors) {
                $name = $sources["$($cursor.InvocationId)"]
                New-PSGPOActiveDirectoryResult -TypeName 'ADReplicationUpToDatenessVectorTable', 'ADEntity' -Text $(if ($name) { $name } else { "$($cursor.InvocationId)" }) -Property @{
                    LastReplicationSuccess = $cursor.LastSync
                    Partition = $head.DistinguishedName
                    PartitionGuid = $(if ($headGuid.Count -and $headGuid[0] -is [byte[]]) { [guid]::new([byte[]]$headGuid[0]) })
                    Partner = $name
                    PartnerInvocationId = $cursor.InvocationId
                    Server = $HostName
                    UsnFilter = $cursor.Usn
                }
            }
        }
    }
}

# Asks each domain controller of -Target and -Scope, and writes what $Read gives of it (its
# directory and its name), kept by -Filter. One that does not answer is an error of its own.
function Invoke-PSGPOReplicationQuery {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters,
        [AllowNull()] [object[]]$Target,
        [Parameter(Mandatory)] [scriptblock]$Read
    )

    $connection = @{}
    foreach ($name in 'Credential', 'AuthType') { if ($BoundParameters.ContainsKey($name)) { $connection[$name] = $BoundParameters[$name] } }
    try {
        $first = $connection.Clone()
        if ($BoundParameters['EnumerationServer']) { $first.Server = $BoundParameters['EnumerationServer'] }
        $directory = Get-PSGPOActiveDirectory -BoundParameters $first
        $tree = if ($BoundParameters['Filter']) { ConvertFrom-PSGPOActiveDirectoryFilter -Filter $BoundParameters['Filter'] -SessionState $Cmdlet.SessionState }
        $names = Get-PSGPOReplicationTarget -Directory $directory -Target $Target -Scope $(if ($BoundParameters['Scope']) { "$($BoundParameters['Scope'])" } else { 'Server' })
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $Target
        return
    }
    foreach ($name in $names) {
        try {
            $results = @(& $Read (Get-PSGPOActiveDirectory -BoundParameters ($connection + @{ Server = $name })) $name)
            if ($tree) { $results = @($results | Where-Object { Test-PSGPOActiveDirectoryFilter -Tree $tree -InputObject $_ -Filter $BoundParameters['Filter'] }) }
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $name -NonTerminating:($names.Count -gt 1)
            continue
        }
        $results
    }
}

# The distinguished name of an object to replicate: the one given, else that of the object with
# this GUID, on the destination or on the source (it may not be on the destination yet).
function Resolve-PSGPOReplicatedObject {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Identity, [string]$Source, [hashtable]$Connection = @{})

    if ($Identity -isnot [string]) {
        $property = $Identity.PSObject.Properties['DistinguishedName']
        if ($property -and "$($property.Value)") { return "$($property.Value)" }
    }
    $text = "$Identity".Trim()
    if ($text -match '^[A-Za-z][\w-]*\s*=.+') { return $text }
    $found = Find-PSGPOActiveDirectoryEntry -Directory $Directory -Identity $text
    if (-not $found -and $Source) { $found = Find-PSGPOActiveDirectoryEntry -Directory (Get-PSGPOActiveDirectory -BoundParameters ($Connection + @{ Server = $Source })) -Identity $text }
    if ($found) { return $found.DistinguishedName }
    throw (New-PSGPOIdentityNotFoundException -Directory $Directory -Identity $Identity -Type Object)
}

# An object replicated now to a domain controller from its source, or from the first partner that
# has its naming context.
function Sync-PSGPOActiveDirectoryObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Destination,
        [string]$Source,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [switch]$SecretsOnly
    )

    # The topology in the memory of the session may be older than a new domain controller.
    $topology = $Directory.ReadReplicationTopology()
    $find = {
        param([string]$Name)
        $found = Find-PSGPOReplicationServer -Directory $Directory -Identity ($Name -replace ':\d+$')
        $server = if ($found) { @($topology.Servers | Where-Object DistinguishedName -EQ $found.DistinguishedName)[0] }
        if (-not $server -or -not $server.IsDomainController) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "'$Name' is not a domain controller of the forest of $($Directory.DomainName).") }
        $server
    }
    $to = & $find $Destination
    if ($Source) { $from = & $find $Source } else {
        $context = Get-PSGPONamingContextOf -Directory $Directory -DistinguishedName $DistinguishedName
        $partner = @(Get-PSGPOReplicationRequest -Directory $Directory -Destination $to -Partition $context)[0]
        if (-not $partner) { throw (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message "$($to.Name) has no partner to take $context from: give -Source.") }
        $from = @($topology.Servers | Where-Object { $_.Name -eq $partner.Source -and $_.Site -eq $partner.SourceSite })[0]
    }
    if ($from.DistinguishedName -eq $to.DistinguishedName) { throw (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message "The source and the destination are the same domain controller, $($to.Name).") }
    # In memory, there is nothing to replicate.
    if ($Directory -is [GPOToolsLdapDirectory]) { Sync-PSGPOLdapObject -Directory $Directory -Destination $to -Source $from -DistinguishedName $DistinguishedName -SecretsOnly:$SecretsOnly }
}
