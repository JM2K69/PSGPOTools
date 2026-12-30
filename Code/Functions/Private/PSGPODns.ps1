<#
    The DNS zones integrated in Active Directory and their records, read over LDAP as the DNS
    console of Windows shows them, for Windows and Samba AD domains: the dnsZone objects of
    DC=DomainDnsZones,<domain>, DC=ForestDnsZones,<forest> and CN=MicrosoftDNS,CN=System,<domain>,
    their properties (dNSProperty, [MS-DNSP] 2.3.2.1), and the values of dnsRecord of their dnsNode
    objects ([MS-DNSP] 2.3.2.2): a 24-byte header (the length of the data, the type, the version 5,
    the rank, the serial of the zone, the TTL in network order, when it was refreshed in hours since
    1601), then the data of the type. In memory, the zones and records of the JSON description.
#>

# The types of the records: their number, and the name the DNS console gives them.
$script:PSGPODnsType = [ordered]@{
    A = 1; NS = 2; CNAME = 5; SOA = 6; PTR = 12; HINFO = 13; MX = 15; TXT = 16; AAAA = 28; SRV = 33; DNAME = 39
}
$script:PSGPODnsTypeText = @{
    A = 'Host (A)'; AAAA = 'IPv6 Host (AAAA)'; CNAME = 'Alias (CNAME)'; MX = 'Mail Exchanger (MX)'; NS = 'Name Server (NS)'
    SOA = 'Start of Authority (SOA)'; SRV = 'Service Location (SRV)'; PTR = 'Pointer (PTR)'; TXT = 'Text (TXT)'; DNAME = 'Domain Alias (DNAME)'; HINFO = 'Host Information (HINFO)'
}
# The partitions of the zones: where they are, and to which DNS servers they are replicated.
$script:PSGPODnsPartition = [ordered]@{ Domain = 'DC=DomainDnsZones'; Forest = 'DC=ForestDnsZones'; Legacy = 'CN=MicrosoftDNS,CN=System' }

# An unsigned integer of $Size bytes in network order (big-endian) at $Offset.
function Get-PSGPOBigEndianNumber {
    [CmdletBinding()]
    [OutputType([long])]
    param([Parameter(Mandatory)] [byte[]]$Bytes, [Parameter(Mandatory)] [int]$Offset, [ValidateSet(2, 4)] [int]$Size = 4)

    [long]$value = 0
    for ($i = 0; $i -lt $Size; $i++) { $value = ($value -shl 8) -bor [long]$Bytes[$Offset + $i] }
    $value
}

# A name of a record (DNS_COUNT_NAME, [MS-DNSP] 2.2.2.2.2): its length, the number of its labels,
# each label after its length. Name without the final dot; Next: the offset after it.
function ConvertFrom-PSGPODnsCountName {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [byte[]]$Bytes, [Parameter(Mandatory)] [int]$Offset)

    if ($Offset + 2 -gt $Bytes.Length) { throw 'The name of a DNS record is cut short.' }
    $length = [int]$Bytes[$Offset]
    $count = [int]$Bytes[$Offset + 1]
    $labels = [System.Collections.Generic.List[string]]::new()
    $position = $Offset + 2
    for ($i = 0; $i -lt $count -and $position -lt $Bytes.Length; $i++) {
        $size = [int]$Bytes[$position]
        if (-not $size -or $position + 1 + $size -gt $Bytes.Length) { break }
        $labels.Add([System.Text.Encoding]::UTF8.GetString($Bytes, $position + 1, $size))
        $position += 1 + $size
    }
    @{ Name = $labels -join '.'; Next = $Offset + 2 + $length }
}

# The data of a record as the DNS console shows it, from its fields.
function Format-PSGPODnsRecordData {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsRecord]$Record)

    switch ($Record.Type) {
        { $_ -in 'A', 'AAAA' } { return $Record.Address }
        { $_ -in 'CNAME', 'NS', 'PTR', 'DNAME' } { return "$($Record.Target)." }
        'MX' { return "[$($Record.Preference)] $($Record.Target)." }
        'SRV' { return "[$($Record.Priority)][$($Record.Weight)][$($Record.Port)] $($Record.Target)." }
        'SOA' { return "[$($Record.SerialNumber)], $($Record.PrimaryServer)., $($Record.ResponsiblePerson)." }
        'TXT' { return @($Record.Text) -join ' ' }
        default { return $Record.Data }
    }
}

# The full name of a node of a zone: the zone itself for @.
function Get-PSGPODnsHostName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Zone, [Parameter(Mandatory)] [string]$Name)

    if ($Name -eq '@' -or -not $Name) { return $Zone }
    "$Name.$Zone"
}

# A value of dnsRecord as a record of the zone $Zone, of its node $Name; $null for a record of a
# deleted node (type 0, a tombstone).
function ConvertFrom-PSGPODnsRecordValue {
    [CmdletBinding()]
    [OutputType([GPOToolsDnsRecord])]
    param(
        [Parameter(Mandatory)] [byte[]]$Bytes,
        [Parameter(Mandatory)] [string]$Zone,
        [Parameter(Mandatory)] [string]$Name,
        [string]$NodeDistinguishedName
    )

    if ($Bytes.Length -lt 24) { throw "A DNS record of $Name is cut short ($($Bytes.Length) bytes)." }
    $length = [BitConverter]::ToUInt16($Bytes, 0)
    $number = [int][BitConverter]::ToUInt16($Bytes, 2)
    if ($number -eq 0) { return $null }
    if (24 + $length -gt $Bytes.Length) { throw "A DNS record of $Name is cut short ($length bytes of data, $($Bytes.Length - 24) there)." }
    $type = @($script:PSGPODnsType.Keys | Where-Object { $script:PSGPODnsType[$_] -eq $number })[0]
    if (-not $type) { $type = "TYPE$number" }
    $hours = [BitConverter]::ToUInt32($Bytes, 20)
    $record = [GPOToolsDnsRecord]@{
        Zone = $Zone; Name = $Name; HostName = Get-PSGPODnsHostName -Zone $Zone -Name $Name; Type = $type
        Serial = [BitConverter]::ToUInt32($Bytes, 8); TimeToLive = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset 12)
        TimeStamp = $(if ($hours) { [datetime]::new(1601, 1, 1, 0, 0, 0, [DateTimeKind]::Utc).AddHours($hours) })
        NodeDistinguishedName = $NodeDistinguishedName; Raw = $Bytes
    }
    $data = 24
    switch ($type) {
        'A' { $record.Address = [System.Net.IPAddress]::new([byte[]]$Bytes[$data..($data + 3)]).ToString() }
        'AAAA' { $record.Address = [System.Net.IPAddress]::new([byte[]]$Bytes[$data..($data + 15)]).ToString() }
        { $_ -in 'CNAME', 'NS', 'PTR', 'DNAME' } { $record.Target = (ConvertFrom-PSGPODnsCountName -Bytes $Bytes -Offset $data).Name }
        'MX' {
            $record.Preference = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset $data -Size 2)
            $record.Target = (ConvertFrom-PSGPODnsCountName -Bytes $Bytes -Offset ($data + 2)).Name
        }
        'SRV' {
            $record.Priority = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset $data -Size 2)
            $record.Weight = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset ($data + 2) -Size 2)
            $record.Port = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset ($data + 4) -Size 2)
            $record.Target = (ConvertFrom-PSGPODnsCountName -Bytes $Bytes -Offset ($data + 6)).Name
        }
        'SOA' {
            $record.SerialNumber = [uint32](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset $data)
            $record.Refresh = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset ($data + 4))
            $record.Retry = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset ($data + 8))
            $record.Expire = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset ($data + 12))
            $record.MinimumTimeToLive = [int](Get-PSGPOBigEndianNumber -Bytes $Bytes -Offset ($data + 16))
            $primary = ConvertFrom-PSGPODnsCountName -Bytes $Bytes -Offset ($data + 20)
            $record.PrimaryServer = $primary.Name
            $record.ResponsiblePerson = (ConvertFrom-PSGPODnsCountName -Bytes $Bytes -Offset $primary.Next).Name
        }
        'TXT' {
            $strings = [System.Collections.Generic.List[string]]::new()
            $position = $data
            while ($position -lt $data + $length) {
                $size = [int]$Bytes[$position]
                if ($position + 1 + $size -gt $data + $length) { break }
                $strings.Add([System.Text.Encoding]::UTF8.GetString($Bytes, $position + 1, $size))
                $position += 1 + $size
            }
            $record.Text = $strings.ToArray()
        }
        default { $record.Data = [System.BitConverter]::ToString([byte[]]$Bytes[$data..($data + $length - 1)]).Replace('-', ' ') }
    }
    $record.Data = Format-PSGPODnsRecordData -Record $record
    $record
}

# The properties of a zone (the values of its dNSProperty): by their identifier, their data. The
# length of the name of a property is not used ([MS-DNSP]: it MUST be ignored).
function ConvertFrom-PSGPODnsProperty {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowEmptyCollection()] [object[]]$Value = @())

    $properties = @{}
    foreach ($bytes in @($Value | Where-Object { $_ })) {
        $bytes = [byte[]]$bytes
        if ($bytes.Length -lt 20) { continue }
        $length = [int][BitConverter]::ToUInt32($bytes, 0)
        $id = [int][BitConverter]::ToUInt32($bytes, 16)
        # The DNS server of Windows writes properties without data: an empty array, never $null (what
        # an if gives of one).
        $properties[$id] = [byte[]]::new(0)
        if ($length -gt 0 -and 20 + $length -le $bytes.Length) { $properties[$id] = [byte[]]$bytes[20..(19 + $length)] }
    }
    $properties
}

# What a zone is by its name: Forward, Reverse, RootHints (RootDNSServers), TrustAnchors.
function Get-PSGPODnsZoneKind {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Name)

    if ($Name -eq 'RootDNSServers') { return 'RootHints' }
    if ($Name -eq '..TrustAnchors') { return 'TrustAnchors' }
    if ($Name -match '\.(in-addr|ip6)\.arpa$') { return 'Reverse' }
    'Forward'
}

# The properties of a zone set from its dNSProperty: its type, its dynamic updates, its aging.
function Set-PSGPODnsZoneProperty {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object in memory, read.')]
    param([Parameter(Mandatory)] [GPOToolsDnsZone]$Zone, [Parameter(Mandatory)] [hashtable]$Property)

    $number = { param([int]$Id) if ($Property.ContainsKey($Id) -and $Property[$Id].Length -ge 4) { [BitConverter]::ToUInt32($Property[$Id], 0) } elseif ($Property.ContainsKey($Id) -and $Property[$Id].Length) { [uint32]$Property[$Id][0] } }
    $type = & $number 0x01
    if ($null -ne $type) { $Zone.ZoneType = @('Cache', 'Primary', 'Secondary', 'Stub', 'Forwarder')[[Math]::Min([int]$type, 4)] }
    $update = & $number 0x02
    if ($null -ne $update) { $Zone.DynamicUpdate = @('None', 'NonsecureAndSecure', 'Secure')[[Math]::Min([int]$update, 2)] }
    $noRefresh = & $number 0x10
    if ($noRefresh) { $Zone.NoRefreshInterval = [int]$noRefresh }
    $refresh = & $number 0x20
    if ($refresh) { $Zone.RefreshInterval = [int]$refresh }
    $aging = & $number 0x40
    if ($null -ne $aging) { $Zone.AgingEnabled = [bool]$aging }
    # The servers that may scavenge: an IP4_ARRAY (a count, then the addresses).
    if ($Property.ContainsKey(0x11) -and $Property[0x11].Length -ge 4) {
        $bytes = $Property[0x11]
        $count = [BitConverter]::ToUInt32($bytes, 0)
        $Zone.ScavengingServers = [string[]]@(for ($i = 0; $i -lt $count -and 4 + 4 * ($i + 1) -le $bytes.Length; $i++) { [System.Net.IPAddress]::new([byte[]]$bytes[(4 + 4 * $i)..(7 + 4 * $i)]).ToString() })
    }
}

# The distinguished names of the partitions of the zones of a domain: by partition (Domain,
# Forest, Legacy).
function Get-PSGPODnsPartitionName {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)] [string]$DomainDistinguishedName, [Parameter(Mandatory)] [string]$ForestDistinguishedName)

    [ordered]@{
        Domain = "$($script:PSGPODnsPartition.Domain),$DomainDistinguishedName"
        Forest = "$($script:PSGPODnsPartition.Forest),$ForestDistinguishedName"
        Legacy = "$($script:PSGPODnsPartition.Legacy),$DomainDistinguishedName"
    }
}

# The zones of a domain over LDAP: those of its three partitions (a partition the domain does not
# have left out), the forward ones then the reverse ones, by name.
function Read-PSGPOLdapDnsZone {
    [CmdletBinding()]
    [OutputType([GPOToolsDnsZone])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $root = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'rootDomainNamingContext'
        $forest = Get-PSGPOLdapValue -Entry $root -Name 'rootDomainNamingContext'
        if (-not $forest) { $forest = $Directory.Domain.DistinguishedName }
        $partitions = Get-PSGPODnsPartitionName -DomainDistinguishedName $Directory.Domain.DistinguishedName -ForestDistinguishedName $forest
        $zones = foreach ($partition in $partitions.Keys) {
            foreach ($entry in @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $partitions[$partition] -Scope Subtree -Filter '(objectClass=dnsZone)' -Attribute 'name', 'dNSProperty', 'whenCreated' -BinaryAttribute 'dNSProperty' -AllowMissing)) {
                $name = Get-PSGPOLdapValue -Entry $entry -Name 'name'
                # A zone being moved, or a deleted one, under the name a move gives it.
                if ($name -like '..InProgress-*' -or $name -like '..Deleted-*') { continue }
                $zone = [GPOToolsDnsZone]@{ Name = $name; DistinguishedName = $entry.DistinguishedName; Partition = $partition; Kind = Get-PSGPODnsZoneKind -Name $name }
                $created = Get-PSGPOLdapValue -Entry $entry -Name 'whenCreated'
                if ($created) { $zone.WhenCreated = ConvertFrom-PSGPOGeneralizedTime -Value $created }
                Set-PSGPODnsZoneProperty -Zone $zone -Property (ConvertFrom-PSGPODnsProperty -Value @($entry.Attributes['dNSProperty']))
                $zone
            }
        }
    } finally {
        $connection.Dispose()
    }
    @($zones | Sort-Object @{ Expression = { @('Forward', 'Reverse', 'RootHints', 'TrustAnchors').IndexOf($_.Kind) } }, Name, @{ Expression = { @($script:PSGPODnsPartition.Keys).IndexOf($_.Partition) } })
}

# The records of a zone over LDAP: the values of dnsRecord of its nodes, a node deleted
# (dNSTombstoned) left out; by name, the zone itself first.
function Read-PSGPOLdapDnsRecord {
    [CmdletBinding()]
    [OutputType([GPOToolsDnsRecord])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone)

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $records = foreach ($entry in @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Zone.DistinguishedName -Scope OneLevel -Filter '(objectClass=dnsNode)' -Attribute 'name', 'dnsRecord', 'dNSTombstoned' -BinaryAttribute 'dnsRecord')) {
            if ("$(Get-PSGPOLdapValue -Entry $entry -Name 'dNSTombstoned')" -eq 'TRUE') { continue }
            $name = Get-PSGPOLdapValue -Entry $entry -Name 'name'
            foreach ($value in @($entry.Attributes['dnsRecord'] | Where-Object { $_ })) {
                try {
                    ConvertFrom-PSGPODnsRecordValue -Bytes ([byte[]]$value) -Zone $Zone.Name -Name $name -NodeDistinguishedName $entry.DistinguishedName
                } catch {
                    Write-Warning "A DNS record of $name in $($Zone.Name) is not read: $($_.Exception.Message)"
                }
            }
        }
    } finally {
        $connection.Dispose()
    }
    Get-PSGPOSortedDnsRecord -Record @($records | Where-Object { $_ })
}

# Records as the DNS console lists them: the zone itself first (its SOA, its NS), then by name.
function Get-PSGPOSortedDnsRecord {
    [CmdletBinding()]
    [OutputType([GPOToolsDnsRecord])]
    param([AllowEmptyCollection()] [GPOToolsDnsRecord[]]$Record = @())

    $order = @('SOA', 'NS')
    @($Record | Sort-Object @{ Expression = { $_.Name -ne '@' } }, @{ Expression = { $_.Name } }, @{ Expression = { $i = $order.IndexOf($_.Type); if ($i -lt 0) { 9 } else { $i } } }, Type, Data)
}

# The zones and records of the JSON description of a directory in memory (its dns: { zones }), as
# a domain controller would have them.
function Import-PSGPOMemoryDnsData {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A directory in memory, made.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [AllowNull()] [object]$Data)

    $Directory.DnsZones = [GPOToolsDnsZone[]]@()
    $Directory.DnsRecordData = @{}
    $Directory.DnsSecurityItems = @{}
    if (-not $Data) { return }
    $Directory.DnsMemorySecurity = ConvertFrom-PSGPOMemorySecurityEntry -Entry $Data
    $partitions = Get-PSGPODnsPartitionName -DomainDistinguishedName $Directory.Domain.DistinguishedName -ForestDistinguishedName $Directory.Domain.DistinguishedName
    $zones = [System.Collections.Generic.List[GPOToolsDnsZone]]::new()
    foreach ($item in @($Data['zones'])) {
        $name = "$($item['name'])".Trim().TrimEnd('.')
        if (-not $name) { throw 'A DNS zone of the description has no name.' }
        $partition = if ($item['partition']) { "$($item['partition'])" } else { 'Domain' }
        if (-not $partitions.Contains($partition)) { throw "The DNS zone $name is in the partition ${partition}: Domain, Forest or Legacy." }
        $zone = [GPOToolsDnsZone]@{
            Name = $name; DistinguishedName = "DC=$name,CN=MicrosoftDNS,$($partitions[$partition])"; Partition = $partition; Kind = Get-PSGPODnsZoneKind -Name $name
            DynamicUpdate = $(if ($item['dynamicUpdate']) { "$($item['dynamicUpdate'])" } else { 'Secure' })
        }
        if ($zone.DynamicUpdate -notin 'None', 'NonsecureAndSecure', 'Secure') { throw "The dynamic updates of $name are $($zone.DynamicUpdate): None, NonsecureAndSecure or Secure." }
        $aging = $item['aging']
        if ($aging) {
            $zone.AgingEnabled = [bool]$aging['enabled']
            if ($aging['noRefreshHours']) { $zone.NoRefreshInterval = [int]$aging['noRefreshHours'] }
            if ($aging['refreshHours']) { $zone.RefreshInterval = [int]$aging['refreshHours'] }
        }
        $zone.MemorySecurity = ConvertFrom-PSGPOMemorySecurityEntry -Entry $item
        $records = [System.Collections.Generic.List[GPOToolsDnsRecord]]::new()
        foreach ($entry in @($item['records'])) { $records.Add((New-PSGPOMemoryDnsRecord -Zone $name -Data $entry)) }
        $zones.Add($zone)
        $Directory.DnsRecordData[$name] = $records
    }
    $Directory.DnsZones = [GPOToolsDnsZone[]]@($zones | Sort-Object @{ Expression = { @('Forward', 'Reverse', 'RootHints', 'TrustAnchors').IndexOf($_.Kind) } }, Name)
}

# A record of the JSON description: { name (@ for the zone), type, data, ttl, timestamp (ISO 8601:
# dynamic, else static), preference (MX), priority, weight, port (SRV), text (TXT: strings), and
# for the SOA serial, primaryServer, responsiblePerson, refresh, retry, expire, minimumTtl }.
function New-PSGPOMemoryDnsRecord {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object in memory, made.')]
    [OutputType([GPOToolsDnsRecord])]
    param([Parameter(Mandatory)] [string]$Zone, [Parameter(Mandatory)] [System.Collections.IDictionary]$Data)

    $name = if ($Data['name']) { "$($Data['name'])" } else { '@' }
    $type = "$($Data['type'])".ToUpperInvariant()
    if (-not $script:PSGPODnsType.Contains($type)) { throw "The DNS record $name of $Zone is of type '$type': $($script:PSGPODnsType.Keys -join ', ')." }
    $value = "$($Data['data'])".Trim().TrimEnd('.')
    $record = [GPOToolsDnsRecord]@{
        Zone = $Zone; Name = $name; HostName = Get-PSGPODnsHostName -Zone $Zone -Name $name; Type = $type
        TimeToLive = $(if ($null -ne $Data['ttl']) { [int]$Data['ttl'] } else { 3600 }); Serial = $(if ($Data['serial']) { [uint32]$Data['serial'] } else { 1 })
        TimeStamp = $(if ($Data['timestamp']) { ([datetime]$Data['timestamp']).ToUniversalTime() })
    }
    switch ($type) {
        { $_ -in 'A', 'AAAA' } {
            $address = $null
            if (-not [System.Net.IPAddress]::TryParse($value, [ref]$address) -or ($type -eq 'A') -ne ($address.AddressFamily -eq 'InterNetwork')) { throw "The DNS record $name of $Zone has the address '$value', not one of $type." }
            $record.Address = $address.ToString()
        }
        { $_ -in 'CNAME', 'NS', 'PTR', 'DNAME' } { $record.Target = $value }
        'MX' { $record.Target = $value; $record.Preference = [int]$Data['preference'] }
        'SRV' { $record.Target = $value; $record.Priority = [int]$Data['priority']; $record.Weight = [int]$Data['weight']; $record.Port = [int]$Data['port'] }
        'TXT' { $record.Text = [string[]]@(if ($Data['text']) { @($Data['text']) } else { $value }) }
        'SOA' {
            $record.SerialNumber = [uint32]$(if ($Data['serial']) { $Data['serial'] } else { 1 })
            $record.PrimaryServer = "$($Data['primaryServer'])".TrimEnd('.')
            $record.ResponsiblePerson = "$($Data['responsiblePerson'])".TrimEnd('.')
            $record.Refresh = $(if ($Data['refresh']) { [int]$Data['refresh'] } else { 900 })
            $record.Retry = $(if ($Data['retry']) { [int]$Data['retry'] } else { 600 })
            $record.Expire = $(if ($Data['expire']) { [int]$Data['expire'] } else { 86400 })
            $record.MinimumTimeToLive = $(if ($Data['minimumTtl']) { [int]$Data['minimumTtl'] } else { 3600 })
        }
        'HINFO' { $record.Data = $value }
    }
    $record.Data = Format-PSGPODnsRecordData -Record $record
    $record
}

# The records of a zone of a directory in memory, sorted as the console lists them.
function Read-PSGPOMemoryDnsRecord {
    [CmdletBinding()]
    [OutputType([GPOToolsDnsRecord])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone)

    $records = if ($Directory.DnsRecordData -and $Directory.DnsRecordData.ContainsKey($Zone.Name)) { $Directory.DnsRecordData[$Zone.Name] } else { @() }
    Get-PSGPOSortedDnsRecord -Record @($records)
}

# A zone of the domain by its name (or the zone object itself), or an error naming those there are.
function Resolve-PSGPODnsZone {
    [CmdletBinding()]
    [OutputType([GPOToolsDnsZone])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Zone)

    if ($Zone -is [GPOToolsDnsZone]) { return $Zone }
    $name = "$Zone".Trim().TrimEnd('.')
    $zones = @($Directory.GetDnsZones())
    $found = @($zones | Where-Object { [string]::Equals($_.Name, $name, [System.StringComparison]::OrdinalIgnoreCase) -or [string]::Equals($_.DistinguishedName, $name, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($found.Count) { return $found[0] }
    throw "No DNS zone '$name' in $($Directory.DomainName): $(@($zones | Where-Object Kind -In 'Forward', 'Reverse' | ForEach-Object { $_.Name }) -join ', ')."
}
