<#
    The DHCP servers, whatever their kind: IPv4 addresses and masks, the MAC addresses of the
    clients, the options and their values, the checks of a scope and of a reservation before they
    are written, the pools of Kea and the ranges of ISC dhcpd as the range and exclusions of a scope,
    and the servers in memory (the JSON description of a directory: its dhcp).
#>

# The standard DHCPv4 options, by their code: the name the DHCP console of Windows gives them (a
# name of the RFC where Windows has none), the type of their value (that of Kea; Record: the types
# of its fields), whether they take a list, the type Windows defines them with (none: not
# predefined there), their names in Kea and in ISC dhcpd (none: not known there), what they are.
# Kea 2.6 ARM (standard options), dhcp-options(5) and tables.c of ISC dhcpd 4.4, the definitions of
# a DHCP server of Windows Server 2022.
$script:PSGPODhcpOptionCatalog = @'
1|Subnet Mask|IPv4Address|0|IPv4Address|subnet-mask|subnet-mask||Subnet mask in network byte order
2|Time Offset|Int32|0|UInt32|time-offset|time-offset||UTC offset in seconds
3|Router|IPv4Address|1|IPv4Address|routers|routers||Array of router addresses ordered by preference
4|Time Server|IPv4Address|1|IPv4Address|time-servers|time-servers||Array of time server addresses, by preference
5|Name Servers|IPv4Address|1|IPv4Address|name-servers|ien116-name-servers||Array of name servers [IEN 116], by preference
6|DNS Servers|IPv4Address|1|IPv4Address|domain-name-servers|domain-name-servers||Array of DNS servers, by preference
7|Log Servers|IPv4Address|1|IPv4Address|log-servers|log-servers||Array of MIT_LCS UDP log servers on subnet
8|Cookie Servers|IPv4Address|1|IPv4Address|cookie-servers|cookie-servers||Array of cookie servers, RFC 865
9|LPR Servers|IPv4Address|1|IPv4Address|lpr-servers|lpr-servers||Array of RFC 1179 servers, by preference
10|Impress Servers|IPv4Address|1|IPv4Address|impress-servers|impress-servers||Array of Imagen Impress Servers
11|Resource Location Servers|IPv4Address|1|IPv4Address|resource-location-servers|resource-location-servers||Array of RFC 887 ResLoc Servers on subnet, by preference
12|Host Name|String|0|String|host-name|host-name||Host name for client, RFC 1035 character set
13|Boot File Size|UInt16|0|UInt16|boot-size|boot-size||Size of boot image file in 512-octet blocks
14|Merit Dump File|String|0|String|merit-dump|merit-dump||Path name for crash dump file
15|DNS Domain Name|Fqdn|0|String|domain-name|domain-name||DNS Domain name for client resolutions
16|Swap Server|IPv4Address|0|IPv4Address|swap-server|swap-server||Address of client's swap server
17|Root Path|String|0|String|root-path|root-path||Path name for client's root disk, char set NVT ASCII
18|Extensions Path|String|0|String|extensions-path|extensions-path||tftp file for option extensions
19|IP Layer Forwarding|Boolean|0|UInt8|ip-forwarding|ip-forwarding||Disable/enable IP packet forwarding on this client
20|Nonlocal Source Routing|Boolean|0|UInt8|non-local-source-routing|non-local-source-routing||Disable/enable nonlocal datagrams
21|Policy Filter Masks|IPv4Address|1|IPv4Address|policy-filter|policy-filter||Destination/mask IP address pairs to filter source routes
22|Max DG Reassembly Size|UInt16|0|UInt16|max-dgram-reassembly|max-dgram-reassembly||Maximum size datagram for reassembly by client; max 576
23|Default IP Time-to-live|UInt8|0|UInt8|default-ip-ttl|default-ip-ttl||Default TTL for client's use on outgoing DGs
24|Path MTU Aging Timeout|UInt32|0|UInt32|path-mtu-aging-timeout|path-mtu-aging-timeout||Timeout in seconds for aging Path MTU values; RFC 1191
25|Path MTU Plateau Table|UInt16|1|UInt16|path-mtu-plateau-table|path-mtu-plateau-table||MTU discovery sizes, sorted by size, all >= 68
26|MTU Option|UInt16|0|UInt16|interface-mtu|interface-mtu||MTU discovery size, >= 68
27|All subnets are local|Boolean|0|UInt8|all-subnets-local|all-subnets-local||The client assumes that all subnets are local
28|Broadcast Address|IPv4Address|0|IPv4Address|broadcast-address|broadcast-address||Broadcast address
29|Perform Mask Discovery|Boolean|0|UInt8|perform-mask-discovery|perform-mask-discovery||The client should use ICMP for subnet mask discovery.
30|Mask Supplier Option|Boolean|0|UInt8|mask-supplier|mask-supplier||The client should respond to subnet mask requests via ICMP.
31|Perform Router Discovery|Boolean|0|UInt8|router-discovery|router-discovery||The client should solicit routers using RFC 1256.
32|Router Solicitation Address|IPv4Address|0|IPv4Address|router-solicitation-address|router-solicitation-address||Address to use for router solicitation
33|Static Route Option|IPv4Address|1|IPv4Address|static-routes|static-routes||Destination/router address pairs, in priority order
34|Trailer Encapsulation|Boolean|0|UInt8|trailer-encapsulation|trailer-encapsulation||The client should negotiate use of trailers (RFC 983).
35|ARP Cache Timeout|UInt32|0|UInt32|arp-cache-timeout|arp-cache-timeout||Timeout in seconds for ARP cache entries
36|Ethernet Encapsulation|Boolean|0|UInt8|ieee802-3-encapsulation|ieee802-3-encapsulation||0=>client should use ENet V2; 1=> IEEE 802.3
37|TCP Default Time-to-live|UInt8|0|UInt8|default-tcp-ttl|default-tcp-ttl||TTL that client uses when sending TCP segments
38|Keepalive Interval|UInt32|0|UInt32|tcp-keepalive-interval|tcp-keepalive-interval||Keepalive timeout in seconds
39|Keepalive Garbage|Boolean|0|UInt8|tcp-keepalive-garbage|tcp-keepalive-garbage||Send garbage octet
40|NIS Domain Name|String|0|String|nis-domain|nis-domain||Name of Network Information Service domain
41|NIS Servers|IPv4Address|1|IPv4Address|nis-servers|nis-servers||Addresses of NIS servers on client's subnet
42|NTP Servers|IPv4Address|1|IPv4Address|ntp-servers|ntp-servers||Addresses of Network Time Protocol servers
43|Vendor Specific Info|Binary|0|Binary|vendor-encapsulated-options|vendor-encapsulated-options||Embedded vendor-specific options
44|WINS/NBNS Servers|IPv4Address|1|IPv4Address|netbios-name-servers|netbios-name-servers||NBNS Address(es) in priority order
45|NetBIOS over TCP/IP NBDD|IPv4Address|1|IPv4Address|netbios-dd-server|netbios-dd-server||NetBIOS over TCP/IP NBDD address(es) in priority order
46|WINS/NBT Node Type|UInt8|0|UInt8|netbios-node-type|netbios-node-type||0x1 = B-node, 0x2 = P-node, 0x4 = M-node, 0x8 = H-node
47|NetBIOS Scope ID|String|0|String|netbios-scope|netbios-scope||NetBIOS over TCP/IP Scope ID
48|X Window System Font|IPv4Address|1|IPv4Address|font-servers|font-servers||Array of X Windows font servers
49|X Window System Display|IPv4Address|1|IPv4Address|x-display-manager|x-display-manager||Array of X Windows Display Mgr servers
50|Requested IP Address|IPv4Address|0||dhcp-requested-address|dhcp-requested-address||The address the client asks for (sent by the client)
51|Lease|UInt32|0|UInt32|dhcp-lease-time|dhcp-lease-time||Client IP address lease time in seconds
52|Option Overload|UInt8|0||dhcp-option-overload|dhcp-option-overload||The file and sname fields hold options
53|DHCP Message Type|UInt8|0||dhcp-message-type|dhcp-message-type||The type of the DHCP message (set by the server)
54|Server Identifier|IPv4Address|0||dhcp-server-identifier|dhcp-server-identifier||The address of the DHCP server
55|Parameter Request List|UInt8|1||dhcp-parameter-request-list|dhcp-parameter-request-list||The options the client asks for (sent by the client)
56|Message|String|0||dhcp-message|dhcp-message||An error message to the client
57|Maximum DHCP Message Size|UInt16|0||dhcp-max-message-size|dhcp-max-message-size||The largest DHCP message the client takes
58|Renewal (T1) Time Value|UInt32|0|UInt32|dhcp-renewal-time|dhcp-renewal-time||Time between addr assignment to RENEWING state
59|Rebinding (T2) Time Value|UInt32|0|UInt32|dhcp-rebinding-time|dhcp-rebinding-time||Time from addr assignment to REBINDING state
60|Vendor Class Identifier|String|0||vendor-class-identifier|vendor-class-identifier||The vendor class of the client
61|Client Identifier|Binary|0||dhcp-client-identifier|dhcp-client-identifier||The identifier of the client
62|NetWare/IP Domain Name|String|0||nwip-domain-name|nwip-domain||The NetWare/IP domain
63|NetWare/IP Information|Binary|0||nwip-suboptions|nwip-suboptions||The NetWare/IP sub-options
64|NIS+ Domain Name|String|0|String|nisplus-domain-name|nisplus-domain||The name of the client's NIS+ domain.
65|NIS+ Servers|IPv4Address|1|IPv4Address|nisplus-servers|nisplus-servers||A list of IP addresses indicating NIS+ servers
66|Boot Server Host Name|String|0|String|tftp-server-name|tftp-server-name||TFTP boot server host name
67|Bootfile Name|String|0|String|boot-file-name|bootfile-name||Bootfile Name
68|Mobile IP Home Agents|IPv4Address|1|IPv4Address|mobile-ip-home-agent|mobile-ip-home-agent||Mobile IP home agents in priority order
69|Simple Mail Transport Protocol (SMTP) Servers|IPv4Address|1|IPv4Address|smtp-server|smtp-server||List of SMTP servers available to the client
70|Post Office Protocol (POP3) Servers|IPv4Address|1|IPv4Address|pop-server|pop-server||List of POP3 servers available to the client
71|Network News Transport Protocol (NNTP) Servers|IPv4Address|1|IPv4Address|nntp-server|nntp-server||List of NNTP servers available to the client
72|World Wide Web (WWW) Servers|IPv4Address|1|IPv4Address|www-server|www-server||List of WWW servers available to the client
73|Finger Servers|IPv4Address|1|IPv4Address|finger-server|finger-server||List of Finger servers available to the client
74|Internet Relay Chat (IRC) Servers|IPv4Address|1|IPv4Address|irc-server|irc-server||List of IRC servers available to the client
75|StreetTalk Servers|IPv4Address|1|IPv4Address|streettalk-server|streettalk-server||List of StreetTalk servers available to the client
76|StreetTalk Directory Assistance (STDA) Servers|IPv4Address|1|IPv4Address|streettalk-directory-assistance-server|streettalk-directory-assistance-server||List of STDA servers available to the client
77|User Class|Binary|0||user-class|user-class||The user class of the client
78|SLP Directory Agent|Record|1||slp-directory-agent|slp-directory-agent|boolean,ipv4-address|The SLP directory agents: mandatory, then their addresses
79|SLP Service Scope|Record|0||slp-service-scope|slp-service-scope|boolean,string|The SLP scopes: mandatory, then the scope list
81|Client FQDN|Record|0||fqdn|fqdn|uint8,uint8,uint8,fqdn|The name of the client and who updates the DNS
82|Relay Agent Information|Binary|0||dhcp-agent-options|relay-agent-information||Added by the relay agent: circuit, remote and subscriber identifiers
85|NDS Servers|IPv4Address|1||nds-server|nds-servers||The Novell Directory Services servers
86|NDS Tree Name|String|0||nds-tree-name|nds-tree-name||The NDS tree
87|NDS Context|String|0||nds-context|nds-context||The NDS context
88|BCMCS Controller Domain Names|Fqdn|1||bcms-controller-names|bcms-controller-names||The domain names of the BCMCS controllers
89|BCMCS Controller Addresses|IPv4Address|1||bcms-controller-address|bcms-controller-address||The addresses of the BCMCS controllers
90|Authentication|Binary|0||authenticate|||The authentication of the DHCP messages
91|Client Last Transaction Time|UInt32|0||client-last-transaction-time|client-last-transaction-time||Seconds since the last transaction of the client (leasequery)
92|Associated IP|IPv4Address|1||associated-ip|associated-ip||The addresses of the client (leasequery)
93|Client System Architecture|UInt16|1||client-system|pxe-system-type||The architecture of the PXE client
94|Client Network Interface Identifier|Record|0||client-ndi|pxe-interface-id|uint8,uint8,uint8|The network interface of the PXE client
97|Client Machine Identifier|Record|0||uuid-guid|pxe-client-id|uint8,binary|The UUID/GUID of the PXE client
98|User Authentication Servers|String|0||uap-servers|uap-servers||The URLs of the user authentication servers
99|Civic Location|Binary|0||geoconf-civic|geoconf-civic||The civic location of the client (GEOCONF_CIVIC)
100|POSIX Time Zone|String|0||pcode|pcode||The time zone as a POSIX string
101|Time Zone Database Name|String|0||tcode|tcode||The time zone as a name of the tz database
108|IPv6-Only Preferred|UInt32|0||v6-only-preferred|v6-only-preferred||Seconds the client may stay IPv6 only
112|NetInfo Server Address|IPv4Address|1||netinfo-server-address|netinfo-server-address||The NetInfo servers
113|NetInfo Server Tag|String|0||netinfo-server-tag|netinfo-server-tag||The NetInfo tag
114|Captive Portal|String|0||v4-captive-portal|default-url||The URL of the captive portal (RFC 8910)
116|Auto-Configure|UInt8|0||auto-config|auto-config||Whether the client may configure a link-local address
117|Name Service Search|UInt16|1||name-service-search|name-service-search||The name services, in their order
118|Subnet Selection|IPv4Address|0||subnet-selection|subnet-selection||The subnet the client asks an address of
119|Domain Search|Fqdn|1||domain-search|domain-search||The DNS suffixes the client searches
121|Classless Static Routes|String|0|Binary|classless-static-route|||Destination, mask and router IP addresses in priority order
124|Vendor-Identifying Vendor Class|Record|0||vivco-suboptions|vivco|uint32,binary|The vendor class of the client, by enterprise number
125|Vendor-Identifying Vendor-Specific Information|UInt32|0||vivso-suboptions|vivso||The vendor options, by enterprise number
136|PANA Authentication Agents|IPv4Address|1||pana-agent|pana-agent||The PANA authentication agents
137|LoST Server|Fqdn|0||v4-lost|v4-lost||The name of the LoST server
138|CAPWAP Access Controllers|IPv4Address|1||capwap-ac-v4|capwap-ac-v4||The CAPWAP access controllers
141|SIP UA Configuration Service Domains|Fqdn|1||sip-ua-cs-domains|sip-ua-cs-domains||The domains of the SIP configuration service
142|ANDSF IPv4 Addresses|IPv4Address|1|||ipv4-address-andsf||The ANDSF servers
143|SZTP Redirect|String|1||v4-sztp-redirect|||The bootstrap servers of secure zero touch provisioning
146|RDNSS Selection|Record|1||rdnss-selection|rdnss-selection|uint8,ipv4-address,ipv4-address,fqdn|The DNS servers to use by domain
150|TFTP Server Address|IPv4Address|1|||tftp-server-address||The TFTP servers
159|Port Parameters|Record|0||v4-portparams|v4-portparams|uint8,psid|The ports of the client (shared address)
160|Captive Portal (RFC 7710)|String|0|||v4-captive-portal||The URL of the captive portal, its old code
162|Encrypted DNS Servers|Record|0||v4-dnr||uint16,uint16,uint8,fqdn,binary|The encrypted DNS resolvers (DNR)
209|PXELINUX Configuration File|String|0|||loader-configfile||The configuration file of PXELINUX
210|PXELINUX Path Prefix|String|0|||loader-pathprefix||The path prefix of PXELINUX
211|PXELINUX Reboot Time|UInt32|0|||loader-reboottime||Seconds before PXELINUX reboots
212|6rd|Record|1||option-6rd|option-6rd|uint8,uint8,ipv6-address,ipv4-address|The IPv6 rapid deployment: lengths, prefix and relays
213|Access Network Domain Name|Fqdn|0||v4-access-domain|v4-access-domain||The domain of the access network
'@

# The catalog as definitions: Id, Name, Type, Multiple, WindowsType, Kea, Isc, RecordTypes,
# Description; Windows when Windows defines the option.
$script:PSGPODhcpOptionDefinition = @(
    foreach ($line in ($script:PSGPODhcpOptionCatalog -split '\r?\n')) {
        if (-not $line.Trim()) { continue }
        $field = $line.Split('|')
        @{
            Id = [int]$field[0]
            Name = $field[1]
            Type = $field[2]
            Multiple = $field[3] -eq '1'
            Windows = [bool]$field[4]
            WindowsType = $field[4]
            Kea = $(if ($field[5]) { $field[5] })
            Isc = $(if ($field[6]) { $field[6] })
            RecordTypes = [string[]]@($field[7].Split(',', [System.StringSplitOptions]::RemoveEmptyEntries))
            Description = $field[8]
        }
    }
)

# The definition of an option by its code, or by its name in Kea or in ISC dhcpd; one of its own
# (a String named "Option <code>") for a code no console names. -Kind Windows: the type Windows
# defines it with.
function Get-PSGPODhcpOptionCatalogEntry {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([int]$Id, [string]$KeaName, [string]$IscName, [ValidateSet('', 'Windows', 'Kea', 'Isc')] [string]$Kind)

    foreach ($each in $script:PSGPODhcpOptionDefinition) {
        if (($Id -and $each.Id -eq $Id) -or ($KeaName -and $each.Kea -eq $KeaName) -or ($IscName -and $each.Isc -eq $IscName)) {
            $copy = $each.Clone()
            if ($Kind -eq 'Windows' -and $each.WindowsType) { $copy.Type = $each.WindowsType }
            return $copy
        }
    }
    if ($Id) { return @{ Id = $Id; Name = "Option $Id"; Type = 'String'; Multiple = $false; Kea = $null; Isc = $null; RecordTypes = [string[]]@(); Description = '' } }
    $null
}

# The definition of an option as a server gives it (its own or a standard one), for the checks of
# its values; that of the catalog when the server does not define it.
function Get-PSGPODhcpServerOptionCheck {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [int]$OptionId, [string]$VendorClass)

    $definition = $DhcpServer.FindOptionDefinition($OptionId, $VendorClass)
    if ($definition) { return @{ Id = $definition.OptionId; Name = $definition.Name; Type = $definition.Type; Multiple = $definition.Multiple; RecordTypes = [string[]]@($definition.RecordTypes); Known = $true } }
    $entry = Get-PSGPODhcpOptionCatalogEntry -Id $OptionId -Kind (Get-PSGPODhcpServerBehavior -DhcpServer $DhcpServer)
    $entry.Known = $false
    $entry
}

# An IPv4 address as its number, or $null when it is not one ('10.0.0' is not one).
function ConvertTo-PSGPODhcpAddressNumber {
    [CmdletBinding()]
    [OutputType([uint32])]
    param([AllowEmptyString()] [string]$Address)

    if ("$Address".Trim() -notmatch '^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$') { return $null }
    $parts = @([int]$Matches[1], [int]$Matches[2], [int]$Matches[3], [int]$Matches[4])
    if (@($parts | Where-Object { $_ -gt 255 }).Count) { return $null }
    [uint32](([uint32]$parts[0] -shl 24) -bor ([uint32]$parts[1] -shl 16) -bor ([uint32]$parts[2] -shl 8) -bor [uint32]$parts[3])
}

function ConvertFrom-PSGPODhcpAddressNumber {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [uint32]$Number)

    '{0}.{1}.{2}.{3}' -f (($Number -shr 24) -band 255), (($Number -shr 16) -band 255), (($Number -shr 8) -band 255), ($Number -band 255)
}

# The length of the prefix of a subnet mask (255.255.255.0: 24); -1 when it is not a mask.
function Get-PSGPODhcpPrefixLength {
    [CmdletBinding()]
    [OutputType([int])]
    param([AllowEmptyString()] [string]$SubnetMask)

    $number = ConvertTo-PSGPODhcpAddressNumber -Address $SubnetMask
    if ($null -eq $number) { return -1 }
    $length = 0
    while ($length -lt 32 -and ($number -band ([uint32]1 -shl (31 - $length)))) { $length++ }
    # The bits after the prefix are all zero, or it is not a mask.
    $rest = if ($length -eq 32) { [uint32]0 } else { [uint32]($number -band ([uint32]::MaxValue -shr $length)) }
    if ($rest) { return -1 }
    $length
}

function Get-PSGPODhcpSubnetMask {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [ValidateRange(0, 32)] [int]$PrefixLength)

    $mask = if ($PrefixLength -eq 0) { [uint32]0 } else { [uint32]([uint32]::MaxValue -shl (32 - $PrefixLength)) }
    ConvertFrom-PSGPODhcpAddressNumber -Number $mask
}

# A MAC address as Windows writes it, 00-15-5d-00-fa-10, whatever its form (00:15:5D:00:FA:10,
# 00155d00fa10, 0015.5d00.fa10); $null when it is not one.
function ConvertTo-PSGPODhcpClientId {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()] [string]$ClientId)

    $hex = ("$ClientId".Trim() -replace '[-:.\s]', '').ToLowerInvariant()
    if ($hex -notmatch '^[0-9a-f]{12}$') { return $null }
    (0..5 | ForEach-Object { $hex.Substring($_ * 2, 2) }) -join '-'
}

# The addresses a scope gives, as ranges: its range without its exclusions (the pools of Kea, the
# ranges of ISC dhcpd).
function ConvertTo-PSGPODhcpPool {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpRange[]])]
    param([Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    $start = [long](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.StartRange)
    $end = [long](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.EndRange)
    $excluded = [System.Collections.Generic.List[long[]]]::new()
    foreach ($each in @($Scope.Exclusions)) {
        $excluded.Add([long[]]@([long](ConvertTo-PSGPODhcpAddressNumber -Address $each.StartAddress), [long](ConvertTo-PSGPODhcpAddressNumber -Address $each.EndAddress)))
    }
    $excluded.Sort([System.Comparison[long[]]] { param($a, $b) $a[0].CompareTo($b[0]) })
    $pools = [System.Collections.Generic.List[GPOToolsDhcpRange]]::new()
    $next = $start
    foreach ($each in $excluded) {
        if ($each[0] -gt $next) { $pools.Add([GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$next)), (ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]([Math]::Min($each[0] - 1, $end)))))) }
        $next = [Math]::Max($next, $each[1] + 1)
    }
    if ($next -le $end) { $pools.Add([GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$next)), (ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$end)))) }
    , [GPOToolsDhcpRange[]]$pools.ToArray()
}

# The range and the exclusions of a scope from its pools (Kea) or ranges (ISC dhcpd): from the
# first address of the pools to the last, the gaps between them excluded.
function ConvertFrom-PSGPODhcpPool {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowEmptyCollection()] [GPOToolsDhcpRange[]]$Pool)

    $sorted = [System.Collections.Generic.List[long[]]]::new()
    foreach ($each in @($Pool)) {
        $start = ConvertTo-PSGPODhcpAddressNumber -Address $each.StartAddress
        $end = ConvertTo-PSGPODhcpAddressNumber -Address $each.EndAddress
        if ($null -ne $start -and $null -ne $end) { $sorted.Add([long[]]@([long]$start, [long]$end)) }
    }
    if (-not $sorted.Count) { return @{ StartRange = ''; EndRange = ''; Exclusions = [GPOToolsDhcpRange[]]@() } }
    $sorted.Sort([System.Comparison[long[]]] { param($a, $b) $a[0].CompareTo($b[0]) })
    $exclusions = [System.Collections.Generic.List[GPOToolsDhcpRange]]::new()
    $last = $sorted[0][1]
    for ($i = 1; $i -lt $sorted.Count; $i++) {
        if ($sorted[$i][0] -gt $last + 1) { $exclusions.Add([GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]($last + 1))), (ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]($sorted[$i][0] - 1))))) }
        $last = [Math]::Max($last, $sorted[$i][1])
    }
    @{
        StartRange = ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$sorted[0][0])
        EndRange = ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$last)
        Exclusions = [GPOToolsDhcpRange[]]$exclusions.ToArray()
    }
}

# What is wrong with a scope before it is written: its network and mask, its range in the network
# (neither its address nor its broadcast), its exclusions in its range, its lease duration; $null
# when nothing is.
function Test-PSGPODhcpScope {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    $prefix = Get-PSGPODhcpPrefixLength -SubnetMask $Scope.SubnetMask
    if ($prefix -lt 8 -or $prefix -gt 30) { return "The subnet mask $($Scope.SubnetMask) is not one of a scope (/8 to /30)." }
    $network = ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId
    if ($null -eq $network) { return "$($Scope.ScopeId) is not an IPv4 address." }
    $mask = ConvertTo-PSGPODhcpAddressNumber -Address $Scope.SubnetMask
    if (($network -band $mask) -ne $network) { return "$($Scope.ScopeId) is not the address of a network of mask $($Scope.SubnetMask): $(ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]($network -band $mask)))." }
    $broadcast = [uint32]($network -bor (-bnot $mask -band [uint32]::MaxValue))
    $start = ConvertTo-PSGPODhcpAddressNumber -Address $Scope.StartRange
    $end = ConvertTo-PSGPODhcpAddressNumber -Address $Scope.EndRange
    if ($null -eq $start -or $null -eq $end) { return 'The start and end addresses of the range are required.' }
    if ($start -gt $end) { return "The range starts after it ends: $($Scope.StartRange) - $($Scope.EndRange)." }
    if ($start -le $network -or $end -ge $broadcast) { return "The range $($Scope.StartRange) - $($Scope.EndRange) is not within the network $($Scope.ScopeId)/$prefix (without its address and its broadcast)." }
    foreach ($each in @($Scope.Exclusions)) {
        $from = ConvertTo-PSGPODhcpAddressNumber -Address $each.StartAddress
        $to = ConvertTo-PSGPODhcpAddressNumber -Address $each.EndAddress
        if ($null -eq $from -or $null -eq $to -or $from -gt $to) { return "The exclusion $each is not a range of addresses." }
        if ($from -lt $start -or $to -gt $end) { return "The exclusion $each is not within the range $($Scope.StartRange) - $($Scope.EndRange)." }
    }
    if ($Scope.LeaseDuration -le [timespan]::Zero) { return 'The lease duration is required.' }
    if ($Scope.State -notin 'Active', 'Inactive') { return "The state of a scope is Active or Inactive, not $($Scope.State)." }
    $null
}

# What is wrong with a reservation of a scope: its address in the network of the scope, its MAC
# address; $null when nothing is.
function Test-PSGPODhcpReservation {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpReservation]$Reservation)

    $address = ConvertTo-PSGPODhcpAddressNumber -Address $Reservation.IPAddress
    if ($null -eq $address) { return "$($Reservation.IPAddress) is not an IPv4 address." }
    $mask = ConvertTo-PSGPODhcpAddressNumber -Address $Scope.SubnetMask
    $network = ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId
    $broadcast = [uint32]($network -bor (-bnot $mask -band [uint32]::MaxValue))
    if (($address -band $mask) -ne $network -or $address -eq $network -or $address -eq $broadcast) { return "$($Reservation.IPAddress) is not an address of the scope $($Scope.ScopeId)." }
    if (-not (ConvertTo-PSGPODhcpClientId -ClientId $Reservation.ClientId)) { return "$($Reservation.ClientId) is not a MAC address." }
    if ($Reservation.Type -notin 'Dhcp', 'Bootp', 'Both') { return "The type of a reservation is Dhcp, Bootp or Both, not $($Reservation.Type)." }
    $null
}

# The values of an option checked and written as its type wants them (addresses, numbers); throws
# what is wrong.
function ConvertTo-PSGPODhcpOptionValue {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)] [hashtable]$Definition, [AllowEmptyCollection()] [string[]]$Value)

    $values = @($Value | ForEach-Object { "$_".Trim() } | Where-Object { $_ })
    if (-not $values.Count) { throw "The option $($Definition.Id) ($($Definition.Name)) needs a value." }
    $where = "option $($Definition.Id), $($Definition.Name)"
    if ($Definition.Type -eq 'Record') {
        # A record is one value, its fields separated by commas (Kea); a list repeats its last field.
        $fields = @(($values -join ',').Split(',') | ForEach-Object { $_.Trim() })
        $types = @($Definition.RecordTypes)
        if (-not $types.Count) { return , [string[]]@($fields -join ', ') }
        if ($fields.Count -lt $types.Count -or (-not $Definition.Multiple -and $fields.Count -gt $types.Count)) { throw "The option $($Definition.Id) ($($Definition.Name)) takes $(if ($Definition.Multiple) { 'at least ' })$($types.Count) fields: $($types -join ', ')." }
        $checked = for ($i = 0; $i -lt $fields.Count; $i++) {
            ConvertTo-PSGPODhcpFieldValue -Type $types[[Math]::Min($i, $types.Count - 1)] -Value $fields[$i] -Where $where
        }
        return , [string[]]@(@($checked) -join ', ')
    }
    if (-not $Definition.Multiple -and $values.Count -gt 1) { throw "The option $($Definition.Id) ($($Definition.Name)) takes one value." }
    $checked = foreach ($each in $values) { ConvertTo-PSGPODhcpFieldValue -Type $Definition.Type -Value $each -Where $where }
    , [string[]]@($checked)
}

# A value of a type (that of an option, or of a field of a Record of Kea: uint8, ipv4-address...)
# checked and written as the servers take it; throws what is wrong.
function ConvertTo-PSGPODhcpFieldValue {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Type, [AllowEmptyString()] [string]$Value, [string]$Where)

    $each = "$Value".Trim()
    $n = $null
    switch -Regex ($Type) {
        '^(IPv4Address|ipv4-address)$' { if ($null -eq (ConvertTo-PSGPODhcpAddressNumber -Address $each)) { throw "$each is not an IPv4 address ($Where)." }; return $each }
        '^(IPv6Address|ipv6-address)$' {
            if (-not [System.Net.IPAddress]::TryParse($each, [ref]$n) -or $n.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetworkV6) { throw "$each is not an IPv6 address ($Where)." }
            return $n.ToString()
        }
        '^ipv6-prefix$' {
            $parts = $each.Split('/')
            if ($parts.Count -ne 2 -or -not [System.Net.IPAddress]::TryParse($parts[0], [ref]$n) -or $n.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetworkV6 -or $parts[1] -notmatch '^\d{1,3}$' -or [int]$parts[1] -gt 128) { throw "$each is not an IPv6 prefix (2001:db8::/32) ($Where)." }
            return "$($n.ToString())/$([int]$parts[1])"
        }
        '^psid$' { if ($each -notmatch '^(\d{1,5})/(\d{1,2})$' -or [int]$Matches[2] -gt 16 -or [int]$Matches[1] -gt 65535) { throw "$each is not a PSID and its length (3/4) ($Where)." }; return "$([int]$Matches[1])/$([int]$Matches[2])" }
        '^(UInt8|uint8)$' { $n = [byte]0; if (-not [byte]::TryParse($each, [ref]$n)) { throw "$each is not a number from 0 to 255 ($Where)." }; return "$n" }
        '^(UInt16|uint16)$' { $n = [uint16]0; if (-not [uint16]::TryParse($each, [ref]$n)) { throw "$each is not a number from 0 to 65535 ($Where)." }; return "$n" }
        '^(UInt32|uint32)$' { $n = [uint32]0; if (-not [uint32]::TryParse($each, [ref]$n)) { throw "$each is not a positive number ($Where)." }; return "$n" }
        '^UInt64$' { $n = [uint64]0; if (-not [uint64]::TryParse($each, [ref]$n)) { throw "$each is not a positive number ($Where)." }; return "$n" }
        '^(Int8|int8)$' { $n = [sbyte]0; if (-not [sbyte]::TryParse($each, [ref]$n)) { throw "$each is not a number from -128 to 127 ($Where)." }; return "$n" }
        '^(Int16|int16)$' { $n = [int16]0; if (-not [int16]::TryParse($each, [ref]$n)) { throw "$each is not a number from -32768 to 32767 ($Where)." }; return "$n" }
        '^(Int32|int32)$' { $n = 0; if (-not [int]::TryParse($each, [ref]$n)) { throw "$each is not a number ($Where)." }; return "$n" }
        '^(Boolean|boolean)$' {
            if ($each -in 'true', '1', 'on', 'yes') { return 'true' }
            if ($each -in 'false', '0', 'off', 'no') { return 'false' }
            throw "$each is not true or false ($Where)."
        }
        '^(Binary|binary|Encapsulated)$' {
            $digits = $each -replace '^0x', '' -replace '[\s:.-]', ''
            if ($digits -notmatch '^[0-9a-fA-F]+$') { throw "$each is not bytes in hexadecimal (01-0a-ff) ($Where)." }
            if ($digits.Length % 2) { $digits = "0$digits" }
            return (@(for ($i = 0; $i -lt $digits.Length; $i += 2) { $digits.Substring($i, 2) }) -join '-').ToLowerInvariant()
        }
        '^(Fqdn|fqdn)$' {
            if ($each.Length -gt 254 -or $each -notmatch '^([a-zA-Z0-9_]([a-zA-Z0-9_-]{0,61}[a-zA-Z0-9_])?)(\.[a-zA-Z0-9_]([a-zA-Z0-9_-]{0,61}[a-zA-Z0-9_])?)*\.?$') { throw "$each is not a DNS name ($Where)." }
            return $each
        }
        default { return $each }
    }
}

# A server, a scope, a reservation, a lease or an option copied: what a server in memory gives is
# its copy, changed only through the server.
function Copy-PSGPODhcpItem {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [object]$Item)

    $copy = $Item.GetType()::new()
    foreach ($property in $Item.GetType().GetProperties()) {
        if (-not $property.CanWrite) { continue }
        $value = $property.GetValue($Item)
        if ($value -is [GPOToolsDhcpRange[]]) { $value = [GPOToolsDhcpRange[]]@($value | ForEach-Object { [GPOToolsDhcpRange]::new($_.StartAddress, $_.EndAddress) }) }
        elseif ($value -is [string[]]) { $value = [string[]]@($value) }
        $property.SetValue($copy, $value)
    }
    $copy
}

# The DHCP servers of the JSON description of a directory in memory (its dhcp: { servers }).
function Import-PSGPOMemoryDhcpData {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A directory in memory, made.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [AllowNull()] [object]$Data)

    $servers = [System.Collections.Generic.List[GPOToolsDhcpServer]]::new()
    foreach ($item in @(if ($Data) { $Data['servers'] })) {
        if (-not $item) { continue }
        $name = "$($item['name'])".Trim()
        if (-not $name) { throw 'A DHCP server of the description has no name.' }
        $server = [GPOToolsDhcpServer]::new($name)
        $server.Directory = $Directory
        $server.Version = "$($item['version'])"
        if ($item['kind']) {
            $server.Source = "in memory ($($item['kind']))"
            $server.MemoryKind = "$($item['kind'])"
        }
        $server.MemoryScopes = [System.Collections.Generic.List[hashtable]]::new()
        # The definitions and classes first: the values of the options are checked with them.
        $server.MemoryDefinitions = [System.Collections.Generic.List[GPOToolsDhcpOptionDefinition]]::new()
        foreach ($each in @(ConvertFrom-PSGPOMemoryDhcpOptionDefinition -Data $item['optionDefinitions'])) { $server.MemoryDefinitions.Add($each) }
        $server.MemoryClasses = [System.Collections.Generic.List[GPOToolsDhcpClass]]::new()
        foreach ($each in @(ConvertFrom-PSGPOMemoryDhcpClass -Data $item['classes'])) { $server.MemoryClasses.Add($each) }
        $server.MemoryOptions = [System.Collections.Generic.List[GPOToolsDhcpOption]]::new()
        foreach ($option in @(ConvertFrom-PSGPOMemoryDhcpOption -DhcpServer $server -Data $item['options'])) { $server.MemoryOptions.Add($option) }
        $server.MemoryPolicies = [System.Collections.Generic.List[GPOToolsDhcpPolicy]]::new()
        foreach ($policy in @($item['policies'])) {
            if (-not $policy) { continue }
            foreach ($each in @(ConvertFrom-PSGPOMemoryDhcpPolicy -Data @(, $policy))) { $each.ProcessingOrder = $server.MemoryPolicies.Count + 1; $server.MemoryPolicies.Add($each) }
            foreach ($option in @(ConvertFrom-PSGPOMemoryDhcpOption -DhcpServer $server -Data $policy['options'])) { $option.PolicyName = "$($policy['name'])"; $server.MemoryOptions.Add($option) }
        }
        foreach ($entry in @($item['scopes'])) {
            if (-not $entry) { continue }
            $scope = [GPOToolsDhcpScope]::new()
            $scope.ScopeId = "$($entry['scopeId'])"
            $scope.SubnetMask = if ($entry['subnetMask']) { "$($entry['subnetMask'])" } else { '255.255.255.0' }
            $scope.PrefixLength = Get-PSGPODhcpPrefixLength -SubnetMask $scope.SubnetMask
            $scope.Name = "$($entry['name'])"
            $scope.Description = "$($entry['description'])"
            $scope.State = if ($entry['state']) { "$($entry['state'])" } else { 'Active' }
            $scope.StartRange = "$($entry['startRange'])"
            $scope.EndRange = "$($entry['endRange'])"
            $scope.Exclusions = [GPOToolsDhcpRange[]]@(foreach ($each in @($entry['exclusions'])) { if ($each) { [GPOToolsDhcpRange]::new("$($each[0])", "$($each[1])") } })
            $scope.LeaseDuration = if ($entry['leaseDuration']) { [timespan]::Parse("$($entry['leaseDuration'])", [cultureinfo]::InvariantCulture) } else { [timespan]::FromDays(8) }
            $problem = Test-PSGPODhcpScope -Scope $scope
            if ($problem) { throw "The DHCP scope $($scope.ScopeId) of ${name}: $problem" }
            $held = @{
                Scope = $scope
                Reservations = [System.Collections.Generic.List[GPOToolsDhcpReservation]]::new()
                Leases = [System.Collections.Generic.List[GPOToolsDhcpLease]]::new()
                Options = [System.Collections.Generic.List[GPOToolsDhcpOption]]::new()
                ReservationOptions = @{}
            }
            foreach ($option in @(ConvertFrom-PSGPOMemoryDhcpOption -DhcpServer $server -Data $entry['options'])) { $held.Options.Add($option) }
            $order = 0
            foreach ($policy in @($entry['policies'])) {
                if (-not $policy) { continue }
                foreach ($each in @(ConvertFrom-PSGPOMemoryDhcpPolicy -Data @(, $policy) -ScopeId $scope.ScopeId)) {
                    $order++
                    $each.ProcessingOrder = $order
                    $server.MemoryPolicies.Add($each)
                }
                foreach ($option in @(ConvertFrom-PSGPOMemoryDhcpOption -DhcpServer $server -Data $policy['options'])) { $option.PolicyName = "$($policy['name'])"; $held.Options.Add($option) }
            }
            foreach ($each in @($entry['reservations'])) {
                if (-not $each) { continue }
                $reservation = [GPOToolsDhcpReservation]::new()
                $reservation.IPAddress = "$($each['ipAddress'])"
                $reservation.ClientId = ConvertTo-PSGPODhcpClientId -ClientId "$($each['clientId'])"
                $reservation.Name = "$($each['name'])"
                $reservation.Description = "$($each['description'])"
                if ($each['type']) { $reservation.Type = "$($each['type'])" }
                $problem = Test-PSGPODhcpReservation -Scope $scope -Reservation $reservation
                if ($problem) { throw "A reservation of the DHCP scope $($scope.ScopeId) of ${name}: $problem" }
                $held.Reservations.Add($reservation)
                $list = [System.Collections.Generic.List[GPOToolsDhcpOption]]::new()
                foreach ($option in @(ConvertFrom-PSGPOMemoryDhcpOption -DhcpServer $server -Data $each['options'])) { $list.Add($option) }
                $held.ReservationOptions[$reservation.IPAddress] = $list
            }
            foreach ($each in @($entry['leases'])) {
                if (-not $each) { continue }
                $lease = [GPOToolsDhcpLease]::new()
                $lease.IPAddress = "$($each['ipAddress'])"
                $lease.ClientId = ConvertTo-PSGPODhcpClientId -ClientId "$($each['clientId'])"
                $lease.HostName = "$($each['hostName'])"
                $lease.Description = "$($each['description'])"
                if ($each['state']) { $lease.State = "$($each['state'])" }
                # In days from now: the sample stays current.
                if ($null -ne $each['expiresInDays']) { $lease.Expires = [datetime]::Now.Date.AddDays([double]$each['expiresInDays']).AddHours(9) }
                $held.Leases.Add($lease)
            }
            $server.MemoryScopes.Add($held)
        }
        $servers.Add($server)
    }
    $Directory.DhcpServers = [GPOToolsDhcpServer[]]$servers.ToArray()
    $Directory.DhcpAuthorized = [System.Collections.Generic.List[GPOToolsDhcpAuthorizedServer]]::new()
    foreach ($item in @(if ($Data) { $Data['authorized'] })) {
        if (-not $item) { continue }
        $dnsName = "$($item['dnsName'])".Trim().ToLowerInvariant()
        if (-not $dnsName -or $null -eq (ConvertTo-PSGPODhcpAddressNumber -Address "$($item['ipAddress'])")) { throw 'An authorized DHCP server of the description needs its dnsName and ipAddress.' }
        $Directory.DhcpAuthorized.Add([GPOToolsDhcpAuthorizedServer]@{ DnsName = $dnsName; IPAddress = "$($item['ipAddress'])"; DistinguishedName = "CN=$dnsName,CN=NetServices,CN=Services,CN=Configuration,$($Directory.Domain.DistinguishedName)" })
    }
}

# The options of a description: { "<code>": value or [ values ] }, checked as the server defines
# them.
function ConvertFrom-PSGPOMemoryDhcpOption {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOption])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [AllowNull()] [object]$Data)

    if (-not $Data) { return }
    foreach ($key in @($Data.Keys | Sort-Object { [int]$_ })) {
        $definition = Get-PSGPODhcpServerOptionCheck -DhcpServer $DhcpServer -OptionId ([int]$key)
        $option = [GPOToolsDhcpOption]::new()
        $option.OptionId = $definition.Id
        $option.Name = $definition.Name
        $option.Type = $definition.Type
        $option.Value = ConvertTo-PSGPODhcpOptionValue -Definition $definition -Value @($Data[$key] | ForEach-Object { "$_" })
        $option
    }
}

# The scope held in memory by a server, by its network; throws when it has none.
function Get-PSGPOMemoryDhcpScopeEntry {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [string]$ScopeId)

    foreach ($held in @($DhcpServer.MemoryScopes)) { if ($held.Scope.ScopeId -eq $ScopeId) { return $held } }
    throw "The DHCP server $($DhcpServer.Name) has no scope $ScopeId."
}

function Get-PSGPOMemoryDhcpScope {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpScope])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer)

    foreach ($held in @($DhcpServer.MemoryScopes)) { Copy-PSGPODhcpItem -Item $held.Scope }
}

# The reservations or leases of a scope in memory; a reservation no client holds is a lease
# Reserved, as Windows shows it.
function Get-PSGPOMemoryDhcpItem {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [ValidateSet('Reservations', 'Leases')] [string]$Kind)

    $held = Get-PSGPOMemoryDhcpScopeEntry -DhcpServer $DhcpServer -ScopeId $Scope.ScopeId
    foreach ($each in $held[$Kind]) { Copy-PSGPODhcpItem -Item $each }
    if ($Kind -eq 'Leases') {
        foreach ($reservation in $held.Reservations) {
            if (@($held.Leases | Where-Object IPAddress -EQ $reservation.IPAddress).Count) { continue }
            $lease = [GPOToolsDhcpLease]::new()
            $lease.IPAddress = $reservation.IPAddress
            $lease.ClientId = $reservation.ClientId
            $lease.HostName = $reservation.Name
            $lease.Description = $reservation.Description
            $lease.State = 'Reserved'
            $lease
        }
    }
}

function Get-PSGPOMemoryDhcpOption {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOption])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [string]$ReservationAddress)

    $list = if (-not $Scope) { $DhcpServer.MemoryOptions } else {
        $held = Get-PSGPOMemoryDhcpScopeEntry -DhcpServer $DhcpServer -ScopeId $Scope.ScopeId
        if ($ReservationAddress) { $held.ReservationOptions[$ReservationAddress] } else { $held.Options }
    }
    foreach ($each in @($list)) { if ($each) { Copy-PSGPODhcpItem -Item $each } }
}

function Set-PSGPOMemoryDhcpScope {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Old, [AllowNull()] [GPOToolsDhcpScope]$New)

    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Name, 'Change a scope')) { return }
    if ($New) {
        $problem = Test-PSGPODhcpScope -Scope $New
        if ($problem) { throw $problem }
    }
    if (-not $Old) {
        foreach ($held in $DhcpServer.MemoryScopes) {
            if ($held.Scope.ScopeId -eq $New.ScopeId) { throw "The DHCP server $($DhcpServer.Name) has the scope $($New.ScopeId) already." }
        }
        $DhcpServer.MemoryScopes.Add(@{
                Scope = Copy-PSGPODhcpItem -Item $New
                Reservations = [System.Collections.Generic.List[GPOToolsDhcpReservation]]::new()
                Leases = [System.Collections.Generic.List[GPOToolsDhcpLease]]::new()
                Options = [System.Collections.Generic.List[GPOToolsDhcpOption]]::new()
                ReservationOptions = @{}
            })
        return
    }
    $held = Get-PSGPOMemoryDhcpScopeEntry -DhcpServer $DhcpServer -ScopeId $Old.ScopeId
    if (-not $New) {
        [void]$DhcpServer.MemoryScopes.Remove($held)
        foreach ($each in @($DhcpServer.MemoryPolicies | Where-Object ScopeId -EQ $Old.ScopeId)) { [void]$DhcpServer.MemoryPolicies.Remove($each) }
        return
    }
    if ($New.ScopeId -ne $Old.ScopeId -or $New.SubnetMask -ne $Old.SubnetMask) { throw 'The network and the mask of a scope do not change: create another scope.' }
    $held.Scope = Copy-PSGPODhcpItem -Item $New
}

function Set-PSGPOMemoryDhcpReservation {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [AllowNull()] [GPOToolsDhcpReservation]$Old, [AllowNull()] [GPOToolsDhcpReservation]$New)

    if (-not $PSCmdlet.ShouldProcess($Scope.ScopeId, 'Change a reservation')) { return }
    $held = Get-PSGPOMemoryDhcpScopeEntry -DhcpServer $DhcpServer -ScopeId $Scope.ScopeId
    if ($New) {
        $problem = Test-PSGPODhcpReservation -Scope $held.Scope -Reservation $New
        if ($problem) { throw $problem }
        foreach ($each in $held.Reservations) {
            if ($Old -and $each.IPAddress -eq $Old.IPAddress) { continue }
            if ($each.IPAddress -eq $New.IPAddress) { throw "The address $($New.IPAddress) is reserved already ($($each.Name))." }
            if ($each.ClientId -eq (ConvertTo-PSGPODhcpClientId -ClientId $New.ClientId)) { throw "The client $($New.ClientId) has a reservation already ($($each.IPAddress))." }
        }
    }
    $index = -1
    if ($Old) {
        for ($i = 0; $i -lt $held.Reservations.Count; $i++) { if ($held.Reservations[$i].IPAddress -eq $Old.IPAddress) { $index = $i } }
        if ($index -lt 0) { throw "The scope $($Scope.ScopeId) has no reservation $($Old.IPAddress)." }
    }
    $options = [System.Collections.Generic.List[GPOToolsDhcpOption]]::new()
    if ($Old -and $held.ReservationOptions[$Old.IPAddress]) { $options = $held.ReservationOptions[$Old.IPAddress] }
    if ($Old) { $held.Reservations.RemoveAt($index); $held.ReservationOptions.Remove($Old.IPAddress) }
    if ($New) {
        $copy = Copy-PSGPODhcpItem -Item $New
        $copy.ClientId = ConvertTo-PSGPODhcpClientId -ClientId $New.ClientId
        $held.Reservations.Add($copy)
        $held.ReservationOptions[$copy.IPAddress] = $options
    }
}

function Remove-PSGPOMemoryDhcpLease {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpLease]$Lease)

    if (-not $PSCmdlet.ShouldProcess($Lease.IPAddress, 'Delete the lease')) { return }
    $held = Get-PSGPOMemoryDhcpScopeEntry -DhcpServer $DhcpServer -ScopeId $Scope.ScopeId
    $found = @($held.Leases | Where-Object IPAddress -EQ $Lease.IPAddress)
    if (-not $found.Count) { throw "The scope $($Scope.ScopeId) has no lease $($Lease.IPAddress)." }
    foreach ($each in $found) { [void]$held.Leases.Remove($each) }
}

function Set-PSGPOMemoryDhcpOption {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpOption]$Option, [bool]$Remove)

    if (-not $PSCmdlet.ShouldProcess($Option.Name, 'Change an option')) { return }
    # Assigned in each branch: a list returned by an if would be unrolled.
    if ($Option.Level -eq 'Server') { $list = $DhcpServer.MemoryOptions } else {
        $held = Get-PSGPOMemoryDhcpScopeEntry -DhcpServer $DhcpServer -ScopeId $Scope.ScopeId
        if ($Option.Level -eq 'Reservation') {
            if (-not $held.ReservationOptions.ContainsKey($Option.ReservationAddress)) { throw "The scope $($Scope.ScopeId) has no reservation $($Option.ReservationAddress)." }
            $list = $held.ReservationOptions[$Option.ReservationAddress]
        } else { $list = $held.Options }
    }
    $found = @($list | Where-Object { $_.OptionId -eq $Option.OptionId -and "$($_.PolicyName)" -eq "$($Option.PolicyName)" -and "$($_.VendorClass)" -eq "$($Option.VendorClass)" -and "$($_.UserClass)" -eq "$($Option.UserClass)" })
    if ($Remove -and -not $found.Count) { throw "The option $($Option.OptionId) is not set there." }
    foreach ($each in $found) { [void]$list.Remove($each) }
    if (-not $Remove) { $list.Add((Copy-PSGPODhcpItem -Item $Option)) }
}
