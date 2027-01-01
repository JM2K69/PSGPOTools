#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The DNS of a domain (PSGPODns.ps1, Get-PSGPODnsZone, Get-PSGPODnsRecord): the records and the
# properties of the zones as the domain controllers write them ([MS-DNSP] 2.3.2), decoded from
# values read on a Samba AD and a Windows Server domain controller; the zones and records of a
# directory in memory (the sample); over LDAP mocked (PSGPOTools.Ldap.tests.ps1 reads those of the lab).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'
        # Values of dnsRecord read on the labs (base64): Samba AD 4.22 (hardenbox.labo) and Windows
        # Server 2025 (powershell.labo).
        $Value = @{
            SambaA     = 'BAABAAXwAAABAAAAAAADhAAAAAAAAAAACgAAMw=='
            SambaSrv   = 'GwAhAAXwAAABAAAAAAADhAAAAAAAAAAAAAAAZABYEwMCZGMJaGFyZGVuYm94BGxhYm8A'
            SambaSoa   = 'RgAGAAXwAAABAAAAAAAOEAAAAAAAAAAAAAAAAQAAA4QAAAJYAAFRgAAADhATAwJkYwloYXJkZW5ib3gEbGFibwAbAwpob3N0bWFzdGVyCWhhcmRlbmJveARsYWJvAA=='
            SambaNs    = 'FQACAAWCAAABAAAAAAADhAAAAAAAAAAAEwMCZGMJaGFyZGVuYm94BGxhYm8A'
            SambaCname = 'FQAFAAXwAAABAAAAAAADhAAAAAAAAAAAEwMCZGMJaGFyZGVuYm94BGxhYm8A'
            WindowsA   = 'BAABAAXwAAAEAAAAAAACWAAAAACm8jgArBMAAQ=='
            WindowsSoa = 'SgAGAAXwAAAEAAAAAAAOEAAAAAAAAAAAAAAAAwAAA4QAAAJYAAFRgAAADhAWAwRhZGRzCnBvd2Vyc2hlbGwEbGFibwAcAwpob3N0bWFzdGVyCnBvd2Vyc2hlbGwEbGFibwA='
            WindowsPtr = 'FwAMAAXwAAAEAAAAAAAEsAAAAADV8jgAFQMDQ0xJCnBvd2Vyc2hlbGwEbGFibwA='
            WindowsSrv = 'HgAhAAXwAAAFAAAAAAACWAAAAACm8jgAAAAAZAGFFgMEYWRkcwpwb3dlcnNoZWxsBGxhYm8A'
        }
        function Get-TestRecord {
            param([string]$Name, [string]$Zone = 'hardenbox.labo', [string]$Node = 'dc')
            ConvertFrom-PSGPODnsRecordValue -Bytes ([Convert]::FromBase64String($Value[$Name])) -Zone $Zone -Name $Node
        }
        # A record of the header of [MS-DNSP] 2.3.2.2 and its data.
        function New-TestRecordValue {
            param([int]$Type, [byte[]]$Data, [uint32]$Ttl = 3600, [uint32]$Hours = 0)
            , [byte[]]([BitConverter]::GetBytes([uint16]$Data.Length) + [BitConverter]::GetBytes([uint16]$Type) + [byte[]](5, 0xF0, 0, 0) +
                [BitConverter]::GetBytes([uint32]7) + [byte[]]((($Ttl -shr 24) -band 0xFF), (($Ttl -shr 16) -band 0xFF), (($Ttl -shr 8) -band 0xFF), ($Ttl -band 0xFF)) +
                [byte[]](0, 0, 0, 0) + [BitConverter]::GetBytes($Hours) + $Data)
        }
    }

    Describe 'Records as the domain controllers write them' {
        It 'Decodes a host (A) of Samba AD: its address, its TTL in network order, static' {
            $Record = Get-TestRecord 'SambaA'
            $Record.Type | Should -Be 'A'
            $Record.Address | Should -Be '10.0.0.51'
            $Record.Data | Should -Be '10.0.0.51'
            $Record.TimeToLive | Should -Be 900
            $Record.Serial | Should -Be 1
            $Record.TimeStamp | Should -BeNullOrEmpty -Because 'a static record has no time stamp'
            $Record.HostName | Should -Be 'dc.hardenbox.labo'
        }

        It 'Decodes a host (A) of Windows refreshed by its computer: when, in hours since 1601' {
            $Record = Get-TestRecord 'WindowsA' -Zone 'powershell.labo' -Node '@'
            $Record.Address | Should -Be '172.19.0.1'
            $Record.TimeToLive | Should -Be 600
            $Record.TimeStamp | Should -Be ([datetime]::new(2026, 10, 5, 14, 0, 0, [DateTimeKind]::Utc))
            $Record.HostName | Should -Be 'powershell.labo' -Because '@ is the zone itself'
        }

        It 'Decodes a service (SRV): its priority, weight and port in network order, its host' {
            $Record = Get-TestRecord 'SambaSrv' -Node '_kerberos._tcp'
            $Record.Type | Should -Be 'SRV'
            @($Record.Priority, $Record.Weight, $Record.Port) | Should -Be @(0, 100, 88)
            $Record.Target | Should -Be 'dc.hardenbox.labo'
            $Record.Data | Should -Be '[0][100][88] dc.hardenbox.labo.'
            (Get-TestRecord 'WindowsSrv' -Zone 'powershell.labo' -Node '_ldap._tcp').Data | Should -Be '[0][100][389] adds.powershell.labo.'
        }

        It 'Decodes the start of authority (SOA): its serial, its intervals, its server and its mailbox' {
            $Record = Get-TestRecord 'SambaSoa' -Node '@'
            $Record.Type | Should -Be 'SOA'
            $Record.SerialNumber | Should -Be 1
            @($Record.Refresh, $Record.Retry, $Record.Expire, $Record.MinimumTimeToLive) | Should -Be @(900, 600, 86400, 3600)
            $Record.PrimaryServer | Should -Be 'dc.hardenbox.labo'
            $Record.ResponsiblePerson | Should -Be 'hostmaster.hardenbox.labo'
            $Record.Data | Should -Be '[1], dc.hardenbox.labo., hostmaster.hardenbox.labo.'
            (Get-TestRecord 'WindowsSoa' -Zone 'powershell.labo' -Node '@').Data | Should -Be '[3], adds.powershell.labo., hostmaster.powershell.labo.'
        }

        It 'Decodes a name server (NS), an alias (CNAME) and a pointer (PTR)' {
            (Get-TestRecord 'SambaNs' -Node '_msdcs').Data | Should -Be 'dc.hardenbox.labo.'
            $Alias = Get-TestRecord 'SambaCname' -Zone '_msdcs.hardenbox.labo' -Node '2d8a364e-610f-4ffe-81ac-02517d0a48af'
            $Alias.Type | Should -Be 'CNAME'
            $Alias.Target | Should -Be 'dc.hardenbox.labo'
            $Pointer = Get-TestRecord 'WindowsPtr' -Zone '0.19.172.in-addr.arpa' -Node '2'
            $Pointer.Type | Should -Be 'PTR'
            $Pointer.Data | Should -Be 'CLI.powershell.labo.'
            $Pointer.HostName | Should -Be '2.0.19.172.in-addr.arpa'
            $Pointer.TimeToLive | Should -Be 1200
        }

        It 'Decodes a mail exchanger (MX), a text (TXT) of several strings, an IPv6 host (AAAA), and another type as bytes' {
            $Name = [byte[]](17, 2, 4) + [System.Text.Encoding]::ASCII.GetBytes('mail') + [byte[]](7) + [System.Text.Encoding]::ASCII.GetBytes('contoso') + [byte[]](0)
            $Mx = ConvertFrom-PSGPODnsRecordValue -Bytes (New-TestRecordValue -Type 15 -Data ([byte[]](0, 10) + $Name)) -Zone 'contoso.com' -Name '@'
            $Mx.Preference | Should -Be 10
            $Mx.Data | Should -Be '[10] mail.contoso.'
            $Text = ConvertFrom-PSGPODnsRecordValue -Bytes (New-TestRecordValue -Type 16 -Data ([byte[]](3) + [System.Text.Encoding]::ASCII.GetBytes('v=1') + [byte[]](2) + [System.Text.Encoding]::ASCII.GetBytes('ok'))) -Zone 'contoso.com' -Name '@'
            $Text.Text | Should -Be @('v=1', 'ok')
            $Text.Data | Should -Be 'v=1 ok'
            $Six = ConvertFrom-PSGPODnsRecordValue -Bytes (New-TestRecordValue -Type 28 -Data ([System.Net.IPAddress]::Parse('fd00:10::10').GetAddressBytes())) -Zone 'contoso.com' -Name 'dc01'
            $Six.Address | Should -Be 'fd00:10::10'
            $Other = ConvertFrom-PSGPODnsRecordValue -Bytes (New-TestRecordValue -Type 99 -Data ([byte[]](1, 2, 0xAB))) -Zone 'contoso.com' -Name 'x'
            $Other.Type | Should -Be 'TYPE99'
            $Other.Data | Should -Be '01 02 AB'
        }

        It 'Leaves out the record of a deleted node, and says why a record cannot be read' {
            ConvertFrom-PSGPODnsRecordValue -Bytes (New-TestRecordValue -Type 0 -Data ([byte[]]::new(8))) -Zone 'contoso.com' -Name 'old' | Should -BeNullOrEmpty
            { ConvertFrom-PSGPODnsRecordValue -Bytes ([byte[]](1, 2, 3)) -Zone 'contoso.com' -Name 'x' } | Should -Throw '*cut short*'
            { ConvertFrom-PSGPODnsRecordValue -Bytes ([byte[]](New-TestRecordValue -Type 1 -Data ([byte[]](10, 0, 0, 1)))[0..25]) -Zone 'contoso.com' -Name 'x' } | Should -Throw '*cut short*'
        }
    }

    Describe 'Properties of the zones' {
        It 'Reads the type, the dynamic updates and the aging of a zone of <Lab>, the length of the name of a property ignored' -ForEach @(
            @{ Lab = 'Samba AD'; Properties = @('BAAAAAAAAAAAAAAAAQAAAAEAAAABAAAAAAAAAA==', 'AQAAAAAAAAAAAAAAAQAAAAIAAAACAAAAAA==', 'BAAAAAAAAAAAAAAAAQAAABAAAACoAAAAAAAAAA==', 'BAAAAAAAAAAAAAAAAQAAACAAAACoAAAAAAAAAA==', 'BAAAAAAAAAAAAAAAAQAAAEAAAAAAAAAAAAAAAA==') }
            @{ Lab = 'Windows'; Properties = @('BAAAAJ0BAAAAAAAAAQAAACAAAACoAAAAAAAAAA==', 'AQAAAKCsRxYAAAAAAQAAAAIAAAACAAAAAA==', 'BAAAAAAAAAAAAAAAAQAAAAEAAAABAAAAfwAAAA==', 'BAAAAAAAAAAAAAAAAQAAABAAAACoAAAAAAAAAA==', 'BAAAAAAAAAAAAAAAAQAAAEAAAAAAAAAAAAAAAA==') }
        ) {
            $Zone = [GPOToolsDnsZone]@{ Name = 'contoso.com' }
            Set-PSGPODnsZoneProperty -Zone $Zone -Property (ConvertFrom-PSGPODnsProperty -Value @($Properties | ForEach-Object { , [Convert]::FromBase64String($_) }))
            $Zone.ZoneType | Should -Be 'Primary'
            $Zone.DynamicUpdate | Should -Be 'Secure'
            $Zone.AgingEnabled | Should -BeFalse
            $Zone.NoRefreshInterval | Should -Be 168
            $Zone.RefreshInterval | Should -Be 168
        }

        It 'Reads the aging enabled, and the servers that may scavenge the zone' {
            $Property = @{
                0x40 = [BitConverter]::GetBytes([uint32]1); 0x10 = [BitConverter]::GetBytes([uint32]72); 0x20 = [BitConverter]::GetBytes([uint32]96)
                0x11 = [byte[]]([BitConverter]::GetBytes([uint32]2) + [byte[]](10, 0, 0, 10) + [byte[]](10, 0, 0, 11))
                0x02 = [byte[]](1)
            }
            $Zone = [GPOToolsDnsZone]@{ Name = 'contoso.com' }
            Set-PSGPODnsZoneProperty -Zone $Zone -Property $Property
            $Zone.AgingEnabled | Should -BeTrue
            @($Zone.NoRefreshInterval, $Zone.RefreshInterval) | Should -Be @(72, 96)
            $Zone.ScavengingServers | Should -Be @('10.0.0.10', '10.0.0.11')
            $Zone.DynamicUpdate | Should -Be 'NonsecureAndSecure'
        }

        It 'Tells a zone by its name: <Name> is <Kind>' -ForEach @(
            @{ Name = 'corp.contoso.com'; Kind = 'Forward' }, @{ Name = '0.10.in-addr.arpa'; Kind = 'Reverse' }, @{ Name = '8.b.d.0.1.0.0.2.ip6.arpa'; Kind = 'Reverse' }
            @{ Name = 'RootDNSServers'; Kind = 'RootHints' }, @{ Name = '..TrustAnchors'; Kind = 'TrustAnchors' }
        ) {
            Get-PSGPODnsZoneKind -Name $Name | Should -Be $Kind
        }
    }

    Describe 'DNS of a directory in memory' {
        It 'Gives the zones of the sample: the forward ones then the reverse ones, by name, where they are' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Zones = @(Get-PSGPODnsZone -Directory $Directory)
            @($Zones.Name) | Should -Be @('_msdcs.corp.contoso.com', 'corp.contoso.com', '0.10.in-addr.arpa')
            @($Zones.Kind) | Should -Be @('Forward', 'Forward', 'Reverse')
            @($Zones.Partition) | Should -Be @('Forest', 'Domain', 'Domain')
            $Zones[1].DistinguishedName | Should -Be 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            $Zones[1].AgingEnabled | Should -BeTrue
            $Zones[1].DynamicUpdate | Should -Be 'Secure'
            @(Get-PSGPODnsZone -Directory $Directory -Name '*.arpa').Name | Should -Be '0.10.in-addr.arpa'
            @(Get-PSGPODnsZone -Directory $Directory -All).Count | Should -Be 3 -Because 'the sample has no root hints'
        }

        It 'Gives the records of a zone: the zone itself first, its SOA then its NS, then by name; filtered by type and name' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Records = @(Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com')
            @($Records[0..2] | ForEach-Object { "$($_.Name) $($_.Type)" }) | Should -Be @('@ SOA', '@ NS', '@ NS')
            $Records[0].Data | Should -Be '[214], dc01.corp.contoso.com., hostmaster.corp.contoso.com.'
            @(Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Type A -Name 'par-ws-*' | ForEach-Object { "$($_.HostName) $($_.Data) $($_.TimeStamp.ToString('yyyy-MM-dd'))" }) | Should -Be @(
                'par-ws-001.corp.contoso.com 10.0.1.101 2026-11-25', 'par-ws-002.corp.contoso.com 10.0.1.102 2026-10-28')
            (Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'intranet').Data | Should -Be 'fs01.corp.contoso.com.'
            (Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'dc01' -Type AAAA).Address | Should -Be 'fd00:10::10'
            (Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'fs01').TimeStamp | Should -BeNullOrEmpty -Because 'a static record'
            @(Get-PSGPODnsZone -Directory $Directory -Name '_msdcs.*' | Get-PSGPODnsRecord -Directory $Directory -Type SRV -Name '_ldap._tcp.dc').Data | Should -Be @('[0][100][389] dc01.corp.contoso.com.', '[0][100][389] dc02.corp.contoso.com.')
            (Get-PSGPODnsRecord -Directory $Directory -Zone '0.10.in-addr.arpa' -Name '20.0.0.10.in-addr.arpa').Data | Should -Be 'fs01.corp.contoso.com.' -Because 'a record by its full name'
        }

        It 'Says which zones there are when one is not found, and why a description is wrong' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Get-PSGPODnsRecord -Directory $Directory -Zone 'nowhere.com' -ErrorVariable Missing -ErrorAction SilentlyContinue
            $Missing[0].Exception.Message | Should -Be "No DNS zone 'nowhere.com' in corp.contoso.com: _msdcs.corp.contoso.com, corp.contoso.com, 0.10.in-addr.arpa."
            $Path = Join-Path $TestDrive 'bad.json'
            Set-Content -LiteralPath $Path -Value '{ "domain": "contoso.com", "dns": { "zones": [ { "name": "contoso.com", "records": [ { "name": "www", "type": "A", "data": "fd00::1" } ] } ] } }'
            { Import-PSGPODirectory -Path $Path } | Should -Throw "*The DNS record www of contoso.com has the address 'fd00::1', not one of A.*"
            Set-Content -LiteralPath $Path -Value '{ "domain": "contoso.com", "dns": { "zones": [ { "name": "contoso.com", "records": [ { "name": "www", "type": "WKS" } ] } ] } }'
            { Import-PSGPODirectory -Path $Path } | Should -Throw "*of type 'WKS'*"
            Set-Content -LiteralPath $Path -Value '{ "domain": "contoso.com", "dns": { "zones": [ { "name": "contoso.com", "partition": "Site" } ] } }'
            { Import-PSGPODirectory -Path $Path } | Should -Throw '*partition Site: Domain, Forest or Legacy*'
            @((Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'PasswordPolicy.sample.json')).GetDnsZones()).Count | Should -Be 0 -Because 'a description without DNS has no zone'
        }
    }

    Describe 'The folders of a zone, as the DNS Manager shows them' {
        It 'Shows a node of several labels in folders from the right, a node another one is below as a folder of its own' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Layout = Get-PSGPODnsFolderLayout -Record @($Directory.ReadDnsRecords(@($Directory.GetDnsZones() | Where-Object Name -EQ '_msdcs.corp.contoso.com')[0]))
            $Layout.Folders | Should -Be @('dc', '_tcp.dc', 'gc', '_tcp.gc', 'pdc', '_tcp.pdc') -Because 'each folder after its parent'
            $Gc = @($Layout.Placed | Where-Object { $_.Record.Name -eq 'gc' })[0]
            @($Gc.Folder, $Gc.Name) | Should -Be @('gc', '') -Because 'gc has nodes below it: its own record in its folder, as (same as parent folder)'
            $Ldap = @($Layout.Placed | Where-Object { $_.Record.Name -eq '_ldap._tcp.dc' })[0]
            @($Ldap.Folder, $Ldap.Name) | Should -Be @('_tcp.dc', '_ldap')
            $Apex = @($Layout.Placed | Where-Object { $_.Record.Name -eq '@' })[0]
            @($Apex.Folder, $Apex.Name) | Should -Be @('', '')
            Get-PSGPODnsParentFolder -Folder '_tcp.dc' | Should -Be 'dc'
            Get-PSGPODnsParentFolder -Folder 'dc' | Should -Be ''
        }
    }

    Describe 'Records written as the domain controllers write them' {
        It 'Writes the record <Name> read on a lab byte for byte as its domain controller wrote it' -ForEach @(
            @{ Name = 'SambaA' }, @{ Name = 'SambaSrv' }, @{ Name = 'SambaSoa' }, @{ Name = 'SambaCname' }
            @{ Name = 'WindowsA' }, @{ Name = 'WindowsSoa' }, @{ Name = 'WindowsPtr' }, @{ Name = 'WindowsSrv' }
        ) {
            $Record = Get-TestRecord $Name
            [Convert]::ToBase64String((ConvertTo-PSGPODnsRecordValue -Record $Record)) | Should -Be $Value[$Name]
        }

        It 'Writes and reads back a record of type <Type>: <Shown>' -ForEach @(
            @{ Type = 'A'; Name = 'www'; Data = @('10.0.0.80'); Shown = '10.0.0.80' }
            @{ Type = 'AAAA'; Name = 'www'; Data = @('FD00:10:0:0::80'); Shown = 'fd00:10::80' }
            @{ Type = 'CNAME'; Name = 'intranet.contoso.com.'; Data = @('www.contoso.com'); Shown = 'www.contoso.com.' }
            @{ Type = 'MX'; Name = '@'; Data = @('mail.contoso.com.'); Shown = '[20] mail.contoso.com.' }
            @{ Type = 'NS'; Name = 'lab'; Data = @('ns1.contoso.com'); Shown = 'ns1.contoso.com.' }
            @{ Type = 'PTR'; Name = '80'; Data = @('www.contoso.com'); Shown = 'www.contoso.com.' }
            @{ Type = 'SRV'; Name = '_sip._tcp'; Data = @('sip.contoso.com'); Shown = '[5][60][5060] sip.contoso.com.' }
            @{ Type = 'TXT'; Name = '@'; Data = @('v=spf1 -all', 'second'); Shown = 'v=spf1 -all second' }
        ) {
            $Zone = [GPOToolsDnsZone]@{ Name = 'contoso.com' }
            $Record = New-PSGPODnsRecordObject -Zone $Zone -Name $Name -Type $Type -Data $Data -Preference 20 -Priority 5 -Weight 60 -Port 5060 -TimeToLive 1200 -AgeRecord
            $Record.Serial = 42
            $Read = ConvertFrom-PSGPODnsRecordValue -Bytes (ConvertTo-PSGPODnsRecordValue -Record $Record) -Zone 'contoso.com' -Name $Record.Name
            $Read.Data | Should -Be $Shown
            $Record.Data | Should -Be $Shown
            @($Read.Type, $Read.TimeToLive, $Read.Serial) | Should -Be @($Type, 1200, 42)
            $Read.TimeStamp | Should -Be $Record.TimeStamp -Because 'refreshed at the hour, as the DNS server does'
            $Read.HostName | Should -Be $Record.HostName
        }

        It 'Names a record in its zone: the zone itself @, a full name made relative' {
            $Zone = [GPOToolsDnsZone]@{ Name = 'contoso.com' }
            Resolve-PSGPODnsRecordName -Zone $Zone -Name '' | Should -Be '@'
            Resolve-PSGPODnsRecordName -Zone $Zone -Name 'CONTOSO.com.' | Should -Be '@'
            Resolve-PSGPODnsRecordName -Zone $Zone -Name 'www.lyon.contoso.com' | Should -Be 'www.lyon'
            Resolve-PSGPODnsRecordName -Zone $Zone -Name 'www.fabrikam.com' | Should -Be 'www.fabrikam.com' -Because 'a name not of the zone is below it'
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'an address that is not one'; Type = 'A'; Name = 'www'; Data = '10.0.0'; Message = "*'10.0.0' is not an IPv4 address*" }
            @{ Case = 'an IPv6 address as a host (A)'; Type = 'A'; Name = 'www'; Data = 'fd00::1'; Message = '*not an IPv4 address*' }
            @{ Case = 'an IPv4 address as an IPv6 host (AAAA)'; Type = 'AAAA'; Name = 'www'; Data = '10.0.0.1'; Message = '*not an IPv6 address*' }
            @{ Case = 'an alias of the zone itself'; Type = 'CNAME'; Name = '@'; Data = 'www.contoso.com'; Message = '*has no alias*' }
            @{ Case = 'a service not named _service._protocol'; Type = 'SRV'; Name = 'sip'; Data = 'sip.contoso.com'; Message = '*_service._protocol*' }
            @{ Case = 'a host with a space'; Type = 'CNAME'; Name = 'www'; Data = 'web server.contoso.com'; Message = '*is not a host name*' }
            @{ Case = 'a name with an empty label'; Type = 'A'; Name = 'a..b'; Data = '10.0.0.1'; Message = '*empty label*' }
            @{ Case = 'a label longer than 63 characters'; Type = 'A'; Name = ('x' * 64); Data = '10.0.0.1'; Message = '*longer than 63*' }
            @{ Case = 'an empty text'; Type = 'TXT'; Name = 'www'; Data = ''; Message = '*has a text*' }
        ) {
            { New-PSGPODnsRecordObject -Zone ([GPOToolsDnsZone]@{ Name = 'contoso.com' }) -Name $Name -Type $Type -Data $Data } | Should -Throw $Message
        }

        It 'Gives the name of the pointer of an address and the reverse zone of a network' {
            Get-PSGPODnsReverseName -Address '10.0.2.15' | Should -Be '15.2.0.10.in-addr.arpa'
            Get-PSGPODnsReverseName -Address 'fd00:10::80' | Should -Be '0.8.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.1.0.0.0.0.d.f.ip6.arpa'
            Get-PSGPODnsReverseZoneName -NetworkId '10.0.2.0/24' | Should -Be '2.0.10.in-addr.arpa'
            Get-PSGPODnsReverseZoneName -NetworkId '172.19.0.0/16' | Should -Be '19.172.in-addr.arpa'
            Get-PSGPODnsReverseZoneName -NetworkId '10.0.0.0/8' | Should -Be '10.in-addr.arpa'
            Get-PSGPODnsReverseZoneName -NetworkId 'fd00:10::/32' | Should -Be '0.1.0.0.0.0.d.f.ip6.arpa'
            { Get-PSGPODnsReverseZoneName -NetworkId '10.0.0.0/20' } | Should -Throw '*8, 16 or 24 bits*'
            { Get-PSGPODnsReverseZoneName -NetworkId 'fd00::/30' } | Should -Throw '*multiple of 4 bits*'
        }
    }

    Describe 'Records of a directory in memory changed' {
        BeforeAll {
            function Get-Serial { param([string]$Zone = 'corp.contoso.com') @(Get-PSGPODnsRecord -Directory $Directory -Zone $Zone -Type SOA)[0].SerialNumber }
        }
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Adds, changes and deletes a host, the serial of the zone incremented each time and carried by the record' {
            $Added = Add-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www' -Type A -Data '10.0.1.80' -TimeToLive 600 -PassThru
            $Added.Serial | Should -Be 215
            Get-Serial | Should -Be 215
            $Added.NodeDistinguishedName | Should -Be 'DC=www,DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            $Changed = Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www' | Set-PSGPODnsRecord -Directory $Directory -Data '10.0.1.81' -AgeRecord -PassThru
            @($Changed.Data, $Changed.TimeToLive, [bool]$Changed.TimeStamp, $Changed.Serial) | Should -Be @('10.0.1.81', 600, $true, 216) -Because 'only what is given changes'
            @(Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www').Data | Should -Be '10.0.1.81'
            Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www' | Remove-PSGPODnsRecord -Directory $Directory -Confirm:$false
            Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www' | Should -BeNullOrEmpty
            Get-Serial | Should -Be 217
        }

        It 'Refuses a record there already, an alias sharing its name, another record on an alias, the SOA deleted' {
            { Add-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'fs01' -Type A -Data '10.0.0.20' } | Should -Throw 'The record fs01.corp.contoso.com A 10.0.0.20 is there already.'
            { Add-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'fs01' -Type CNAME -Data 'dc01.corp.contoso.com' } | Should -Throw '*an alias (CNAME) may not share its name*'
            { Add-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'intranet' -Type TXT -Data 'x' } | Should -Throw '*intranet.corp.contoso.com is an alias (CNAME)*'
            Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Type SOA | Remove-PSGPODnsRecord -Directory $Directory -Confirm:$false -ErrorVariable Soa -ErrorAction SilentlyContinue
            $Soa.Count | Should -BeGreaterThan 0
            Get-Serial | Should -Be 214 -Because 'nothing was written'
        }

        It 'Adds the pointer of a host to the most precise reverse zone, moves it with its address, deletes it with the host' {
            New-PSGPODnsZone -Directory $Directory -NetworkId '10.0.1.0/24' -Confirm:$false
            $Written = @(Add-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'web' -Type A -Data '10.0.1.90' -CreatePtr -PassThru)
            @($Written | ForEach-Object { "$($_.Zone) $($_.Name) $($_.Type) $($_.Data)" }) | Should -Be @('corp.contoso.com web A 10.0.1.90', '1.0.10.in-addr.arpa 90 PTR web.corp.contoso.com.')
            $Moved = @(Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'web' | Set-PSGPODnsRecord -Directory $Directory -Data '10.0.2.90' -UpdatePtr -PassThru)
            @($Moved | ForEach-Object { "$($_.Zone) $($_.Name) $($_.Type)" }) | Should -Be @('corp.contoso.com web A', '0.10.in-addr.arpa 90.2 PTR') -Because '10.0.2.90 is in 0.10.in-addr.arpa'
            Get-PSGPODnsRecord -Directory $Directory -Zone '1.0.10.in-addr.arpa' -Type PTR | Should -BeNullOrEmpty -Because 'the pointer of the old address is removed'
            Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'web' | Remove-PSGPODnsRecord -Directory $Directory -RemovePtr -Confirm:$false
            Get-PSGPODnsRecord -Directory $Directory -Zone '0.10.in-addr.arpa' -Name '90.2' | Should -BeNullOrEmpty
        }

        It 'Says nothing is written with -WhatIf' {
            Add-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www' -Type A -Data '10.0.1.80' -WhatIf
            Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www' | Should -BeNullOrEmpty
            Get-Serial | Should -Be 214
        }
    }

    Describe 'Zones of a directory in memory changed' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Creates a zone with its SOA and its NS, in its partition; a reverse zone by its network' {
            $Zone = New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com' -PassThru
            @($Zone.Kind, $Zone.Partition, $Zone.DynamicUpdate) | Should -Be @('Forward', 'Domain', 'Secure')
            $Zone.DistinguishedName | Should -Be 'DC=apps.corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            @(Get-PSGPODnsRecord -Directory $Directory -Zone 'apps.corp.contoso.com' | ForEach-Object { "$($_.Name) $($_.Type) $($_.Data)" }) | Should -Be @(
                '@ SOA [1], dc01.corp.contoso.com., hostmaster.apps.corp.contoso.com.', '@ NS dc01.corp.contoso.com.') -Because 'the primary server of the zones of the domain'
            $Reverse = New-PSGPODnsZone -Directory $Directory -NetworkId '10.0.2.0/24' -Partition Forest -PrimaryServer 'dc02.corp.contoso.com' -PassThru
            @($Reverse.Name, $Reverse.Kind, $Reverse.Partition) | Should -Be @('2.0.10.in-addr.arpa', 'Reverse', 'Forest')
            @(Get-PSGPODnsZone -Directory $Directory).Name | Should -Be @('_msdcs.corp.contoso.com', 'apps.corp.contoso.com', 'corp.contoso.com', '0.10.in-addr.arpa', '2.0.10.in-addr.arpa')
        }

        It 'Changes the properties of a zone and its SOA, the serial incremented; refuses a wrong setting' {
            $Zone = Set-PSGPODnsZone -Directory $Directory -Zone '0.10.in-addr.arpa' -DynamicUpdate None -AgingEnabled $true -NoRefreshInterval 24 -RefreshInterval 48 -ResponsiblePerson 'admins.corp.contoso.com.' -MinimumTimeToLive 600 -PassThru
            @($Zone.DynamicUpdate, $Zone.AgingEnabled, $Zone.NoRefreshInterval, $Zone.RefreshInterval) | Should -Be @('None', $true, 24, 48)
            $Soa = @(Get-PSGPODnsRecord -Directory $Directory -Zone '0.10.in-addr.arpa' -Type SOA)[0]
            @($Soa.SerialNumber, $Soa.ResponsiblePerson, $Soa.MinimumTimeToLive) | Should -Be @(42, 'admins.corp.contoso.com', 600)
            Set-PSGPODnsZone -Directory $Directory -Zone '0.10.in-addr.arpa' -RefreshInterval 9000 -ErrorVariable Wrong -ErrorAction SilentlyContinue
            $Wrong[0].Exception.Message | Should -BeLike '*RefreshInterval is from 1 to 8760 hours*'
            Set-PSGPODnsZone -Directory $Directory -Zone '0.10.in-addr.arpa' -ErrorVariable Nothing -ErrorAction SilentlyContinue
            $Nothing[0].Exception.Message | Should -BeLike 'Give what changes*'
        }

        It 'Deletes a zone with its records; the zone of the domain and _msdcs only with -Force; a zone there already refused' {
            New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com'
            Remove-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -Confirm:$false
            @(Get-PSGPODnsZone -Directory $Directory).Name | Should -Not -Contain 'apps.corp.contoso.com'
            $Directory.DnsRecordData.ContainsKey('apps.corp.contoso.com') | Should -BeFalse
            foreach ($Critical in 'corp.contoso.com', '_msdcs.corp.contoso.com') {
                Remove-PSGPODnsZone -Directory $Directory -Zone $Critical -Confirm:$false -ErrorVariable Refused -ErrorAction SilentlyContinue
                $Refused[0].Exception.Message | Should -BeLike "*$Critical is what the domain needs to work*"
            }
            { New-PSGPODnsZone -Directory $Directory -Name 'CORP.contoso.com' } | Should -Throw '*is there already*'
            { New-PSGPODnsZone -Directory $Directory -Name 'a b.com' } | Should -Throw "*not a name of a zone*"
            { New-PSGPODnsZone -Directory $Directory } | Should -Throw '*-Name*-NetworkId*'
            @(Get-PSGPODnsZone -Directory $Directory).Count | Should -Be 3
        }

        It 'Says how long a DNS server of Windows takes: 3 minutes for a zone made, a few more for a zone deleted' {
            Mock Test-PSGPOWindowsDnsServer { $true }
            New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com' -WarningVariable Made -WarningAction SilentlyContinue
            "$Made" | Should -BeLike '*within 3 minutes*'
            Remove-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -Confirm:$false -WarningVariable Deleted -WarningAction SilentlyContinue
            "$Deleted" | Should -BeLike '*a deleted zone for a few minutes*'
            "$Deleted" | Should -Not -BeLike '*3 minutes*'
        }
    }

    Describe 'Where a zone is stored, in memory' {
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $script:Audit = [System.Collections.Generic.List[object]]::new()
            Mock Write-PSGPOAuditEntry { $script:Audit.Add(@{ Action = $Action; Target = $Target; Name = $ObjectName; Details = $Details }) }
            New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com'
            Add-PSGPODnsRecord -Directory $Directory -Zone 'apps.corp.contoso.com' -Name 'www' -Type A -Data 10.0.1.80
            $script:Audit.Clear()
        }

        It 'Moves a zone to the partition <Partition> with its records, and says it in the audit log' -ForEach @(
            @{ Partition = 'Forest'; Container = 'CN=MicrosoftDNS,DC=ForestDnsZones,DC=corp,DC=contoso,DC=com' }
            @{ Partition = 'Legacy'; Container = 'CN=MicrosoftDNS,CN=System,DC=corp,DC=contoso,DC=com' }
        ) {
            $Moved = Get-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com' | Move-PSGPODnsZone -Directory $Directory -Partition $Partition -PassThru -Confirm:$false
            @($Moved.Partition, $Moved.DistinguishedName) | Should -Be @($Partition, "DC=apps.corp.contoso.com,$Container")
            @(Get-PSGPODnsZone -Directory $Directory -Name 'apps.*').Count | Should -Be 1
            $Www = Get-PSGPODnsRecord -Directory $Directory -Zone 'apps.corp.contoso.com' -Name 'www'
            @($Www.Data, $Www.NodeDistinguishedName) | Should -Be @('10.0.1.80', "DC=www,DC=apps.corp.contoso.com,$Container")
            $script:Audit.Count | Should -Be 1
            @($script:Audit[0].Action, $script:Audit[0].Name, $script:Audit[0].Details.From, $script:Audit[0].Details.To) | Should -Be @('MoveDnsZone', 'apps.corp.contoso.com', 'Domain', $Partition)
        }

        It 'Refuses the partition the zone is in, and a zone the domain needs without -Force; writes nothing with -WhatIf' {
            Move-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -Partition Domain -Confirm:$false -ErrorVariable Same -ErrorAction SilentlyContinue
            $Same[0].Exception.Message | Should -BeLike '*in this partition already*'
            foreach ($Critical in 'corp.contoso.com', '_msdcs.corp.contoso.com') {
                Move-PSGPODnsZone -Directory $Directory -Zone $Critical -Partition Legacy -Confirm:$false -ErrorVariable Refused -ErrorAction SilentlyContinue
                $Refused[0].Exception.Message | Should -BeLike "*$Critical is what the domain needs to work*-Force*"
            }
            Move-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -Partition Forest -WhatIf
            (Get-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com').Partition | Should -Be 'Domain'
            $script:Audit.Count | Should -Be 0
            (Move-PSGPODnsZone -Directory $Directory -Zone '_msdcs.corp.contoso.com' -Partition Domain -Force -PassThru -Confirm:$false).Partition | Should -Be 'Domain'
        }

        It 'Converts a zone to a file of the DNS server, then back to Active Directory' {
            $File = Convert-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -ZoneFile 'apps.dns' -PassThru -Confirm:$false
            @($File.IsDsIntegrated, $File.Partition, $File.ZoneFile, $File.DistinguishedName, $File.DynamicUpdate, $File.DnsServer) | Should -Be @($false, 'File', 'apps.dns', '', 'None', 'dc01.corp.contoso.com')
            @(Get-PSGPODnsZone -Directory $Directory).Name | Should -Not -Contain 'apps.corp.contoso.com'
            @(Get-PSGPODnsZone -Directory $Directory -FileBacked).Name | Should -Be @('apps.corp.contoso.com')
            @($script:Audit[0].Action, $script:Audit[0].Details.From, $script:Audit[0].Details.To) | Should -Be @('ConvertDnsZone', 'Domain', 'apps.dns')
            Move-PSGPODnsZone -Directory $Directory -Zone $File -Partition Forest -Confirm:$false -ErrorVariable NotStored -ErrorAction SilentlyContinue
            $NotStored[0].Exception.Message | Should -BeLike '*is not stored in Active Directory: convert it*'
            $Back = Convert-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -Partition Forest -PassThru -Confirm:$false
            @($Back.IsDsIntegrated, $Back.Partition, $Back.ZoneFile) | Should -Be @($true, 'Forest', '')
            @(Get-PSGPODnsZone -Directory $Directory -FileBacked) | Should -BeNullOrEmpty
            (Get-PSGPODnsRecord -Directory $Directory -Zone 'apps.corp.contoso.com' -Name 'www').Data | Should -Be '10.0.1.80'
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'neither a file nor a partition'; Parameters = @{}; Message = 'Give -ZoneFile*' }
            @{ Case = 'both'; Parameters = @{ ZoneFile = 'a.dns'; Partition = 'Domain' }; Message = 'Give -ZoneFile*' }
            @{ Case = 'a file with a folder'; Parameters = @{ ZoneFile = '..\a.dns' }; Message = '*is not a name of a file*' }
            @{ Case = 'a zone already in Active Directory'; Parameters = @{ Partition = 'Forest' }; Message = '*stored in Active Directory already: move it*' }
        ) {
            { Convert-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' @Parameters -Confirm:$false -ErrorAction Stop } | Should -Throw $Message
            { Convert-PSGPODnsZone -Directory $Directory -Zone 'corp.contoso.com' -ZoneFile 'corp.dns' -Confirm:$false -ErrorAction Stop } | Should -Throw '*taken out of Active Directory only with -Force*'
        }
    }

    Describe 'Where a zone is stored, on a domain controller' {
        BeforeEach {
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            Mock Test-PSGPOOtherDomainController { $true }
            $script:Asked = [System.Collections.Generic.List[object]]::new()
            $Zone = [GPOToolsDnsZone]@{ Name = 'apps.hardenbox.labo'; DistinguishedName = 'DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Kind = 'Forward'; Partition = 'Domain'; DynamicUpdate = 'Secure' }
        }

        It 'Says why the DNS server of Samba does not convert a zone, and asks it for nothing' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            Mock Invoke-PSGPOServerRpc { throw 'Not to be asked.' }
            Mock Invoke-PSGPODnsServerCmdlet { throw 'Not to be asked.' }
            { Convert-PSGPODnsZone -Directory $Ldap -Zone $Zone -ZoneFile 'apps.dns' -Confirm:$false -ErrorAction Stop } | Should -Throw '*domain controller of Samba*keeps every primary zone in Active Directory*Nothing was changed.'
            @(Get-PSGPODnsZone -Directory $Ldap -FileBacked) | Should -BeNullOrEmpty
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Asks the DNS server of Windows to move a zone, then reads the directory again' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            $script:Place = 'Domain'
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Invoke-PSGPODnsServerCmdlet { $script:Asked.Add("$Name $($Parameter.Name) $($Parameter.ReplicationScope)"); $script:Place = $Parameter.ReplicationScope }
            Mock Invoke-PSGPOServerRpc { $script:Asked.Add("$($Request[0].operation) $($Request[0].zone) $($Request[0].partition)"); $script:Place = 'Forest'; @{ Ok = $true; Code = 0; Message = ''; Result = $null } }
            Mock Read-PSGPOLdapDnsZone { [GPOToolsDnsZone]@{ Name = 'apps.hardenbox.labo'; DistinguishedName = "DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=$($script:Place)DnsZones,DC=hardenbox,DC=labo"; Kind = 'Forward'; Partition = $script:Place } }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = 'CN=Configuration,DC=hardenbox,DC=labo'; Schema = ''; All = @() } }
            # A partition with its domain of reference: not the one of a lab the tests may reach.
            Mock Read-PSGPOLdapDnsPartition { [pscustomobject]@{ Name = 'ForestDnsZones'; ReferenceDomain = 'DC=hardenbox,DC=labo' } }
            (Move-PSGPODnsZone -Directory $Ldap -Zone $Zone -Partition Forest -PassThru -Confirm:$false -WarningAction SilentlyContinue).Partition | Should -Be 'Forest'
            @($script:Asked) | Should -Be @($(if ($IsWindows) { 'Set-DnsServerPrimaryZone apps.hardenbox.labo Forest' } else { 'move apps.hardenbox.labo ForestDnsZones.hardenbox.labo' }))
        }

        It 'Turns off the dynamic updates of a zone taken to a file, which the DNS server of Windows opens to anybody, and says it when it cannot' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            $script:Audited = [System.Collections.Generic.List[string]]::new()
            Mock Write-PSGPOAuditEntry { $script:Audited.Add("$($Details.To) $($Details.DynamicUpdate)") }
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = ''; All = @() } }
            # What a domain controller of Windows Server does: "Secure only" is "nonsecure and secure" in the file.
            $script:Update = 'Secure'; $script:IsRefused = $false
            Mock Read-PSGPOLdapDnsZone { if ($script:Update -eq 'Secure') { $Zone } }
            Mock Invoke-PSGPODnsServerCmdlet {
                if ($Name -eq 'Get-DnsServerZone') { return [pscustomobject]@{ ZoneName = 'apps.hardenbox.labo'; ZoneFile = 'apps.dns'; ZoneType = 'Primary'; DynamicUpdate = $script:Update; IsDsIntegrated = $false; IsAutoCreated = $false } }
                $script:Asked.Add($(if ($Parameter.ZoneFile) { 'convert' } else { "update $($Parameter.DynamicUpdate)" }))
                if ($Parameter.ZoneFile) { $script:Update = 'NonsecureAndSecure' } elseif ($script:IsRefused) { throw 'Access is denied.' } else { $script:Update = $Parameter.DynamicUpdate }
            }
            Mock Invoke-PSGPOServerRpc {
                $Operation = $Request[0].operation
                if ($Operation -eq 'list') { return @{ Ok = $true; Code = 0; Message = ''; Result = @(@{ name = 'apps.hardenbox.labo'; type = 1; file = 'apps.dns'; update = [int]($script:Update -ne 'None'); aging = $false; norefresh = 168; refresh = 168 }) } }
                $script:Asked.Add($(if ($Operation -eq 'noupdate') { 'update None' } else { $Operation }))
                if ($Operation -eq 'convert') { $script:Update = 'NonsecureAndSecure' } elseif ($script:IsRefused) { return @{ Ok = $false; Code = 5; Message = 'WERR_ACCESS_DENIED'; Result = $null } } else { $script:Update = 'None' }
                @{ Ok = $true; Code = 0; Message = ''; Result = $null }
            }
            $File = Convert-PSGPODnsZone -Directory $Ldap -Zone $Zone -ZoneFile 'apps.dns' -PassThru -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue -ErrorAction Stop
            $File.DynamicUpdate | Should -Be 'None'
            "$Notes" | Should -BeLike '*those of this one are turned off*'
            @($script:Asked) | Should -Be @('convert', 'update None')

            $script:Update = 'Secure'; $script:IsRefused = $true
            $File = Convert-PSGPODnsZone -Directory $Ldap -Zone $Zone -ZoneFile 'apps.dns' -PassThru -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue -ErrorAction Stop
            $File.DynamicUpdate | Should -Be 'NonsecureAndSecure'
            "$Notes" | Should -BeLike '*Anybody can change the names of the zone apps.hardenbox.labo now*access is denied*'
            @($script:Audited) | Should -Be @('apps.dns None', 'apps.dns NonsecureAndSecure')
        }

        It 'Says that the DNS server of Windows does not have a new zone yet, and nothing of the other ones when there is none' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Read-PSGPOLdapDnsZone { $Zone }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = ''; All = @() } }
            # The error of the cmdlets, in the language of Windows: only its identifier has the code.
            Mock Invoke-PSGPODnsServerCmdlet { throw [System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("La zone est introuvable."), 'WIN32 9601', 'NotSpecified', $null) }
            Mock Invoke-PSGPOServerRpc { @{ Ok = $false; Code = 9601; Message = 'WERR_DNS_ERROR_ZONE_DOES_NOT_EXIST'; Result = $null } }
            { Move-PSGPODnsZone -Directory $Ldap -Zone $Zone -Partition Forest -Confirm:$false -ErrorAction Stop } | Should -Throw 'The DNS server dc.hardenbox.labo does not have the zone apps.hardenbox.labo yet*Nothing was changed*'
            { Convert-PSGPODnsZone -Directory $Ldap -Zone $Zone -ZoneFile 'apps.dns' -Confirm:$false -ErrorAction Stop } | Should -Throw 'The DNS server dc.hardenbox.labo does not have the zone apps.hardenbox.labo yet*'
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly

            Mock Test-PSGPOOtherDomainController { $false }
            $script:Place = 'Domain'
            Mock Invoke-PSGPODnsServerCmdlet { $script:Place = 'Forest' }
            Mock Invoke-PSGPOServerRpc { $script:Place = 'Forest'; @{ Ok = $true; Code = 0; Message = ''; Result = $null } }
            Mock Read-PSGPOLdapDnsZone { [GPOToolsDnsZone]@{ Name = 'apps.hardenbox.labo'; DistinguishedName = "DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=$($script:Place)DnsZones,DC=hardenbox,DC=labo"; Kind = 'Forward'; Partition = $script:Place } }
            Move-PSGPODnsZone -Directory $Ldap -Zone $Zone -Partition Forest -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue -ErrorAction Stop
            @($Notes) | Should -BeNullOrEmpty -Because 'this domain controller is the only one'
        }

        It 'Says the error of the DNS server of Windows in words, and tries the other name of a partition' -Skip:$IsWindows {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Read-PSGPOLdapDnsZone { $Zone }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = ''; All = @() } }
            Mock Invoke-PSGPOServerRpc { $script:Asked.Add($Request[0].partition); @{ Ok = $false; Code = 9901; Message = 'WERR_DNS_ERROR_DP_DOES_NOT_EXIST'; Result = $null } }
            { Move-PSGPODnsZone -Directory $Ldap -Zone $Zone -Partition Legacy -Confirm:$false -ErrorAction Stop } | Should -Throw '*(9901)*'
            $script:Asked.Count | Should -Be 1
            $script:Asked[0] | Should -BeNullOrEmpty -Because 'the partition of Windows 2000 has no name: the DNS server takes none for it'
            $script:Asked.Clear()
            { Move-PSGPODnsZone -Directory $Ldap -Zone $Zone -Partition Forest -Confirm:$false -ErrorAction Stop } | Should -Throw '*(9901)*'
            @($script:Asked) | Should -Be @('ForestDnsZones.hardenbox.labo', 'DC=ForestDnsZones,DC=hardenbox,DC=labo')
        }

        It 'Refuses to put a zone in a partition without a domain of reference, says how to set it, and asks the DNS server of Windows for nothing' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            $script:Reference = @()
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Read-PSGPOLdapDnsZone { $Zone }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = 'CN=Configuration,DC=hardenbox,DC=labo'; Schema = ''; All = @() } }
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = 'CN=1234,CN=Partitions,CN=Configuration,DC=hardenbox,DC=labo'; Attributes = @{ 'msDS-SDReferenceDomain' = $script:Reference } } }
            Mock Invoke-PSGPOServerRpc { $script:Asked.Add("$($Request[0].operation)"); @{ Ok = $true; Code = 0; Message = ''; Result = $null } }
            Mock Invoke-PSGPODnsServerCmdlet { $script:Asked.Add($Name) }
            Mock Wait-PSGPOLdapDnsZone { $Zone }
            $Expected = '*no domain of reference*Repair-PSGPODnsPartition -Server dc.hardenbox.labo*'
            { Move-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -Partition Forest } | Should -Throw $Expected
            { Convert-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -Partition Domain } | Should -Throw $Expected
            $script:Asked.Count | Should -Be 0
            $null = Move-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -Partition Legacy
            $script:Asked.Count | Should -Be 1 -Because 'the partition of Windows 2000 is in the domain itself'
            $script:Reference = @('DC=hardenbox,DC=labo')
            $null = Move-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -Partition Forest
            $script:Asked.Count | Should -Be 2
        }

        It 'Sets the domain of reference of the DNS partitions that have none, and leaves the others as they are' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.hardenbox.labo', 'DC=corp,DC=hardenbox,DC=labo', 'dc.corp.hardenbox.labo', 'Samba AD')
            $script:References = @{ 'DC=DomainDnsZones,DC=corp,DC=hardenbox,DC=labo' = ''; 'DC=ForestDnsZones,DC=hardenbox,DC=labo' = '' }
            $script:Written = [System.Collections.Generic.List[string]]::new()
            $script:Audited = [System.Collections.Generic.List[string]]::new()
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=corp,DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = 'CN=Configuration,DC=hardenbox,DC=labo'; Schema = ''; All = @() } }
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            # CN=Partitions, then the object of a partition: neither names another domain controller nor has a value.
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { "$Scope" -eq 'Base' } { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{} } }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { "$Scope" -eq 'OneLevel' } {
                $Name = @($script:References.Keys | Where-Object { $Filter -like "*$_*" })[0]
                [pscustomobject]@{ DistinguishedName = "CN=$(($Name -split '[=,]')[1]),$SearchBase"; Attributes = @{ 'msDS-SDReferenceDomain' = @($script:References[$Name] | Where-Object { $_ }); allowedAttributesEffective = @('description', 'msDS-SDReferenceDomain') } }
            }
            Mock Invoke-PSGPOLdapModify { $script:Written.Add("$DistinguishedName = $($Replace['msDS-SDReferenceDomain'])") }
            Mock Write-PSGPOAuditEntry { $script:Audited.Add("$Action $ObjectName") }

            @(Repair-PSGPODnsPartition -Directory $Ldap -WhatIf).Status | Should -Be @('Missing', 'Missing')
            $script:Written.Count | Should -Be 0

            $Result = @(Repair-PSGPODnsPartition -Directory $Ldap -Confirm:$false)
            $Result.Status | Should -Be @('Repaired', 'Repaired')
            $Result.ReferenceDomain | Should -Be @('DC=corp,DC=hardenbox,DC=labo', 'DC=hardenbox,DC=labo')
            $script:Written | Should -Be @('CN=DomainDnsZones,CN=Partitions,CN=Configuration,DC=hardenbox,DC=labo = DC=corp,DC=hardenbox,DC=labo', 'CN=ForestDnsZones,CN=Partitions,CN=Configuration,DC=hardenbox,DC=labo = DC=hardenbox,DC=labo')
            $script:Audited | Should -Be @('RepairDnsPartition DC=DomainDnsZones,DC=corp,DC=hardenbox,DC=labo', 'RepairDnsPartition DC=ForestDnsZones,DC=hardenbox,DC=labo')

            # Another domain chosen by an administrator is theirs.
            $script:Written.Clear()
            $script:References['DC=DomainDnsZones,DC=corp,DC=hardenbox,DC=labo'] = 'DC=other,DC=labo'
            $script:References['DC=ForestDnsZones,DC=hardenbox,DC=labo'] = 'DC=hardenbox,DC=labo'
            @(Repair-PSGPODnsPartition -Directory $Ldap -Confirm:$false).Status | Should -Be @('Correct', 'Correct')
            $script:Written.Count | Should -Be 0
        }

        It 'Sets the domain of reference on the domain naming master, whatever domain controller the domain is read from' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'win.hardenbox.labo', 'Active Directory')
            $script:OnMaster = @{ 'CN=DomainDnsZones' = ''; 'CN=ForestDnsZones' = '' }
            $script:Written = [System.Collections.Generic.List[string]]::new()
            $script:Connected = ''
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = 'CN=Configuration,DC=hardenbox,DC=labo'; Schema = ''; All = @() } }
            Mock New-PSGPODirectoryConnection { $script:Connected = $Server ? $Server : $Directory.Server; [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch {
                $Found = switch -Wildcard ($SearchBase) {
                    'CN=Partitions,*' { if ("$Scope" -eq 'Base') { @{ fSMORoleOwner = @('CN=NTDS Settings,CN=SAMBA1,CN=Servers,CN=Site,CN=Sites,CN=Configuration,DC=hardenbox,DC=labo') } } else { @{} } }
                    'CN=SAMBA1,*' { @{ dNSHostName = @('samba1.hardenbox.labo') } }
                    default { @{ 'msDS-SDReferenceDomain' = @($script:OnMaster[($SearchBase -split ',')[0]] | Where-Object { $_ }) } }
                }
                [pscustomobject]@{ DistinguishedName = if ("$Scope" -eq 'OneLevel') { "CN=$($Filter -match 'DC=(DomainDnsZones|ForestDnsZones)' | ForEach-Object { $Matches[1] }),$SearchBase" } else { $SearchBase }; Attributes = $Found }
            }
            Mock Invoke-PSGPOLdapModify { $script:Written.Add("$(($DistinguishedName -split ',')[0]) on $($script:Connected)") }
            Mock Write-PSGPOAuditEntry { }

            $Result = @(Repair-PSGPODnsPartition -Directory $Ldap -Confirm:$false -WarningAction SilentlyContinue -WarningVariable Said)
            $Result.Status | Should -Be @('Repaired', 'Repaired')
            $script:Written | Should -Be @('CN=DomainDnsZones on samba1.hardenbox.labo', 'CN=ForestDnsZones on samba1.hardenbox.labo')
            @($Said).Count | Should -Be 1
            "$Said" | Should -BeLike '*samba1.hardenbox.labo*win.hardenbox.labo has it once it has replicated*'
            Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly -ParameterFilter { $Details.WrittenOn -eq 'samba1.hardenbox.labo' }

            # Set there already, and not replicated yet: left as it is, whatever its value.
            $script:Written.Clear()
            $script:OnMaster = @{ 'CN=DomainDnsZones' = 'DC=other,DC=labo'; 'CN=ForestDnsZones' = 'DC=hardenbox,DC=labo' }
            $Result = @(Repair-PSGPODnsPartition -Directory $Ldap -Confirm:$false -WarningAction SilentlyContinue -WarningVariable Said)
            $Result.Status | Should -Be @('Correct', 'Correct')
            $Result.ReferenceDomain | Should -Be @('DC=other,DC=labo', 'DC=hardenbox,DC=labo')
            $script:Written.Count | Should -Be 0
            "$Said" | Should -BeLike '*win.hardenbox.labo has it once it has replicated*'
            Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly
        }

        It 'Does not take the referral of a domain controller that writes nothing for a success' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'win.hardenbox.labo', 'Active Directory')
            Mock Read-PSGPOLdapDnsPartition { [pscustomobject]@{ Partition = 'Domain'; Name = 'DC=DomainDnsZones,DC=hardenbox,DC=labo'; DistinguishedName = 'CN=Domain'; ReferenceDomain = ''; ExpectedDomain = 'DC=hardenbox,DC=labo'; CanWrite = $true; Server = 'win.hardenbox.labo' } }
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{} } }
            # .NET returns this answer without an exception.
            Mock New-PSGPODirectoryConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SendRequest -Value { [pscustomobject]@{ ResultCode = [System.DirectoryServices.Protocols.ResultCode]::Referral; Referral = [uri[]]@('ldap://samba1.hardenbox.labo/CN=Domain') } } -PassThru
            }
            Mock Write-PSGPOAuditEntry { }
            $Result = @(Repair-PSGPODnsPartition -Directory $Ldap -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Problems)
            $Result.Status | Should -Be @('Missing')
            $Result[0].ReferenceDomain | Should -BeNullOrEmpty
            "$($Problems[0])" | Should -BeLike '*CN=Domain is not changed*samba1.hardenbox.labo*'
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Reads who may write the domain of reference: an account the domain controller lists nothing for may not' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $script:Effective = @{}
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = 'CN=Configuration,DC=hardenbox,DC=labo'; Schema = ''; All = @() } }
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = $script:Effective } }
            @($Ldap.ReadDnsPartitions()).CanWrite | Should -Be @($false, $false)
            $script:Effective = @{ allowedAttributesEffective = @('description') }
            @($Ldap.ReadDnsPartitions()).CanWrite | Should -Be @($false, $false)
            $script:Effective = @{ allowedAttributesEffective = @('description', 'msDS-SDReferenceDomain') }
            @($Ldap.ReadDnsPartitions()).CanWrite | Should -Be @($true, $true)
            @($Ldap.ReadDnsPartitions()).Server | Should -Be @('dc.hardenbox.labo', 'dc.hardenbox.labo') -Because 'the owner of the role is not known'
        }

        It 'Says why the domain of reference of a DNS partition was not set, and goes on with the other one' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $script:Audited = [System.Collections.Generic.List[string]]::new()
            Mock Read-PSGPOLdapDnsPartition {
                foreach ($Name in 'Domain', 'Forest') { [pscustomobject]@{ Partition = $Name; Name = "DC=${Name}DnsZones,DC=hardenbox,DC=labo"; DistinguishedName = "CN=$Name"; ReferenceDomain = ''; ExpectedDomain = 'DC=hardenbox,DC=labo'; CanWrite = $true; Server = 'dc.hardenbox.labo' } }
            }
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{} } }
            Mock Invoke-PSGPOLdapModify { if ($DistinguishedName -eq 'CN=Domain') { throw 'refused by the test' } }
            Mock Write-PSGPOAuditEntry { $script:Audited.Add("$ObjectName") }
            $Result = @(Repair-PSGPODnsPartition -Directory $Ldap -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Problems)
            $Result.Status | Should -Be @('Missing', 'Repaired')
            $Result[0].ReferenceDomain | Should -BeNullOrEmpty
            "$($Problems[0])" | Should -BeLike '*refused by the test*'
            $script:Audited | Should -Be @('DC=ForestDnsZones,DC=hardenbox,DC=labo')
            $Empty = [GPOToolsDirectory]::new('hardenbox.labo')
            $null = Repair-PSGPODnsPartition -Directory $Empty -WarningAction SilentlyContinue -WarningVariable Said
            "$Said" | Should -BeLike '*no DNS partition*'
        }

        It 'Says that the file of a zone is on the DNS server of Windows already' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Read-PSGPOLdapDnsZone { $Zone }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = ''; All = @() } }
            Mock Invoke-PSGPOServerRpc { @{ Ok = $false; Code = 80; Message = 'WERR_FILE_EXISTS'; Result = $null } }
            Mock Invoke-PSGPODnsServerCmdlet { Write-Error -Message 'The file exists.' -ErrorId 'WIN32 80' -ErrorAction Stop }
            { Convert-PSGPODnsZone -Directory $Ldap -Zone $Zone -ZoneFile 'apps.dns' -Confirm:$false -ErrorAction Stop } | Should -Throw '*dc.hardenbox.labo has a file apps.dns already*'
        }

        It 'Says what cannot be checked once the DNS server of Windows accepted the change: a warning and its audit entry, not an error' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            $script:Audited = [System.Collections.Generic.List[string]]::new()
            Mock Write-PSGPOAuditEntry { $script:Audited.Add("$Action $ObjectName $($Details.To)") }
            Mock Test-PSGPOWindowsDnsServer { $true }
            Mock Invoke-PSGPODnsServerCmdlet { $script:Accepted = $true }
            Mock Invoke-PSGPOServerRpc { $script:Accepted = $true; @{ Ok = $true; Code = 0; Message = ''; Result = @() } }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = ''; All = @() } }
            $script:Accepted = $false
            Mock Read-PSGPOLdapDnsZone { if ($script:Accepted) { throw 'The domain controller restarts.' } }
            $Moved = Move-PSGPODnsZone -Directory $Ldap -Zone $Zone -Partition Forest -PassThru -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue -ErrorAction Stop
            @($Moved.Partition, $Moved.DistinguishedName) | Should -Be @('Forest', 'DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=ForestDnsZones,DC=hardenbox,DC=labo')
            "$($Notes[0])" | Should -BeLike 'The DNS server accepted the change, but the directory cannot be read again*'
            "$Notes" | Should -BeLike '*lose the settings of its zone transfers*'
            $script:Accepted = $false
            $File = Convert-PSGPODnsZone -Directory $Ldap -Zone $Zone -ZoneFile 'apps.dns' -PassThru -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue -ErrorAction Stop
            @($File.IsDsIntegrated, $File.ZoneFile, $File.DnsServer) | Should -Be @($false, 'apps.dns', 'dc.hardenbox.labo')
            "$($Notes[0])" | Should -BeLike 'The DNS server accepted the change, but the directory cannot be read again*' -Because 'nothing says that the zone left Active Directory'
            $script:Accepted = $false
            $InFile = [GPOToolsDnsZone]@{ Name = 'files.hardenbox.labo'; Kind = 'Forward'; Partition = 'File'; ZoneFile = 'files.dns'; IsDsIntegrated = $false; DnsServer = 'dc.hardenbox.labo' }
            $Stored = $InFile | Convert-PSGPODnsZone -Directory $Ldap -Partition Forest -PassThru -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue -ErrorAction Stop
            $Stored.DistinguishedName | Should -Be 'DC=files.hardenbox.labo,CN=MicrosoftDNS,DC=ForestDnsZones,DC=hardenbox,DC=labo'
            "$($Notes[0])" | Should -BeLike 'The DNS server accepted the change, but the directory cannot be read again*'
            @($script:Audited) | Should -Be @('MoveDnsZone apps.hardenbox.labo Forest', 'ConvertDnsZone apps.hardenbox.labo apps.dns', 'ConvertDnsZone files.hardenbox.labo Forest')
        }

        It 'Refuses a name two zones have, and a zone in a file read on another DNS server' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            Mock Read-PSGPOLdapDnsZone { foreach ($Place in 'Domain', 'Forest') { [GPOToolsDnsZone]@{ Name = 'apps.hardenbox.labo'; DistinguishedName = "DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=$($Place)DnsZones,DC=hardenbox,DC=labo"; Kind = 'Forward'; Partition = $Place } } }
            Mock Move-PSGPOLdapDnsZone { throw "moved $($Zone.Partition)" }
            { Move-PSGPODnsZone -Directory $Ldap -Zone 'apps.hardenbox.labo' -Partition Legacy -Confirm:$false -ErrorAction Stop } | Should -Throw '*in several partitions*DC=DomainDnsZones,*DC=ForestDnsZones,*'
            { Move-PSGPODnsZone -Directory $Ldap -Zone 'DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=ForestDnsZones,DC=hardenbox,DC=labo' -Partition Legacy -Confirm:$false -ErrorAction Stop } | Should -Throw 'moved Forest' -Because 'a distinguished name says which one'
            Mock Test-PSGPOWindowsDnsServer { $true }
            $Windows = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc2.hardenbox.labo', 'Active Directory')
            { Move-PSGPODnsZone -Directory $Windows -Zone 'DC=apps.hardenbox.labo,CN=MicrosoftDNS,DC=ForestDnsZones,DC=hardenbox,DC=labo' -Partition Legacy -Confirm:$false -ErrorAction Stop } | Should -Throw '*has only one of them loaded*'
            $File = [GPOToolsDnsZone]@{ Name = 'files.hardenbox.labo'; Kind = 'Forward'; Partition = 'File'; ZoneFile = 'files.dns'; IsDsIntegrated = $false; DnsServer = 'dc1.hardenbox.labo' }
            { $File | Convert-PSGPODnsZone -Directory $Windows -Partition Domain -Confirm:$false -ErrorAction Stop } | Should -Throw '*was read on the DNS server dc1.hardenbox.labo, not on dc2.hardenbox.labo*'
            Test-PSGPOSameHost -Name 'DC2' -Other 'dc2.hardenbox.labo' | Should -BeTrue
            Test-PSGPOSameHost -Name 'dc2.child.hardenbox.labo' -Other 'dc2.hardenbox.labo' | Should -BeFalse
        }

        It 'Gives the RPC the Kerberos name of the account' {
            $Password = ConvertTo-SecureString 'not a password' -AsPlainText -Force
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $Ldap.NetBiosName = 'HBOX'
            Get-PSGPOServerRpcCredential -Directory $Ldap | Should -BeNullOrEmpty
            $Given = foreach ($Name in 'HBOX\admin', 'admin', 'admin@hardenbox.labo', 'OTHER\admin') {
                $Ldap.Credential = [pscredential]::new($Name, $Password)
                (Get-PSGPOServerRpcCredential -Directory $Ldap).UserName
            }
            $Given | Should -Be $(if ($IsWindows) { @('HBOX\admin', 'admin', 'admin@hardenbox.labo', 'OTHER\admin') } else { @('admin@hardenbox.labo', 'admin@hardenbox.labo', 'admin@hardenbox.labo', 'OTHER\admin') })
        }

        It 'Lists the zones a DNS server of Windows keeps in files, and converts one to Active Directory' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Active Directory')
            Mock Test-PSGPOWindowsDnsServer { $true }
            $script:Stored = $false
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = ''; All = @() } }
            Mock Invoke-PSGPODnsServerCmdlet {
                if ($Name -ne 'Get-DnsServerZone') { $script:Asked.Add("$Name $($Parameter.Name) $($Parameter.ReplicationScope)$($Parameter.ZoneFile)"); $script:Stored = $true; return }
                [pscustomobject]@{ ZoneName = 'files.hardenbox.labo'; ZoneFile = 'files.hardenbox.labo.dns'; ZoneType = 'Primary'; DynamicUpdate = 'None'; IsDsIntegrated = $false; IsAutoCreated = $false }
                [pscustomobject]@{ ZoneName = 'hardenbox.labo'; ZoneFile = ''; ZoneType = 'Primary'; DynamicUpdate = 'Secure'; IsDsIntegrated = $true; IsAutoCreated = $false }
                [pscustomobject]@{ ZoneName = '127.in-addr.arpa'; ZoneFile = ''; ZoneType = 'Primary'; DynamicUpdate = 'None'; IsDsIntegrated = $false; IsAutoCreated = $true }
            }
            Mock Invoke-PSGPOServerRpc {
                if ($Request[0].operation -eq 'list') { return @{ Ok = $true; Code = 0; Message = ''; Result = @(@{ name = 'files.hardenbox.labo'; type = 1; file = 'files.hardenbox.labo.dns'; update = 0; aging = $false; norefresh = 168; refresh = 168 }) } }
                $script:Asked.Add("$($Request[0].operation) $($Request[0].zone) $($Request[0].partition)$($Request[0].file)"); $script:Stored = $true
                @{ Ok = $true; Code = 0; Message = ''; Result = $null }
            }
            Mock Read-PSGPOLdapDnsZone { if ($script:Stored) { [GPOToolsDnsZone]@{ Name = 'files.hardenbox.labo'; DistinguishedName = 'DC=files'; Kind = 'Forward'; Partition = 'Domain'; DynamicUpdate = 'None' } } }
            $Found = @(Get-PSGPODnsZone -Directory $Ldap -FileBacked)
            @($Found.Name, $Found.ZoneType, $Found.ZoneFile, $Found.IsDsIntegrated, $Found.Partition, $Found.DnsServer) | Should -Be @('files.hardenbox.labo', 'Primary', 'files.hardenbox.labo.dns', $false, 'File', 'dc.hardenbox.labo')
            $Stored = Convert-PSGPODnsZone -Directory $Ldap -Zone 'files.hardenbox.labo' -Partition Domain -PassThru -Confirm:$false -WarningVariable Notes -WarningAction SilentlyContinue
            @($Stored.IsDsIntegrated, $Stored.Partition) | Should -Be @($true, 'Domain')
            "$($Notes[0])" | Should -BeLike '*The zone takes no dynamic updates*choose "Secure only"*'
            @($script:Asked) | Should -Be @($(if ($IsWindows) { 'ConvertTo-DnsServerPrimaryZone files.hardenbox.labo Domain' } else { 'convert files.hardenbox.labo Domain' }))
        }
    }

    Describe 'Permissions of the DNS in memory' {
        It 'Reads the permissions of a zone and of a node: their own, those of the partition of the DNS inherited, not those of the domain' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Zone = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            $Read = @(Get-PSGPOObjectPermission -Directory $Directory -Identity $Zone)
            @($Read | Where-Object { -not $_.IsInherited } | ForEach-Object { "$($_.Principal) $($_.Access) $($_.AppliesTo)" }) | Should -Be @('NT AUTHORITY\Authenticated Users Create all child objects This object only')
            @($Read | Where-Object IsInherited | ForEach-Object InheritedFrom | Select-Object -Unique) | Should -Be @('DC=DomainDnsZones,DC=corp,DC=contoso,DC=com')
            @($Read.Principal) | Should -Not -Contain 'BUILTIN\Administrators' -Because 'a partition of the DNS inherits nothing from the domain'
            (Get-PSGPOObjectSecurity -Directory $Directory -Identity $Zone).Owner | Should -Be 'CORP\Domain Admins'
            $Node = @(Get-PSGPOObjectPermission -Directory $Directory -Identity "DC=fs01,$Zone")
            $Node.Count | Should -Be 5
            Get-PSGPOObjectPermission -Directory $Directory -Identity "DC=nothere,$Zone" -ErrorVariable Missing -ErrorAction SilentlyContinue
            "$Missing" | Should -BeLike '*No object*' -Because 'a node without records is not there'
        }

        It 'Sets a permission on a zone, which its nodes inherit; a zone made again starts without it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Zone = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            Add-PSGPOObjectPermission -Directory $Directory -Identity $Zone -Principal 'GG-Paris-Helpdesk' -Rights GenericAll -AppliesTo Descendants -InheritedObjectType dnsNode -Confirm:$false
            @(Get-PSGPOObjectPermission -Directory $Directory -Identity "DC=fs01,$Zone" -Principal 'GG-Paris-Helpdesk').InheritedFrom | Should -Be $Zone
            New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com'
            $Apps = 'DC=apps.corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            Add-PSGPOObjectPermission -Directory $Directory -Identity $Apps -Principal 'GG-Paris-Helpdesk' -Rights GenericRead -Confirm:$false
            Remove-PSGPODnsZone -Directory $Directory -Zone 'apps.corp.contoso.com' -Confirm:$false
            New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com'
            @(Get-PSGPOObjectPermission -Directory $Directory -Identity $Apps -Explicit) | Should -BeNullOrEmpty
        }
    }

    Describe 'Delegation of the DNS in memory' {
        BeforeAll {
            $Zone = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
            $Zones = 'CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
        }

        It 'Delegates the records of a zone and the zones of a partition, reads them back, takes them back' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Granted = @(Get-PSGPODnsZone -Directory $Directory -Name 'corp.contoso.com' | Grant-PSGPODelegation -Directory $Directory -Principal 'GG-Paris-Helpdesk' -Task ManageDnsRecords -PassThru)
            @($Granted | ForEach-Object { "$($_.Principal) $($_.Task) $($_.State)" }) | Should -Be @('CORP\GG-Paris-Helpdesk ManageDnsRecords Granted')
            @(Get-PSGPOObjectPermission -Directory $Directory -Identity $Zone -Explicit -Principal 'GG-Paris-Helpdesk' | ForEach-Object { "$($_.Access) | $($_.AppliesTo)" }) | Should -Be @(
                'Create dnsNode objects, Delete dnsNode objects | This object and all descendant objects', 'Full control | Descendant dnsNode objects')
            $null = Grant-PSGPODelegation -Directory $Directory -Identity $Zones -Principal 'GG-Paris-Helpdesk' -Task ManageDnsZones
            @(Get-PSGPODelegation -Directory $Directory -Identity $Zones).Task | Should -Be @('ManageDnsZones')
            @(Get-PSGPODelegation -Directory $Directory -Identity $Zone).Task | Should -Be @('ManageDnsRecords') -Because 'the tasks of the domain are not looked for on a zone'
            Revoke-PSGPODelegation -Directory $Directory -Identity $Zone -Principal 'GG-Paris-Helpdesk' -Task ManageDnsRecords
            @(Get-PSGPODelegation -Directory $Directory -Identity $Zone) | Should -BeNullOrEmpty
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'a task of the domain on a zone'; Identity = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'; Task = 'ManageUsers'; Message = '*is delegated on an organizational unit, a container or the domain, not on corp.contoso.com*' }
            @{ Case = 'a task of a zone on an organizational unit'; Identity = 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'; Task = 'ManageDnsRecords'; Message = '*is delegated on a DNS zone, not on Paris*' }
            @{ Case = 'the zones of a partition on a zone'; Identity = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'; Task = 'ManageDnsZones'; Message = '*(CN=MicrosoftDNS), not on corp.contoso.com*' }
        ) {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Grant-PSGPODelegation -Directory $Directory -Identity $Identity -Principal 'GG-Paris-Helpdesk' -Task $Task -ErrorVariable Refused -ErrorAction SilentlyContinue
            $Refused[0].Exception.Message | Should -BeLike $Message
        }

        It 'Refuses a role on a zone, and a task of the DNS in a role' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Grant-PSGPODelegation -Directory $Directory -Identity $Zone -Principal 'GG-Paris-Helpdesk' -Role 'Anything' -ErrorVariable Refused -ErrorAction SilentlyContinue
            $Refused[0].Exception.Message | Should -BeLike '*roles of the domain are delegated on its containers*'
            @(Test-PSGPODelegationRoleData -Role @(@{ Name = 'DNS'; Tasks = @('ManageDnsRecords') })) | Should -BeLike "*has the task 'ManageDnsRecords'*"
        }

        It 'Says who holds what on the zones of the DNS in the report of the console' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $null = Grant-PSGPODelegation -Directory $Directory -Identity $Zone -Principal 'GG-Paris-Helpdesk' -Task ManageDnsZone
            $Report = @(Read-PSGPODelegationReport -Directory $Directory | Where-Object DistinguishedName -Like '*MicrosoftDNS*')
            @($Report | ForEach-Object { "$($_.Name) $($_.Principal) $($_.State) $($_.Container.ObjectClass)" }) | Should -Be @('ManageDnsZone CORP\GG-Paris-Helpdesk Granted dnsZone')
            (ConvertTo-PSGPOAccessRow -Directory $Directory -Entry $Report[0]).Container | Should -Be 'corp.contoso.com/DomainDnsZones/MicrosoftDNS/corp.contoso.com'
            @(Read-PSGPODelegationReport -Directory $Directory -SearchBase 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' | Where-Object DistinguishedName -Like '*MicrosoftDNS*') | Should -BeNullOrEmpty -Because 'the DNS is read for the whole domain'
        }
    }

    Describe 'DNS over LDAP' {
        BeforeAll {
            $Domain = 'DC=hardenbox,DC=labo'
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', $Domain, 'dc.hardenbox.labo', 'Samba')
            $Ldap.ContainersRead = $true
            $ZoneDn = 'DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'
            $LabZone = [GPOToolsDnsZone]@{ Name = 'hardenbox.labo'; DistinguishedName = $ZoneDn; Kind = 'Forward'; Partition = 'Domain'; DynamicUpdate = 'Secure'; NoRefreshInterval = 168; RefreshInterval = 168 }
            # A connection that keeps the requests sent to it in $script:Requests.
            function New-TestConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SendRequest -Value { param($Request) $script:Requests.Add($Request) } -PassThru
            }
            # The values of an attribute of a request: those added, or those of a modification.
            function Get-TestRequestValue {
                param($Request, [string]$Attribute, [string]$Operation)
                # A DirectoryAttribute is a collection: looked for in a loop, never through the pipeline.
                $Add = $Request -is [System.DirectoryServices.Protocols.AddRequest]
                if ($Add) { $Collection = $Request.Attributes } else { $Collection = $Request.Modifications }
                foreach ($Each in $Collection) {
                    if ($Each.Name -eq $Attribute -and ($Add -or "$($Each.Operation)" -eq $Operation)) { foreach ($Bytes in $Each.GetValues([byte[]])) { , [byte[]]$Bytes }; return }
                }
            }
            function Get-TestDnsEntry {
                param([string]$Node, [string[]]$Record, [switch]$Tombstoned)
                $Attributes = @{ dnsRecord = @($Record | ForEach-Object { , [Convert]::FromBase64String($_) }) }
                if ($Tombstoned) { $Attributes.dNSTombstoned = @('TRUE') }
                [pscustomobject]@{ DistinguishedName = "DC=$Node,$ZoneDn"; Attributes = $Attributes }
            }
        }
        BeforeEach {
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            $script:TestValue = $Value
            $script:TestZoneDn = $ZoneDn
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=@,$script:TestZoneDn" } { Get-TestDnsEntry -Node '@' -Record $script:TestValue.SambaSoa, $script:TestValue.SambaNs }
        }

        It 'Adds a record in a new node: the serial of the zone incremented first, the node created with the record carrying it' {
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=www,$script:TestZoneDn" } { }
            $Record = New-PSGPODnsRecordObject -Zone $LabZone -Name 'www' -Type A -Data '10.0.0.80'
            $Written = $Ldap.AddDnsRecord($LabZone, $Record)
            $script:Requests.Count | Should -Be 2
            $Soa = $script:Requests[0]
            $Soa.DistinguishedName | Should -Be "DC=@,$ZoneDn"
            [Convert]::ToBase64String(@(Get-TestRequestValue $Soa 'dnsRecord' 'Delete')[0]) | Should -Be $Value.SambaSoa -Because 'the SOA read is deleted: a change made meanwhile fails it'
            $NewSoa = ConvertFrom-PSGPODnsRecordValue -Bytes (@(Get-TestRequestValue $Soa 'dnsRecord' 'Add')[0]) -Zone 'hardenbox.labo' -Name '@'
            @($NewSoa.SerialNumber, $NewSoa.Serial, $NewSoa.PrimaryServer) | Should -Be @(2, 2, 'dc.hardenbox.labo')
            $Node = $script:Requests[1]
            $Node | Should -BeOfType ([System.DirectoryServices.Protocols.AddRequest])
            $Node.DistinguishedName | Should -Be "DC=www,$ZoneDn"
            @(foreach ($Each in $Node.Attributes) { if ($Each.Name -eq 'objectClass') { $Each.GetValues([string]) } }) | Should -Be @('dnsNode')
            $Read = ConvertFrom-PSGPODnsRecordValue -Bytes (@(Get-TestRequestValue $Node 'dnsRecord')[0]) -Zone 'hardenbox.labo' -Name 'www'
            @($Read.Data, $Read.Serial, $Read.TimeToLive) | Should -Be @('10.0.0.80', 2, 3600)
            $Written.NodeDistinguishedName | Should -Be "DC=www,$ZoneDn"
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'AddDnsRecord' -and $ObjectName -eq 'www.hardenbox.labo' -and $Details.Data -eq '10.0.0.80' }
        }

        It 'Adds a record to a node with others; brings back a deleted node' {
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=dc,$script:TestZoneDn" } { Get-TestDnsEntry -Node 'dc' -Record $script:TestValue.SambaA }
            $null = $Ldap.AddDnsRecord($LabZone, (New-PSGPODnsRecordObject -Zone $LabZone -Name 'dc' -Type A -Data '10.0.0.52'))
            $Request = $script:Requests[1]
            @($Request.Modifications | ForEach-Object { "$($_.Operation) $($_.Name)" }) | Should -Be @('Add dnsRecord') -Because 'the record of the node kept'
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=dc,$script:TestZoneDn" } { Get-TestDnsEntry -Node 'dc' -Record $script:TestValue.SambaA -Tombstoned }
            $null = $Ldap.AddDnsRecord($LabZone, (New-PSGPODnsRecordObject -Zone $LabZone -Name 'dc' -Type A -Data '10.0.0.51'))
            $Request = $script:Requests[3]
            @($Request.Modifications | ForEach-Object { "$($_.Operation) $($_.Name)" }) | Should -Be @('Replace dnsRecord', 'Replace dNSTombstoned')
            @($Request.Modifications[1].GetValues([string])) | Should -Be @('FALSE')
            (ConvertFrom-PSGPODnsRecordValue -Bytes (@(Get-TestRequestValue $Request 'dnsRecord' 'Replace')[0]) -Zone 'hardenbox.labo' -Name 'dc').Data | Should -Be '10.0.0.51' -Because 'a deleted node has no record left, even the same one'
        }

        It 'Changes a record at once, deletes one of two, tombstones a node with its last record as the DNS server does' {
            $script:SecondA = [Convert]::ToBase64String((ConvertTo-PSGPODnsRecordValue -Record (New-PSGPODnsRecordObject -Zone $LabZone -Name 'dc' -Type A -Data '10.0.0.52')))
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=dc,$script:TestZoneDn" } { Get-TestDnsEntry -Node 'dc' -Record $script:TestValue.SambaA, $script:SecondA }
            $Old = Get-TestRecord 'SambaA'
            $null = $Ldap.SetDnsRecord($LabZone, $Old, (New-PSGPODnsRecordObject -Zone $LabZone -Name 'dc' -Type A -Data '10.0.0.53' -TimeToLive 900))
            $Request = $script:Requests[1]
            @($Request.Modifications | ForEach-Object { "$($_.Operation) $($_.Name)" }) | Should -Be @('Delete dnsRecord', 'Add dnsRecord')
            [Convert]::ToBase64String(@(Get-TestRequestValue $Request 'dnsRecord' 'Delete')[0]) | Should -Be $Value.SambaA -Because 'the value read deleted, byte for byte'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'SetDnsRecord' -and $Details.OldData -eq '10.0.0.51' -and $Details.Data -eq '10.0.0.53' }
            $Ldap.RemoveDnsRecord($LabZone, $Old)
            @($script:Requests[3].Modifications | ForEach-Object { "$($_.Operation) $($_.Name)" }) | Should -Be @('Delete dnsRecord')
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=dc,$script:TestZoneDn" } { Get-TestDnsEntry -Node 'dc' -Record $script:TestValue.SambaA }
            $Ldap.RemoveDnsRecord($LabZone, $Old)
            $Request = $script:Requests[5]
            @($Request.Modifications | ForEach-Object { "$($_.Operation) $($_.Name)" }) | Should -Be @('Replace dnsRecord', 'Replace dNSTombstoned')
            $Tombstone = @(Get-TestRequestValue $Request 'dnsRecord' 'Replace')[0]
            [BitConverter]::ToUInt16($Tombstone, 2) | Should -Be 0 -Because 'a record of type 0'
            [datetime]::FromFileTimeUtc([BitConverter]::ToInt64($Tombstone, 24)) | Should -BeGreaterThan ([datetime]::UtcNow.AddMinutes(-5)) -Because 'when the node was deleted'
            @($Request.Modifications[1].GetValues([string])) | Should -Be @('TRUE')
            Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly -ParameterFilter { $Action -eq 'RemoveDnsRecord' }
        }

        It 'Writes nothing when the record is no longer there or would conflict' {
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=dc,$script:TestZoneDn" } { Get-TestDnsEntry -Node 'dc' -Record $script:TestValue.SambaA }
            { $Ldap.AddDnsRecord($LabZone, (New-PSGPODnsRecordObject -Zone $LabZone -Name 'dc' -Type CNAME -Data 'www.hardenbox.labo')) } | Should -Throw '*may not share its name*'
            { $Ldap.RemoveDnsRecord($LabZone, (New-PSGPODnsRecordObject -Zone $LabZone -Name 'dc' -Type A -Data '10.0.0.99')) } | Should -Throw '*no longer in hardenbox.labo: Refresh*'
            $script:Requests.Count | Should -Be 0
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Creates a zone: its dnsZone with its properties in its partition, its node @ with its SOA and NS' {
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } { [pscustomobject]@{ DistinguishedName = ''; Attributes = @{ rootDomainNamingContext = @('DC=hardenbox,DC=labo') } } }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'DC=oaduc-tests.hardenbox.labo,*' } { }
            $Zone = [GPOToolsDnsZone]@{ Name = 'oaduc-tests.hardenbox.labo'; Partition = 'Forest'; Kind = 'Forward'; DynamicUpdate = 'Secure' }
            $Created = $Ldap.NewDnsZone($Zone, 'dc.hardenbox.labo')
            $Created.DistinguishedName | Should -Be 'DC=oaduc-tests.hardenbox.labo,CN=MicrosoftDNS,DC=ForestDnsZones,DC=hardenbox,DC=labo'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 3 -Exactly -ParameterFilter { $SearchBase -like 'DC=oaduc-tests.hardenbox.labo,*' -and $AllowMissing } -Because 'a zone of the same name in none of the three partitions'
            $script:Requests.Count | Should -Be 2
            $Read = [GPOToolsDnsZone]@{ Name = $Zone.Name }
            Set-PSGPODnsZoneProperty -Zone $Read -Property (ConvertFrom-PSGPODnsProperty -Value @(Get-TestRequestValue $script:Requests[0] 'dNSProperty'))
            @($Read.ZoneType, $Read.DynamicUpdate, $Read.AgingEnabled) | Should -Be @('Primary', 'Secure', $false)
            $script:Requests[1].DistinguishedName | Should -Be "DC=@,$($Created.DistinguishedName)"
            @(Get-TestRequestValue $script:Requests[1] 'dnsRecord' | ForEach-Object { (ConvertFrom-PSGPODnsRecordValue -Bytes $_ -Zone $Zone.Name -Name '@').Data }) | Should -Be @(
                '[1], dc.hardenbox.labo., hostmaster.oaduc-tests.hardenbox.labo.', 'dc.hardenbox.labo.')
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'NewDnsZone' -and $Details.Partition -eq 'Forest' }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'DC=oaduc-tests.hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,*' } { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ name = @('oaduc-tests.hardenbox.labo') } } }
            { $Ldap.NewDnsZone($Zone, 'dc.hardenbox.labo') } | Should -Throw '*is there already (in DC=DomainDnsZones,DC=hardenbox,DC=labo)*'
        }

        It 'Reads the default permissions of a class of the schema for a domain; refuses what it does not know' {
            $Dacl = @(ConvertFrom-PSGPOSddlDacl -DomainSid 'S-1-5-21-1-2-3' -Sddl 'O:DAG:DAD:AI(A;;RPWPCRCCDCLCLORCWOWDSDDTSW;;;DA)(A;;CC;;;AU)(D;CIIO;0x10;;;S-1-5-21-9-9-9-1104)(OA;CI;RP;4c164200-20c0-11d0-a768-00aa006e0529;bf967aba-0de6-11d0-a285-00aa003049e2;RU)S:(AU;SA;WP;;;WD)')
            @($Dacl | ForEach-Object { $_.ToSddl() }) | Should -Be @(
                '(A;;0x000f01ff;;;S-1-5-21-1-2-3-512)'
                '(A;;0x00000001;;;S-1-5-11)'
                '(D;CIIO;0x00000010;;;S-1-5-21-9-9-9-1104)'
                '(OA;CI;0x00000010;4c164200-20c0-11d0-a768-00aa006e0529;bf967aba-0de6-11d0-a285-00aa003049e2;S-1-5-32-554)')
            { ConvertFrom-PSGPOSddlDacl -DomainSid 'S-1-5-21-1-2-3' -Sddl 'D:(A;;RP;;;ZZ)' } | Should -Throw '*ZZ is not known*'
            { ConvertFrom-PSGPOSddlDacl -DomainSid 'S-1-5-21-1-2-3' -Sddl 'D:(A;;QQ;;;DA)' } | Should -Throw '*QQ is not known*'
            { ConvertFrom-PSGPOSddlDacl -DomainSid 'S-1-5-21-1-2-3' -Sddl 'D:(XA;;RP;;;DA;(x))' } | Should -Throw
            { ConvertFrom-PSGPOSddlDacl -DomainSid 'S-1-5-21-1-2-3' -Sddl 'O:DA' } | Should -Throw '*no list of entries that is known*'
        }

        Context 'A domain controller of Windows in a domain made by Samba: its DNS partitions name no domain of reference' {
            BeforeAll {
                $script:DomainSid = 'S-1-5-21-1-2-3'
                $WindowsLdap = [GPOToolsLdapDirectory]::new('hardenbox.labo', $Domain, 'dc.hardenbox.labo', 'Active Directory')
                # Refuses an object created without permissions, as Windows does; $script:RefusedAs, what it answers.
                function New-TestWindowsConnection {
                    [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                        Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                            param($Request)
                            $Names = @(foreach ($Each in $Request.Attributes) { $Each.Name })
                            if ($Request -is [System.DirectoryServices.Protocols.AddRequest] -and 'nTSecurityDescriptor' -notin $Names) {
                                $script:Refusals++
                                $Problem = [System.InvalidOperationException]::new('The server is unwilling to process the request.')
                                $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = 'UnwillingToPerform'; ErrorMessage = $script:RefusedAs })
                                throw $Problem
                            }
                            $script:Requests.Add($Request)
                        } -PassThru
                }
            }
            BeforeEach {
                $script:Refusals = 0
                $script:RefusedAs = '0000217F: SvcErr: DSID-03330178, problem 5003 (WILL_NOT_PERFORM), data 0'
                $script:SchemaSddl = 'D:(A;;RPWPCRCCDCLCLORCWOWDSDDTSW;;;DA)(A;;CC;;;AU)(A;;RPLCLORC;;;WD)'
                $WindowsLdap.AccountSid = "$($script:DomainSid)-1104"
                # An administrator, as Get-PSGPODirectory reads one with a central audit log: its SID, not its groups.
                $WindowsLdap.IsDomainAdministrator = $true
                $WindowsLdap.ManagerSids = $null
                Mock New-PSGPODirectoryConnection { New-TestWindowsConnection }
                Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=hardenbox,DC=labo'; RootDomain = 'DC=hardenbox,DC=labo'; Configuration = ''; Schema = 'CN=Schema,CN=Configuration,DC=hardenbox,DC=labo'; All = @() } }
                Mock Invoke-PSGPOLdapSearch { }
                Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } { [pscustomobject]@{ DistinguishedName = ''; Attributes = @{ rootDomainNamingContext = @('DC=hardenbox,DC=labo') } } }
                Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'DC=hardenbox,DC=labo' } { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ objectSid = @(, [GPOToolsSecurityDescriptor]::ConvertSidToBytes($script:DomainSid)) } } }
                Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'CN=Schema,*' } { [pscustomobject]@{ DistinguishedName = "CN=x,$SearchBase"; Attributes = @{ defaultSecurityDescriptor = @($script:SchemaSddl) } } }
                Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq "DC=@,$script:TestZoneDn" } { Get-TestDnsEntry -Node '@' -Record $script:TestValue.SambaSoa, $script:TestValue.SambaNs }
            }

            It 'Creates a zone in the partition <Partition> with the permissions of its class' -ForEach @(@{ Partition = 'Domain' }, @{ Partition = 'Forest' }) {
                $Zone = [GPOToolsDnsZone]@{ Name = 'apps.labo'; Partition = $Partition; Kind = 'Forward'; DynamicUpdate = 'Secure'; NoRefreshInterval = 168; RefreshInterval = 168 }
                $null = Set-PSGPOLdapDnsZone -Directory $WindowsLdap -Zone $Zone -Change New -PrimaryServer 'dc.hardenbox.labo'
                $script:Refusals | Should -Be 2 -Because 'asked first without them: the domain controller knows best'
                $script:Requests.Count | Should -Be 2
                foreach ($Request in $script:Requests) {
                    $Descriptor = [GPOToolsSecurityDescriptor]::Parse((@(Get-TestRequestValue $Request 'nTSecurityDescriptor')[0]))
                    $Descriptor.ToSddl() | Should -Be 'O:S-1-5-21-1-2-3-512G:S-1-5-21-1-2-3-512D:(A;;0x000f01ff;;;S-1-5-21-1-2-3-512)(A;;0x00000001;;;S-1-5-11)(A;;0x00020094;;;S-1-1-0)'
                    @($Request.Controls)[0] | Should -BeOfType ([System.DirectoryServices.Protocols.SecurityDescriptorFlagControl])
                }
                @(Get-TestRequestValue $script:Requests[0] 'dNSProperty').Count | Should -Be 7 -Because 'the zone keeps its properties'
            }

            It 'Adds a record; an account that is not an administrator of the domain owns it' {
                $WindowsLdap.IsDomainAdministrator = $false
                $WindowsLdap.ManagerSids = @("$($script:DomainSid)-1104", "$($script:DomainSid)-1101")
                $null = $WindowsLdap.AddDnsRecord($LabZone, (New-PSGPODnsRecordObject -Zone $LabZone -Name 'www' -Type A -Data '10.0.0.80'))
                $Descriptor = [GPOToolsSecurityDescriptor]::Parse((@(Get-TestRequestValue $script:Requests[-1] 'nTSecurityDescriptor')[0]))
                @($Descriptor.Owner, $Descriptor.Group) | Should -Be @('S-1-5-21-1-2-3-1104', 'S-1-5-21-1-2-3-513')
            }

            It 'Says the refusal of the domain controller when it is another one, or when the permissions are not known' {
                $Zone = [GPOToolsDnsZone]@{ Name = 'apps.labo'; Partition = 'Domain'; Kind = 'Forward'; DynamicUpdate = 'Secure'; NoRefreshInterval = 168; RefreshInterval = 168 }
                $script:SchemaSddl = 'D:(A;;RP;;;ZZ)'
                { Set-PSGPOLdapDnsZone -Directory $WindowsLdap -Zone $Zone -Change New -PrimaryServer 'dc.hardenbox.labo' } | Should -Throw '*0000217F*'
                $script:RefusedAs = '00000005: SvcErr: DSID-0, problem 5003 (WILL_NOT_PERFORM), data 0'
                { Set-PSGPOLdapDnsZone -Directory $WindowsLdap -Zone $Zone -Change New -PrimaryServer 'dc.hardenbox.labo' } | Should -Throw '*00000005*'
                # Neither an administrator nor an account whose SID is known: who would own it is not.
                $script:RefusedAs = '0000217F: SvcErr: DSID-03330178, problem 5003 (WILL_NOT_PERFORM), data 0'
                $script:SchemaSddl = 'D:(A;;RP;;;WD)'
                $WindowsLdap.IsDomainAdministrator = $false
                $WindowsLdap.AccountSid = ''
                { Set-PSGPOLdapDnsZone -Directory $WindowsLdap -Zone $Zone -Change New -PrimaryServer 'dc.hardenbox.labo' } | Should -Throw '*0000217F*'
                $script:Refusals | Should -Be 3
                $script:Requests.Count | Should -Be 0
            }
        }

        It 'Changes the properties of a zone, keeping those it does not know, and its SOA; deletes a zone with its nodes' {

            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq $script:TestZoneDn } {
                [pscustomobject]@{ DistinguishedName = $script:TestZoneDn; Attributes = @{ dNSProperty = @(
                            , [Convert]::FromBase64String('AQAAAAAAAAAAAAAAAQAAAAIAAAACAAAAAA==')
                            , [byte[]]([BitConverter]::GetBytes([uint32]8) + [BitConverter]::GetBytes([uint32]1) + [BitConverter]::GetBytes([uint32]0) + [BitConverter]::GetBytes([uint32]1) + [BitConverter]::GetBytes([uint32]0x11) + [BitConverter]::GetBytes([uint32]1) + [byte[]](10, 0, 0, 51) + [byte[]](0))
                            # Two without data, as the DNS server of Windows Server 2025 writes them
                            , [Convert]::FromHexString('000000000100000000000000010000009200000000000000')
                            , [Convert]::FromHexString('0000000001000000000000000100000090000000B6000000')) } }
            }
            $null = $Ldap.SetDnsZone([GPOToolsDnsZone]@{ Name = 'hardenbox.labo'; DistinguishedName = $ZoneDn; Kind = 'Forward'; Partition = 'Domain'; DynamicUpdate = 'Secure'; NoRefreshInterval = 168; RefreshInterval = 168 }, @{ AgingEnabled = $true; RefreshInterval = 72; MinimumTimeToLive = 600 })
            $script:Requests.Count | Should -Be 2
            $Properties = ConvertFrom-PSGPODnsProperty -Value @(Get-TestRequestValue $script:Requests[0] 'dNSProperty' 'Replace')
            $Read = [GPOToolsDnsZone]@{ Name = 'hardenbox.labo' }
            Set-PSGPODnsZoneProperty -Zone $Read -Property $Properties
            @($Read.AgingEnabled, $Read.NoRefreshInterval, $Read.RefreshInterval, $Read.DynamicUpdate) | Should -Be @($true, 168, 72, 'Secure')
            $Read.ScavengingServers | Should -Be @('10.0.0.51') -Because 'a property HMAD does not write is kept'
            foreach ($Id in 0x90, 0x92) { $Properties.ContainsKey($Id) | Should -BeTrue; $Properties[$Id].Length | Should -Be 0 -Because 'a property without data is kept too' }
            [BitConverter]::ToUInt32($Properties[0x12], 0) | Should -BeGreaterThan 0 -Because 'when the aging was enabled'
            $Soa = ConvertFrom-PSGPODnsRecordValue -Bytes (@(Get-TestRequestValue $script:Requests[1] 'dnsRecord' 'Add')[0]) -Zone 'hardenbox.labo' -Name '@'
            @($Soa.SerialNumber, $Soa.MinimumTimeToLive, $Soa.Refresh) | Should -Be @(2, 600, 900)

            $Ldap.RemoveDnsZone($LabZone)
            $Delete = $script:Requests[2]
            $Delete | Should -BeOfType ([System.DirectoryServices.Protocols.DeleteRequest])
            $Delete.DistinguishedName | Should -Be $ZoneDn
            @($Delete.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.TreeDeleteControl] }).Count | Should -Be 1
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RemoveDnsZone' }
        }

        It 'Reads the zones of the three partitions, those of the domain, of the forest and of Windows 2000; a partition missing left out' {
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } { [pscustomobject]@{ DistinguishedName = ''; Attributes = @{ rootDomainNamingContext = @('DC=hardenbox,DC=labo') } } }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'DC=DomainDnsZones,DC=hardenbox,DC=labo' } {
                [pscustomobject]@{ DistinguishedName = 'DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Attributes = @{ name = @('hardenbox.labo'); whenCreated = @('20261019080000.0Z'); dNSProperty = @(, [Convert]::FromBase64String('AQAAAAAAAAAAAAAAAQAAAAIAAAACAAAAAA==')) } }
                [pscustomobject]@{ DistinguishedName = 'DC=RootDNSServers,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Attributes = @{ name = @('RootDNSServers') } }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'DC=ForestDnsZones,DC=hardenbox,DC=labo' } {
                [pscustomobject]@{ DistinguishedName = 'DC=_msdcs.hardenbox.labo,CN=MicrosoftDNS,DC=ForestDnsZones,DC=hardenbox,DC=labo'; Attributes = @{ name = @('_msdcs.hardenbox.labo') } }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'CN=MicrosoftDNS,CN=System,DC=hardenbox,DC=labo' } { }
            $Zones = @($Ldap.GetDnsZones())
            @($Zones | ForEach-Object { "$($_.Name) $($_.Kind) $($_.Partition)" }) | Should -Be @('_msdcs.hardenbox.labo Forward Forest', 'hardenbox.labo Forward Domain', 'RootDNSServers RootHints Domain')
            $Zones[1].DynamicUpdate | Should -Be 'Secure'
            $Zones[1].WhenCreated | Should -Be ([datetime]::new(2026, 10, 19, 8, 0, 0, [DateTimeKind]::Utc))
            @($Ldap.GetDnsZones()).Count | Should -Be 3 -Because 'read once'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $SearchBase -eq 'DC=DomainDnsZones,DC=hardenbox,DC=labo' -and $BinaryAttribute -contains 'dNSProperty' -and $AllowMissing }
        }

        It 'Reads the records of the nodes of a zone, a deleted node left out' {
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            $script:TestValue = $Value
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'DC=hardenbox.labo,*' } {
                [pscustomobject]@{ DistinguishedName = 'DC=dc,DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Attributes = @{ name = @('dc'); dnsRecord = @(, [Convert]::FromBase64String($script:TestValue.SambaA)) } }
                [pscustomobject]@{ DistinguishedName = 'DC=@,DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Attributes = @{ name = @('@'); dnsRecord = @([Convert]::FromBase64String($script:TestValue.SambaSoa), [Convert]::FromBase64String($script:TestValue.SambaNs)) } }
                [pscustomobject]@{ DistinguishedName = 'DC=gone,DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Attributes = @{ name = @('gone'); dNSTombstoned = @('TRUE'); dnsRecord = @(, [Convert]::FromBase64String($script:TestValue.SambaA)) } }
            }
            $Zone = [GPOToolsDnsZone]@{ Name = 'hardenbox.labo'; DistinguishedName = 'DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'; Kind = 'Forward'; Partition = 'Domain' }
            $Records = @($Ldap.ReadDnsRecords($Zone))
            @($Records | ForEach-Object { "$($_.Name) $($_.Type) $($_.Data)" }) | Should -Be @('@ SOA [1], dc.hardenbox.labo., hostmaster.hardenbox.labo.', '@ NS dc.hardenbox.labo.', 'dc A 10.0.0.51')
            $Records[2].NodeDistinguishedName | Should -Be 'DC=dc,DC=hardenbox.labo,CN=MicrosoftDNS,DC=DomainDnsZones,DC=hardenbox,DC=labo'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $Scope -eq 'OneLevel' -and $BinaryAttribute -contains 'dnsRecord' }
        }
    }
}
