function Get-PSGPODnsZone {
    <#
    .SYNOPSIS
        The DNS zones of a domain integrated in Active Directory, as the DNS console shows them.
    .DESCRIPTION
        The zones of the domain read over LDAP, for Windows and Samba AD domains alike: the dnsZone
        objects of the application partitions DomainDnsZones (replicated to every DNS server of the
        domain) and ForestDnsZones (of the forest), and of CN=MicrosoftDNS,CN=System of the domain
        (every domain controller of the domain, as Windows 2000 kept them). For each one its name,
        whether it is a forward or a reverse lookup zone, where it is, its type, its dynamic updates
        and the aging of its records (dNSProperty). The forward zones first, then the reverse ones,
        by name; the root hints (RootDNSServers) and the trust anchors with -All.

        -FileBacked gives the others: the zones the DNS server of a domain controller of Windows
        keeps in its files. The DNS server itself is asked, with Get-DnsServerZone from Windows and
        its RPC from Linux; the one of Samba has none.

        Get-PSGPODnsRecord reads the records of a zone stored in Active Directory.
    .PARAMETER Name
        Only these zones, by their name (wildcards).
    .PARAMETER All
        The root hints and the trust anchors too, as zones of their own kind.
    .PARAMETER FileBacked
        The zones the domain controller keeps out of Active Directory, instead of those stored in it.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Get-PSGPODnsZone | Format-Table Name, Kind, Partition, DynamicUpdate, AgingEnabled
    .EXAMPLE
        Get-PSGPODnsZone -Name '*.in-addr.arpa' -Server dc.hardenbox.labo
    .EXAMPLE
        Get-PSGPODnsZone -FileBacked -Server dc1.corp.contoso.com | Format-Table Name, ZoneType, ZoneFile
    .OUTPUTS
        GPOToolsDnsZone
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodnszone/
    .LINK
        Get-PSGPODnsRecord
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDnsZone])]
    param(
        [Parameter(Position = 0)]
        [string[]]$Name,

        [switch]$All,

        [switch]$FileBacked,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    $zones = if ($FileBacked) { $Directory.ReadDnsFileZones() } else { $Directory.GetDnsZones() }
    foreach ($zone in $zones) {
        if (-not $All -and $zone.Kind -notin 'Forward', 'Reverse') { continue }
        if ($Name -and -not @($Name | Where-Object { $zone.Name -like $_.TrimEnd('.') }).Count) { continue }
        $zone
    }
}
