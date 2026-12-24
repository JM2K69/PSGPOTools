function Add-PSGPODnsRecord {
    <#
    .SYNOPSIS
        Adds a record to a DNS zone integrated in Active Directory, as the DNS Manager does.
    .DESCRIPTION
        The record is written over LDAP, for Windows and Samba AD domains alike, as the DNS server
        of Windows writes it: a value of dnsRecord of the dnsNode of its name (the node created, or
        brought back when it was deleted). The serial of the zone (its SOA) is incremented. A record
        the zone has already is refused, and so is an alias (CNAME) that would share its name with
        another record, or a record that would share its name with an alias.

        -CreatePtr adds the pointer (PTR) of a host (A, AAAA) to the reverse zone of its address,
        when the domain has one. -AgeRecord refreshes the record now: the scavenging of the zone
        deletes it once it is stale; without it, the record is static.

        The DNS server of Samba AD answers the record at once; the one of Windows once it reads the
        directory again (every 3 minutes by default): a warning says so. The change is asked first
        to the add-ons, then written to the audit log (AddDnsRecord). -WhatIf says what would be
        added.
    .PARAMETER Zone
        The zone: its name, or a zone of Get-PSGPODnsZone.
    .PARAMETER Name
        The name of the record in the zone (www, _ldap._tcp), its full name, or @ (or empty) for the
        zone itself.
    .PARAMETER Type
        A (host), AAAA (IPv6 host), CNAME (alias), MX (mail exchanger), NS (name server), PTR
        (pointer), SRV (service location), TXT (text).
    .PARAMETER Data
        The address (A, AAAA), the full name of the host (CNAME, NS, PTR, MX, SRV), or the strings
        of the text (TXT).
    .PARAMETER Preference
        MX: its preference, 10 by default.
    .PARAMETER Priority
        SRV: its priority, 0 by default.
    .PARAMETER Weight
        SRV: its weight, 100 by default.
    .PARAMETER Port
        SRV: the port of the service.
    .PARAMETER TimeToLive
        Its TTL in seconds: 3600 by default.
    .PARAMETER AgeRecord
        The record refreshed now, deleted by the scavenging once stale ("Delete this record when it
        becomes stale" of the DNS Manager); static without.
    .PARAMETER CreatePtr
        A, AAAA: its pointer (PTR) added to the reverse zone of its address.
    .PARAMETER PassThru
        Gives the records added.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from and write to: its DNS name. By default, the
        domain of the computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.0.30 -CreatePtr
    .EXAMPLE
        Add-PSGPODnsRecord -Zone corp.contoso.com -Name intranet -Type CNAME -Data fs01.corp.contoso.com
    .EXAMPLE
        Add-PSGPODnsRecord -Zone corp.contoso.com -Name _sip._tcp -Type SRV -Data sip.corp.contoso.com -Port 5060 -WhatIf
    .OUTPUTS
        GPOToolsDnsRecord
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpodnsrecord/
    .LINK
        Set-PSGPODnsRecord
    .LINK
        Remove-PSGPODnsRecord
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDnsRecord])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [object]$Zone,

        [Parameter(Mandatory, Position = 1)]
        [AllowEmptyString()]
        [string]$Name,

        [Parameter(Mandatory)]
        [ValidateSet('A', 'AAAA', 'CNAME', 'MX', 'NS', 'PTR', 'SRV', 'TXT')]
        [string]$Type,

        [Parameter(Mandatory)]
        [string[]]$Data,

        [int]$Preference = 10,

        [int]$Priority = 0,

        [int]$Weight = 100,

        [int]$Port = 0,

        [int]$TimeToLive = 3600,

        [switch]$AgeRecord,

        [switch]$CreatePtr,

        [switch]$PassThru,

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
    $found = Resolve-PSGPODnsZone -Directory $Directory -Zone $Zone
    $record = New-PSGPODnsRecordObject -Zone $found -Name $Name -Type $Type -Data $Data -Preference $Preference -Priority $Priority -Weight $Weight -Port $Port -TimeToLive $TimeToLive -AgeRecord:$AgeRecord
    if (-not $PSCmdlet.ShouldProcess($record.HostName, "Add the record $Type $($record.Data)")) { return }
    try { $written = $Directory.AddDnsRecord($found, $record) }
    catch { $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOAddDnsRecord', 'WriteError', $record)) }
    if ($PassThru) { $written }
    if ($CreatePtr -and $Type -in 'A', 'AAAA') {
        $pointer = Add-PSGPODnsPointerRecord -Directory $Directory -Record $written
        if ($pointer.Problem) { Write-Warning $pointer.Problem } elseif ($PassThru) { $pointer.Record }
    }
    if (Test-PSGPOWindowsDnsServer -Directory $Directory) { Write-Warning (Get-PSGPOText 'The DNS servers of Windows answer the change once they read the directory again, within 3 minutes by default.') }
}
