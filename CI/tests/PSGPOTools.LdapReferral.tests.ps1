#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# A domain controller that does not make a change itself (a read-only one, one without the role the
# change needs) refers to another one, and .NET returns that answer as it returns a success
# (PSGPOLdapChange.ps1). Every change of the GPOs and of the directory is sent twice to a domain
# controller made for the tests (Fixtures/LdapServer.ps1): it makes it, then it refers it, with
# the answers of System.DirectoryServices.Protocols itself. Nothing here needs a domain.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'LdapServer.ps1')
        Add-Type -AssemblyName System.DirectoryServices.Protocols

        # The answer of .NET to a request: its constructors are not public.
        function New-TestLdapAnswer {
            param([object]$Request, [string]$Code, [uri[]]$Referral = @())
            $Type = [System.DirectoryServices.Protocols.DirectoryResponse].Assembly.GetType(($Request.GetType().FullName -replace 'Request$', 'Response'))
            $Arguments = [object[]]::new(5)
            $Arguments[0] = "$($Request.DistinguishedName)"
            $Arguments[1] = [System.DirectoryServices.Protocols.DirectoryControl[]]@()
            $Arguments[2] = [System.DirectoryServices.Protocols.ResultCode]$Code
            $Arguments[3] = ''
            $Arguments[4] = $Referral
            $Type.GetConstructors('NonPublic, Instance')[0].Invoke($Arguments)
        }
        # A connection to the server of the test, which refers its changes to dc2 from the one
        # numbered $script:ReferFrom on (0: none, it makes them all).
        function New-TestReferringConnection {
            $Connection = [pscustomobject]@{}
            $Connection | Add-Member -MemberType ScriptMethod -Name Dispose -Value { }
            $Connection | Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                param($Request, $Timeout)
                if ($Request -is [System.DirectoryServices.Protocols.SearchRequest]) { return Invoke-TestLdapRequest -Server $script:Server -Request $Request }
                $script:Sent.Add("$($Request.GetType().Name -replace 'Request$') $($Request.DistinguishedName)")
                if ($script:ReferFrom -and $script:Sent.Count -ge $script:ReferFrom) { return New-TestLdapAnswer -Request $Request -Code 'Referral' -Referral "ldap://dc2.corp.contoso.com/$($Request.DistinguishedName)" }
                $null = Invoke-TestLdapRequest -Server $script:Server -Request $Request
                New-TestLdapAnswer -Request $Request -Code 'Success'
            }
            $Connection
        }
        function ConvertTo-TestSecureString {
            param([string]$Text)
            $Secure = [securestring]::new()
            foreach ($Character in $Text.ToCharArray()) { $Secure.AppendChar($Character) }
            $Secure
        }
    }

    Describe 'Send-PSGPOLdapChange' {
        BeforeAll {
            $Changes = @(
                [System.DirectoryServices.Protocols.AddRequest]::new('CN=Test', 'container')
                [System.DirectoryServices.Protocols.ModifyRequest]::new('CN=Test', 'Replace', 'description', 'a')
                [System.DirectoryServices.Protocols.ModifyDNRequest]::new('CN=Test', 'DC=contoso,DC=com', 'CN=Other')
                [System.DirectoryServices.Protocols.DeleteRequest]::new('CN=Test')
            )
            # Answers what $Answer gives, with the arguments of each call in $script:Calls.
            function New-TestAnsweringConnection {
                param([scriptblock]$Answer)
                $script:Calls = [System.Collections.Generic.List[object[]]]::new()
                $script:Answer = $Answer
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name SendRequest -Value { $script:Calls.Add([object[]]$args); & $script:Answer $args[0] } -PassThru
            }
        }

        It 'Takes a success, and an answer without a result, for a change made' {
            foreach ($Request in $Changes) {
                Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { New-TestLdapAnswer -Request $args[0] -Code 'Success' }) -Request $Request | Should -BeNullOrEmpty
                Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { }) -Request $Request | Should -BeNullOrEmpty
                $script:Calls.Count | Should -Be 1
            }
        }

        It 'Is an error for a referral (<_>), of any change' -ForEach 'Referral', 'ReferralV2' {
            $script:Code = $_
            foreach ($Request in $Changes) {
                { Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { New-TestLdapAnswer -Request $args[0] -Code $script:Code -Referral 'ldap://dc2.contoso.com/CN=Test', 'ldap://dc3.contoso.com/CN=Test', 'ldap://dc2.contoso.com/CN=Test' }) -Request $Request } |
                    Should -Throw 'CN=Test is not changed: this domain controller does not write it, and names another one (dc2.contoso.com, dc3.contoso.com).'
            }
        }

        It 'Is an error for a referral that names no domain controller, or of the rootDSE' {
            $Unnamed = 'is not changed: this domain controller does not write it, and refers to another one without naming it.'
            { Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { New-TestLdapAnswer -Request $args[0] -Code 'Referral' }) -Request $Changes[0] } | Should -Throw "CN=Test $Unnamed"
            { Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { New-TestLdapAnswer -Request $args[0] -Code 'Referral' -Referral 'ldap:///CN=Test' }) -Request $Changes[0] } | Should -Throw "CN=Test $Unnamed"
            { Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { New-TestLdapAnswer -Request $args[0] -Code 'Referral' }) -Request ([System.DirectoryServices.Protocols.ModifyRequest]::new('', 'Replace', 'schemaUpdateNow', '1')) } | Should -Throw "rootDSE $Unnamed"
        }

        It 'Leaves the other errors of the domain controller to the caller, with their answer' {
            $Connection = New-TestAnsweringConnection { throw [System.DirectoryServices.Protocols.DirectoryOperationException]::new((New-TestLdapAnswer -Request $args[0] -Code 'InsufficientAccessRights'), 'refused') }
            $Failure = try { Send-PSGPOLdapChange -Connection $Connection -Request $Changes[1] } catch { $_.Exception.GetBaseException() }
            $Failure | Should -BeOfType ([System.DirectoryServices.Protocols.DirectoryOperationException])
            "$($Failure.Response.ResultCode)" | Should -Be 'InsufficientAccessRights'
        }

        It 'Gives a timeout to the connection when there is one' {
            Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { }) -Request $Changes[3]
            $script:Calls[0].Count | Should -Be 1
            Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { }) -Request $Changes[3] -Timeout ([timespan]::FromMinutes(10))
            $script:Calls[0].Count | Should -Be 2
            $script:Calls[0][1] | Should -Be ([timespan]::FromMinutes(10))
        }

        It 'Says it in the language of the interface' {
            try {
                $null = Set-PSGPOLanguage -Language 'fr-FR'
                { Send-PSGPOLdapChange -Connection (New-TestAnsweringConnection { New-TestLdapAnswer -Request $args[0] -Code 'Referral' -Referral 'ldap://dc2.contoso.com/' }) -Request $Changes[0] } | Should -Throw "CN=Test n'est pas modifié*en désigne un autre (dc2.contoso.com)*"
            } finally { $null = Set-PSGPOLanguage -Language '' }
        }
    }

    Describe 'The requests of the module' {
        It 'Sends every change with Send-PSGPOLdapChange: the others who send a request read' {
            $Readers = @(
                'Invoke-PSGPOLdapSearch', 'Get-PSGPOLdapAccount', 'Invoke-PSGPOLdapBinarySearch', 'Get-PSGPODomainPasswordAccount', 'Get-PSGPODomainSecurityDescriptor', 'Resolve-PSGPODomainSid', 'Read-PSGPODomainSecurityFiltering'
                # The SID of the group it made, once Send-PSGPOLdapChange has sent it
                'New-PSGPODomainGroup'
                'Read-PSGPOLdapChildDescriptor', 'Read-PSGPOActiveDirectoryPage', 'Read-PSGPOActiveDirectoryRange'
            )
            $Senders = foreach ($Folder in @('Code')) {
                foreach ($File in Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot '..' '..' $Folder) -Filter '*.ps1' -Recurse) {
                    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
                    foreach ($Call in $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and "$($Node.Member)" -in 'SendRequest', 'BeginSendRequest' }, $true)) {
                        $Parent = $Call.Parent
                        while ($Parent -and $Parent -isnot [System.Management.Automation.Language.FunctionDefinitionAst]) { $Parent = $Parent.Parent }
                        if ($Parent) { $Parent.Name } else { $File.Name }
                    }
                }
            }
            @($Senders | Select-Object -Unique | Where-Object { $_ -notin $Readers }) | Should -Be @('Send-PSGPOLdapChange') -Because 'a change sent another way takes a referral for a success'
            @($Readers | Where-Object { $_ -notin $Senders }) | Should -BeNullOrEmpty
        }
    }

    Describe 'The changes of the module' {
        BeforeDiscovery {
            # Name: the change; Change: how it is made, and what it writes to the audit log; From: the
            # request that is referred, when it is not the first one; Audit: the entries of the audit
            # log once it is made (1 by default; 0 for a part of a change, which its caller writes).
            $Changes = @(
                # The accounts, the groups and the objects
                @{ Name = 'an account disabled'; Change = { Write-PSGPOLdapAccountEnabled -Directory $Directory -Account $Alice -Enabled $false } }
                @{ Name = 'a password reset'; Change = { Write-PSGPOLdapAccountPassword -Directory $Directory -Account $Alice -Password $Password } }
                @{ Name = 'a password changed by its account'; Change = { Set-ADAccountPassword -Identity amartin -OldPassword $Password -NewPassword $Password -ErrorAction Stop } }
                @{ Name = 'a member added to a group'; Change = { Set-PSGPOLdapGroupMember -Directory $Directory -Group $Staff -Member $Bob -Change Add } }
                @{ Name = 'a member removed from a group'; Change = { Set-PSGPOLdapGroupMember -Directory $Directory -Group $Staff -Member $Alice -Change Remove } }
                @{ Name = 'the attributes of an object'; Change = { Set-PSGPOLdapAttribute -Directory $Directory -Item $Alice -Replace @{ department = 'HR' } } }
                @{ Name = 'an object renamed'; Change = { Move-PSGPOLdapObject -Directory $Directory -Item $Alice -NewDistinguishedName "CN=Alice Durand,$Paris" -Action RenameObject } }
                @{ Name = 'an object deleted'; Change = { Remove-PSGPOLdapObject -Directory $Directory -Item $Alice } }
                @{ Name = 'an object protected from accidental deletion'; Change = { Set-PSGPOLdapDeletionProtection -Directory $Directory -Item $Alice -Protected $true } }
                @{ Name = 'a new contact'; Change = { New-PSGPOLdapObject -Directory $Directory -Object ([GPOToolsContact]@{ Name = 'New'; ObjectClass = 'contact'; DistinguishedName = "CN=New,$Paris" }) } }
                @{ Name = 'a new user'; From = 2; Change = { New-PSGPOLdapObject -Directory $Directory -Object ([GPOToolsUser]@{ Name = 'New'; ObjectClass = 'user'; SamAccountName = 'new'; DistinguishedName = "CN=New,$Paris" }) -Password $Password } }
                @{ Name = 'a new organizational unit'; Change = { New-PSGPOLdapOrganizationalUnit -Directory $Directory -DistinguishedName "OU=New,$Paris" -Name 'New' } }
                @{ Name = 'an entry of the configuration'; Change = { $Directory.ChangeEntries('SetEntry', "CN=Paris,CN=Sites,$Configuration", 'site', 'Paris', [hashtable[]]@(New-PSGPOEntryChange -Kind Modify -DistinguishedName "CN=Paris,CN=Sites,$Configuration" -Replace @{ location = 'Paris' }), @{}) } }
                # Their permissions
                @{ Name = 'a permission added'; Change = { Set-PSGPOLdapPermission -Directory $Directory -Item $Alice -Ace ([GPOToolsAce]::new([GPOToolsAce]::AccessAllowed, 0, 0x20094, 'S-1-5-32-545', [guid]::Empty)) -Change Add } }
                @{ Name = 'another owner'; Change = { Set-PSGPOLdapOwner -Directory $Directory -Item $Alice -Sid 'S-1-5-32-548' } }
                @{ Name = 'the inheritance of the permissions disabled'; Change = { Set-PSGPOLdapInheritance -Directory $Directory -Item $Alice -Enabled $false } }
                # The fine-grained password policies
                @{ Name = 'a new password policy'; Change = { $Policies.SaveNewPolicy($NewPolicy) } }
                @{ Name = 'the settings of a password policy'; Change = { $Edited.MinPasswordLength = 20; $Policies.SavePolicy($Policy, $Edited) } }
                @{ Name = 'a password policy renamed'; Change = { $Edited.Name = 'Renamed'; $Policies.SavePolicy($Policy, $Edited) } }
                @{ Name = 'a password policy deleted'; Change = { $Policies.SaveRemovedPolicy($Policy) } }
                # The DNS
                @{ Name = 'a new DNS zone'; Change = { Set-PSGPOLdapDnsZone -Directory $Directory -Zone ([GPOToolsDnsZone]@{ Name = 'new.contoso.com'; Partition = 'Domain'; Kind = 'Forward' }) -Change New -PrimaryServer 'dc1.corp.contoso.com' } }
                @{ Name = 'the node of a new DNS zone'; From = 2; Change = { Set-PSGPOLdapDnsZone -Directory $Directory -Zone ([GPOToolsDnsZone]@{ Name = 'new.contoso.com'; Partition = 'Domain'; Kind = 'Forward' }) -Change New -PrimaryServer 'dc1.corp.contoso.com' } }
                @{ Name = 'the settings of a DNS zone'; Change = { Set-PSGPOLdapDnsZone -Directory $Directory -Zone $Zone -Change Set -Setting @{ DynamicUpdate = 'Secure' } } }
                @{ Name = 'a DNS zone deleted'; Change = { Set-PSGPOLdapDnsZone -Directory $Directory -Zone $Zone -Change Remove } }
                @{ Name = 'the serial of a DNS zone'; Change = { Set-PSGPOLdapDnsRecord -Directory $Directory -Zone $Zone -New (New-PSGPODnsRecordObject -Zone $Zone -Name 'new' -Type A -Data '10.0.0.2') } }
                @{ Name = 'a new DNS name'; From = 2; Change = { Set-PSGPOLdapDnsRecord -Directory $Directory -Zone $Zone -New (New-PSGPODnsRecordObject -Zone $Zone -Name 'new' -Type A -Data '10.0.0.2') } }
                @{ Name = 'another record of a DNS name'; From = 2; Change = { Set-PSGPOLdapDnsRecord -Directory $Directory -Zone $Zone -New (New-PSGPODnsRecordObject -Zone $Zone -Name 'www' -Type A -Data '10.0.0.2') } }
                @{ Name = 'the last record of a DNS name deleted'; From = 2; Change = { Set-PSGPOLdapDnsRecord -Directory $Directory -Zone $Zone -Old (New-PSGPODnsRecordObject -Zone $Zone -Name 'www' -Type A -Data '10.0.0.1') } }
                # A DNS zone moved to another partition: its parts
                @{ Name = 'a DNS object copied'; Audit = 0; Change = { New-PSGPODnsObjectCopy -Connection $Connection -Entry $Node -DistinguishedName "DC=copy,$CopyDn" -ObjectClass dnsNode -State @{ KeepOwner = $true } } }
                @{ Name = 'a DNS zone copied: a node changed'; Audit = 0; Change = { $null = Update-PSGPODnsZoneCopy -Connection $Connection -Source $Zone.DistinguishedName -Target $CopyDn -State @{ KeepOwner = $true } } }
                @{ Name = 'a DNS zone copied: a node that is gone'; Audit = 0; From = 3; Change = { $null = Update-PSGPODnsZoneCopy -Connection $Connection -Source $Zone.DistinguishedName -Target $CopyDn -State @{ KeepOwner = $true } } }
                @{ Name = 'a DNS zone renamed'; Audit = 0; Change = { Rename-PSGPOLdapZone -Connection $Connection -DistinguishedName $CopyDn -NewDistinguishedName ($CopyDn -replace '^DC=copy', 'DC=renamed') } }
                @{ Name = 'a DNS zone and all it holds deleted'; Audit = 0; Change = { Remove-PSGPOLdapTree -Connection $Connection -DistinguishedName $CopyDn } }
                @{ Name = 'the DNS servers told of a zone'; Audit = 0; Change = { Update-PSGPODnsZoneStamp -Connection $Connection -DistinguishedName $Zone.DistinguishedName } }
                @{ Name = 'the DNS servers told of a zone without properties'; Audit = 0; Change = { Update-PSGPODnsZoneStamp -Connection $Connection -DistinguishedName $CopyDn } }
                @{ Name = 'the DNS servers told of a zone without properties, put back'; Audit = 0; From = 2; Change = { Update-PSGPODnsZoneStamp -Connection $Connection -DistinguishedName $CopyDn } }
                # The DHCP servers and the replication
                @{ Name = 'the first DHCP server authorized'; Change = { Set-PSGPODhcpAuthorization -Directory $Directory -DnsName 'dhcp1.contoso.com' -IPAddress '10.0.0.5' } }
                @{ Name = 'a DHCP server authorized'; From = 2; Change = { Set-PSGPODhcpAuthorization -Directory $Directory -DnsName 'dhcp1.contoso.com' -IPAddress '10.0.0.5' } }
                @{ Name = 'a DHCP server no longer authorized'; Change = { Set-PSGPODhcpAuthorization -Directory $Directory -DnsName 'old.contoso.com' -IPAddress '10.0.0.6' -Remove } }
                @{ Name = 'an address of a DHCP server no longer authorized'; Change = { Set-PSGPODhcpAuthorization -Directory $Directory -DnsName 'two.contoso.com' -IPAddress '10.0.0.7' -Remove } }
                @{ Name = 'an object replicated'; Said = '*rootDSE is not changed*dc2.corp.contoso.com*'; Change = {
                        $Directory.ServerType = 'Active Directory'
                        Sync-PSGPOLdapObject -Directory $Directory -Destination ([GPOToolsReplicationServer]@{ Name = 'DC1' }) -Source ([GPOToolsReplicationServer]@{ Name = 'DC2'; NtdsSettingsDistinguishedName = "CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,CN=Sites,$Configuration" }) -DistinguishedName $Alice.DistinguishedName
                    }
                }
                # The GPOs
                @{ Name = 'the status of a GPO'; Change = { $Gpos.SaveGpoStatus($Gpo, 1) } }
                @{ Name = 'a GPO renamed'; Change = { $Gpos.SaveRenamedGpo($Gpo, 'Printers 2') } }
                @{ Name = 'a file of a GPO'; Change = { $Gpos.SaveGpoFiles($Gpo, [ordered]@{ 'Machine\Registry.pol' = [byte[]]@(1, 2) }, 'Machine', [string[]]@('{35378EAC-683F-11D2-A89A-00C04FBBCFA2}'), '{D02B1F72-3407-48AE-BA88-E8213C6761F1}') } }
                @{ Name = 'a GPO restored'; Change = { $Gpos.SaveRestoredGpo($Gpo, [ordered]@{ 'Machine\Registry.pol' = [byte[]]@(1, 2) }, 0, '', '') } }
                @{ Name = 'the permissions of a GPO'; Change = { $null = $Gpos.SaveGpoPermissions($Gpo, 'Filtering', 'S-1-5-11', 'Apply') } }
                @{ Name = 'the owner and the permissions of a GPO'; Audit = 0; Change = { Set-PSGPODomainOwnerAndDacl -Connection $Connection -DistinguishedName $Gpo.DistinguishedName -Descriptor (Get-PSGPODomainSecurityDescriptor -Connection $Connection -DistinguishedName $Gpo.DistinguishedName) } }
                @{ Name = 'the folder of a GPO put back'; Audit = 0; Change = { $script:Server.Entries[$Gpo.DistinguishedName]['gPCFileSysPath'] = [object[]]@('\\other\share'); Reset-PSGPODomainFileSysPath -Directory $Gpos -Gpo $Gpo -Confirm:$false 3>$null } }
                @{ Name = 'the container of a GPO deleted'; Change = { Remove-PSGPOGpoContainer -Directory $Gpos -Gpo $Gpo } }
                @{ Name = 'a group of the filtering of a GPO'; Audit = 0; Change = { New-PSGPODomainGroup -Directory $Gpos -Name 'GPO-Printers' -Container $Paris } }
                @{ Name = 'a GPO linked'; Change = { $Gpos.SaveNewLink($Gpos.Domain, [GPOToolsGpoLink]@{ Gpo = $Gpo; GpoDistinguishedName = $Gpo.DistinguishedName }) } }
                @{ Name = 'a link of a GPO disabled'; Change = { $Gpos.SaveLink($Som, $Som.Links[0], $false, $null, 0) } }
                @{ Name = 'a link of a GPO deleted'; Change = { $Gpos.SaveRemovedLink($Som, $Som.Links[0]) } }
                @{ Name = 'the inheritance of the GPOs blocked'; Change = { $Gpos.SaveBlockInheritance($Som, $true) } }
                # The WMI filters
                @{ Name = 'the WMI filter of a GPO'; Change = { $Gpos.SaveWmiFilter($Gpo, $Filter) } }
                @{ Name = 'a new WMI filter'; Change = { $New = Copy-TestWmiFilter $Filter; $New.Id = [guid]::NewGuid(); $New.Name = 'New'; $New.DistinguishedName = "CN={$("$($New.Id)".ToUpperInvariant())},$Filters"; $Gpos.SaveNewWmiFilter($New) } }
                @{ Name = 'a WMI filter changed'; Change = { $New = Copy-TestWmiFilter $Filter; $New.Name = 'Servers 2'; $Gpos.SaveEditedWmiFilter($Filter, $New) } }
                @{ Name = 'a WMI filter deleted'; Change = { $Gpos.SaveRemovedWmiFilter($Filter) } }
            )
            foreach ($Each in $Changes) { foreach ($Default in @{ From = 1; Audit = 1; Said = '*is not changed: this domain controller does not write it, and names another one (dc2.corp.contoso.com)*' }.GetEnumerator()) { if (-not $Each.ContainsKey($Default.Key)) { $Each[$Default.Key] = $Default.Value } } }
        }

        BeforeAll {
            $Password = ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'
            function Copy-TestWmiFilter {
                param([GPOToolsWmiFilter]$Filter)
                [GPOToolsWmiFilter]@{ Id = $Filter.Id; Name = $Filter.Name; Description = $Filter.Description; DistinguishedName = $Filter.DistinguishedName; Queries = $Filter.Queries; Author = 'admin'; CreationDate = [GPOToolsWmiFilter]::GetDate(); ChangeDate = [GPOToolsWmiFilter]::GetDate() }
            }
            Mock Get-PSGPODirectory { $Directory }
            Mock New-PSGPODirectoryConnection { New-TestReferringConnection }
            Mock Write-PSGPOAuditEntry { $script:Audited.Add($Action) }
            Mock Write-PSGPOLogEntry { }
            Mock Use-PSGPODomainConfiguration { }
            # The folder of the GPO in SYSVOL
            Mock Read-PSGPOSysvolFile { if ($Path -eq 'GPT.INI') { [System.Text.Encoding]::ASCII.GetBytes("[General]`r`nVersion=1`r`n") } }
            Mock Read-PSGPOSysvolFolder { [ordered]@{ 'GPT.INI' = [System.Text.Encoding]::ASCII.GetBytes("[General]`r`nVersion=1`r`n") } }
            Mock Write-PSGPOSysvolFile { $script:Files[$Path] = $Bytes }
            Mock Remove-PSGPOSysvolFile { $script:Files.Remove($Path) }
            Mock Remove-PSGPOSysvolTree { $script:Files.Clear() }
            Mock Set-PSGPOGpoFolderAcl { }
        }

        BeforeEach {
            $script:ReferFrom = 0
            $script:Sent = [System.Collections.Generic.List[string]]::new()
            $script:Audited = [System.Collections.Generic.List[string]]::new()
            $script:Files = @{}
            $script:Server = New-TestLdapServer
            Add-TestLdapForest $script:Server
            $Domain = $script:Server.Domain
            $Configuration = $script:Server.Configuration
            $Paris = "OU=Paris,OU=Sites,$Domain"
            $Filters = "CN=SOM,CN=WMIPolicy,CN=System,$Domain"
            $Id = [guid]'8f4c1b2e-3d5a-4c7b-9e61-0a2b3c4d5e21'
            $GpoDn = "CN={$("$Id".ToUpperInvariant())},CN=Policies,CN=System,$Domain"
            $FilterDn = "CN={$("$Id".ToUpperInvariant())},$Filters"
            $DhcpDn = "CN=NetServices,CN=Services,$Configuration"
            foreach ($Dn in "CN=Policies,CN=System,$Domain", "CN=WMIPolicy,CN=System,$Domain", $Filters, $DhcpDn, "CN=MicrosoftDNS,DC=DomainDnsZones,$Domain") { Add-TestLdapEntry $script:Server $Dn @{ objectClass = 'container' } }
            Add-TestLdapEntry $script:Server $GpoDn @{ objectClass = 'groupPolicyContainer'; displayName = 'Printers'; versionNumber = '1'; flags = '0' }
            Add-TestLdapEntry $script:Server $FilterDn @{ objectClass = 'msWMI-Som'; 'msWMI-Name' = 'Servers'; 'msWMI-Parm2' = ConvertTo-PSGPOWmiQueryText -Query @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_OperatingSystem' }) }
            $script:Server.Entries["OU=Sites,$Domain"]['gPLink'] = [object[]]@("[LDAP://$GpoDn;0]")
            Add-TestLdapEntry $script:Server "CN=old.contoso.com,$DhcpDn" @{ objectClass = 'dHCPClass'; dhcpServers = (ConvertTo-PSGPODhcpServerValue -DnsName 'old.contoso.com' -IPAddress '10.0.0.6') }
            Add-TestLdapEntry $script:Server "CN=two.contoso.com,$DhcpDn" @{ objectClass = 'dHCPClass'; dhcpServers = @((ConvertTo-PSGPODhcpServerValue -DnsName 'two.contoso.com' -IPAddress '10.0.0.7'), (ConvertTo-PSGPODhcpServerValue -DnsName 'two.contoso.com' -IPAddress '10.0.0.8')) }

            $Connection = New-TestReferringConnection
            $Directory = Get-TestLdapDirectory $script:Server
            $Alice = $Directory.FindAccount('amartin')
            $Bob = $Directory.FindAccount('bdurand')
            $Staff = $Directory.FindObject('Staff')
            $Policies = [GPOToolsLdapPasswordPolicyStore]::new($Directory)
            $Policies.Refresh()
            $Policy = $Policies.Policies[0]
            $Edited = $Policy.Clone()
            $NewPolicy = $Policy.Clone(); $NewPolicy.Name = 'New'; $NewPolicy.DistinguishedName = $Policy.DistinguishedName -replace '^CN=Admins', 'CN=New'

            # A DNS zone with www, and a copy of it: www with another address, old which the zone no longer has
            $Zone = Set-PSGPOLdapDnsZone -Directory $Directory -Zone ([GPOToolsDnsZone]@{ Name = 'lab.contoso.com'; Partition = 'Domain'; Kind = 'Forward' }) -Change New -PrimaryServer 'dc1.corp.contoso.com'
            $null = Set-PSGPOLdapDnsRecord -Directory $Directory -Zone $Zone -New (New-PSGPODnsRecordObject -Zone $Zone -Name 'www' -Type A -Data '10.0.0.1')
            $CopyDn = "DC=copy,CN=MicrosoftDNS,DC=DomainDnsZones,$Domain"
            Add-TestLdapEntry $script:Server $CopyDn @{ objectClass = 'dnsZone' }
            foreach ($Label in 'www', 'old') { Add-TestLdapEntry $script:Server "DC=$Label,$CopyDn" @{ objectClass = 'dnsNode'; dnsRecord = (ConvertTo-PSGPODnsRecordValue -Record (New-PSGPODnsRecordObject -Zone $Zone -Name $Label -Type A -Data '10.0.0.9')) } }
            $Node = @(Invoke-PSGPOLdapBinarySearch -Connection $Connection -SearchBase "DC=www,$($Zone.DistinguishedName)" -Scope Base -Attribute '*', 'nTSecurityDescriptor' -SecurityMasks 'Owner,Group,Dacl')[0]

            $Gpos = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Samba AD')
            $Gpo = $Gpos.AddExistingGpo([GPOToolsGpo]@{ DisplayName = 'Printers'; Id = $Id; DistinguishedName = $GpoDn; Version = 1 })
            $Som = $Gpos.AddOrganizationalUnit($Gpos.Domain, 'Sites')
            $Gpos.SetLinks($Som, "[LDAP://$GpoDn;0]")
            $Filter = [GPOToolsWmiFilter]@{ Id = $Id; Name = 'Servers'; DistinguishedName = $FilterDn; Queries = @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_OperatingSystem' }) }

            $script:Sent.Clear()
            $script:Audited.Clear()
        }

        It 'Made: <Name>' -ForEach $Changes {
            { & $Change } | Should -Not -Throw
            $script:Sent.Count | Should -BeGreaterOrEqual $From
            $script:Audited.Count | Should -Be $Audit
        }

        It 'Referred, an error and nothing in the audit log: <Name>' -ForEach $Changes {
            $script:ReferFrom = $From
            { & $Change } | Should -Throw $Said
            $script:Sent.Count | Should -BeGreaterOrEqual $From
            $script:Audited | Should -BeNullOrEmpty
        }
    }
}
