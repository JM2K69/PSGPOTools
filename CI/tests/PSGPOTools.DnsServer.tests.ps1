#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# What HGPM asks a DNS server of Windows, on a real one: PSGPOTOOLS_TEST_WINDOWS_DNS_SERVER has its name.
# The one of the CI is not a domain controller: the zones in files are listed and converted from one
# file to another, and what needs Active Directory is refused by the server, whose errors are read.
# A zone moved between the partitions, or put in Active Directory, needs a domain controller of
# Windows. From Linux (the RPC of the DNS server), PSGPOTOOLS_TEST_WINDOWS_DNS_USER and _PASSWORD name an
# administrator of the server. These tests make and delete zones named oaduc-*.test.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    Describe 'A DNS server of Windows' -Skip:(-not $env:PSGPOTOOLS_TEST_WINDOWS_DNS_SERVER) {
        BeforeAll {
            $Server = $env:PSGPOTOOLS_TEST_WINDOWS_DNS_SERVER
            $Ldap = [GPOToolsLdapDirectory]::new('oaduc.test', 'DC=oaduc,DC=test', $Server, 'Active Directory')
            if ($env:PSGPOTOOLS_TEST_WINDOWS_DNS_USER) {
                $Secret = [securestring]::new()
                foreach ($Character in "$env:PSGPOTOOLS_TEST_WINDOWS_DNS_PASSWORD".ToCharArray()) { $Secret.AppendChar($Character) }
                $Ldap.Credential = [pscredential]::new($env:PSGPOTOOLS_TEST_WINDOWS_DNS_USER, $Secret)
            }
            # No directory behind this server: none of its zones is there.
            Mock Read-PSGPOLdapDnsZone { }
            Mock Read-PSGPOLdapNamingContext { @{ Default = 'DC=oaduc,DC=test'; RootDomain = 'DC=oaduc,DC=test'; Configuration = ''; Schema = ''; All = @() } }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            if ($IsWindows) {
                Add-DnsServerPrimaryZone -Name 'oaduc-file.test' -ZoneFile 'oaduc-file.test.dns' -DynamicUpdate NonsecureAndSecure
                Add-DnsServerResourceRecordA -ZoneName 'oaduc-file.test' -Name 'www' -IPv4Address 10.99.8.1
                Add-DnsServerPrimaryZone -NetworkId '10.99.8.0/24' -ZoneFile 'oaduc-reverse.dns'
                Add-DnsServerConditionalForwarderZone -Name 'oaduc-forward.test' -MasterServers 10.99.8.53
            }
        }
        AfterAll {
            if ($IsWindows) { foreach ($Left in 'oaduc-file.test', '8.99.10.in-addr.arpa', 'oaduc-forward.test') { Remove-DnsServerZone -Name $Left -Force -ErrorAction SilentlyContinue } }
        }

        It 'Lists the zones it keeps in files' {
            $Found = @(Read-PSGPODnsServerFileZone -Directory $Ldap | Where-Object Name -Match 'oaduc-|^8\.99')
            @($Found | ForEach-Object { "$($_.Name) $($_.Kind) $($_.ZoneType) $($_.ZoneFile) $($_.DynamicUpdate) $($_.IsDsIntegrated)" }) | Should -Be @(
                '8.99.10.in-addr.arpa Reverse Primary oaduc-reverse.dns None False'
                'oaduc-file.test Forward Primary oaduc-file.test.dns NonsecureAndSecure False'
                "oaduc-forward.test $(@($Found | Where-Object ZoneType -EQ 'Forwarder')[0].Kind) Forwarder  None False")
        }

        It 'Refuses to put a zone in Active Directory without a directory, says why, and keeps the zone' {
            $Zone = @(Read-PSGPODnsServerFileZone -Directory $Ldap | Where-Object Name -EQ 'oaduc-file.test')[0]
            $Failure = try { $null = Convert-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -Partition Domain } catch { "$_" }
            $Failure | Should -Not -BeNullOrEmpty
            Write-Host "The server says: $Failure"
            $Failure | Should -Not -BeLike '*accepted the change*' -Because 'the server itself refuses'
            @(Read-PSGPODnsServerFileZone -Directory $Ldap | Where-Object Name -EQ 'oaduc-file.test')[0].ZoneFile | Should -Be 'oaduc-file.test.dns'
        }

        It 'Refuses to move a zone that is not in Active Directory, and says why' {
            $Zone = [GPOToolsDnsZone]@{ Name = 'oaduc-file.test'; DistinguishedName = 'DC=oaduc-file.test'; Partition = 'Domain'; ZoneType = 'Primary' }
            $Failure = try { $null = Move-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -Partition Forest } catch { "$_" }
            $Failure | Should -Not -BeNullOrEmpty
            Write-Host "The server says: $Failure"
            $Failure | Should -Not -BeLike '*accepted the change*' -Because 'the server itself refuses'
        }

        It 'Converts a zone to a file, its records kept' {
            $Zone = @(Read-PSGPODnsServerFileZone -Directory $Ldap | Where-Object Name -EQ 'oaduc-file.test')[0]
            $Converted = Convert-PSGPODnsServerZone -Directory $Ldap -Zone $Zone -ZoneFile 'oaduc-again.dns'
            @($Converted.Name, $Converted.ZoneFile, $Converted.IsDsIntegrated) | Should -Be @('oaduc-file.test', 'oaduc-again.dns', $false)
            if ($IsWindows) { (Get-DnsServerResourceRecord -ZoneName 'oaduc-file.test' -Name 'www' -RRType A).RecordData.IPv4Address.IPAddressToString | Should -Be '10.99.8.1' }
        }

        It 'Turns off the dynamic updates of a zone in a file' {
            @(Read-PSGPODnsServerFileZone -Directory $Ldap | Where-Object Name -EQ 'oaduc-file.test')[0].DynamicUpdate | Should -Be 'NonsecureAndSecure'
            Disable-PSGPODnsZoneUpdate -Directory $Ldap -Name 'oaduc-file.test'
            @(Read-PSGPODnsServerFileZone -Directory $Ldap | Where-Object Name -EQ 'oaduc-file.test')[0].DynamicUpdate | Should -Be 'None'
        }

        It 'Asks for a replication through ntdsapi.dll, and reads its error in words' -Skip:(-not $IsWindows) {
            $Answer = @(Invoke-PSGPOReplicaSync -Server $Server -Request @{ Partition = 'DC=oaduc,DC=test'; Source = [guid]::NewGuid(); Writable = $true })
            $Answer.Count | Should -Be 1
            Write-Host "ntdsapi says: $($Answer[0].Code) $($Answer[0].Message)"
            $Answer[0].Ok | Should -BeFalse -Because 'this server is no domain controller'
            $Answer[0].Code | Should -BeGreaterThan 0
            $Answer[0].Message | Should -Match "\($($Answer[0].Code)\)\.$"
        }
    }
}
