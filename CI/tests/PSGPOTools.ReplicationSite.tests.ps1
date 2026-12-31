#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The topology of the replication of a forest (PSGPOSite.ps1, Get-PSGPOReplication*), as Active
# Directory Sites and Services shows it: the schedules of replication ([MS-ADTS] 6.1.4.5), the LDAP
# filters evaluated in memory, the subnets, the topology of the sample in memory and over LDAP
# mocked (PSGPOTools.Ldap.tests.ps1 reads the one of the lab).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'
        $Sample = Import-PSGPODirectory -Path $SamplePath
        $Configuration = 'CN=Configuration,DC=corp,DC=contoso,DC=com'
        $Sites = "CN=Sites,$Configuration"
    }

    Describe 'Schedules of replication' {
        It 'Writes the attribute schedule as a domain controller does: 188 bytes, one SCHEDULE_INTERVAL at 20, the hours after' {
            $Schedule = [GPOToolsReplicationSchedule]::new()
            $Schedule.SetHour(1, 8, 0)
            $Bytes = $Schedule.ToBytes()
            $Bytes.Length | Should -Be 188
            @([BitConverter]::ToUInt32($Bytes, 0), [BitConverter]::ToUInt32($Bytes, 4), [BitConverter]::ToUInt32($Bytes, 8), [BitConverter]::ToUInt32($Bytes, 12), [BitConverter]::ToUInt32($Bytes, 16)) | Should -Be @(188, 0, 1, 0, 20)
            $Bytes[20] | Should -Be 0xF
            $Bytes[20 + 24 + 8] | Should -Be 0 -Because 'Monday 8:00 UTC is the hour 32 of the week'
            $Read = [GPOToolsReplicationSchedule]::FromBytes($Bytes)
            $Read.GetHour(1, 8) | Should -Be 0
            $Read.CountHours() | Should -Be 167
            "$Read" | Should -Be '167 hours of 168'
        }

        It 'Names a schedule: <Shown>' -ForEach @(
            @{ Value = 15; Shown = 'Always' }
            @{ Value = 0; Shown = 'Never' }
            @{ Value = 1; Shown = 'Once per hour' }
            @{ Value = 5; Shown = 'Twice per hour' }
            @{ Value = 7; Shown = '3 times per hour' }
        ) {
            "$([GPOToolsReplicationSchedule]::new([byte]$Value))" | Should -Be $Shown
        }

        It 'Reads the hours at the offset the header gives, and refuses <Case>' -ForEach @(
            @{ Case = 'fewer than 20 bytes'; Bytes = [byte[]]::new(10); Message = '*fewer than 20 bytes*' }
            @{ Case = 'hours past its end'; Bytes = ([BitConverter]::GetBytes([uint32]100) + [BitConverter]::GetBytes([uint32]0) + [BitConverter]::GetBytes([uint32]1) + [BitConverter]::GetBytes([uint32]0) + [BitConverter]::GetBytes([uint32]20) + [byte[]]::new(80)); Message = '*run past*' }
            @{ Case = 'no SCHEDULE_INTERVAL'; Bytes = ([BitConverter]::GetBytes([uint32]188) + [BitConverter]::GetBytes([uint32]0) + [BitConverter]::GetBytes([uint32]1) + [BitConverter]::GetBytes([uint32]1) + [BitConverter]::GetBytes([uint32]20) + [byte[]]::new(168)); Message = '*no SCHEDULE_INTERVAL*' }
        ) {
            { [GPOToolsReplicationSchedule]::FromBytes([byte[]]$Bytes) } | Should -Throw $Message
            $Offset = [byte[]]::new(196)
            [BitConverter]::GetBytes([uint32]196).CopyTo($Offset, 0)
            [BitConverter]::GetBytes([uint32]1).CopyTo($Offset, 8)
            [BitConverter]::GetBytes([uint32]28).CopyTo($Offset, 16)
            $Offset[28] = 0x3
            ([GPOToolsReplicationSchedule]::FromBytes($Offset)).GetHour(0, 0) | Should -Be 3
        }

        It 'Reads a schedule of the JSON description: a default, ranges of days and hours' {
            $Schedule = ConvertFrom-PSGPOScheduleData -Data @{ default = 1; hours = @(@{ days = @(6, 0); from = 0; to = 24; value = 15 }) }
            $Schedule.GetHour(6, 12) | Should -Be 15
            $Schedule.GetHour(3, 12) | Should -Be 1
            ConvertFrom-PSGPOScheduleData -Data $null | Should -BeNullOrEmpty
            { ConvertFrom-PSGPOScheduleData -Data @{ hours = @(@{ from = 9; to = 8 }) } } | Should -Throw '*from 9 to 8*'
            { ConvertFrom-PSGPOScheduleData -Data @{ hours = @(@{ days = @(7) }) } } | Should -Throw '*0 (Sunday) to 6 (Saturday)*'
        }
    }

    Describe 'LDAP filters in memory' {
        BeforeAll {
            $Attributes = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
            $Attributes['objectClass'] = [object[]]@('top', 'siteLink')
            $Attributes['name'] = [object[]]@('Datacenter-Lyon')
            $Attributes['cost'] = [object[]]@('200')
            $Attributes['objectCategory'] = [object[]]@('CN=Site-Link,CN=Schema,CN=Configuration,DC=corp,DC=contoso,DC=com')
            $Attributes['schedule'] = [object[]]@(, [byte[]](1, 2, 255))
        }

        It '<Filter> is <Expected>' -ForEach @(
            @{ Filter = '(objectClass=siteLink)'; Expected = $true }
            @{ Filter = '(OBJECTCLASS=SITELINK)'; Expected = $true }
            @{ Filter = '(objectClass=site)'; Expected = $false }
            @{ Filter = '(|(objectClass=site)(objectClass=siteLink))'; Expected = $true }
            @{ Filter = '(&(objectClass=siteLink)(cost>=150)(cost<=200))'; Expected = $true }
            @{ Filter = '(&(objectClass=siteLink)(cost>=201))'; Expected = $false }
            @{ Filter = '(!(name=Datacenter-Lyon))'; Expected = $false }
            @{ Filter = '(name=Data*Ly*)'; Expected = $true }
            @{ Filter = '(name=*lyon)'; Expected = $true }
            @{ Filter = '(name=*Paris*)'; Expected = $false }
            @{ Filter = '(description=*)'; Expected = $false }
            @{ Filter = '(objectCategory=siteLink)'; Expected = $true }
            @{ Filter = '(schedule=\01\02\ff)'; Expected = $true }
            @{ Filter = '(name=Datacenter\2dLyon)'; Expected = $true }
        ) {
            ([GPOToolsLdapFilter]::Parse($Filter)).Test($Attributes) | Should -Be $Expected
        }

        It 'Says where <Filter> is wrong' -ForEach @(
            @{ Filter = 'objectClass=site'; Message = '*needs a ( at 0*' }
            @{ Filter = '(objectClass=site'; Message = '*without its )*' }
            @{ Filter = '(objectClass=site))'; Message = '*text after its end*' }
            @{ Filter = '(=site)'; Message = '*not one*' }
            @{ Filter = '(name=a\zz)'; Message = '*two hexadecimal digits*' }
        ) {
            { [GPOToolsLdapFilter]::Parse($Filter) } | Should -Throw $Message
        }
    }

    Describe 'Subnets' {
        It 'Names <Name> as <Expected>' -ForEach @(
            @{ Name = '10.1.0.0/16'; Expected = '10.1.0.0/16' }
            @{ Name = ' 192.0.2.0/24 '; Expected = '192.0.2.0/24' }
            @{ Name = '2001:DB8:0::/48'; Expected = '2001:db8::/48' }
            @{ Name = '10.0.0.10/32'; Expected = '10.0.0.10/32' }
        ) {
            ConvertTo-PSGPOSubnetName -Name $Name | Should -Be $Expected
        }

        It 'Refuses <Name>' -ForEach @(
            @{ Name = '10.1.0.0'; Message = '*is not a subnet*' }
            @{ Name = '10.1.0/16'; Message = '*is not a subnet*' }
            @{ Name = 'paris/24'; Message = '*is not a subnet*' }
            @{ Name = '10.1.0.0/33'; Message = '*from 1 to 32*' }
            @{ Name = '10.1.2.0/16'; Message = '*not the address of its network*' }
            @{ Name = '2001:db8::1/64'; Message = '*not the address of its network*' }
        ) {
            { ConvertTo-PSGPOSubnetName -Name $Name } | Should -Throw $Message
        }
    }

    Describe 'Topology of a directory in memory' {
        It 'Gives the naming contexts of the forest: the domain is its root' {
            $Contexts = $Sample.GetNamingContexts()
            $Contexts.Configuration | Should -Be $Configuration
            $Contexts.Schema | Should -Be "CN=Schema,$Configuration"
            $Contexts.All | Should -Contain 'DC=ForestDnsZones,DC=corp,DC=contoso,DC=com'
        }

        It 'Gives the sites of the sample, by name, their subnets, servers, site links and NTDS Site Settings' {
            $Read = @(Get-PSGPOReplicationSite -Directory $Sample)
            @($Read.Name) | Should -Be @('Default-First-Site-Name', 'Lyon', 'Paris')
            $Read[0].DistinguishedName | Should -Be "CN=Default-First-Site-Name,$Sites"
            $Read[0].Subnets | Should -Be @('10.0.0.0/24', 'fd00:10::/64') -Because 'IPv4 first'
            $Read[0].Servers | Should -Be @('DC01', 'DC02')
            $Read[0].SiteLinks | Should -Be @('Datacenter-Lyon', 'DEFAULTIPSITELINK')
            $Read[0].InterSiteTopologyGenerator | Should -Be 'DC01'
            $Read[1].UniversalGroupCaching | Should -BeTrue
            $Read[1].SiteSettingsOptions | Should -Be 0x20
            $Read[1].SiteSettingsDistinguishedName | Should -Be "CN=NTDS Site Settings,CN=Lyon,$Sites"
            $Read[2].Description | Should -Be 'Paris - offices'
            $Read[2].WhenCreated | Should -Be ([datetime]::new(2026, 10, 1, 8, 0, 0, [DateTimeKind]::Utc))
            @(Get-PSGPOReplicationSite -Directory $Sample -Name 'L*', 'paris').Name | Should -Be @('Lyon', 'Paris')
        }

        It 'Gives the subnets by address, the IPv6 ones last, one in no site' {
            $Read = @(Get-PSGPOReplicationSubnet -Directory $Sample)
            @($Read.Name) | Should -Be @('10.0.0.0/24', '10.0.1.0/24', '10.0.2.0/24', '10.0.3.0/24', '10.0.9.0/24', 'fd00:10::/64')
            $Read[4].Site | Should -BeNullOrEmpty
            $Read[1].SiteDistinguishedName | Should -Be "CN=Paris,$Sites"
            @(Get-PSGPOReplicationSubnet -Directory $Sample -Site Paris).Name | Should -Be @('10.0.1.0/24', '10.0.2.0/24')
            @(Get-PSGPOReplicationSubnet -Directory $Sample -Name '10.0.3.*').Name | Should -Be @('10.0.3.0/24')
        }

        It 'Gives the transports, the site links with their schedule, and the bridges' {
            $Transports = @(Get-PSGPOReplicationTransport -Directory $Sample)
            @($Transports | ForEach-Object { "$($_.Name) $($_.BridgeAllSiteLinks) $($_.IgnoreSchedules)" }) | Should -Be @('IP False False', 'SMTP True False')
            $Links = @(Get-PSGPOReplicationSiteLink -Directory $Sample)
            @($Links.Name) | Should -Be @('Datacenter-Lyon', 'DEFAULTIPSITELINK')
            $Links[0].Sites | Should -Be @('Default-First-Site-Name', 'Lyon')
            @($Links[0].Cost, $Links[0].ReplicationInterval, $Links[0].Transport) | Should -Be @(200, 60, 'IP')
            $Links[0].Schedule.CountHours() | Should -Be 118 -Because 'ten hours of five days are not available'
            $Links[0].Schedule.GetHour(1, 7) | Should -Be 0
            $Links[0].Schedule.GetHour(1, 17) | Should -Be 15
            $Links[1].Schedule | Should -BeNullOrEmpty -Because 'without a schedule, a site link replicates at any time'
            @(Get-PSGPOReplicationSiteLink -Directory $Sample -Site Paris).Name | Should -Be @('DEFAULTIPSITELINK')
            @(Get-PSGPOReplicationSiteLink -Directory $Sample -Transport SMTP).Count | Should -Be 0
            $Bridge = @(Get-PSGPOReplicationSiteLinkBridge -Directory $Sample)
            $Bridge.Name | Should -Be 'Paris-Lyon'
            $Bridge.SiteLinks | Should -Be @('Datacenter-Lyon', 'DEFAULTIPSITELINK')
        }

        It 'Gives the servers and their NTDS Settings, and the connections, by hand or of the KCC' {
            $Servers = @(Get-PSGPOReplicationServer -Directory $Sample)
            @($Servers.Name) | Should -Be @('DC01', 'DC02')
            $Servers[0].Computer | Should -Be 'CN=DC01,OU=Domain Controllers,DC=corp,DC=contoso,DC=com'
            $Servers[0].DnsHostName | Should -Be 'dc01.corp.contoso.com'
            @($Servers[0].IsDomainController, $Servers[0].IsGlobalCatalog, $Servers[0].IsReadOnly) | Should -Be @($true, $true, $false)
            $Servers[0].BridgeheadTransports | Should -Be @('IP')
            $Servers[0].NtdsSettingsDistinguishedName | Should -Be "CN=NTDS Settings,CN=DC01,CN=Servers,CN=Default-First-Site-Name,$Sites"
            $Connections = @(Get-PSGPOReplicationConnection -Directory $Sample)
            @($Connections | ForEach-Object { "$($_.Server)<$($_.FromServer) $($_.IsGenerated) $($_.Transport)" }) | Should -Be @('DC01<DC02 True ', 'DC02<DC01 False ')
            "$($Connections[0].Schedule)" | Should -Be 'Once per hour'
            $Connections[1].Name | Should -Be 'From DC01 (by hand)'
            "$($Connections[1].Schedule)" | Should -Be 'Always'
            $Connections[1].FromSite | Should -Be 'Default-First-Site-Name'
            @(Get-PSGPOReplicationConnection -Directory $Sample -ReplicatingServer DC02).Name | Should -Be @('From DC01 (by hand)')
            @(Get-PSGPOReplicationConnection -Directory $Sample -FromServer DC02).Count | Should -Be 1
        }

        It 'Reads the topology once; ReadReplicationTopology reads it again' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $First = $Directory.GetReplicationTopology()
            [object]::ReferenceEquals($First, $Directory.GetReplicationTopology()) | Should -BeTrue
            [object]::ReferenceEquals($First, $Directory.ReadReplicationTopology()) | Should -BeFalse
        }

        It 'Searches the entries of the configuration partition as a domain controller: by scope, filter and attributes' {
            @($Sample.SearchEntries($Sites, 'OneLevel', '(objectClass=*)', @('name'), @()).Name | Sort-Object) | Should -Be @('Default-First-Site-Name', 'Inter-Site Transports', 'Lyon', 'Paris', 'Subnets')
            $Lyon = @($Sample.SearchEntries("CN=Lyon,$Sites", 'Base', '', @('name', 'location'), @()))
            $Lyon.Count | Should -Be 1
            @($Lyon[0].Attributes.Keys | Sort-Object) | Should -Be @('location', 'name')
            $Lyon[0].ObjectClass | Should -BeNullOrEmpty -Because 'objectClass was not asked for'
            @($Sample.SearchEntries($Sites, 'Subtree', '(objectClass=nTDSConnection)', @(), @())).Count | Should -Be 2
            { $Sample.SearchEntries("CN=Nowhere,$Sites", 'Base', '', @(), @()) } | Should -Throw '*is not in the directory*'
            { $Sample.SearchEntries($Sites, 'Children', '', @(), @()) } | Should -Throw '*Base, OneLevel or Subtree*'
        }

        It 'Makes one site, Default-First-Site-Name, with the domain controllers, when the description has no sites' {
            $Path = Join-Path $TestDrive 'nosites.json'
            @{ domain = 'lab.example'; organizationalUnits = @(@{ name = 'Domain Controllers'; objects = @(@{ class = 'computer'; name = 'DC1'; domainController = $true; dnsHostName = 'dc1.lab.example' }, @{ class = 'computer'; name = 'WS1' }) }) } |
                ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $Path
            $Directory = Import-PSGPODirectory -Path $Path
            $Topology = $Directory.GetReplicationTopology()
            @($Topology.Sites.Name) | Should -Be @('Default-First-Site-Name')
            @($Topology.Servers.Name) | Should -Be @('DC1')
            $Topology.Servers[0].DnsHostName | Should -Be 'dc1.lab.example'
            $Topology.Servers[0].IsGlobalCatalog | Should -BeTrue
            @($Topology.SiteLinks.Name) | Should -Be @('DEFAULTIPSITELINK')
            @($Topology.Transports.Name) | Should -Be @('IP', 'SMTP')
        }

        It 'Says what is wrong in the sites of a description: <Case>' -ForEach @(
            @{ Case = 'a subnet of a site it does not have'; Sites = @{ sites = @(@{ name = 'A' }); subnets = @(@{ name = '10.0.0.0/8'; site = 'B' }) }; Message = "*names the site 'B'*" }
            @{ Case = 'a wrong subnet'; Sites = @{ sites = @(@{ name = 'A' }); subnets = @(@{ name = '10.0.0.1/8' }) }; Message = '*not the address of its network*' }
            @{ Case = 'a bridge of a site link it does not have'; Sites = @{ sites = @(@{ name = 'A' }); siteLinks = @(@{ name = 'L'; sites = @('A') }); siteLinkBridges = @(@{ name = 'B'; siteLinks = @('M') }) }; Message = "*names the site link 'M'*" }
            @{ Case = 'a connection from a server that is not a domain controller'; Sites = @{ sites = @(@{ name = 'A'; servers = @(@{ name = 'S1'; connections = @(@{ from = 'S2' }) }) }) }; Message = "*from 'S2'*" }
            @{ Case = 'a site link of another transport'; Sites = @{ sites = @(@{ name = 'A' }); siteLinks = @(@{ name = 'L'; transport = 'RPC'; sites = @('A') }) }; Message = '*IP or SMTP*' }
        ) {
            $Path = Join-Path $TestDrive 'wrong.json'
            @{ domain = 'lab.example'; sites = $Sites } | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $Path
            { Import-PSGPODirectory -Path $Path } | Should -Throw $Message
        }
    }

    Describe 'Topology over LDAP' {
        BeforeAll {
            $Domain = 'DC=hardenbox,DC=labo'
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', $Domain, 'dc.hardenbox.labo', 'Samba AD')
            $Ldap.ContainersRead = $true
            $LabSites = 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
            function New-TestEntry {
                param([string]$Dn, [hashtable]$Attributes)
                [pscustomobject]@{ DistinguishedName = $Dn; Attributes = $Attributes }
            }
        }
        BeforeEach {
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Write-PSGPOLogEntry { }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } {
                [pscustomobject]@{ DistinguishedName = ''; Attributes = @{
                        defaultnamingcontext = @('DC=hardenbox,DC=labo'); configurationnamingcontext = @('CN=Configuration,DC=hardenbox,DC=labo'); schemanamingcontext = @('CN=Schema,CN=Configuration,DC=hardenbox,DC=labo')
                        rootdomainnamingcontext = @('DC=hardenbox,DC=labo'); namingcontexts = @('DC=hardenbox,DC=labo', 'CN=Configuration,DC=hardenbox,DC=labo', 'CN=Schema,CN=Configuration,DC=hardenbox,DC=labo', 'DC=DomainDnsZones,DC=hardenbox,DC=labo', 'DC=ForestDnsZones,DC=hardenbox,DC=labo')
                    } }
            }
            # As Samba gives them: the names of the attributes in lower case.
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq $LabSites } {
                $Site = "CN=Default-First-Site-Name,$LabSites"
                $Ntds = "CN=NTDS Settings,CN=DC,CN=Servers,$Site"
                $Link = (New-Object GPOToolsReplicationSchedule).ToBytes()
                $Link[20 + 24 + 9] = 0
                New-TestEntry $Site @{ objectclass = @('top', 'site'); name = @('Default-First-Site-Name'); whencreated = @('20261019080000.0Z') }
                New-TestEntry "CN=NTDS Site Settings,$Site" @{ objectclass = @('top', 'applicationSiteSettings', 'nTDSSiteSettings'); name = @('NTDS Site Settings'); intersitetopologygenerator = @($Ntds) }
                New-TestEntry "CN=DC,CN=Servers,$Site" @{ objectclass = @('top', 'server'); name = @('DC'); dnshostname = @('dc.hardenbox.labo'); serverreference = @('CN=DC,OU=Domain Controllers,DC=hardenbox,DC=labo') }
                New-TestEntry $Ntds @{ objectclass = @('top', 'applicationSettings', 'nTDSDSA'); name = @('NTDS Settings'); options = @('1') }
                New-TestEntry "CN=IP,CN=Inter-Site Transports,$LabSites" @{ objectclass = @('top', 'interSiteTransport'); name = @('IP') }
                New-TestEntry "CN=SMTP,CN=Inter-Site Transports,$LabSites" @{ objectclass = @('top', 'interSiteTransport'); name = @('SMTP'); options = @('1') }
                New-TestEntry "CN=DEFAULTIPSITELINK,CN=IP,CN=Inter-Site Transports,$LabSites" @{ objectclass = @('top', 'siteLink'); name = @('DEFAULTIPSITELINK'); sitelist = @($Site); cost = @('100'); replinterval = @('180'); schedule = @(, $Link) }
                New-TestEntry "CN=10.0.0.0/24,CN=Subnets,$LabSites" @{ objectclass = @('top', 'subnet'); name = @('10.0.0.0/24'); siteobject = @($Site) }
            }
        }

        It 'Reads the topology of a Samba AD forest in one search below CN=Sites, the schedules as bytes' {
            $Topology = $Ldap.GetReplicationTopology()
            $Topology.SitesDistinguishedName | Should -Be $LabSites
            @($Topology.Sites.Name) | Should -Be @('Default-First-Site-Name')
            $Topology.Sites[0].InterSiteTopologyGenerator | Should -Be 'DC'
            $Topology.Sites[0].Subnets | Should -Be @('10.0.0.0/24')
            $Topology.Sites[0].WhenCreated | Should -Be ([datetime]::new(2026, 10, 19, 8, 0, 0, [DateTimeKind]::Utc))
            $Topology.Servers[0].IsGlobalCatalog | Should -BeTrue
            $Topology.Servers[0].Computer | Should -Be 'CN=DC,OU=Domain Controllers,DC=hardenbox,DC=labo'
            $Topology.SiteLinks[0].Schedule.GetHour(1, 9) | Should -Be 0
            $Topology.SiteLinks[0].Sites | Should -Be @('Default-First-Site-Name')
            $Topology.Transports[1].IgnoreSchedules | Should -BeTrue
            @($Topology.Connections).Count | Should -Be 0 -Because 'a forest of one domain controller has no connection'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $SearchBase -eq $LabSites -and $Scope -eq 'Subtree' -and $BinaryAttribute -contains 'schedule' -and $Attribute -contains 'siteList' }
            $null = $Ldap.GetNamingContexts()
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $SearchBase -eq '' } -Because 'the naming contexts are read once'
        }
    }

    Describe 'Changes of the topology in memory' {
        BeforeAll {
            $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'
        }
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }
        }

        It 'Creates a site with its NTDS Site Settings and its Servers, in the site links given' {
            $Site = New-PSGPOReplicationSite -Directory $Directory -Name Marseille -SiteLink DEFAULTIPSITELINK -Description 'Marseille - office' -Location FR/Marseille
            $Site.DistinguishedName | Should -Be 'CN=Marseille,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
            $Site.SiteSettingsDistinguishedName | Should -Be "CN=NTDS Site Settings,$($Site.DistinguishedName)"
            @($Site.SiteLinks) | Should -Be @('DEFAULTIPSITELINK')
            @($Directory.SearchEntries("CN=Servers,$($Site.DistinguishedName)", 'Base', '(objectClass=serversContainer)', @('name'), @())).Count | Should -Be 1
            (Get-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK).Sites | Should -Be @('Default-First-Site-Name', 'Marseille', 'Paris')
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'NewReplicationSite' -and $ObjectClass -eq 'site' -and $ObjectName -eq 'Marseille' -and $Details.SiteLinks -contains 'DEFAULTIPSITELINK' }
            { New-PSGPOReplicationSite -Directory $Directory -Name marseille -ErrorAction Stop } | Should -Throw '*The site marseille exists already*'
            { New-PSGPOReplicationSite -Directory $Directory -Name 'Saint Etienne' -ErrorAction Stop } | Should -Throw "*'Saint Etienne' is not a name of a site*"
            { New-PSGPOReplicationSite -Directory $Directory -Name Nice -SiteLink Nowhere -ErrorAction Stop } | Should -Throw "*There is no site link 'Nowhere'*"
        }

        It 'Changes a site: its description, location, caching of the universal groups; renamed, its subnets, site links and servers follow it' {
            $Site = Set-PSGPOReplicationSite -Directory $Directory -Identity Default-First-Site-Name -NewName Paris-Datacenter -Description 'Datacenter' -UniversalGroupCaching $true -PassThru
            $Site.Name | Should -Be 'Paris-Datacenter'
            $Site.Description | Should -Be 'Datacenter'
            $Site.UniversalGroupCaching | Should -BeTrue
            $Site.SiteSettingsOptions | Should -Be 0x20
            @($Site.Subnets) | Should -Be @('10.0.0.0/24', 'fd00:10::/64')
            @($Site.Servers) | Should -Be @('DC01', 'DC02')
            (Get-PSGPOReplicationSiteLink -Directory $Directory -Name Datacenter-Lyon).Sites | Should -Be @('Lyon', 'Paris-Datacenter')
            (Get-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC02).FromSite | Should -Be 'Paris-Datacenter'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'SetReplicationSite' -and $Details.NewName -eq 'Paris-Datacenter' -and $Details.UniversalGroupCaching -eq $true }
            $Site = Set-PSGPOReplicationSite -Directory $Directory -Identity Lyon -UniversalGroupCaching $false -Location '' -PassThru
            $Site.UniversalGroupCaching | Should -BeFalse
            $Site.Location | Should -BeNullOrEmpty
        }

        It 'Deletes a site out of its site links, its subnets in no site; refuses one with domain controllers, and the last one' {
            Remove-PSGPOReplicationSite -Directory $Directory -Identity Lyon -Confirm:$false
            @((Get-PSGPOReplicationSite -Directory $Directory).Name) | Should -Be @('Default-First-Site-Name', 'Paris')
            (Get-PSGPOReplicationSiteLink -Directory $Directory -Name Datacenter-Lyon).Sites | Should -Be @('Default-First-Site-Name')
            (Get-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.3.0/24).Site | Should -BeNullOrEmpty
            @($Directory.SearchEntries('CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com', 'Subtree', '(name=Lyon)', @('name'), @())).Count | Should -Be 0
            { Remove-PSGPOReplicationSite -Directory $Directory -Identity Default-First-Site-Name -Confirm:$false -ErrorAction Stop } | Should -Throw '*has domain controllers (DC01, DC02): move them to another site first*'
            Remove-PSGPOReplicationSite -Directory $Directory -Identity Paris -Confirm:$false
            Move-PSGPOReplicationServer -Directory $Directory -Identity DC01 -Site Default-First-Site-Name -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable Moved
            "$Moved" | Should -BeLike '*is in the site Default-First-Site-Name already*'
            $Only = [GPOToolsReplicationTopology]@{ Sites = [GPOToolsReplicationSite[]]@([GPOToolsReplicationSite]@{ Name = 'Only'; DistinguishedName = 'CN=Only,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com' }) }
            { Get-PSGPORemoveReplicationSitePlan -Topology $Only -Site $Only.Sites[0] } | Should -Throw '*is the last site of the forest*'
        }

        It 'Creates, changes and deletes a subnet; its name written as a network' {
            $Subnet = New-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.4.0/24 -Site Paris -Location FR/Paris
            $Subnet.DistinguishedName | Should -Be 'CN=10.0.4.0/24,CN=Subnets,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
            (Get-PSGPOReplicationSite -Directory $Directory -Name Paris).Subnets | Should -Contain '10.0.4.0/24'
            { New-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.4.1/24 -ErrorAction Stop } | Should -Throw '*not the address of its network*'
            { New-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.4.0/24 -ErrorAction Stop } | Should -Throw '*The subnet 10.0.4.0/24 exists already*'
            $Subnet = Set-PSGPOReplicationSubnet -Directory $Directory -Identity 10.0.4.0/24 -Site '' -Description 'Lab' -PassThru
            $Subnet.Site | Should -BeNullOrEmpty
            $Subnet.Description | Should -Be 'Lab'
            Get-PSGPOReplicationSubnet -Directory $Directory -Site Lyon | Set-PSGPOReplicationSubnet -Directory $Directory -Location FR/Lyon/Part-Dieu
            (Get-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.3.0/24).Location | Should -Be 'FR/Lyon/Part-Dieu'
            Remove-PSGPOReplicationSubnet -Directory $Directory -Identity 10.0.4.0/24 -Confirm:$false
            Get-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.4.0/24 | Should -BeNullOrEmpty
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RemoveReplicationSubnet' -and $ObjectName -eq '10.0.4.0/24' }
        }

        It 'Creates a site link with its schedule; changes its sites, cost, interval, notification and schedule; deletes it out of its bridges' {
            $Link = New-PSGPOReplicationSiteLink -Directory $Directory -Name Paris-Lyon-Link -Site Paris, Lyon -Cost 200 -ReplicationInterval 45 -ChangeNotification -Schedule @{ hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }
            $Link.DistinguishedName | Should -Be 'CN=Paris-Lyon-Link,CN=IP,CN=Inter-Site Transports,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
            @($Link.Cost, $Link.ReplicationInterval, $Link.ChangeNotification, $Link.Options) | Should -Be @(200, 45, $true, 1)
            "$($Link.Schedule)" | Should -Be '118 hours of 168'
            $Link.Schedule.GetHour(1, 7) | Should -Be 0
            $Link = Set-PSGPOReplicationSiteLink -Directory $Directory -Identity Paris-Lyon-Link -Site Paris, Lyon, Default-First-Site-Name -Cost 50 -ChangeNotification $false -Schedule $null -PassThru
            @($Link.Sites) | Should -Be @('Default-First-Site-Name', 'Lyon', 'Paris')
            @($Link.Cost, $Link.Options) | Should -Be @(50, 0)
            $Link.Schedule | Should -BeNullOrEmpty -Because 'a site link without a schedule replicates at any time'
            Set-PSGPOReplicationSiteLink -Directory $Directory -Identity Paris-Lyon-Link -Schedule 0 -PassThru | ForEach-Object { "$($_.Schedule)" } | Should -Be 'Never'
            $null = New-PSGPOReplicationSiteLinkBridge -Directory $Directory -Name All -SiteLink Paris-Lyon-Link, DEFAULTIPSITELINK
            Remove-PSGPOReplicationSiteLink -Directory $Directory -Identity Paris-Lyon-Link -Confirm:$false
            (Get-PSGPOReplicationSiteLinkBridge -Directory $Directory -Name All).SiteLinks | Should -Be @('DEFAULTIPSITELINK')
            Get-PSGPOReplicationSiteLink -Directory $Directory -Name Paris-Lyon-Link | Should -BeNullOrEmpty
        }

        It 'Refuses a site link of one site, a cost or an interval out of range, a name taken in its transport' {
            { New-PSGPOReplicationSiteLink -Directory $Directory -Name X -Site Lyon -ErrorAction Stop } | Should -Throw '*A site link joins two sites at least*'
            { New-PSGPOReplicationSiteLink -Directory $Directory -Name X -Site Lyon, Paris -ReplicationInterval 20 -ErrorAction Stop } | Should -Throw '*every 15 to 10080 minutes, by 15, not 20*'
            { New-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK -Site Lyon, Paris -ErrorAction Stop } | Should -Throw '*The site link DEFAULTIPSITELINK exists already in IP*'
            { New-PSGPOReplicationSiteLink -Directory $Directory -Name X -Site Lyon, Paris -Schedule 16 -ErrorAction Stop } | Should -Throw '*0 to 15, not 16*'
            $null = New-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK -Site Lyon, Paris -Transport SMTP
            (Get-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK).Count | Should -Be 2 -Because 'the names are those of a transport'
        }

        It 'Creates, changes and renames a site link bridge of the site links of its transport' {
            { New-PSGPOReplicationSiteLink -Directory $Directory -Name paris-lyon -Site Paris, Lyon -ErrorAction Stop } | Should -Throw '*The site link bridge paris-lyon exists already in IP*' -Because 'the site links and the bridges of a transport share its container'
            $null = New-PSGPOReplicationSiteLink -Directory $Directory -Name Paris-Lyon-Link -Site Paris, Lyon
            $Bridge = Set-PSGPOReplicationSiteLinkBridge -Directory $Directory -Identity Paris-Lyon -SiteLink DEFAULTIPSITELINK, Datacenter-Lyon, Paris-Lyon-Link -NewName All-Links -Description 'All' -PassThru
            $Bridge.Name | Should -Be 'All-Links'
            @($Bridge.SiteLinks) | Should -Be @('Datacenter-Lyon', 'DEFAULTIPSITELINK', 'Paris-Lyon-Link')
            { New-PSGPOReplicationSiteLinkBridge -Directory $Directory -Name One -SiteLink DEFAULTIPSITELINK -ErrorAction Stop } | Should -Throw '*two site links of the transport IP at least*'
            { New-PSGPOReplicationSiteLinkBridge -Directory $Directory -Name Smtp -Transport SMTP -SiteLink DEFAULTIPSITELINK, Paris-Lyon-Link -ErrorAction Stop } | Should -Throw "*There is no site link 'DEFAULTIPSITELINK'*"
            Remove-PSGPOReplicationSiteLinkBridge -Directory $Directory -Identity All-Links -Confirm:$false
            Get-PSGPOReplicationSiteLinkBridge -Directory $Directory | Should -BeNullOrEmpty
        }

        It 'Sets the options of a transport: all its site links bridged, its schedules ignored' {
            $Transport = Set-PSGPOReplicationTransport -Directory $Directory -Identity IP -BridgeAllSiteLinks $true -IgnoreSchedules $true -PassThru
            @($Transport.BridgeAllSiteLinks, $Transport.IgnoreSchedules, $Transport.Options) | Should -Be @($true, $true, 1)
            $Transport = Set-PSGPOReplicationTransport -Directory $Directory -Identity IP -BridgeAllSiteLinks $false -PassThru
            @($Transport.BridgeAllSiteLinks, $Transport.Options) | Should -Be @($false, 3)
            Should -Invoke Write-PSGPOAuditEntry -Times 2 -Exactly -ParameterFilter { $Action -eq 'SetReplicationTransport' -and $ObjectClass -eq 'interSiteTransport' }
        }

        It 'Makes a domain controller a global catalog or not, a preferred bridgehead server; moves it to another site with its connections' {
            $Server = Set-PSGPOReplicationServer -Directory $Directory -Identity DC02 -GlobalCatalog $false -BridgeheadTransport IP -Description 'Second' -Confirm:$false -PassThru
            @($Server.IsGlobalCatalog, $Server.NtdsSettingsOptions, $Server.Description) | Should -Be @($false, 0, 'Second')
            @($Server.BridgeheadTransports) | Should -Be @('IP')
            $Server = Set-PSGPOReplicationServer -Directory $Directory -Identity DC01 -BridgeheadTransport @() -Confirm:$false -PassThru
            @($Server.BridgeheadTransports).Count | Should -Be 0
            $Server = Move-PSGPOReplicationServer -Directory $Directory -Identity DC02 -Site Lyon -Confirm:$false -PassThru
            $Server.DistinguishedName | Should -Be 'CN=DC02,CN=Servers,CN=Lyon,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
            $Server.NtdsSettingsDistinguishedName | Should -Be "CN=NTDS Settings,$($Server.DistinguishedName)"
            (Get-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC02).Site | Should -Be 'Lyon'
            (Get-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC01).FromSite | Should -Be 'Lyon' -Because 'the fromServer of the other connections follows it'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'MoveReplicationServer' -and $Details.From -eq 'Default-First-Site-Name' -and $Details.To -eq 'Lyon' }
        }

        It 'Creates a connection by hand; one of the KCC changed becomes one by hand; deletes them' {
            { New-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC01 -FromServer DC02 -ErrorAction Stop } | Should -Throw '*DC01 replicates from DC02 already*'
            { New-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC01 -FromServer DC01 -ErrorAction Stop } | Should -Throw '*does not replicate from itself*'
            $Generated = Get-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC01
            $Generated.IsGenerated | Should -BeTrue
            $Changed = $Generated | Set-PSGPOReplicationConnection -Directory $Directory -Enabled $false -Schedule 15 -PassThru
            @($Changed.Enabled, $Changed.IsGenerated, "$($Changed.Schedule)") | Should -Be @($false, $false, 'Always')
            Remove-PSGPOReplicationConnection -Directory $Directory -Identity $Generated.Name -Confirm:$false
            $Made = New-PSGPOReplicationConnection -Directory $Directory -ReplicatingServer DC01 -FromServer DC02 -Enabled $false
            @($Made.Name, $Made.Enabled, $Made.IsGenerated, "$($Made.Schedule)", $Made.Transport) | Should -Be @('DC02', $false, $false, 'Once per hour', '')
            $Made = Set-PSGPOReplicationConnection -Directory $Directory -Identity DC02 -ReplicatingServer DC01 -NewName 'From DC02' -PassThru
            $Made.DistinguishedName | Should -Be 'CN=From DC02,CN=NTDS Settings,CN=DC01,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'NewReplicationConnection' -and $ObjectClass -eq 'nTDSConnection' -and $Details.FromServer -eq 'DC02' }
        }

        It 'Writes nothing with -WhatIf, nor for a change of nothing' {
            New-PSGPOReplicationSite -Directory $Directory -Name Marseille -WhatIf
            Set-PSGPOReplicationSite -Directory $Directory -Identity Lyon -Description 'Lyon - office'
            Remove-PSGPOReplicationSubnet -Directory $Directory -Identity 10.0.9.0/24 -WhatIf
            @((Get-PSGPOReplicationSite -Directory $Directory).Name) | Should -Not -Contain 'Marseille'
            Get-PSGPOReplicationSubnet -Directory $Directory -Name 10.0.9.0/24 | Should -Not -BeNullOrEmpty
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Keeps the entries as they were when a change of a plan is refused, and writes no audit entry' {
            $Sites = 'CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
            $Before = @($Directory.SearchEntries($Sites, 'Subtree', '(objectClass=*)', @('name'), @())).Count
            $Changes = @(
                New-PSGPOEntryChange -Kind Modify -DistinguishedName "CN=Lyon,$Sites" -Replace @{ description = 'Changed' }
                New-PSGPOEntryChange -Kind Add -DistinguishedName "CN=Nice,CN=Nowhere,$Sites" -Attributes @{ objectClass = 'site' }
            )
            { $Directory.ChangeReplicationTopology('NewReplicationSite', "CN=Nice,$Sites", 'site', 'Nice', $Changes, @{}) } | Should -Throw '*is not in the directory*'
            (Get-PSGPOReplicationSite -Directory $Directory -Name Lyon).Description | Should -Be 'Lyon - office'
            @($Directory.SearchEntries($Sites, 'Subtree', '(objectClass=*)', @('name'), @())).Count | Should -Be $Before
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
            $Directory.IsReadOnly = $true
            { Set-PSGPOReplicationSite -Directory $Directory -Identity Lyon -Description 'x' -ErrorAction Stop } | Should -Throw '*is read-only*'
        }

        It 'Gives the properties and the security of an entry of the configuration partition in memory' {
            $Item = $Directory.FindObject('CN=Lyon,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com')
            $Item.Name | Should -Be 'Lyon'
            $Item.ObjectClass | Should -Be 'site'
            $Attributes = $Directory.LoadAttributes('CN=Datacenter-Lyon,CN=IP,CN=Inter-Site Transports,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com')
            $Attributes['cost'] | Should -Be @('200')
            $Attributes['schedule'][0] | Should -BeOfType [string] -Because 'the bytes are shown as their text'
            $Descriptor = $Directory.ReadSecurityDescriptor('CN=Lyon,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com')
            $Descriptor.Owner | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Replication forced' {
        BeforeAll {
            $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'
        }
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $script:Audit = [System.Collections.Generic.List[object]]::new()
            Mock Write-PSGPOAuditEntry { $script:Audit.Add(@{ Action = $Action; Name = $ObjectName; Details = $Details }) }
            Mock Write-PSGPOLogEntry { }
        }

        It 'Replicates every domain controller from its partners, the schema and the configuration first; a line of the audit log by destination' {
            $Result = @(Sync-PSGPOReplication -Directory $Directory)
            @($Result | ForEach-Object { "$($_.Source)>$($_.Destination)" } | Select-Object -Unique) | Should -Be @('DC02>DC01', 'DC01>DC02')
            @($Result | Where-Object Destination -EQ 'DC02' | ForEach-Object Partition)[0, 1, 2] | Should -Be @('CN=Schema,CN=Configuration,DC=corp,DC=contoso,DC=com', 'CN=Configuration,DC=corp,DC=contoso,DC=com', 'DC=corp,DC=contoso,DC=com')
            @($Result.Status | Select-Object -Unique) | Should -Be @('Success')
            @($script:Audit | ForEach-Object { "$($_.Action) $($_.Name) $($_.Details.Source) $($_.Details.Failed)" }) | Should -Be @('SyncReplication DC01 DC02 0', 'SyncReplication DC02 DC01 0')
        }

        It 'Replicates what is asked for: a destination by its DNS name or piped, a source, a naming context' {
            $One = @(Sync-PSGPOReplication -Directory $Directory -DomainController 'dc02.corp.contoso.com' -Source DC01 -Partition 'DC=corp,DC=contoso,DC=com')
            @($One | ForEach-Object { "$_" }) | Should -Be @('DC01 -> DC02 (DC=corp,DC=contoso,DC=com): Success')
            $Piped = @(Get-PSGPOReplicationServer -Directory $Directory -Name DC01 | Sync-PSGPOReplication -Directory $Directory -Partition 'CN=Configuration,DC=corp,DC=contoso,DC=com')
            @($Piped | ForEach-Object { "$($_.Source)>$($_.Destination)" }) | Should -Be @('DC02>DC01')
            $script:Audit.Clear()
            Sync-PSGPOReplication -Directory $Directory -WhatIf
            $script:Audit.Count | Should -Be 0
            { Sync-PSGPOReplication -Directory $Directory -Partition 'DC=nowhere' } | Should -Throw '*DC=nowhere is not a naming context*'
            { Sync-PSGPOReplication -Directory $Directory -DomainController 'DC09' } | Should -Throw '*DC09*'
        }

        It 'Asks nothing of the whole forest when what it is given is empty' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Get-PSGPOReplicationServer -Directory $Directory | Where-Object Site -EQ 'No such site' | Sync-PSGPOReplication -Directory $Directory | Should -BeNullOrEmpty
            foreach ($Name in 'DomainController', 'Source', 'Partition') {
                $Empty = @{ $Name = $null }
                { Sync-PSGPOReplication -Directory $Directory @Empty } | Should -Throw "The parameter -$Name is empty*"
            }
            $script:Audit.Count | Should -Be 0
        }

        It 'Counts apart what two domain controllers do not replicate from each other' {
            $Result = [GPOToolsReplicationResult[]]@(foreach ($Status in 'Success', 'NotReplicated', 'NotReplicated') { [GPOToolsReplicationResult]@{ Status = $Status } })
            Get-PSGPOReplicationSummary -Result $Result | Should -BeLike '1 replication(s) done. 2 not replicated*'
            Get-PSGPOReplicationSummary -Result (@($Result) + [GPOToolsReplicationResult]@{ Status = 'Failed' }) | Should -BeLike '1 replication(s) done, 1 failed. 2 not replicated*'
        }

        Context 'A change taken from partner to partner' {
            BeforeAll {
                # A chain of four, A - B - C - D: each one replicates from its neighbours only.
                $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'a.hardenbox.labo', 'Samba AD')
                $Topology = [GPOToolsReplicationTopology]::new()
                $Topology.Servers = [GPOToolsReplicationServer[]]@(foreach ($Name in 'A', 'B', 'C', 'D') { [GPOToolsReplicationServer]@{ Name = $Name; DnsHostName = "$($Name.ToLowerInvariant()).hardenbox.labo"; DistinguishedName = "CN=$Name"; NtdsSettingsDistinguishedName = "CN=NTDS Settings,CN=$Name"; IsDomainController = $true } })
                $Links = 'A<B', 'B<A', 'B<C', 'C<B', 'C<D', 'D<C'
                $Topology.Connections = [GPOToolsReplicationConnection[]]@(foreach ($Link in $Links) { $To, $From = $Link -split '<'; [GPOToolsReplicationConnection]@{ Name = $Link; DistinguishedName = "CN=$To$From,CN=NTDS Settings,CN=$To"; FromServerDistinguishedName = "CN=NTDS Settings,CN=$From"; Enabled = $true } })
                $Agents = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
                foreach ($Server in $Topology.Servers) { $Agents[$Server.NtdsSettingsDistinguishedName] = @{ Server = $Server; Guid = [guid]::NewGuid(); Master = @('DC=zones'); Full = @(); Partial = @() } }
                Mock Read-PSGPOReplicationAgent { $Agents }
                Mock Write-PSGPOLogEntry { }
                Mock Invoke-PSGPOLdapReplicationSync {
                    foreach ($Each in $Request) {
                        $Link = "$($Each.Destination)<$($Each.Source)"
                        $script:Asked.Add($Link)
                        [GPOToolsReplicationResult]@{ Destination = $Each.Destination; Source = $Each.Source; DestinationHostName = $Each.DestinationHostName; SourceHostName = $Each.SourceHostName; Partition = $Each.Partition
                            Status = $(if ($Link -notin $Links) { 'NotReplicated' } elseif ($Link -in $script:Broken) { 'Failed' } else { 'Success' }); Message = "$Link refused"
                        }
                    }
                }
            }
            BeforeEach { $script:Asked = [System.Collections.Generic.List[string]]::new(); $script:Broken = @(); $Ldap.ReplicationTopology = $Topology }

            It 'Reaches those that are not partners of the domain controller of the change' {
                (Send-PSGPODnsPartition -Directory $Ldap -From 'CN=NTDS Settings,CN=A' -Partition 'DC=zones').Count | Should -Be 0
                @($script:Asked | Where-Object { $_ -in $Links }) | Should -Be @('B<A', 'C<B', 'D<C')
            }

            It 'Leaves out a global catalog of another domain: its partial copy has no zones' {
                $Other = [GPOToolsReplicationServer]@{ Name = 'GC'; DnsHostName = 'gc.child.hardenbox.labo'; DistinguishedName = 'CN=GC'; NtdsSettingsDistinguishedName = 'CN=NTDS Settings,CN=GC'; IsDomainController = $true }
                $More = [GPOToolsReplicationTopology]::new()
                $More.Servers = [GPOToolsReplicationServer[]]@(@($Topology.Servers) + $Other)
                $More.Connections = $Topology.Connections
                $Ldap.ReplicationTopology = $More
                $Known = $Agents.Clone()
                $Known[$Other.NtdsSettingsDistinguishedName] = @{ Server = $Other; Guid = [guid]::NewGuid(); Master = @('DC=child'); Full = @(); Partial = @('DC=zones') }
                Mock Read-PSGPOReplicationAgent { $Known }
                (Send-PSGPODnsPartition -Directory $Ldap -From 'CN=NTDS Settings,CN=A' -Partition 'DC=zones').Count | Should -Be 0
                @($script:Asked | Where-Object { $_ -like '*GC*' }) | Should -BeNullOrEmpty
            }

            It 'Says those that did not get it, and those behind them' {
                $script:Broken = @('C<B')
                $Problems = Send-PSGPODnsPartition -Directory $Ldap -From 'CN=NTDS Settings,CN=A' -Partition 'DC=zones'
                @($Problems.Keys | Sort-Object) | Should -Be @('c.hardenbox.labo', 'd.hardenbox.labo')
                $Problems['c.hardenbox.labo'] | Should -Be 'C<B refused'
            }

            It 'Brings the changes of all of them, the farthest first' {
                (Receive-PSGPODnsPartition -Directory $Ldap -To 'CN=NTDS Settings,CN=A' -Partition 'DC=zones').Count | Should -Be 0
                @($script:Asked) | Should -Be @('C<D', 'B<C', 'A<B')
                $script:Broken = @('C<D')
                (Receive-PSGPODnsPartition -Directory $Ldap -To 'CN=NTDS Settings,CN=A' -Partition 'DC=zones')['d.hardenbox.labo'] | Should -Be 'c.hardenbox.labo: C<D refused'
            }
        }

        It 'Says what a domain controller refuses, one by one, and goes on with the others' {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $Request = [GPOToolsReplicationRequest[]]@(foreach ($Name in 'A', 'B', 'C') { [GPOToolsReplicationRequest]@{ Destination = $Name; DestinationHostName = "$Name.hardenbox.labo"; Source = 'S'; SourceGuid = [guid]::NewGuid(); Partition = 'DC=hardenbox,DC=labo' } })
            Mock Invoke-PSGPOReplicaSync {
                switch -Wildcard ($Server) {
                    'A.*' { @{ Ok = $true; Code = 0; Message = ''; Seconds = 0.2 } }
                    'B.*' { @{ Ok = $false; Code = 8452; Message = 'no replica'; Seconds = 0.1 } }
                    default { throw 'The RPC server is unavailable.' }
                }
            }
            @(Invoke-PSGPOLdapReplicationSync -Directory $Ldap -Request $Request | ForEach-Object { "$($_.Destination) $($_.Status) $($_.ErrorCode) $($_.Message)" }) | Should -Be @('A Success 0 ', 'B NotReplicated 8452 no replica', 'C Failed 0 The RPC server is unavailable.')
        }

        It 'Asks a domain controller of Windows for one object over LDAP, and one of Samba for its naming context' {
            $To = [GPOToolsReplicationServer]@{ Name = 'DC2'; NtdsSettingsDistinguishedName = 'CN=NTDS Settings,CN=DC2' }
            $From = [GPOToolsReplicationServer]@{ Name = 'DC1'; NtdsSettingsDistinguishedName = 'CN=NTDS Settings,CN=DC1' }
            $script:Sent = [System.Collections.Generic.List[string]]::new()
            Mock New-PSGPODirectoryConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SendRequest -Value { param($Sent) if ($null -eq $Sent.DistinguishedName) { throw 'A null name stops the LDAP library of Linux.' }; $script:Sent.Add("[$($Sent.DistinguishedName)] $($Sent.Modifications[0].Name)=$($Sent.Modifications[0][0])") } -PassThru
            }
            $Windows = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc2.hardenbox.labo', 'Active Directory')
            Mock Test-PSGPOWindowsDnsServer { $Directory.Server -eq 'dc2.hardenbox.labo' }
            Sync-PSGPOLdapObject -Directory $Windows -Destination $To -Source $From -DistinguishedName 'CN=John,DC=hardenbox,DC=labo'
            Sync-PSGPOLdapObject -Directory $Windows -Destination $To -Source $From -DistinguishedName 'CN=John,DC=hardenbox,DC=labo' -SecretsOnly
            @($script:Sent) | Should -Be @('[] replicateSingleObject=CN=NTDS Settings,CN=DC1:CN=John,DC=hardenbox,DC=labo', '[] replicateSingleObject=CN=NTDS Settings,CN=DC1:CN=John,DC=hardenbox,DC=labo:SECRETS_ONLY')
            $script:Audit.Count | Should -Be 2
            $script:Sent.Clear()
            Mock Write-PSGPOReplicationAudit { }
            $Samba = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc3.hardenbox.labo', 'Samba AD')
            Mock Get-PSGPONamingContextOf { 'DC=hardenbox,DC=labo' }
            Mock Get-PSGPOReplicationRequest { [GPOToolsReplicationRequest]@{ Destination = 'DC2'; DestinationHostName = 'dc2'; Source = 'DC1'; SourceGuid = [guid]::NewGuid(); Partition = $Partition } }
            $script:Code = 0
            Mock Invoke-PSGPOReplicaSync { @{ Ok = -not $script:Code; Code = $script:Code; Message = 'no replica'; Seconds = 0.1 } }
            Sync-PSGPOLdapObject -Directory $Samba -Destination $To -Source $From -DistinguishedName 'CN=John,DC=hardenbox,DC=labo'
            $script:Sent.Count | Should -Be 0
            $script:Code = 8452
            { Sync-PSGPOLdapObject -Directory $Samba -Destination $To -Source $From -DistinguishedName 'CN=John,DC=hardenbox,DC=labo' } | Should -Throw '*not replicated from DC1 to DC2: no replica*'
            { Sync-PSGPOLdapObject -Directory $Samba -Destination $To -Source $From -DistinguishedName 'CN=John,DC=hardenbox,DC=labo' -SecretsOnly } | Should -Throw '*samba-tool rodc preload*'
        }

        It 'Asks a domain controller that does not answer without waiting for long, and says why' {
            $Answer = @(Invoke-PSGPOReplicaSync -Server '127.0.0.1' -Request @{ Partition = 'DC=hardenbox,DC=labo'; Source = [guid]::NewGuid(); Writable = $true })
            $Answer.Count | Should -Be 1
            $Answer[0].Ok | Should -BeFalse
            $Answer[0].Message | Should -Not -BeNullOrEmpty
        }
    }

    Describe 'Changes of the topology over LDAP' {
        BeforeAll {
            $Ldap = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc.hardenbox.labo', 'Samba AD')
            $Ldap.ContainersRead = $true
            $LabSites = 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
            function New-TestConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                        param($Request)
                        $script:Requests.Add($Request)
                        if ($script:FailOn -and $Request.DistinguishedName -eq $script:FailOn) { throw 'Refused by the domain controller.' }
                    } -PassThru
            }
        }
        BeforeEach {
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            $script:FailOn = $null
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq '' } {
                [pscustomobject]@{ DistinguishedName = ''; Attributes = @{
                        defaultnamingcontext = @('DC=hardenbox,DC=labo'); configurationnamingcontext = @('CN=Configuration,DC=hardenbox,DC=labo'); schemanamingcontext = @('CN=Schema,CN=Configuration,DC=hardenbox,DC=labo')
                    } }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo' } {
                $Sites = 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
                $Site = "CN=Default-First-Site-Name,$Sites"
                [pscustomobject]@{ DistinguishedName = $Site; Attributes = @{ objectclass = @('top', 'site'); name = @('Default-First-Site-Name') } }
                [pscustomobject]@{ DistinguishedName = "CN=IP,CN=Inter-Site Transports,$Sites"; Attributes = @{ objectclass = @('top', 'interSiteTransport'); name = @('IP') } }
                [pscustomobject]@{ DistinguishedName = "CN=DEFAULTIPSITELINK,CN=IP,CN=Inter-Site Transports,$Sites"; Attributes = @{ objectclass = @('top', 'siteLink'); name = @('DEFAULTIPSITELINK'); sitelist = @($Site); cost = @('100'); replinterval = @('180') } }
            }
        }

        It 'Sends the requests of a change in order: the site, its NTDS Site Settings and Servers, then the site link' {
            # The plan written as the command writes it: the mocked search does not see the site made.
            $Plan = Get-PSGPONewReplicationSitePlan -Topology $Ldap.ReadReplicationTopology() -Name oaduc-test-site -SiteLink DEFAULTIPSITELINK
            Invoke-PSGPOReplicationPlan -Directory $Ldap -Plan $Plan
            $script:Requests.Count | Should -Be 4
            @($script:Requests | ForEach-Object { $_.GetType().Name }) | Should -Be @('AddRequest', 'AddRequest', 'AddRequest', 'ModifyRequest')
            @($script:Requests | ForEach-Object DistinguishedName) | Should -Be @(
                "CN=oaduc-test-site,$LabSites", "CN=NTDS Site Settings,CN=oaduc-test-site,$LabSites", "CN=Servers,CN=oaduc-test-site,$LabSites", "CN=DEFAULTIPSITELINK,CN=IP,CN=Inter-Site Transports,$LabSites")
            $Modification = $script:Requests[3].Modifications[0]
            @($Modification.Name, "$($Modification.Operation)", $Modification.GetValues([string])[0]) | Should -Be @('siteList', 'Add', "CN=oaduc-test-site,$LabSites")
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'NewReplicationSite' -and $Target -eq "CN=oaduc-test-site,$LabSites" }
        }

        It 'Writes a schedule as its 188 bytes, and clears it with a Replace without value' {
            $null = New-PSGPOReplicationSiteLink -Directory $Ldap -Name oaduc-test-link -Site Default-First-Site-Name, Default-First-Site-Name -ErrorAction SilentlyContinue
            $script:Requests.Count | Should -Be 0 -Because 'a site link of one site is refused before anything is sent'
            $Plan = Get-PSGPOSetReplicationSiteLinkPlan -Topology $Ldap.ReadReplicationTopology() -SiteLink $Ldap.GetReplicationTopology().SiteLinks[0] -Setting @{ Schedule = 1 }
            Invoke-PSGPOReplicationPlan -Directory $Ldap -Plan $Plan
            $Bytes = @(foreach ($Each in $script:Requests[0].Modifications) { if ($Each.Name -eq 'schedule') { $Each.GetValues([byte[]]) } })
            $Bytes[0].Length | Should -Be 188
            $Plan = Get-PSGPOSetReplicationSiteLinkPlan -Topology $Ldap.ReadReplicationTopology() -SiteLink ([GPOToolsReplicationSiteLink]@{ Name = 'DEFAULTIPSITELINK'; DistinguishedName = "CN=DEFAULTIPSITELINK,CN=IP,CN=Inter-Site Transports,$LabSites"; Schedule = [GPOToolsReplicationSchedule]::new([byte]1); Cost = 100; ReplicationInterval = 180 }) -Setting @{ Schedule = $null }
            Invoke-PSGPOReplicationPlan -Directory $Ldap -Plan $Plan
            $Clear = $script:Requests[1].Modifications[0]
            @($Clear.Name, "$($Clear.Operation)", $Clear.Count) | Should -Be @('schedule', 'Replace', 0)
        }

        It 'Undoes what was done, last first, when a request is refused; says why, and writes no audit entry' {
            $script:FailOn = "CN=DEFAULTIPSITELINK,CN=IP,CN=Inter-Site Transports,$LabSites"
            { New-PSGPOReplicationSite -Directory $Ldap -Name oaduc-test-site -SiteLink DEFAULTIPSITELINK -ErrorAction Stop } | Should -Throw '*Refused by the domain controller*'
            $script:Requests.Count | Should -Be 5
            $Undo = $script:Requests[4]
            $Undo | Should -BeOfType ([System.DirectoryServices.Protocols.DeleteRequest])
            $Undo.DistinguishedName | Should -Be "CN=oaduc-test-site,$LabSites"
            @($Undo.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.TreeDeleteControl] }).Count | Should -Be 1 -Because 'the site goes with its NTDS Site Settings and Servers'
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }
    }
}
