<#
    The topology of the replication of a forest (PSGPOReplicationSite.ps1 classes), read from the entries
    below CN=Sites of its configuration partition in one search (SearchEntries of the directory:
    over LDAP, or the entries of a directory in memory), as Active Directory Sites and Services
    shows it. In memory, the entries are made from the JSON description (its sites), else a forest
    of one site, Default-First-Site-Name, with the domain controllers of the domain.
#>

# The attributes read for the topology; schedule is read as bytes.
$script:PSGPOSiteAttribute = @(
    'objectClass', 'name', 'description', 'location', 'siteObject', 'siteList', 'siteLinkList', 'cost', 'replInterval', 'options', 'schedule', 'dNSHostName',
    'serverReference', 'bridgeheadTransportList', 'fromServer', 'enabledConnection', 'transportType', 'interSiteTopologyGenerator', 'whenCreated'
)
$script:PSGPOSiteClassFilter = '(|(objectClass=site)(objectClass=subnet)(objectClass=interSiteTransport)(objectClass=siteLink)(objectClass=siteLinkBridge)(objectClass=server)(objectClass=nTDSDSA)(objectClass=nTDSSiteSettings)(objectClass=nTDSConnection))'

# The kind of an entry of the topology by its classes; '' for another one.
function Get-PSGPOSiteEntryKind {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDirectoryEntry]$Entry)

    $classes = @($Entry.GetValues('objectClass') | ForEach-Object { "$_" })
    foreach ($kind in 'nTDSConnection', 'nTDSDSA', 'nTDSSiteSettings', 'server', 'siteLinkBridge', 'siteLink', 'interSiteTransport', 'subnet', 'site') {
        if ($classes -contains $kind) { return $kind }
    }
    ''
}

# A number of an entry ($Default when it has none or it is not one).
function Get-PSGPOSiteEntryNumber {
    [CmdletBinding()]
    [OutputType([long])]
    param([Parameter(Mandatory)] [GPOToolsDirectoryEntry]$Entry, [Parameter(Mandatory)] [string]$Attribute, [long]$Default = 0)

    $parsed = [long]0
    if ([long]::TryParse("$($Entry.GetValue($Attribute))", [ref]$parsed)) { return $parsed }
    $Default
}

# The schedule of an entry; $null when it has none (always) or it cannot be read (said in the log).
function Get-PSGPOSiteEntrySchedule {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationSchedule])]
    param([Parameter(Mandatory)] [GPOToolsDirectoryEntry]$Entry)

    $value = $Entry.GetValue('schedule')
    if ($null -eq $value) { return $null }
    try {
        $bytes = if ($value -is [byte[]]) { $value } else { [Convert]::FromBase64String("$value") }
        [GPOToolsReplicationSchedule]::FromBytes($bytes)
    } catch {
        Write-PSGPOLogEntry -Level Warning -Source 'Sites' -Message "The schedule of $($Entry.DistinguishedName) is not read: $($_.Exception.Message)"
        $null
    }
}

# The time an entry was created ($null when it does not say).
function Get-PSGPOSiteEntryTime {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectoryEntry]$Entry)

    $value = $Entry.GetValue('whenCreated')
    if ($value) { ConvertFrom-PSGPOGeneralizedTime -Value "$value" }
}

# The key to sort subnets by: IPv4 first, then by their address and their length.
function Get-PSGPOSubnetSortKey {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Name)

    $parts = $Name.Split('/')
    $address = $null
    if ([System.Net.IPAddress]::TryParse($parts[0], [ref]$address)) {
        $bytes = $address.GetAddressBytes()
        $family = if ($bytes.Length -eq 4) { '4' } else { '6' }
        return '{0}{1}/{2:D3}' -f $family, [Convert]::ToHexString($bytes).PadLeft(32, '0'), $(if ($parts.Count -gt 1) { [int]$parts[1] } else { 0 })
    }
    "9$Name"
}

# The topology of the replication of the forest of a directory: the entries below CN=Sites of its
# configuration partition, read in one search, made into its sites, subnets, transports, site
# links, bridges, servers and connections; each list by name (the subnets by address).
function Read-PSGPOReplicationTopology {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationTopology])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $contexts = $Directory.GetNamingContexts()
    $topology = [GPOToolsReplicationTopology]::new()
    $topology.ConfigurationNamingContext = $contexts.Configuration
    $topology.SitesDistinguishedName = "CN=Sites,$($contexts.Configuration)"
    $entries = @($Directory.SearchEntries($topology.SitesDistinguishedName, 'Subtree', $script:PSGPOSiteClassFilter, [string[]]$script:PSGPOSiteAttribute, [string[]]@('schedule')))
    $byKind = @{}
    foreach ($entry in $entries) {
        $kind = Get-PSGPOSiteEntryKind -Entry $entry
        if (-not $kind) { continue }
        if (-not $byKind.ContainsKey($kind)) { $byKind[$kind] = [System.Collections.Generic.List[GPOToolsDirectoryEntry]]::new() }
        $byKind[$kind].Add($entry)
    }
    $list = { param([string]$Kind) if ($byKind.ContainsKey($Kind)) { $byKind[$Kind] } else { @() } }
    $parent = { param([string]$Dn) [GPOToolsDirectory]::GetParentDistinguishedName($Dn) }
    $rdn = { param([string]$Dn) if ($Dn) { [GPOToolsDirectory]::GetRdnValue($Dn) } else { '' } }
    $texts = { param($Entry, [string]$Name) , [string[]]@($Entry.GetValues($Name) | Where-Object { $_ } | ForEach-Object { "$_" }) }

    # The sites, by DN.
    $sites = [System.Collections.Generic.Dictionary[string, GPOToolsReplicationSite]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in (& $list 'site')) {
        $sites[$entry.DistinguishedName] = [GPOToolsReplicationSite]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; Description = "$($entry.GetValue('description'))"; Location = "$($entry.GetValue('location'))"
            WhenCreated = Get-PSGPOSiteEntryTime -Entry $entry
        }
    }
    foreach ($entry in (& $list 'nTDSSiteSettings')) {
        $site = $null
        if (-not $sites.TryGetValue((& $parent $entry.DistinguishedName), [ref]$site)) { continue }
        $site.SiteSettingsDistinguishedName = $entry.DistinguishedName
        $site.SiteSettingsOptions = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'options')
        $site.UniversalGroupCaching = ($site.SiteSettingsOptions -band 0x20) -ne 0
        # The generator is named by its NTDS Settings: the server above them.
        $generator = "$($entry.GetValue('interSiteTopologyGenerator'))"
        if ($generator) { $site.InterSiteTopologyGenerator = & $rdn (& $parent $generator) }
    }

    # The transports, by DN.
    $transports = [System.Collections.Generic.Dictionary[string, GPOToolsReplicationTransport]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in (& $list 'interSiteTransport')) {
        $options = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'options')
        $transports[$entry.DistinguishedName] = [GPOToolsReplicationTransport]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; Options = $options; Description = "$($entry.GetValue('description'))"
            IgnoreSchedules = ($options -band 0x1) -ne 0; BridgeAllSiteLinks = ($options -band 0x2) -eq 0
        }
    }

    $subnets = foreach ($entry in (& $list 'subnet')) {
        $siteDn = "$($entry.GetValue('siteObject'))"
        $subnet = [GPOToolsReplicationSubnet]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; SiteDistinguishedName = $siteDn; Site = & $rdn $siteDn
            Description = "$($entry.GetValue('description'))"; Location = "$($entry.GetValue('location'))"; WhenCreated = Get-PSGPOSiteEntryTime -Entry $entry
        }
        $site = $null
        if ($siteDn -and $sites.TryGetValue($siteDn, [ref]$site)) { $site.Subnets += $subnet.Name }
        $subnet
    }

    $links = foreach ($entry in (& $list 'siteLink')) {
        $options = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'options')
        $siteDns = & $texts $entry 'siteList'
        $link = [GPOToolsReplicationSiteLink]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; Transport = & $rdn (& $parent $entry.DistinguishedName)
            SiteDistinguishedNames = $siteDns; Sites = [string[]]@($siteDns | ForEach-Object { & $rdn $_ } | Sort-Object)
            Cost = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'cost' -Default 100); ReplicationInterval = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'replInterval' -Default 180)
            Options = $options; ChangeNotification = ($options -band 0x1) -ne 0; Description = "$($entry.GetValue('description'))"
            Schedule = Get-PSGPOSiteEntrySchedule -Entry $entry; WhenCreated = Get-PSGPOSiteEntryTime -Entry $entry
        }
        foreach ($siteDn in $siteDns) { $site = $null; if ($sites.TryGetValue($siteDn, [ref]$site)) { $site.SiteLinks += $link.Name } }
        $link
    }

    $bridges = foreach ($entry in (& $list 'siteLinkBridge')) {
        $linkDns = & $texts $entry 'siteLinkList'
        [GPOToolsReplicationSiteLinkBridge]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; Transport = & $rdn (& $parent $entry.DistinguishedName)
            SiteLinkDistinguishedNames = $linkDns; SiteLinks = [string[]]@($linkDns | ForEach-Object { & $rdn $_ } | Sort-Object)
            Description = "$($entry.GetValue('description'))"; WhenCreated = Get-PSGPOSiteEntryTime -Entry $entry
        }
    }

    # The servers, by DN; a server is in CN=Servers of its site.
    $servers = [System.Collections.Generic.Dictionary[string, GPOToolsReplicationServer]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in (& $list 'server')) {
        $siteDn = & $parent (& $parent $entry.DistinguishedName)
        $server = [GPOToolsReplicationServer]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; SiteDistinguishedName = $siteDn; Site = & $rdn $siteDn
            DnsHostName = "$($entry.GetValue('dNSHostName'))"; Computer = "$($entry.GetValue('serverReference'))"; Description = "$($entry.GetValue('description'))"
            BridgeheadTransports = [string[]]@((& $texts $entry 'bridgeheadTransportList') | ForEach-Object { & $rdn $_ })
            WhenCreated = Get-PSGPOSiteEntryTime -Entry $entry
        }
        $servers[$entry.DistinguishedName] = $server
        $site = $null
        if ($sites.TryGetValue($siteDn, [ref]$site)) { $site.Servers += $server.Name }
    }
    $settings = @{}
    foreach ($entry in (& $list 'nTDSDSA')) {
        $server = $null
        if (-not $servers.TryGetValue((& $parent $entry.DistinguishedName), [ref]$server)) { continue }
        $server.IsDomainController = $true
        $server.NtdsSettingsDistinguishedName = $entry.DistinguishedName
        $server.NtdsSettingsOptions = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'options')
        $server.IsGlobalCatalog = ($server.NtdsSettingsOptions -band 0x1) -ne 0
        $server.IsReadOnly = @($entry.GetValues('objectClass') | Where-Object { "$_" -eq 'nTDSDSARO' }).Count -gt 0
        $settings[$entry.DistinguishedName.ToLowerInvariant()] = $server
    }

    $connections = foreach ($entry in (& $list 'nTDSConnection')) {
        $to = $settings[(& $parent $entry.DistinguishedName).ToLowerInvariant()]
        $fromDn = "$($entry.GetValue('fromServer'))"
        $from = if ($fromDn) { $settings[$fromDn.ToLowerInvariant()] }
        $options = [int](Get-PSGPOSiteEntryNumber -Entry $entry -Attribute 'options')
        [GPOToolsReplicationConnection]@{
            Name = $entry.Name; DistinguishedName = $entry.DistinguishedName
            Server = $(if ($to) { $to.Name } else { & $rdn (& $parent (& $parent $entry.DistinguishedName)) }); Site = $(if ($to) { $to.Site } else { '' })
            FromServerDistinguishedName = $fromDn
            # A server of another forest, or deleted: the RDN of the server above its NTDS Settings.
            FromServer = $(if ($from) { $from.Name } elseif ($fromDn) { & $rdn (& $parent $fromDn) } else { '' }); FromSite = $(if ($from) { $from.Site } else { '' })
            Transport = & $rdn "$($entry.GetValue('transportType'))"
            Enabled = "$($entry.GetValue('enabledConnection'))" -ne 'FALSE'; Options = $options; IsGenerated = ($options -band 0x1) -ne 0
            Description = "$($entry.GetValue('description'))"; Schedule = Get-PSGPOSiteEntrySchedule -Entry $entry; WhenCreated = Get-PSGPOSiteEntryTime -Entry $entry
        }
    }

    foreach ($site in $sites.Values) {
        $site.Subnets = [string[]]@($site.Subnets | Sort-Object { Get-PSGPOSubnetSortKey -Name $_ })
        $site.Servers = [string[]]@($site.Servers | Sort-Object)
        $site.SiteLinks = [string[]]@($site.SiteLinks | Sort-Object)
    }
    $topology.Sites = [GPOToolsReplicationSite[]]@($sites.Values | Sort-Object Name)
    $topology.Subnets = [GPOToolsReplicationSubnet[]]@($subnets | Sort-Object { Get-PSGPOSubnetSortKey -Name $_.Name })
    $topology.Transports = [GPOToolsReplicationTransport[]]@($transports.Values | Sort-Object Name)
    $topology.SiteLinks = [GPOToolsReplicationSiteLink[]]@($links | Sort-Object Transport, Name)
    $topology.SiteLinkBridges = [GPOToolsReplicationSiteLinkBridge[]]@($bridges | Sort-Object Transport, Name)
    $topology.Servers = [GPOToolsReplicationServer[]]@($servers.Values | Sort-Object Site, Name)
    $topology.Connections = [GPOToolsReplicationConnection[]]@($connections | Sort-Object Site, Server, FromServer, Name)
    $topology
}

# A schedule of the JSON description: { default (the quarters of each hour, 0 to 15: 15 by default),
# hours: [ { days (0 Sunday ... 6 Saturday; all by default), from, to (hours UTC, to excluded),
# value (0 to 15) } ] }; or a number, the same for every hour. $null without one.
function ConvertFrom-PSGPOScheduleData {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationSchedule])]
    param([AllowNull()] [object]$Data)

    if ($null -eq $Data) { return $null }
    if ($Data -is [int] -or $Data -is [long]) { return [GPOToolsReplicationSchedule]::new([byte]$Data) }
    $schedule = [GPOToolsReplicationSchedule]::new([byte]$(if ($null -ne $Data['default']) { [int]$Data['default'] } else { 15 }))
    foreach ($range in @($Data['hours'] | Where-Object { $_ })) {
        $days = if ($range['days']) { @($range['days']) } else { 0..6 }
        $from = if ($null -ne $range['from']) { [int]$range['from'] } else { 0 }
        $to = if ($null -ne $range['to']) { [int]$range['to'] } else { 24 }
        if ($from -lt 0 -or $to -gt 24 -or $from -ge $to) { throw "A range of hours of a schedule is from $from to ${to}: from 0 to 24, from before to." }
        foreach ($day in $days) {
            if ([int]$day -lt 0 -or [int]$day -gt 6) { throw "A day of a schedule is ${day}: 0 (Sunday) to 6 (Saturday)." }
            for ($hour = $from; $hour -lt $to; $hour++) { $schedule.SetHour([int]$day, $hour, [byte][int]$range['value']) }
        }
    }
    $schedule
}

# The entries of the topology of a directory in memory, from the sites of its JSON description:
# { sites: [ { name, description, location, universalGroupCaching, servers: [ { name, computer (the
# name of its computer; its DNS name from it), dnsHostName, description, domainController (true by
# default), globalCatalog, readOnly, bridgehead (transports), connections: [ { name, from (a
# server), generated, enabled (true by default), description, schedule } ] } ] } ], subnets: [ { name
# (10.1.0.0/16), site, description, location } ], transports: { IP: { bridgeAllSiteLinks,
# ignoreSchedules }, SMTP: {...} }, siteLinks: [ { name, transport (IP by default), sites, cost,
# replicationInterval, changeNotification, description, schedule } ], siteLinkBridges: [ { name,
# transport, siteLinks, description } ] }. Without them, one site, Default-First-Site-Name, with the
# domain controllers of the domain, in the site link DEFAULTIPSITELINK.
function Import-PSGPOMemorySiteData {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A directory in memory, made.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [AllowNull()] [object]$Data)

    $contexts = Get-PSGPOMemoryNamingContext -Directory $Directory
    $configuration = $contexts.Configuration
    $domainControllers = @(foreach ($list in @(if ($Directory.MemoryObjects) { $Directory.MemoryObjects.Values })) { foreach ($object in $list) { if ($object -is [GPOToolsComputer] -and $object.IsDomainController) { $object } } })
    if (-not $Data) {
        $Data = @{
            sites = @(@{ name = 'Default-First-Site-Name'; servers = @($domainControllers | Sort-Object Name | ForEach-Object { @{ name = $_.Name; computer = $_.Name; globalCatalog = $true } }) })
            siteLinks = @(@{ name = 'DEFAULTIPSITELINK'; sites = @('Default-First-Site-Name') })
        }
    }
    $sitesDn = "CN=Sites,$configuration"
    $add = { param([string]$Dn, [System.Collections.IDictionary]$Attributes) $null = Add-PSGPOMemoryEntry -Directory $Directory -DistinguishedName $Dn -Attributes $Attributes }
    $escape = { param([string]$Name) [GPOToolsDirectory]::EscapeRdnValue($Name) }
    & $add $configuration @{ objectClass = @('top', 'configuration') }
    & $add $sitesDn @{ objectClass = @('top', 'sitesContainer') }
    & $add "CN=Subnets,$sitesDn" @{ objectClass = @('top', 'subnetContainer') }
    $transportsDn = "CN=Inter-Site Transports,$sitesDn"
    & $add $transportsDn @{ objectClass = @('top', 'interSiteTransportContainer') }
    foreach ($name in 'IP', 'SMTP') {
        $setting = if ($Data['transports']) { $Data['transports'][$name] }
        $options = 0
        if ($setting -and $setting['ignoreSchedules']) { $options = $options -bor 0x1 }
        if ($setting -and $setting['bridgeAllSiteLinks'] -eq $false) { $options = $options -bor 0x2 }
        & $add "CN=$name,$transportsDn" @{ objectClass = @('top', 'interSiteTransport'); options = "$options" }
    }

    # The sites first: the servers, subnets and links name them.
    $siteDns = @{}
    foreach ($site in @($Data['sites'] | Where-Object { $_ })) {
        $name = "$($site['name'])".Trim()
        if (-not $name) { throw 'A site of the description has no name.' }
        $dn = "CN=$(& $escape $name),$sitesDn"
        $siteDns[$name.ToLowerInvariant()] = $dn
        & $add $dn @{ objectClass = @('top', 'site'); description = $site['description']; location = $site['location'] }
        & $add "CN=NTDS Site Settings,$dn" @{ objectClass = @('top', 'applicationSiteSettings', 'nTDSSiteSettings'); options = "$(if ($site['universalGroupCaching']) { 0x20 } else { 0 })" }
        & $add "CN=Servers,$dn" @{ objectClass = @('top', 'serversContainer') }
    }
    $siteDn = {
        param([string]$Name, [string]$Where)
        $found = $siteDns["$Name".ToLowerInvariant()]
        if (-not $found) { throw "$Where names the site '$Name', which the description does not have: $(@($Data['sites'] | ForEach-Object { $_['name'] }) -join ', ')." }
        $found
    }
    $settingsDns = @{}
    foreach ($site in @($Data['sites'] | Where-Object { $_ })) {
        $dn = & $siteDn $site['name'] 'A site'
        foreach ($server in @($site['servers'] | Where-Object { $_ })) {
            $name = "$($server['name'])".Trim()
            if (-not $name) { throw "A server of the site $($site['name']) has no name." }
            $computer = @($domainControllers + @(foreach ($list in @(if ($Directory.MemoryObjects) { $Directory.MemoryObjects.Values })) { foreach ($object in $list) { if ($object -is [GPOToolsComputer]) { $object } } }) |
                    Where-Object { [string]::Equals($_.Name, "$(if ($server['computer']) { $server['computer'] } else { $name })", [System.StringComparison]::OrdinalIgnoreCase) })[0]
            $serverDn = "CN=$(& $escape $name),CN=Servers,$dn"
            $hostName = if ($server['dnsHostName']) { "$($server['dnsHostName'])" } elseif ($computer -and $computer.DnsHostName) { $computer.DnsHostName } else { "$($name.ToLowerInvariant()).$($Directory.DomainName)" }
            & $add $serverDn @{
                objectClass = @('top', 'server'); dNSHostName = $hostName; serverReference = $(if ($computer) { $computer.DistinguishedName }); description = $server['description']
                bridgeheadTransportList = @($server['bridgehead'] | Where-Object { $_ } | ForEach-Object { "CN=$_,$transportsDn" })
            }
            if ($server['domainController'] -ne $false) {
                $settingsDn = "CN=NTDS Settings,$serverDn"
                $classes = @('top', 'applicationSettings', 'nTDSDSA') + @(if ($server['readOnly']) { 'nTDSDSARO' })
                & $add $settingsDn @{ objectClass = $classes; options = "$(if ($server['globalCatalog']) { 1 } else { 0 })" }
                $settingsDns[$name.ToLowerInvariant()] = @{ Dn = $settingsDn; Site = $dn }
            }
        }
        # The generator of the connections between sites: its first domain controller.
        $first = @($site['servers'] | Where-Object { $_ -and $_['domainController'] -ne $false })[0]
        if ($first) { $Directory.MemoryEntries["CN=NTDS Site Settings,$dn"].Attributes['interSiteTopologyGenerator'] = [object[]]@($settingsDns["$($first['name'])".ToLowerInvariant()].Dn) }
    }
    foreach ($site in @($Data['sites'] | Where-Object { $_ })) {
        foreach ($server in @($site['servers'] | Where-Object { $_ })) {
            $to = $settingsDns["$($server['name'])".ToLowerInvariant()]
            foreach ($connection in @($server['connections'] | Where-Object { $_ })) {
                if (-not $to) { throw "The server $($server['name']) is not a domain controller: it has no connection." }
                $from = $settingsDns["$($connection['from'])".ToLowerInvariant()]
                if (-not $from) { throw "A connection of $($server['name']) is from '$($connection['from'])', which is not a domain controller of the description." }
                $generated = [bool]$connection['generated']
                $name = if ($connection['name']) { "$($connection['name'])" } elseif ($generated) { [guid]::new([System.Security.Cryptography.MD5]::HashData([System.Text.Encoding]::UTF8.GetBytes("$($to.Dn)|$($from.Dn)".ToLowerInvariant()))).ToString() } else { "$($connection['from'])" }
                $schedule = ConvertFrom-PSGPOScheduleData -Data $connection['schedule']
                if (-not $schedule) { $schedule = [GPOToolsReplicationSchedule]::new([byte]1) }
                & $add "CN=$(& $escape $name),$($to.Dn)" @{
                    objectClass = @('top', 'leaf', 'connection', 'nTDSConnection'); fromServer = $from.Dn; enabledConnection = $(if ($connection['enabled'] -eq $false) { 'FALSE' } else { 'TRUE' })
                    options = "$(if ($generated) { 1 } else { 0 })"; description = $connection['description']; schedule = $schedule.ToBytes()
                    transportType = $(if (-not [string]::Equals($to.Site, $from.Site, [System.StringComparison]::OrdinalIgnoreCase)) { "CN=IP,$transportsDn" })
                }
            }
        }
    }
    foreach ($subnet in @($Data['subnets'] | Where-Object { $_ })) {
        $name = ConvertTo-PSGPOSubnetName -Name "$($subnet['name'])"
        & $add "CN=$(& $escape $name),CN=Subnets,$sitesDn" @{
            objectClass = @('top', 'subnet'); siteObject = $(if ($subnet['site']) { & $siteDn $subnet['site'] "The subnet $name" }); description = $subnet['description']; location = $subnet['location']
        }
    }
    $linkDns = @{}
    foreach ($link in @($Data['siteLinks'] | Where-Object { $_ })) {
        $name = "$($link['name'])".Trim()
        if (-not $name) { throw 'A site link of the description has no name.' }
        $transport = if ($link['transport']) { "$($link['transport'])" } else { 'IP' }
        if ($transport -notin 'IP', 'SMTP') { throw "The site link $name is of the transport ${transport}: IP or SMTP." }
        $dn = "CN=$(& $escape $name),CN=$transport,$transportsDn"
        $linkDns["$transport|$name".ToLowerInvariant()] = $dn
        $schedule = ConvertFrom-PSGPOScheduleData -Data $link['schedule']
        # Assigned apart: a byte array given by $( ) or an if would be unrolled into numbers.
        $scheduleBytes = $null
        if ($schedule) { $scheduleBytes = $schedule.ToBytes() }
        & $add $dn @{
            objectClass = @('top', 'siteLink'); siteList = @(foreach ($site in @($link['sites'])) { & $siteDn $site "The site link $name" })
            cost = "$(if ($link['cost']) { [int]$link['cost'] } else { 100 })"; replInterval = "$(if ($link['replicationInterval']) { [int]$link['replicationInterval'] } else { 180 })"
            options = "$(if ($link['changeNotification']) { 1 } else { 0 })"; description = $link['description']; schedule = $scheduleBytes
        }
    }
    foreach ($bridge in @($Data['siteLinkBridges'] | Where-Object { $_ })) {
        $name = "$($bridge['name'])".Trim()
        $transport = if ($bridge['transport']) { "$($bridge['transport'])" } else { 'IP' }
        $links = foreach ($link in @($bridge['siteLinks'])) {
            $found = $linkDns["$transport|$link".ToLowerInvariant()]
            if (-not $found) { throw "The site link bridge $name names the site link '$link', which the transport $transport of the description does not have." }
            $found
        }
        & $add "CN=$(& $escape $name),CN=$transport,$transportsDn" @{ objectClass = @('top', 'siteLinkBridge'); siteLinkList = @($links); description = $bridge['description'] }
    }
}

# A subnet as a domain controller names it: its network address (the bits of the hosts cleared:
# refused when they are not) and the length of its prefix; IPv4 or IPv6.
function ConvertTo-PSGPOSubnetName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Name)

    $text = $Name.Trim()
    $parts = $text.Split('/')
    $address = $null
    $length = 0
    if ($parts.Count -ne 2 -or -not [System.Net.IPAddress]::TryParse($parts[0], [ref]$address) -or -not [int]::TryParse($parts[1], [ref]$length) -or $parts[0] -notmatch '[.:]' -or ($parts[0] -notmatch ':' -and $parts[0].Split('.').Count -ne 4)) {
        throw "'$Name' is not a subnet: an address and the length of its prefix, 10.1.0.0/16 or 2001:db8::/48."
    }
    $bytes = $address.GetAddressBytes()
    $max = $bytes.Length * 8
    if ($length -lt 1 -or $length -gt $max) { throw "The prefix of '$Name' is $length bits long: from 1 to $max." }
    for ($bit = $length; $bit -lt $max; $bit++) {
        if ($bytes[[Math]::Floor($bit / 8)] -band (0x80 -shr ($bit % 8))) {
            throw "'$Name' is not the address of its network: the bits after its prefix of $length are not all 0."
        }
    }
    "$($address.ToString())/$length"
}
