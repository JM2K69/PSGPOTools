<#
    The DNS of a domain, as the DNS console of Windows (dnsmgmt.msc) shows it: the zones integrated
    in Active Directory (dnsZone objects of the application partitions DomainDnsZones and
    ForestDnsZones, or of CN=MicrosoftDNS,CN=System of the domain), their properties (dNSProperty,
    [MS-DNSP] 2.3.2.1) and their records (the values of dnsRecord of their dnsNode objects,
    [MS-DNSP] 2.3.2.2). Samba AD keeps them the same way.
#>

class GPOToolsDnsZone {
    [string]$Name
    [string]$DistinguishedName
    # Domain (DomainDnsZones: every DNS server of the domain), Forest (ForestDnsZones: of the
    # forest), Legacy (CN=MicrosoftDNS,CN=System: every domain controller of the domain); File: not
    # stored in Active Directory
    [string]$Partition
    # Forward, Reverse; RootHints (RootDNSServers) and TrustAnchors are not zones of the console
    [string]$Kind
    # Primary, Secondary, Stub, Forwarder, Cache (DSPROPERTY_ZONE_TYPE)
    [string]$ZoneType = 'Primary'
    # None, NonsecureAndSecure, Secure (DSPROPERTY_ZONE_ALLOW_UPDATE)
    [string]$DynamicUpdate = 'None'
    # The aging of its records and its intervals, in hours (168 by default, 7 days)
    [bool]$AgingEnabled
    [int]$NoRefreshInterval = 168
    [int]$RefreshInterval = 168
    # The DNS servers that may scavenge it: all of them when empty
    [string[]]$ScavengingServers = @()
    [Nullable[datetime]]$WhenCreated
    # Stored in Active Directory; else a zone the DNS server of Windows (DnsServer) keeps in its
    # file ZoneFile, which it alone has
    [bool]$IsDsIntegrated = $true
    [string]$ZoneFile
    [string]$DnsServer
    # In memory: its owner, its inheritance and the permissions set on it, as the JSON description
    # gives them (owner, permissions, inheritanceDisabled of the zone).
    hidden [hashtable]$MemorySecurity

    [string] ToString() { return $this.Name }
}

class GPOToolsDnsRecord {
    [string]$Zone
    # The name of its node, relative to the zone: @ for the zone itself
    [string]$Name
    # Its full name, without the final dot
    [string]$HostName
    # A, AAAA, CNAME, MX, NS, PTR, SRV, TXT, SOA...; TYPE<n> for another type
    [string]$Type
    # Its data as the DNS console shows it: 10.0.0.10, [10] mail.contoso.com., [0][100][389] dc01.corp.contoso.com.
    [string]$Data
    [int]$TimeToLive
    # When the computer that registered it last refreshed it (the aging of the zone); $null: static
    [Nullable[datetime]]$TimeStamp
    # The version of the zone it was written at
    [uint32]$Serial
    # A, AAAA: its address
    [string]$Address
    # CNAME, NS, PTR, MX, SRV: the host it gives, without the final dot
    [string]$Target
    # MX
    [int]$Preference
    # SRV
    [int]$Priority
    [int]$Weight
    [int]$Port
    # TXT: its strings
    [string[]]$Text = @()
    # SOA
    [uint32]$SerialNumber
    [int]$Refresh
    [int]$Retry
    [int]$Expire
    [int]$MinimumTimeToLive
    [string]$PrimaryServer
    [string]$ResponsiblePerson
    [string]$NodeDistinguishedName
    # The value of dnsRecord it was read from
    hidden [byte[]]$Raw

    [string] ToString() { return "$($this.HostName) $($this.Type) $($this.Data)" }
}
