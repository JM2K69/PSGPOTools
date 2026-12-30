<#
    The topology of the replication of a forest, as Active Directory Sites and Services
    (dssite.msc) shows it: the objects below CN=Sites of the configuration partition. The sites
    (site), their subnets (subnet, below CN=Subnets), the site links and the site link bridges of
    an inter-site transport (siteLink, siteLinkBridge below CN=IP or CN=SMTP of CN=Inter-Site
    Transports), the servers of a site (server below its CN=Servers) with their NTDS Settings
    (nTDSDSA) and the connections a server replicates from (nTDSConnection below its NTDS
    Settings). Samba AD keeps them the same way. Read by Read-PSGPOReplicationTopology.
#>

# A schedule of replication (the attribute schedule, SCHEDULE of [MS-ADTS] 6.1.4.5): for each hour
# of the week, from Sunday 0:00 UTC, the quarters of an hour (bit 0 the first) in which it may
# replicate. A site link: 0xF an hour available, 0 not; a connection: the quarters it replicates in.
# It calls nothing of the module: its methods run in the runspace that asks.
[NoRunspaceAffinity()]
class GPOToolsReplicationSchedule {
    # 168 hours, the low four bits of each
    [byte[]]$Hours

    GPOToolsReplicationSchedule() {
        $this.Hours = [byte[]]::new(168)
        for ($i = 0; $i -lt 168; $i++) { $this.Hours[$i] = 0xF }
    }

    GPOToolsReplicationSchedule([byte]$Value) {
        $this.Hours = [byte[]]::new(168)
        for ($i = 0; $i -lt 168; $i++) { $this.Hours[$i] = $Value -band 0xF }
    }

    # The quarters of an hour of a day (0 Sunday ... 6 Saturday, hour 0 to 23, UTC).
    [byte] GetHour([int]$Day, [int]$Hour) { return $this.Hours[$Day * 24 + $Hour] }
    [void] SetHour([int]$Day, [int]$Hour, [byte]$Value) { $this.Hours[$Day * 24 + $Hour] = $Value -band 0xF }

    # Every quarter of every hour: the same as no schedule.
    [bool] IsAlways() {
        foreach ($Value in $this.Hours) { if (($Value -band 0xF) -ne 0xF) { return $false } }
        return $true
    }

    # The hours with at least one quarter.
    [int] CountHours() {
        $Count = 0
        foreach ($Value in $this.Hours) { if ($Value -band 0xF) { $Count++ } }
        return $Count
    }

    # The value of the attribute schedule: its size (188), no bandwidth, one schedule of type
    # SCHEDULE_INTERVAL at offset 20, then the 168 hours.
    [byte[]] ToBytes() {
        $Bytes = [byte[]]::new(188)
        [BitConverter]::GetBytes([uint32]188).CopyTo($Bytes, 0)
        [BitConverter]::GetBytes([uint32]1).CopyTo($Bytes, 8)
        [BitConverter]::GetBytes([uint32]20).CopyTo($Bytes, 16)
        for ($i = 0; $i -lt 168; $i++) { $Bytes[20 + $i] = $this.Hours[$i] -band 0xF }
        return $Bytes
    }

    # A schedule from the value of the attribute; an error when it is not one.
    static [GPOToolsReplicationSchedule] FromBytes([byte[]]$Bytes) {
        if ($null -eq $Bytes -or $Bytes.Length -lt 20) { throw 'The schedule is not a SCHEDULE: fewer than 20 bytes.' }
        $Count = [BitConverter]::ToUInt32($Bytes, 8)
        for ($i = 0; $i -lt $Count; $i++) {
            $Type = [BitConverter]::ToUInt32($Bytes, 12 + 8 * $i)
            $Offset = [BitConverter]::ToUInt32($Bytes, 16 + 8 * $i)
            # SCHEDULE_INTERVAL: the only type a domain controller writes.
            if ($Type -ne 0) { continue }
            if ($Offset + 168 -gt $Bytes.Length) { throw "The schedule is not a SCHEDULE: its hours at $Offset run past its $($Bytes.Length) bytes." }
            $Schedule = [GPOToolsReplicationSchedule]::new()
            for ($j = 0; $j -lt 168; $j++) { $Schedule.Hours[$j] = $Bytes[$Offset + $j] -band 0xF }
            return $Schedule
        }
        throw 'The schedule is not a SCHEDULE: it has no SCHEDULE_INTERVAL.'
    }

    # The schedule in a few words: Always, Never, every hour (once, twice or four times), else the
    # number of hours in which it replicates.
    [string] ToString() {
        if ($this.IsAlways()) { return 'Always' }
        $Count = $this.CountHours()
        if (-not $Count) { return 'Never' }
        $First = $this.Hours[0] -band 0xF
        $Same = $true
        foreach ($Value in $this.Hours) { if (($Value -band 0xF) -ne $First) { $Same = $false; break } }
        if ($Same) {
            $Times = 0
            for ($Bit = 0; $Bit -lt 4; $Bit++) { if ($First -band (1 -shl $Bit)) { $Times++ } }
            return $(switch ($Times) { 1 { 'Once per hour' } 2 { 'Twice per hour' } default { "$Times times per hour" } })
        }
        return "$Count hours of 168"
    }
}

# A site: its subnets, its servers, the site links it is in (their names), and what its NTDS Site
# Settings say.
class GPOToolsReplicationSite {
    [string]$Name
    [string]$DistinguishedName
    [string]$Description
    [string]$Location
    [string[]]$Subnets = @()
    [string[]]$Servers = @()
    [string[]]$SiteLinks = @()
    # The server that computes the connections between sites (interSiteTopologyGenerator), by name
    [string]$InterSiteTopologyGenerator
    # NTDS Site Settings: the domain controllers of the site keep the universal groups of the
    # users that log on (NTDSSETTINGS_OPT_IS_GROUP_CACHING_ENABLED, 0x20)
    [bool]$UniversalGroupCaching
    # options of its NTDS Site Settings, as they are
    [int]$SiteSettingsOptions
    [string]$SiteSettingsDistinguishedName
    [Nullable[datetime]]$WhenCreated

    [string] ToString() { return $this.Name }
}

# A subnet (10.1.0.0/16, 2001:db8::/48) and the site of the computers in it.
class GPOToolsReplicationSubnet {
    [string]$Name
    [string]$DistinguishedName
    [string]$Site
    [string]$SiteDistinguishedName
    [string]$Description
    [string]$Location
    [Nullable[datetime]]$WhenCreated

    [string] ToString() { return $this.Name }
}

# An inter-site transport: IP (RPC over IP) or SMTP. Options: NTDSTRANSPORT_OPT_IGNORE_SCHEDULES
# (0x1), NTDSTRANSPORT_OPT_BRIDGES_REQUIRED (0x2: the site links are not all bridged).
class GPOToolsReplicationTransport {
    [string]$Name
    [string]$DistinguishedName
    [int]$Options
    [bool]$IgnoreSchedules
    [bool]$BridgeAllSiteLinks = $true
    [string]$Description

    [string] ToString() { return $this.Name }
}

# A site link: the sites it joins, its cost, how often it replicates (minutes) and when (its
# schedule; $null: always). Options: USE_NOTIFY (0x1, change notification), TWOWAY_SYNC (0x2),
# DISABLE_COMPRESSION (0x4).
class GPOToolsReplicationSiteLink {
    [string]$Name
    [string]$DistinguishedName
    [string]$Transport
    [string[]]$Sites = @()
    [string[]]$SiteDistinguishedNames = @()
    [int]$Cost = 100
    [int]$ReplicationInterval = 180
    [int]$Options
    [bool]$ChangeNotification
    [string]$Description
    [GPOToolsReplicationSchedule]$Schedule
    [Nullable[datetime]]$WhenCreated

    [string] ToString() { return $this.Name }
}

# A site link bridge: the site links of a transport whose costs add up.
class GPOToolsReplicationSiteLinkBridge {
    [string]$Name
    [string]$DistinguishedName
    [string]$Transport
    [string[]]$SiteLinks = @()
    [string[]]$SiteLinkDistinguishedNames = @()
    [string]$Description
    [Nullable[datetime]]$WhenCreated

    [string] ToString() { return $this.Name }
}

# A server of a site: its computer (serverReference), its NTDS Settings when it is a domain
# controller (a global catalog: NTDSDSA_OPT_IS_GC, 0x1 of their options; read-only: nTDSDSARO), the
# transports it is a preferred bridgehead server for.
class GPOToolsReplicationServer {
    [string]$Name
    [string]$DistinguishedName
    [string]$Site
    [string]$SiteDistinguishedName
    [string]$DnsHostName
    [string]$Computer
    [string]$Description
    [string[]]$BridgeheadTransports = @()
    [bool]$IsDomainController
    [bool]$IsGlobalCatalog
    [bool]$IsReadOnly
    [int]$NtdsSettingsOptions
    [string]$NtdsSettingsDistinguishedName
    [Nullable[datetime]]$WhenCreated

    [string] ToString() { return $this.Name }
}

# A connection: a domain controller (Server, below whose NTDS Settings it is) replicates from
# another one (FromServer); made by the KCC (IsGenerated, NTDSCONN_OPT_IS_GENERATED 0x1) or by
# hand; between sites through a transport (transportType), within a site without one.
class GPOToolsReplicationConnection {
    [string]$Name
    [string]$DistinguishedName
    [string]$Server
    [string]$Site
    [string]$FromServer
    [string]$FromSite
    # The NTDS Settings of the server it replicates from (fromServer)
    [string]$FromServerDistinguishedName
    [string]$Transport
    [bool]$Enabled = $true
    [bool]$IsGenerated
    [int]$Options
    [string]$Description
    [GPOToolsReplicationSchedule]$Schedule
    [Nullable[datetime]]$WhenCreated

    [string] ToString() { return $this.Name }
}

# The topology read at once: what the console and the commands show.
class GPOToolsReplicationTopology {
    [string]$ConfigurationNamingContext
    [string]$SitesDistinguishedName
    [GPOToolsReplicationSite[]]$Sites = @()
    [GPOToolsReplicationSubnet[]]$Subnets = @()
    [GPOToolsReplicationTransport[]]$Transports = @()
    [GPOToolsReplicationSiteLink[]]$SiteLinks = @()
    [GPOToolsReplicationSiteLinkBridge[]]$SiteLinkBridges = @()
    [GPOToolsReplicationServer[]]$Servers = @()
    [GPOToolsReplicationConnection[]]$Connections = @()
}

# A replication asked for now: a domain controller (Destination) takes the changes of a naming
# context (Partition) from another one (Source).
class GPOToolsReplicationRequest {
    [string]$Destination
    # The DNS name its RPC is called at
    [string]$DestinationHostName
    [string]$Source
    [string]$SourceHostName
    [string]$SourceSite
    # The GUID of the NTDS Settings of the source: how the RPC names it
    [guid]$SourceGuid
    [string]$Partition
    # The destination may change this naming context: not a partial copy (a global catalog), nor a
    # read-only domain controller
    [bool]$Writable = $true

    [string] ToString() { return "$($this.Source) -> $($this.Destination) ($($this.Partition))" }
}

# What came of it.
class GPOToolsReplicationResult {
    [string]$Destination
    [string]$Source
    # Their DNS names: two domain controllers of a forest may have the same short name
    [string]$DestinationHostName
    [string]$SourceHostName
    [string]$Partition
    # Success, Failed, NotReplicated (the destination does not replicate this naming context from
    # this source: nothing to do)
    [string]$Status
    # 0, or the error of Windows (8452...)
    [long]$ErrorCode
    [string]$Message
    [double]$Seconds
    [datetime]$When = [datetime]::Now

    [string] ToString() { return "$($this.Source) -> $($this.Destination) ($($this.Partition)): $($this.Status)" }
}
