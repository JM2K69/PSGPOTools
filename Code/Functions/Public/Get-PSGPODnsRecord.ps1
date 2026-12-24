function Get-PSGPODnsRecord {
    <#
    .SYNOPSIS
        The records of a DNS zone integrated in Active Directory, as the DNS console lists them.
    .DESCRIPTION
        The records of the zone read over LDAP, for Windows and Samba AD domains alike: the values
        of dnsRecord of its dnsNode objects, a node deleted (tombstoned) left out. For each one its
        name in the zone (@ for the zone itself) and its full name, its type (A, AAAA, CNAME, MX,
        NS, PTR, SRV, TXT, SOA...), its data as the DNS console shows it, its TTL, and when the
        computer that registered it last refreshed it (its TimeStamp, for the aging; none for a
        static record); the fields of its type too (Address, Target, Preference, Priority, Weight,
        Port, Text, and those of the SOA). The zone itself first, then by name.
    .PARAMETER Zone
        The zone: its name, or a zone of Get-PSGPODnsZone, piped.
    .PARAMETER Name
        Only these records, by their name in the zone or their full name (wildcards).
    .PARAMETER Type
        Only the records of these types.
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
        Get-PSGPODnsRecord -Zone corp.contoso.com -Type A, AAAA
    .EXAMPLE
        Get-PSGPODnsZone -Name '_msdcs.*' | Get-PSGPODnsRecord -Type SRV | Format-Table HostName, Data
    .OUTPUTS
        GPOToolsDnsRecord
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodnsrecord/
    .LINK
        Get-PSGPODnsZone
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDnsRecord])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [object]$Zone,

        [Parameter(Position = 1)]
        [string[]]$Name,

        [ValidateSet('A', 'AAAA', 'CNAME', 'MX', 'NS', 'PTR', 'SRV', 'TXT', 'SOA', 'DNAME', 'HINFO')]
        [string[]]$Type,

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
    }
    process {
        try {
            $found = Resolve-PSGPODnsZone -Directory $Directory -Zone $Zone
            foreach ($record in $Directory.ReadDnsRecords($found)) {
                if ($Type -and $Type -notcontains $record.Type) { continue }
                if ($Name -and -not @($Name | Where-Object { $record.Name -like $_ -or $record.HostName -like $_.TrimEnd('.') }).Count) { continue }
                $record
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetDnsRecord', 'ReadError', $Zone))
        }
    }
}
