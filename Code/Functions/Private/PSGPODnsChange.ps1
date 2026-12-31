<#
    The records of a DNS zone integrated in Active Directory created, changed and deleted over LDAP,
    as the DNS server of Windows writes them: a value of dnsRecord added to the dnsNode of its name
    (the node created, or brought back when it was deleted), replaced, or removed; the node of its
    last record tombstoned (dNSTombstoned, a record of type 0 with the time of the deletion), as the
    DNS server does, so that the deletion replicates and the server removes the node later. Each
    change increments the serial of the zone (its SOA), which the records it writes carry. In
    memory, the records of the directory. Each change is asked first to the add-ons, then written to
    the audit log.
#>

# A name of a record as [MS-DNSP] 2.2.2.2.2 writes it (DNS_COUNT_NAME): the length of its labels,
# their number, each label after its length, a zero at the end.
function ConvertTo-PSGPODnsCountName {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Name)

    $labels = @("$Name".TrimEnd('.') -split '\.' | Where-Object { $_ })
    $bytes = [System.Collections.Generic.List[byte]]::new()
    foreach ($label in $labels) {
        $text = [System.Text.Encoding]::UTF8.GetBytes($label)
        if ($text.Length -gt 63) { throw "The label '$label' of $Name is longer than 63 characters." }
        $bytes.Add([byte]$text.Length)
        $bytes.AddRange([byte[]]$text)
    }
    $bytes.Add(0)
    if ($bytes.Count -gt 255) { throw "The name $Name is longer than 255 characters." }
    , [byte[]]([byte[]]@([byte]$bytes.Count, [byte]$labels.Count) + $bytes.ToArray())
}

# An unsigned integer in network order (big-endian), of $Size bytes.
function ConvertTo-PSGPOBigEndianBytes {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Bytes: the value it returns.')]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [long]$Value, [ValidateSet(2, 4)] [int]$Size = 4)

    $bytes = [byte[]]::new($Size)
    for ($i = $Size - 1; $i -ge 0; $i--) { $bytes[$i] = [byte]($Value -band 0xFF); $Value = $Value -shr 8 }
    , $bytes
}

# A record as a value of dnsRecord ([MS-DNSP] 2.3.2.2): its header (the length of its data, its
# type, the version 5, the rank of a zone, the serial, its TTL in network order, when it was
# refreshed in hours since 1601: 0 for a static record), then its data.
function ConvertTo-PSGPODnsRecordValue {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param([Parameter(Mandatory)] [GPOToolsDnsRecord]$Record)

    $data = switch ($Record.Type) {
        { $_ -in 'A', 'AAAA' } { [System.Net.IPAddress]::Parse($Record.Address).GetAddressBytes() }
        { $_ -in 'CNAME', 'NS', 'PTR', 'DNAME' } { ConvertTo-PSGPODnsCountName -Name $Record.Target }
        'MX' { [byte[]]((ConvertTo-PSGPOBigEndianBytes -Value $Record.Preference -Size 2) + (ConvertTo-PSGPODnsCountName -Name $Record.Target)) }
        'SRV' {
            [byte[]]((ConvertTo-PSGPOBigEndianBytes -Value $Record.Priority -Size 2) + (ConvertTo-PSGPOBigEndianBytes -Value $Record.Weight -Size 2) +
                (ConvertTo-PSGPOBigEndianBytes -Value $Record.Port -Size 2) + (ConvertTo-PSGPODnsCountName -Name $Record.Target))
        }
        'TXT' {
            $text = [System.Collections.Generic.List[byte]]::new()
            foreach ($string in @($Record.Text)) {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes("$string")
                if ($bytes.Length -gt 255) { throw 'A string of a text (TXT) record is longer than 255 bytes: split it in several strings.' }
                $text.Add([byte]$bytes.Length)
                $text.AddRange([byte[]]$bytes)
            }
            , $text.ToArray()
        }
        'SOA' {
            [byte[]]((ConvertTo-PSGPOBigEndianBytes -Value $Record.SerialNumber) + (ConvertTo-PSGPOBigEndianBytes -Value $Record.Refresh) + (ConvertTo-PSGPOBigEndianBytes -Value $Record.Retry) +
                (ConvertTo-PSGPOBigEndianBytes -Value $Record.Expire) + (ConvertTo-PSGPOBigEndianBytes -Value $Record.MinimumTimeToLive) +
                (ConvertTo-PSGPODnsCountName -Name $Record.PrimaryServer) + (ConvertTo-PSGPODnsCountName -Name $Record.ResponsiblePerson))
        }
        default { throw "The records of type $($Record.Type) are not written by HMAD." }
    }
    $data = [byte[]]$data
    $hours = if ($Record.TimeStamp) { [uint32][Math]::Floor((([datetime]$Record.TimeStamp).ToUniversalTime() - [datetime]::new(1601, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)).TotalHours) } else { [uint32]0 }
    , [byte[]]([BitConverter]::GetBytes([uint16]$data.Length) + [BitConverter]::GetBytes([uint16]$script:PSGPODnsType[$Record.Type]) + [byte[]](5, 0xF0, 0, 0) +
        [BitConverter]::GetBytes([uint32]$Record.Serial) + (ConvertTo-PSGPOBigEndianBytes -Value $Record.TimeToLive) + [byte[]](0, 0, 0, 0) + [BitConverter]::GetBytes($hours) + $data)
}

# The value of dnsRecord of a deleted node: a record of type 0 with the time of its deletion.
function New-PSGPODnsTombstoneValue {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Bytes, made.')]
    [OutputType([byte[]])]
    param([uint32]$Serial = 0)

    , [byte[]]([BitConverter]::GetBytes([uint16]8) + [byte[]](0, 0, 5, 0xF0, 0, 0) + [BitConverter]::GetBytes($Serial) + [byte[]]::new(12) + [BitConverter]::GetBytes([long][datetime]::UtcNow.ToFileTimeUtc()))
}

# The name of a record in its zone, checked: @ for the zone itself; a full name of the zone made
# relative to it; labels of 63 characters at most, without spaces.
function Resolve-PSGPODnsRecordName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsZone]$Zone, [AllowEmptyString()] [string]$Name)

    $text = "$Name".Trim().TrimEnd('.')
    if (-not $text -or $text -eq '@' -or [string]::Equals($text, $Zone.Name, [System.StringComparison]::OrdinalIgnoreCase)) { return '@' }
    if ($text.EndsWith(".$($Zone.Name)", [System.StringComparison]::OrdinalIgnoreCase)) { $text = $text.Substring(0, $text.Length - $Zone.Name.Length - 1) }
    foreach ($label in $text -split '\.') {
        if (-not $label) { throw "The name '$Name' has an empty label." }
        if ($label.Length -gt 63) { throw "The label '$label' of '$Name' is longer than 63 characters." }
        if ($label -match '[\s,;"<>\\]') { throw "The label '$label' of '$Name' has a character a DNS name may not have." }
    }
    if (("$text.$($Zone.Name)").Length -gt 254) { throw "The name '$text.$($Zone.Name)' is longer than 255 characters." }
    $text
}

# A record to write in a zone, from what is given: its data checked as the DNS Manager checks them.
# -AgeRecord: refreshed now, deleted by the scavenging once stale; else static.
function New-PSGPODnsRecordObject {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object in memory, made.')]
    [OutputType([GPOToolsDnsRecord])]
    param(
        [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone,
        [AllowEmptyString()] [string]$Name,
        [Parameter(Mandatory)] [ValidateSet('A', 'AAAA', 'CNAME', 'MX', 'NS', 'PTR', 'SRV', 'TXT')] [string]$Type,
        [Parameter(Mandatory)] [AllowEmptyString()] [string[]]$Data,
        [int]$Preference = 10,
        [int]$Priority = 0,
        [int]$Weight = 0,
        [int]$Port = 0,
        [int]$TimeToLive = 3600,
        [switch]$AgeRecord
    )

    $relative = Resolve-PSGPODnsRecordName -Zone $Zone -Name $Name
    if ($TimeToLive -lt 0 -or $TimeToLive -gt 2147483647) { throw "The TTL $TimeToLive is not one of 0 to 2147483647 seconds." }
    $record = [GPOToolsDnsRecord]@{
        Zone = $Zone.Name; Name = $relative; HostName = Get-PSGPODnsHostName -Zone $Zone.Name -Name $relative; Type = $Type; TimeToLive = $TimeToLive
        TimeStamp = $(if ($AgeRecord) { [datetime]::new([datetime]::UtcNow.Year, [datetime]::UtcNow.Month, [datetime]::UtcNow.Day, [datetime]::UtcNow.Hour, 0, 0, [DateTimeKind]::Utc) })
    }
    $value = "$(@($Data)[0])".Trim()
    switch ($Type) {
        { $_ -in 'A', 'AAAA' } {
            $address = $null
            # TryParse takes 10.0.0 for 10.0.0.0: an IPv4 address has its four numbers.
            if (-not [System.Net.IPAddress]::TryParse($value, [ref]$address) -or ($Type -eq 'A') -ne ($address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) -or
                ($Type -eq 'A' -and $value -notmatch '^\d{1,3}(\.\d{1,3}){3}$')) {
                throw "'$value' is not an $(if ($Type -eq 'A') { 'IPv4' } else { 'IPv6' }) address."
            }
            $record.Address = $address.ToString()
        }
        { $_ -in 'CNAME', 'NS', 'PTR', 'MX', 'SRV' } {
            $target = $value.TrimEnd('.')
            if (-not $target) { throw "A record of type $Type gives a host: its full name." }
            foreach ($label in $target -split '\.') { if (-not $label -or $label.Length -gt 63 -or $label -match '[\s,;"<>\\]') { throw "'$value' is not a host name." } }
            $record.Target = $target
        }
        'MX' { if ($Preference -lt 0 -or $Preference -gt 65535) { throw "The preference $Preference is not one of 0 to 65535." }; $record.Preference = $Preference }
        'SRV' {
            foreach ($pair in @(@('priority', $Priority), @('weight', $Weight), @('port', $Port))) { if ($pair[1] -lt 0 -or $pair[1] -gt 65535) { throw "The $($pair[0]) $($pair[1]) is not one of 0 to 65535." } }
            if ($relative -notmatch '^_[^.]+\._[^.]+') { throw "The name of a service location (SRV) is _service._protocol (_ldap._tcp), not '$relative'." }
            $record.Priority = $Priority; $record.Weight = $Weight; $record.Port = $Port
        }
        'TXT' {
            $strings = @($Data | ForEach-Object { "$_" })
            if (-not ($strings -join '')) { throw 'A text (TXT) record has a text.' }
            $record.Text = [string[]]$strings
        }
    }
    if ($Type -eq 'CNAME' -and $relative -eq '@') { throw 'The zone itself (@) has no alias (CNAME): its SOA and NS are there.' }
    $record.Data = Format-PSGPODnsRecordData -Record $record
    $record
}

# Two records the same: their type and their data.
function Test-PSGPOSameDnsRecord {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsDnsRecord]$Left, [Parameter(Mandatory)] [GPOToolsDnsRecord]$Right)

    [string]::Equals($Left.Name, $Right.Name, [System.StringComparison]::OrdinalIgnoreCase) -and $Left.Type -eq $Right.Type -and
    [string]::Equals($Left.Data, $Right.Data, [System.StringComparison]::OrdinalIgnoreCase)
}

# Why a record cannot join those of its name: it is there already; an alias (CNAME) shares its name
# with no other record, and no other record with an alias.
function Test-PSGPODnsRecordConflict {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsRecord]$Record, [AllowEmptyCollection()] [GPOToolsDnsRecord[]]$Existing = @())

    if (@($Existing | Where-Object { Test-PSGPOSameDnsRecord -Left $_ -Right $Record }).Count) { return "The record $($Record.HostName) $($Record.Type) $($Record.Data) is there already." }
    if ($Record.Type -eq 'CNAME' -and @($Existing).Count) { return "$($Record.HostName) has other records: an alias (CNAME) may not share its name." }
    if ($Record.Type -ne 'CNAME' -and @($Existing | Where-Object Type -EQ 'CNAME').Count) { return "$($Record.HostName) is an alias (CNAME): it may have no other record." }
    $null
}

# The name of the pointer (PTR) of an address: 10.0.0.10.in-addr.arpa; the nibbles of an IPv6
# address in ip6.arpa.
function Get-PSGPODnsReverseName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Address)

    $ip = [System.Net.IPAddress]::Parse($Address)
    $bytes = $ip.GetAddressBytes()
    if ($ip.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
        [array]::Reverse($bytes)
        return (($bytes | ForEach-Object { "$_" }) -join '.') + '.in-addr.arpa'
    }
    $nibbles = foreach ($byte in $bytes) { '{0:x}' -f ($byte -shr 4); '{0:x}' -f ($byte -band 0xF) }
    [array]::Reverse($nibbles)
    ($nibbles -join '.') + '.ip6.arpa'
}

# The reverse zone of an address among those of the domain (the most precise) and the name of its
# pointer in it; $null without one.
function Find-PSGPODnsReverseZone {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$Address)

    $full = Get-PSGPODnsReverseName -Address $Address
    $zone = @($Directory.GetDnsZones() | Where-Object { $_.Kind -eq 'Reverse' -and $full.EndsWith(".$($_.Name)", [System.StringComparison]::OrdinalIgnoreCase) } | Sort-Object { $_.Name.Length } -Descending)[0]
    if (-not $zone) { return $null }
    @{ Zone = $zone; Name = $full.Substring(0, $full.Length - $zone.Name.Length - 1) }
}

# The pointer (PTR) of a host (A, AAAA) added to the reverse zone of its address in the domain (the
# most precise), with its TTL and aging: Record, the pointer added; Problem, why not (no reverse zone,
# refused), to say.
function Add-PSGPODnsPointerRecord {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsDnsRecord]$Record)

    $reverse = Find-PSGPODnsReverseZone -Directory $Directory -Address $Record.Address
    if (-not $reverse) { return @{ Record = $null; Problem = (Get-PSGPOText 'No reverse zone of {0} in {1}: its pointer (PTR) is not added.' $Record.Address $Directory.DomainName) } }
    try {
        $pointer = New-PSGPODnsRecordObject -Zone $reverse.Zone -Name $reverse.Name -Type PTR -Data $Record.HostName -TimeToLive $Record.TimeToLive -AgeRecord:([bool]$Record.TimeStamp)
        @{ Record = $Directory.AddDnsRecord($reverse.Zone, $pointer); Problem = $null }
    } catch {
        @{ Record = $null; Problem = (Get-PSGPOText 'The pointer (PTR) of {0} is not added to {1}: {2}' $Record.Address $reverse.Zone.Name $_.Exception.GetBaseException().Message) }
    }
}

# The pointers (PTR) of the address of a host (A, AAAA) that give its name, deleted from the reverse
# zone of the address: how many.
function Remove-PSGPODnsPointerRecord {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([int])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsDnsRecord]$Record)

    $reverse = Find-PSGPODnsReverseZone -Directory $Directory -Address $Record.Address
    if (-not $reverse) { return 0 }
    $count = 0
    foreach ($pointer in @($Directory.ReadDnsRecords($reverse.Zone) | Where-Object {
                $_.Type -eq 'PTR' -and [string]::Equals($_.Name, $reverse.Name, [System.StringComparison]::OrdinalIgnoreCase) -and
                [string]::Equals($_.Target, $Record.HostName, [System.StringComparison]::OrdinalIgnoreCase) })) {
        $Directory.RemoveDnsRecord($reverse.Zone, $pointer)
        $count++
    }
    $count
}

# The details of a change of a record for the audit log.
function Get-PSGPODnsAuditDetail {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)] [GPOToolsDnsRecord]$Record, [GPOToolsDnsRecord]$Old)

    $details = [ordered]@{ Zone = $Record.Zone; Name = $Record.Name; Type = $Record.Type; Data = $Record.Data; TimeToLive = $Record.TimeToLive; Aging = [bool]$Record.TimeStamp }
    if ($Old) { $details.OldData = $Old.Data; $details.OldTimeToLive = $Old.TimeToLive }
    $details
}

# A change of the records of a zone of a directory in memory: $Old removed, $New added (both for a
# change), checked as a domain controller would; the serial of the zone incremented.
function Set-PSGPOMemoryDnsRecord {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([GPOToolsDnsRecord])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord]$Old, [GPOToolsDnsRecord]$New)

    if (-not $Directory.DnsRecordData.ContainsKey($Zone.Name)) { $Directory.DnsRecordData[$Zone.Name] = [System.Collections.Generic.List[GPOToolsDnsRecord]]::new() }
    $records = $Directory.DnsRecordData[$Zone.Name]
    $found = $null
    if ($Old) {
        $found = @($records | Where-Object { Test-PSGPOSameDnsRecord -Left $_ -Right $Old })[0]
        if (-not $found) { throw "The record $($Old.HostName) $($Old.Type) $($Old.Data) is no longer in $($Zone.Name)." }
    }
    if ($New) {
        $others = @($records | Where-Object { $_.Name -eq $New.Name -and -not [object]::ReferenceEquals($_, $found) })
        $conflict = Test-PSGPODnsRecordConflict -Record $New -Existing $others
        if ($conflict) { throw $conflict }
    }
    $soa = @($records | Where-Object { $_.Name -eq '@' -and $_.Type -eq 'SOA' })[0]
    $serial = [uint32]1
    if ($soa) {
        $soa.SerialNumber = [uint32]($soa.SerialNumber + 1)
        $soa.Data = Format-PSGPODnsRecordData -Record $soa
        $serial = $soa.SerialNumber
    }
    if ($found) { $null = $records.Remove($found) }
    if ($New) {
        $New.Serial = $serial
        $New.NodeDistinguishedName = "DC=$([GPOToolsDirectory]::EscapeRdnValue($New.Name)),$($Zone.DistinguishedName)"
        $records.Add($New)
        return $New
    }
}

# A change of the records of a zone over LDAP: $Old removed, $New added (both for a change), in
# the node of their name; then the serial of the zone incremented; then the audit log.
function Set-PSGPOLdapDnsRecord {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([GPOToolsDnsRecord])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory, [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord]$Old, [GPOToolsDnsRecord]$New)

    $name = if ($New) { $New.Name } else { $Old.Name }
    $node = "DC=$([GPOToolsDirectory]::EscapeRdnValue($name)),$($Zone.DistinguishedName)"
    $what = "The record $(if ($New) { "$($New.HostName) $($New.Type)" } else { "$($Old.HostName) $($Old.Type)" })"
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $node -Scope Base -Attribute 'dnsRecord', 'dNSTombstoned' -BinaryAttribute 'dnsRecord' -AllowMissing
        $tombstoned = $entry -and "$(Get-PSGPOLdapValue -Entry $entry -Name 'dNSTombstoned')" -eq 'TRUE'
        $values = @(if ($entry -and -not $tombstoned) { $entry.Attributes['dnsRecord'] | Where-Object { $_ } | ForEach-Object { , [byte[]]$_ } })
        $existing = @(foreach ($value in $values) { $read = try { ConvertFrom-PSGPODnsRecordValue -Bytes $value -Zone $Zone.Name -Name $name } catch { $null }; if ($read) { @{ Record = $read; Value = $value } } })
        $oldValue = $null
        if ($Old) {
            $match = @($existing | Where-Object { Test-PSGPOSameDnsRecord -Left $_.Record -Right $Old })[0]
            if (-not $match) { throw "The record $($Old.HostName) $($Old.Type) $($Old.Data) is no longer in $($Zone.Name): Refresh." }
            $oldValue = $match.Value
        }
        $newValue = $null
        if ($New) {
            $conflict = Test-PSGPODnsRecordConflict -Record $New -Existing @($existing | Where-Object { -not [object]::ReferenceEquals($_.Value, $oldValue) } | ForEach-Object { $_.Record })
            if ($conflict) { throw $conflict }
        }
        # Checked: the serial of the zone incremented, the record written with it.
        $serial = Step-PSGPOLdapDnsSerial -Connection $connection -Zone $Zone
        if ($New) {
            $New.Serial = $serial
            $newValue = ConvertTo-PSGPODnsRecordValue -Record $New
        }
        $remaining = @($existing | Where-Object { -not [object]::ReferenceEquals($_.Value, $oldValue) }).Count + [int][bool]$newValue
        if (-not $entry) {
            # A DirectoryAttribute is a collection: added one by one, never through an array of the pipeline.
            $request = [System.DirectoryServices.Protocols.AddRequest]::new($node, 'dnsNode')
            [void]$request.Attributes.Add([System.DirectoryServices.Protocols.DirectoryAttribute]::new('dnsRecord', [byte[]]$newValue))
            Send-PSGPODnsAddRequest -Directory $Directory -Connection $connection -Request $request -ObjectClass 'dnsNode'
        } elseif ($tombstoned -or -not $remaining) {
            # Brought back with its record, or tombstoned with its last one gone (as the DNS server does).
            $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($node)
            $records = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dnsRecord'; Operation = 'Replace' }
            [void]$records.Add([byte[]]$(if ($remaining) { $newValue } else { New-PSGPODnsTombstoneValue -Serial $serial }))
            $flag = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dNSTombstoned'; Operation = 'Replace' }
            [void]$flag.Add($(if ($remaining) { 'FALSE' } else { 'TRUE' }))
            [void]$request.Modifications.Add($records)
            [void]$request.Modifications.Add($flag)
            Send-PSGPOLdapChange -Connection $connection -Request $request
        } else {
            $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($node)
            if ($oldValue) { $delete = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dnsRecord'; Operation = 'Delete' }; [void]$delete.Add([byte[]]$oldValue); [void]$request.Modifications.Add($delete) }
            if ($newValue) { $add = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dnsRecord'; Operation = 'Add' }; [void]$add.Add([byte[]]$newValue); [void]$request.Modifications.Add($add) }
            Send-PSGPOLdapChange -Connection $connection -Request $request
        }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$what of $($Zone.Name) cannot be written on $($Directory.Server)." -ErrorRecord $_
        $base = $_.Exception.GetBaseException()
        if ($base.PSObject.Properties['Response'] -and $base.Response) { throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change $what -Directory $Directory) }
        throw
    } finally {
        $connection.Dispose()
    }
    $action = if ($Old -and $New) { 'SetDnsRecord' } elseif ($New) { 'AddDnsRecord' } else { 'RemoveDnsRecord' }
    $shown = if ($New) { $New } else { $Old }
    Write-PSGPOAuditEntry -Directory $Directory -Action $action -Target $node -ObjectClass 'dnsNode' -ObjectName $shown.HostName -Details (Get-PSGPODnsAuditDetail -Record $shown -Old $(if ($Old -and $New) { $Old }))
    if ($New) {
        $New.NodeDistinguishedName = $node
        $New.Data = Format-PSGPODnsRecordData -Record $New
        return $New
    }
}

# The serial of a zone over LDAP incremented, and the settings of its SOA given changed
# (PrimaryServer, ResponsiblePerson, Refresh, Retry, Expire, MinimumTimeToLive): the SOA of its node
# @ replaced (the old value deleted, the new one added: a change made meanwhile fails it, read again,
# three times). The new serial.
function Step-PSGPOLdapDnsSerial {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    [OutputType([uint32])]
    param([Parameter(Mandatory)] $Connection, [Parameter(Mandatory)] [GPOToolsDnsZone]$Zone, [hashtable]$Setting = @{})

    $apex = "DC=@,$($Zone.DistinguishedName)"
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        $entry = Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase $apex -Scope Base -Attribute 'dnsRecord' -BinaryAttribute 'dnsRecord' -AllowMissing
        $found = @(if ($entry) { foreach ($value in @($entry.Attributes['dnsRecord'] | Where-Object { $_ })) { $read = try { ConvertFrom-PSGPODnsRecordValue -Bytes ([byte[]]$value) -Zone $Zone.Name -Name '@' } catch { $null }; if ($read -and $read.Type -eq 'SOA') { @{ Record = $read; Value = [byte[]]$value } } } })
        if (-not $found.Count) { throw "The zone $($Zone.Name) has no start of authority (SOA): its records are not changed." }
        $soa = $found[0].Record
        foreach ($key in $Setting.Keys) { $soa.$key = $(if ($key -in 'PrimaryServer', 'ResponsiblePerson') { "$($Setting[$key])".Trim().TrimEnd('.') } else { [int]$Setting[$key] }) }
        $soa.SerialNumber = [uint32](($soa.SerialNumber + 1) % [uint32]::MaxValue)
        if (-not $soa.SerialNumber) { $soa.SerialNumber = 1 }
        $soa.Serial = $soa.SerialNumber
        $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($apex)
        $delete = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dnsRecord'; Operation = 'Delete' }
        [void]$delete.Add($found[0].Value)
        $add = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dnsRecord'; Operation = 'Add' }
        [void]$add.Add([byte[]](ConvertTo-PSGPODnsRecordValue -Record $soa))
        [void]$request.Modifications.Add($delete)
        [void]$request.Modifications.Add($add)
        try {
            Send-PSGPOLdapChange -Connection $Connection -Request $request
            return $soa.SerialNumber
        } catch {
            $base = $_.Exception.GetBaseException()
            if ($attempt -lt 3 -and $base.PSObject.Properties['Response'] -and "$($base.Response.ResultCode)" -in 'NoSuchAttribute', 'AttributeOrValueExists') { continue }
            throw
        }
    }
}

# The DNS server of the domain controller is the one of Windows: it answers a change written over
# LDAP once it reads the directory again (every 3 minutes by default); the one of Samba AD reads the
# directory at each query.
function Test-PSGPOWindowsDnsServer {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [GPOToolsDirectory]$Directory)

    [bool]($Directory -is [GPOToolsLdapDirectory] -and "$($Directory.ServerType)" -notmatch 'Samba')
}
