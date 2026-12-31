#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The sites, the subnets, the site links, the bridges and the connections as the ActiveDirectory
# module has them (Get-ADReplicationSite, New-ADReplicationSubnet...), the move of a domain
# controller, and the state of the replication. The requests go to a domain controller made for the
# tests (Fixtures/LdapServer.ps1), and some changes to the sample directory in memory. Nothing
# here needs a domain.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'LdapServer.ps1')
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'
        $Sites = 'CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
        $Ip = "CN=IP,CN=Inter-Site Transports,$Sites"
        $Connection = '11111111-2222-3333-4444-555555555555'
        # The error a block throws
        function Get-TestError {
            param([scriptblock]$Block)
            try { $null = & $Block } catch { return $_ }
            $null
        }
        # What was written to one entry: "kind attribute=values" for each attribute
        function Get-TestChange {
            param([string]$DistinguishedName)
            foreach ($Request in $Fake.Requests) {
                if ($Request.DistinguishedName -ne $DistinguishedName) { continue }
                if (-not $Request.Attribute -or -not $Request.Attribute.Count) { "$($Request.Kind)"; continue }
                foreach ($Name in $Request.Attribute.Keys) { "$($Request.Kind) $Name=$(@($Request.Attribute[$Name] | ForEach-Object { if ($_ -is [byte[]]) { "bytes:$($_.Length)" } else { "$_" } }) -join '|')" }
            }
        }
        Mock Use-PSGPODomainConfiguration { }
        Mock Write-PSGPOLogEntry { }
        Mock Write-PSGPOAuditEntry { }
    }

    Describe 'The sites of the ActiveDirectory commands' {
        BeforeEach {
            Clear-PSGPOActiveDirectoryCache
            $Fake = New-TestLdapServer
            Add-TestLdapForest $Fake
            $Ldap = Get-TestLdapDirectory $Fake
            Mock Get-PSGPODirectory { $Ldap }
            Mock New-PSGPODirectoryConnection { New-TestLdapConnection $Fake }
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        Context 'The sites' {
            It 'Reads the options of the site as yes or no' {
                $Site = Get-ADReplicationSite -Identity Paris -Properties *
                $Site.PSObject.TypeNames[0] | Should -Be 'Microsoft.ActiveDirectory.Management.ADReplicationSite'
                $Site.AutomaticInterSiteTopologyGenerationEnabled | Should -BeFalse -Because 'the bit 0x10 is set'
                $Site.UniversalGroupCachingEnabled | Should -BeTrue -Because 'the bit 0x20 is set'
                $Site.AutomaticTopologyGenerationEnabled | Should -BeTrue
                $Site.InterSiteTopologyGenerator | Should -Be "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,$Sites"
                $Site.ReplicationSchedule | Should -Not -BeNullOrEmpty
                $Lyon = Get-ADReplicationSite -Identity Lyon -Properties *
                $Lyon.AutomaticInterSiteTopologyGenerationEnabled | Should -BeTrue -Because 'a site without settings has the default ones'
                $Lyon.UniversalGroupCachingEnabled | Should -BeFalse
            }

            It 'Gives the site of the domain controller without a parameter' { (Get-ADReplicationSite).Name | Should -Be 'Paris' }

            It 'Filters the sites: <Filter>' -ForEach @(
                @{ Filter = '*'; Expected = 'Paris', 'Lyon' }
                @{ Filter = 'UniversalGroupCachingEnabled -eq $true'; Expected = 'Paris' }
                @{ Filter = 'AutomaticInterSiteTopologyGenerationEnabled -eq $false'; Expected = 'Paris' }
                @{ Filter = 'InterSiteTopologyGenerator -eq "DC1"'; Expected = 'Paris' }
                @{ Filter = 'Name -like "L*"'; Expected = 'Lyon' }
            ) {
                @(Get-ADReplicationSite -Filter $Filter).Name | Should -Be @($Expected)
            }

            It 'Says that a site is not there as Microsoft''s module does' {
                (Get-TestError { Get-ADReplicationSite -Identity Nowhere }).Exception.GetType().Name | Should -Be 'ADIdentityNotFoundException'
                Get-ADReplicationSite -Identity Nowhere -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            }

            It 'Makes a site with its settings and its container of servers' {
                New-ADReplicationSite -Name Nice -UniversalGroupCachingEnabled $true -OtherAttributes @{ location = 'FR/Nice' }
                @($Fake.Requests.DistinguishedName) | Should -Be @("CN=Nice,$Sites", "CN=NTDS Site Settings,CN=Nice,$Sites", "CN=Servers,CN=Nice,$Sites")
                Get-TestChange "CN=Nice,$Sites" | Should -Contain 'Add location=FR/Nice'
                Get-TestChange "CN=NTDS Site Settings,CN=Nice,$Sites" | Should -Contain 'Add options=32'
                (Get-TestError { New-ADReplicationSite -Name Nice }).Exception.GetType().Name | Should -Be 'ADIdentityAlreadyExistsException'
            }

            It 'Changes only the bits asked for, and clears what is $null' {
                Set-ADReplicationSite -Identity Paris -AutomaticInterSiteTopologyGenerationEnabled $true -UniversalGroupCachingRefreshSite Lyon -ReplicationSchedule $null -Description Head
                $Settings = Get-TestChange "CN=NTDS Site Settings,CN=Paris,$Sites"
                $Settings | Should -Contain 'Modify options=32'
                $Settings | Should -Contain 'Modify schedule='
                $Settings | Should -Contain "Modify msDS-Preferred-GC-Site=CN=Lyon,$Sites"
                Get-TestChange "CN=Paris,$Sites" | Should -Be 'Modify description=Head'
            }

            It 'Makes the settings of a site that has none' {
                Set-ADReplicationSite -Identity Lyon -TopologyCleanupEnabled $false
                $Fake.Requests[0].Kind | Should -Be 'Add'
                Get-TestChange "CN=NTDS Site Settings,CN=Lyon,$Sites" | Should -Contain 'Add options=2'
            }

            It 'Deletes an empty site, takes it out of its links and subnets, and refuses one with servers' {
                Get-TestError { Remove-ADReplicationSite -Identity Paris -Confirm:$false } | Should -Not -BeNullOrEmpty
                $Fake.Requests.Count | Should -Be 0
                Remove-ADReplicationSite -Identity Lyon -Confirm:$false
                Get-TestChange "CN=Paris-Lyon,$Ip" | Should -Be "Modify siteList=CN=Lyon,$Sites"
                Get-TestChange "CN=10.1.7.0/24,CN=Subnets,$Sites" | Should -Be 'Modify siteObject='
                Get-TestChange "CN=Lyon,$Sites" | Should -Be 'Delete'
            }

            It 'Changes nothing with -WhatIf' {
                Set-ADReplicationSite -Identity Paris -Description x -WhatIf
                New-ADReplicationSite -Name Nice -WhatIf
                Remove-ADReplicationSite -Identity Lyon -WhatIf
                Move-ADDirectoryServer -Identity DC2 -Site Lyon -WhatIf
                $Fake.Requests.Count | Should -Be 0
            }
        }

        Context 'The subnets' {
            It 'Reads and filters them by the name of their site' {
                $Subnet = Get-ADReplicationSubnet -Identity 10.1.0.0/16
                $Subnet.Site | Should -Be "CN=Paris,$Sites"
                $Subnet.Location | Should -Be 'FR/Paris'
                (Get-ADReplicationSubnet -Filter 'Site -eq "Lyon"').Name | Should -Be '10.1.7.0/24'
                Get-TestError { Get-ADReplicationSubnet -Filter 'Site -eq "Nowhere"' } | Should -Not -BeNullOrEmpty
            }

            It 'Makes, changes and deletes a subnet' {
                New-ADReplicationSubnet -Name 10.9.0.0/16 -Site Lyon -Location 'FR/Lyon'
                $Added = Get-TestChange "CN=10.9.0.0/16,CN=Subnets,$Sites"
                $Added | Should -Contain "Add siteObject=CN=Lyon,$Sites"
                $Added | Should -Contain 'Add location=FR/Lyon'
                Set-ADReplicationSubnet -Identity 10.1.0.0/16 -Site $null -Location $null
                Get-TestChange "CN=10.1.0.0/16,CN=Subnets,$Sites" | Should -Be @('Modify siteObject=', 'Modify location=')
                Get-ADReplicationSubnet -Identity 10.9.0.0/16 | Remove-ADReplicationSubnet -Confirm:$false
                $Fake.Requests[-1].Kind | Should -Be 'Delete'
            }

            It 'Refuses an address that is not the one of its network' {
                Get-TestError { New-ADReplicationSubnet -Name 10.9.1.0/16 } | Should -Not -BeNullOrEmpty
                $Fake.Requests.Count | Should -Be 0
            }
        }

        Context 'The site links and their bridges' {
            It 'Reads a link and filters the links: <Filter>' -ForEach @(
                @{ Filter = "SitesIncluded -eq 'Lyon'"; Expected = 'Paris-Lyon' }
                @{ Filter = "InterSiteTransportProtocol -eq 'IP' -and Cost -gt 100"; Expected = 'Paris-Lyon' }
                @{ Filter = 'ReplicationFrequencyInMinutes -ge 180'; Expected = 'DEFAULTIPSITELINK' }
            ) {
                @(Get-ADReplicationSiteLink -Filter $Filter).Name | Should -Be @($Expected)
            }

            It 'Makes a link in the transport asked for' {
                New-ADReplicationSiteLink -Name L2 -SitesIncluded Paris, Lyon -Cost 50 -ReplicationFrequencyInMinutes 30 -InterSiteTransportProtocol SMTP -OtherAttributes @{ options = 1 }
                $Added = Get-TestChange "CN=L2,CN=SMTP,CN=Inter-Site Transports,$Sites"
                $Added | Should -Contain "Add siteList=CN=Paris,$Sites|CN=Lyon,$Sites"
                $Added | Should -Contain 'Add cost=50'
                $Added | Should -Contain 'Add replInterval=30'
                $Added | Should -Contain 'Add options=1'
            }

            It 'Changes the sites of a link with Add, Remove or Replace' {
                Set-ADReplicationSiteLink -Identity Paris-Lyon -SitesIncluded @{ Remove = 'Lyon' } -Cost 10
                $Change = Get-TestChange "CN=Paris-Lyon,$Ip"
                $Change | Should -Contain "Modify siteList=CN=Paris,$Sites" -Because 'a link of one site is accepted, as DEFAULTIPSITELINK of a new domain is'
                $Change | Should -Contain 'Modify cost=10'
                Set-ADReplicationSiteLink -Identity DEFAULTIPSITELINK -SitesIncluded @{ Add = 'Lyon' }
                @((Get-ADReplicationSiteLink -Identity DEFAULTIPSITELINK).SitesIncluded).Count | Should -Be 2
                Get-TestError { Set-ADReplicationSiteLink -Identity Paris-Lyon -SitesIncluded @{ Remove = 'Paris' } } | Should -Not -BeNullOrEmpty -Because 'a link has one site at least'
                Get-TestError { Set-ADReplicationSiteLink -Identity Paris-Lyon -SitesIncluded @{ Other = 'Paris' } } | Should -Not -BeNullOrEmpty
            }

            It 'Writes a schedule given as the array of .NET, or as the object that has it' {
                $Raw = [bool[, , ]]::new(7, 24, 4)
                $Raw[1, 8, 0] = $true
                foreach ($Schedule in @{ Value = $Raw }, @{ Value = [pscustomobject]@{ RawSchedule = $Raw } }) {
                    $Fake.Requests.Clear()
                    Set-ADReplicationSiteLink -Identity Paris-Lyon -ReplicationSchedule $null
                    $Fake.Requests.Clear()
                    Set-ADReplicationSiteLink -Identity Paris-Lyon -ReplicationSchedule $Schedule.Value
                    $Bytes = [byte[]]$Fake.Requests[0].Attribute['schedule'][0]
                    $Bytes.Length | Should -Be 188
                    # The header of 20 bytes, then an hour in each byte: Monday, 8 o'clock
                    $Bytes[20 + 32] -band 0x0F | Should -Be 1
                    @($Bytes[20..187] | Where-Object { $_ -band 0x0F }).Count | Should -Be 1
                }
            }

            It 'Makes, changes and deletes a bridge' {
                New-ADReplicationSiteLinkBridge -Name B2 -SiteLinksIncluded DEFAULTIPSITELINK, Paris-Lyon
                Get-TestChange "CN=B2,$Ip" | Should -Contain "Add siteLinkList=CN=DEFAULTIPSITELINK,$Ip|CN=Paris-Lyon,$Ip"
                Set-ADReplicationSiteLinkBridge -Identity Bridge -SiteLinksIncluded @{ Remove = 'Paris-Lyon' }
                Get-TestChange "CN=Bridge,$Ip" | Should -Be "Modify siteLinkList=CN=DEFAULTIPSITELINK,$Ip"
                Remove-ADReplicationSiteLinkBridge -Identity B2 -Confirm:$false
                $Fake.Requests[-1].Kind | Should -Be 'Delete'
                @(Get-ADReplicationSiteLinkBridge -Filter "SiteLinksIncluded -eq 'DEFAULTIPSITELINK'").Name | Should -Be 'Bridge'
            }
        }

        Context 'The connections and the domain controllers' {
            It 'Reads a connection by its name, which is a GUID that is not its objectGUID' {
                $Found = Get-ADReplicationConnection -Identity $Connection -Properties *
                $Found.AutoGenerated | Should -BeTrue
                $Found.ReplicateFromDirectoryServer | Should -Be "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,$Sites"
                $Found.ReplicateToDirectoryServer | Should -Be "CN=DC2,CN=Servers,CN=Paris,$Sites"
                "$($Found.ObjectGUID)" | Should -Not -Be $Connection
                (Get-ADReplicationConnection -Identity $Found.ObjectGUID).Name | Should -Be $Connection
                @(Get-ADReplicationConnection -Filter 'ReplicateToDirectoryServer -eq "DC2"').Name | Should -Be $Connection
                Get-ADReplicationConnection -Filter 'ReplicateFromDirectoryServer -eq "DC2"' | Should -BeNullOrEmpty
            }

            It 'Makes a connection of the KCC one made by hand when it is changed' {
                Set-ADReplicationConnection -Identity $Connection -ReplicationSchedule 15
                Get-TestChange "CN=$Connection,CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites" | Should -Be @('Modify schedule=bytes:188', 'Modify options=0')
            }

            It 'Moves a domain controller to another site, and does nothing when it is there' {
                Move-ADDirectoryServer -Identity DC2 -Site Paris
                $Fake.Requests.Count | Should -Be 0
                Move-ADDirectoryServer -Identity DC2 -Site Lyon
                $Fake.Requests[0].Kind | Should -Be 'ModifyDN'
                $Fake.Requests[0].NewDistinguishedName | Should -Be "CN=DC2,CN=Servers,CN=Lyon,$Sites"
            }
        }

        Context 'The state of the replication' {
            It 'Reads the partners from repsFrom and repsTo' {
                $Partner = @(Get-ADReplicationPartnerMetadata -Target DC1 -PartnerType Both)
                $Partner.Count | Should -Be 2
                $In = $Partner[0]
                "$($In.PartnerType)" | Should -Be 'Inbound'
                $In.Partner | Should -Be "CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites"
                $In.ConsecutiveReplicationFailures | Should -Be 3
                $In.LastReplicationResult | Should -Be 8524
                $In.LastReplicationSuccess.ToUniversalTime() | Should -Be ([datetime]::new(2026, 1, 2, 3, 4, 5, [DateTimeKind]::Utc))
                $In.LastReplicationAttempt.ToUniversalTime() | Should -Be ([datetime]::new(2026, 1, 2, 3, 5, 5, [DateTimeKind]::Utc))
                $In.LastChangeUsn | Should -Be 4000
                "$($Partner[1].PartnerType)" | Should -Be 'Outbound'
                $Partner[1].LastReplicationSuccess | Should -BeNullOrEmpty -Because 'zero is no date'
            }

            It 'Filters the partners' {
                Get-ADReplicationPartnerMetadata -Target DC1 -Filter 'ConsecutiveReplicationFailures -gt 5' | Should -BeNullOrEmpty
                @(Get-ADReplicationPartnerMetadata -Target DC1 -Filter 'ConsecutiveReplicationFailures -gt 2').Count | Should -Be 1
            }

            It 'Reads the up-to-dateness vector' {
                $Vector = @(Get-ADReplicationUpToDatenessVectorTable -Target DC1)
                $Vector.Count | Should -Be 1
                $Vector[0].UsnFilter | Should -Be 5000
                $Vector[0].Partner | Should -Be "CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites"
            }

            It 'Goes on with the others when one domain controller of several does not answer' {
                Mock Get-PSGPODirectory { if ("$Server" -like 'dc2*') { throw 'No answer.' }; $Ldap }
                $Found = @(Get-ADReplicationPartnerMetadata -Target dc1.corp.contoso.com, dc2.corp.contoso.com -ErrorAction Continue -ErrorVariable Problem 2>$null)
                $Found.Count | Should -Be 1
                @($Problem).Count | Should -BeGreaterOrEqual 1
            }
        }

        Context 'An object replicated now' {
            BeforeEach {
                $script:Asked = [System.Collections.Generic.List[string]]::new()
                Mock Sync-PSGPOLdapObject { $script:Asked.Add("$($Source.Name)>$($Destination.Name) $DistinguishedName$(if ($SecretsOnly) { ' secrets' })") }
                $User = 'CN=PC1,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
            }

            It 'Goes from the source to the destination, or from the partner of the destination' {
                Sync-ADObject -Object $User -Source dc1.corp.contoso.com -Destination dc2.corp.contoso.com | Should -BeNullOrEmpty
                Sync-ADObject $User -Server dc2.corp.contoso.com
                Get-ADObject -Identity $User | Sync-ADObject -Destination DC2 -Source DC1 -PasswordOnly
                Sync-ADObject -Object (Get-ADObject -Identity $User).ObjectGUID -Source DC1 -Destination DC2
                @($script:Asked) | Should -Be @("DC1>DC2 $User", "DC1>DC2 $User", "DC1>DC2 $User secrets", "DC1>DC2 $User")
                (Sync-ADObject -Object $User -Source DC1 -Destination DC2 -PassThru).DistinguishedName | Should -Be $User
            }

            It 'Says what is wrong: <Case>' -ForEach @(
                @{ Case = 'a source that is no domain controller'; Parameters = @{ Source = 'nowhere'; Destination = 'DC2' }; Message = "*'nowhere' is not a domain controller*" }
                @{ Case = 'the same domain controller twice'; Parameters = @{ Source = 'DC1'; Destination = 'dc1.corp.contoso.com' }; Message = '*are the same domain controller*' }
                @{ Case = 'an object that does not exist'; Parameters = @{ Object = "$([guid]::Empty)"; Source = 'DC1'; Destination = 'DC2' }; Message = '*' }
            ) {
                $Given = @{ Object = $User } + @{}
                foreach ($Name in $Parameters.Keys) { $Given[$Name] = $Parameters[$Name] }
                (Get-TestError { Sync-ADObject @Given -ErrorAction Stop }).Exception.Message | Should -BeLike $Message
                $script:Asked.Count | Should -Be 0
            }
        }

        Context 'In memory' {
            BeforeEach {
                $Sample = Import-PSGPODirectory -Path $SamplePath
                Mock Get-PSGPODirectory { $Sample }
                Clear-PSGPOActiveDirectoryCache
            }

            It 'Makes a site, changes it with -Instance, and deletes it' {
                New-ADReplicationSite -Name Nantes -Description Office
                $Site = Get-ADReplicationSite -Identity Nantes -Properties *
                $Site.WindowsServer2003KCCBehaviorEnabled = $true
                $Site.Description = 'by instance'
                Set-ADReplicationSite -Instance $Site
                $Site = Get-ADReplicationSite -Identity Nantes -Properties *
                $Site.WindowsServer2003KCCBehaviorEnabled | Should -BeTrue
                $Site.Description | Should -Be 'by instance'
                Remove-ADReplicationSite -Identity Nantes -Confirm:$false
                Get-ADReplicationSite -Identity Nantes -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            }

            It 'Changes the sites and the schedule of a link in the object' {
                $Link = @(Get-ADReplicationSiteLink -Filter "SitesIncluded -eq 'Lyon'" -Properties ReplicationSchedule)[0]
                $Link.Cost = 77
                Set-ADReplicationSiteLink -Instance $Link
                (Get-ADReplicationSiteLink -Identity $Link.Name).Cost | Should -Be 77
            }
        }

        Context 'What HMAD was given for these commands' {
            It 'Keeps the rule of two sites in the commands of HMAD' {
                $Topology = (Import-PSGPODirectory -Path $SamplePath).ReadReplicationTopology()
                { Resolve-PSGPOSiteLinkSite -Topology $Topology -Site 'Paris' } | Should -Throw '*two sites*'
                @(Resolve-PSGPOSiteLinkSite -Topology $Topology -Site 'Paris' -Minimum 1).Count | Should -Be 1
            }
        }
    }
}
