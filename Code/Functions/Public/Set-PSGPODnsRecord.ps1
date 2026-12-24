function Set-PSGPODnsRecord {
    <#
    .SYNOPSIS
        Changes a record of a DNS zone integrated in Active Directory, as its properties in the DNS
        Manager do.
    .DESCRIPTION
        The record (of Get-PSGPODnsRecord, piped) is replaced in its node over LDAP by the record
        changed, at once: only what is given changes (its data, its TTL, its aging...). The serial
        of the zone is incremented. A change that would give a record the zone has already, or an
        alias that would share its name, is refused; a record changed meanwhile too (Refresh).

        The DNS server of Windows answers the change once it reads the directory again (every 3
        minutes by default): a warning says so. The change is asked first to the add-ons, then
        written to the audit log (SetDnsRecord). -WhatIf says what would be changed.
    .PARAMETER Record
        The record, of Get-PSGPODnsRecord, piped.
    .PARAMETER Data
        Its new data: the address (A, AAAA), the host (CNAME, NS, PTR, MX, SRV), the strings (TXT).
    .PARAMETER Preference
        MX: its preference.
    .PARAMETER Priority
        SRV: its priority.
    .PARAMETER Weight
        SRV: its weight.
    .PARAMETER Port
        SRV: its port.
    .PARAMETER TimeToLive
        Its TTL in seconds.
    .PARAMETER AgeRecord
        Refreshed now and deleted by the scavenging once stale; -AgeRecord:$false: static.
    .PARAMETER UpdatePtr
        A, AAAA whose address changes: the pointer (PTR) of the old address that gives this host
        removed, one of the new address added to its reverse zone ("Update associated pointer
        (PTR) record" of the DNS Manager).
    .PARAMETER PassThru
        Gives the record changed.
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
        Get-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A | Set-PSGPODnsRecord -Data 10.0.0.31
    .EXAMPLE
        Get-PSGPODnsRecord -Zone corp.contoso.com -Name intranet | Set-PSGPODnsRecord -TimeToLive 300 -WhatIf
    .OUTPUTS
        GPOToolsDnsRecord
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodnsrecord/
    .LINK
        Get-PSGPODnsRecord
    .LINK
        Add-PSGPODnsRecord
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDnsRecord])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDnsRecord]$Record,

        [string[]]$Data,

        [int]$Preference,

        [int]$Priority,

        [int]$Weight,

        [int]$Port,

        [int]$TimeToLive,

        [switch]$AgeRecord,

        [switch]$UpdatePtr,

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

    begin {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        $changed = $false
    }
    process {
        try {
            if ($Record.Type -notin 'A', 'AAAA', 'CNAME', 'MX', 'NS', 'PTR', 'SRV', 'TXT') { throw "The record $($Record.HostName) $($Record.Type) is not changed here: the start of authority (SOA) is in the properties of its zone (Set-PSGPODnsZone)." }
            $found = Resolve-PSGPODnsZone -Directory $Directory -Zone $Record.Zone
            $current = switch ($Record.Type) { { $_ -in 'A', 'AAAA' } { $Record.Address } 'TXT' { $Record.Text } default { $Record.Target } }
            $given = @{
                Zone = $found; Name = $Record.Name; Type = $Record.Type; Data = $(if ($PSBoundParameters.ContainsKey('Data')) { $Data } else { $current })
                Preference = $(if ($PSBoundParameters.ContainsKey('Preference')) { $Preference } else { $Record.Preference })
                Priority = $(if ($PSBoundParameters.ContainsKey('Priority')) { $Priority } else { $Record.Priority })
                Weight = $(if ($PSBoundParameters.ContainsKey('Weight')) { $Weight } else { $Record.Weight })
                Port = $(if ($PSBoundParameters.ContainsKey('Port')) { $Port } else { $Record.Port })
                TimeToLive = $(if ($PSBoundParameters.ContainsKey('TimeToLive')) { $TimeToLive } else { $Record.TimeToLive })
                AgeRecord = $(if ($PSBoundParameters.ContainsKey('AgeRecord')) { [bool]$AgeRecord } else { [bool]$Record.TimeStamp })
            }
            $new = New-PSGPODnsRecordObject @given
            # Its time stamp kept when its aging is not changed.
            if (-not $PSBoundParameters.ContainsKey('AgeRecord') -and $Record.TimeStamp) { $new.TimeStamp = $Record.TimeStamp }
            if ($PSCmdlet.ShouldProcess($Record.HostName, "Change the record $($Record.Type) $($Record.Data) to $($new.Data)")) {
                $written = $Directory.SetDnsRecord($found, $Record, $new)
                $changed = $true
                if ($PassThru) { $written }
                if ($UpdatePtr -and $Record.Type -in 'A', 'AAAA' -and $Record.Address -ne $written.Address) {
                    $null = Remove-PSGPODnsPointerRecord -Directory $Directory -Record $Record
                    $pointer = Add-PSGPODnsPointerRecord -Directory $Directory -Record $written
                    if ($pointer.Problem) { Write-Warning $pointer.Problem } elseif ($PassThru) { $pointer.Record }
                }
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDnsRecord', 'WriteError', $Record))
        }
    }
    end {
        if ($changed -and (Test-PSGPOWindowsDnsServer -Directory $Directory)) { Write-Warning (Get-PSGPOText 'The DNS servers of Windows answer the change once they read the directory again, within 3 minutes by default.') }
    }
}
