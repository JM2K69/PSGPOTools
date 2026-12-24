#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The objects of a container (GPOToolsObject.ps1, Get-PSGPOObject): users, groups, computers,
# contacts and other objects, read when the container is opened, one level, as the list of Active
# Directory Users and Computers shows them; the search entries turned into objects without a
# domain controller, the reading over LDAP mocked (PSGPOTools.Ldap.tests.ps1 reads a real one).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        # A search entry as Invoke-PSGPOLdapSearch gives it: strings, objectGUID and objectSid as bytes.
        function New-TestEntry {
            param([string]$Dn, [hashtable]$Attributes)
            $values = @{}
            foreach ($name in $Attributes.Keys) {
                # Assigned in each branch: an if that returns an array of one value unrolls it.
                if ($name -in 'objectGUID', 'objectSid') { $values[$name] = [object[]]@(, [byte[]]$Attributes[$name]) }
                else { $values[$name] = [string[]]@($Attributes[$name]) }
            }
            [pscustomobject]@{ DistinguishedName = $Dn; Attributes = $values }
        }
        $FileTime = { param([datetime]$Time) "$($Time.ToFileTimeUtc())" }
    }

    Describe 'Objects of a search entry' {
        It 'Reads a user: its account, its state and its times' {
            $Logon = [datetime]::new(2026, 11, 2, 8, 30, 0, [System.DateTimeKind]::Utc)
            $Guid = [guid]'7b3e1c2a-0f6d-4a4e-9c1d-2f8e5a6b7c8d'
            $Entry = New-TestEntry 'CN=Alice Martin,OU=Users,DC=corp,DC=contoso,DC=com' @{
                name = 'Alice Martin'; objectClass = @('top', 'person', 'organizationalPerson', 'user'); description = 'Accounting'
                objectGUID = $Guid.ToByteArray(); objectSid = [GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-5-21-1-2-3-1301')
                whenCreated = '20260105101500.0Z'; sAMAccountName = 'amartin'; userPrincipalName = 'amartin@corp.contoso.com'
                displayName = 'Alice Martin'; givenName = 'Alice'; sn = 'Martin'; mail = 'alice.martin@contoso.com'
                userAccountControl = "$(0x200 -bor 0x2 -bor 0x10000)"; lockoutTime = (& $FileTime $Logon); lastLogonTimestamp = (& $FileTime $Logon)
                pwdLastSet = '0'; accountExpires = '9223372036854775807'; primaryGroupID = '513'
                memberOf = @('CN=GL-Paris-Share-RW,OU=Groups,DC=corp,DC=contoso,DC=com', 'CN=Paris - All,OU=Groups,DC=corp,DC=contoso,DC=com')
            }
            $User = ConvertTo-PSGPODirectoryObject -Entry $Entry
            $User | Should -BeOfType ([GPOToolsUser])
            $User.ObjectClass | Should -Be 'user' -Because 'the most specific class is the last one'
            $User.ObjectGuid | Should -Be $Guid.ToString()
            $User.ObjectSid | Should -Be 'S-1-5-21-1-2-3-1301'
            $User.WhenCreated | Should -Be ([datetime]::new(2026, 1, 5, 10, 15, 0, [System.DateTimeKind]::Utc))
            $User.SamAccountName | Should -Be 'amartin'
            $User.Surname | Should -Be 'Martin'
            $User.IsDisabled | Should -BeTrue
            $User.PasswordNeverExpires | Should -BeTrue
            $User.LockoutTime | Should -Be $Logon
            $User.LastLogon | Should -Be $Logon
            $User.PasswordLastSet | Should -BeNullOrEmpty -Because '0: the password must be changed at the next logon'
            $User.AccountExpires | Should -BeNullOrEmpty -Because 'never'
            $User.PrimaryGroupId | Should -Be 513
            $User.MemberOf.Count | Should -Be 2
            $User.GetParentDistinguishedName() | Should -Be 'OU=Users,DC=corp,DC=contoso,DC=com'
        }

        It 'Reads a computer: a domain controller, a read-only one, a managed service account' {
            $Dc = ConvertTo-PSGPODirectoryObject -Entry (New-TestEntry 'CN=DC01,OU=Domain Controllers,DC=corp,DC=contoso,DC=com' @{
                    name = 'DC01'; objectClass = @('top', 'person', 'organizationalPerson', 'user', 'computer'); sAMAccountName = 'DC01$'
                    dNSHostName = 'dc01.corp.contoso.com'; operatingSystem = 'Windows Server 2025 Datacenter'; operatingSystemVersion = '10.0 (26100)'
                    userAccountControl = '532480'; primaryGroupID = '516' })
            $Dc | Should -BeOfType ([GPOToolsComputer])
            $Dc.IsDomainController | Should -BeTrue
            $Dc.IsReadOnlyDomainController | Should -BeFalse
            $Dc.IsDisabled | Should -BeFalse
            $Dc.DnsHostName | Should -Be 'dc01.corp.contoso.com'
            $Rodc = ConvertTo-PSGPODirectoryObject -Entry (New-TestEntry 'CN=RODC01,OU=Domain Controllers,DC=corp,DC=contoso,DC=com' @{
                    name = 'RODC01'; objectClass = @('top', 'person', 'organizationalPerson', 'user', 'computer'); userAccountControl = "$(0x1000 -bor 0x4000000)" })
            $Rodc.IsReadOnlyDomainController | Should -BeTrue
            $Gmsa = ConvertTo-PSGPODirectoryObject -Entry (New-TestEntry 'CN=gmsa-sql,CN=Managed Service Accounts,DC=corp,DC=contoso,DC=com' @{
                    name = 'gmsa-sql'; objectClass = @('top', 'person', 'organizationalPerson', 'user', 'computer', 'msDS-GroupManagedServiceAccount'); userAccountControl = '4096' })
            $Gmsa | Should -BeOfType ([GPOToolsComputer])
            $Gmsa.ObjectClass | Should -Be 'msDS-GroupManagedServiceAccount'
        }

        It 'Reads the scope and the type of a group: <Case>' -ForEach @(
            @{ Case = 'global security'; Value = '-2147483646'; Scope = 'Global'; Security = $true; Builtin = $false }
            @{ Case = 'domain local security'; Value = '-2147483644'; Scope = 'DomainLocal'; Security = $true; Builtin = $false }
            @{ Case = 'universal distribution'; Value = '8'; Scope = 'Universal'; Security = $false; Builtin = $false }
            @{ Case = 'builtin'; Value = '-2147483643'; Scope = 'DomainLocal'; Security = $true; Builtin = $true }
            @{ Case = 'written unsigned'; Value = '2147483650'; Scope = 'Global'; Security = $true; Builtin = $false }
        ) {
            $Group = ConvertTo-PSGPODirectoryObject -Entry (New-TestEntry 'CN=G,OU=Groups,DC=corp,DC=contoso,DC=com' @{ name = 'G'; objectClass = @('top', 'group'); groupType = $Value })
            $Group | Should -BeOfType ([GPOToolsGroup])
            "$($Group.Scope)" | Should -Be $Scope
            $Group.IsSecurity | Should -Be $Security
            $Group.IsBuiltin | Should -Be $Builtin
        }

        It 'Reads a contact, another object, and the name of an object from its DN when it has none' {
            $Contact = ConvertTo-PSGPODirectoryObject -Entry (New-TestEntry 'CN=Paul Lambert,OU=Users,DC=corp,DC=contoso,DC=com' @{
                    name = 'Paul Lambert'; objectClass = @('top', 'person', 'organizationalPerson', 'contact'); mail = 'paul.lambert@supplier.example' })
            $Contact | Should -BeOfType ([GPOToolsContact])
            $Contact.Mail | Should -Be 'paul.lambert@supplier.example'
            $Printer = ConvertTo-PSGPODirectoryObject -Entry (New-TestEntry 'CN=PRN01-Hall,OU=Paris,DC=corp,DC=contoso,DC=com' @{ objectClass = @('top', 'leaf', 'connectionPoint', 'printQueue'); showInAdvancedViewOnly = 'TRUE' })
            $Printer.GetType().Name | Should -Be 'GPOToolsObject'
            $Printer.ObjectClass | Should -Be 'printQueue'
            $Printer.Name | Should -Be 'PRN01-Hall'
            $Printer.IsAdvanced | Should -BeTrue
        }

        It 'Reads the times of the directory: 0 and never are no time' {
            ConvertFrom-PSGPOFileTime '0' | Should -BeNullOrEmpty
            ConvertFrom-PSGPOFileTime '9223372036854775807' | Should -BeNullOrEmpty
            ConvertFrom-PSGPOFileTime '' | Should -BeNullOrEmpty
            ConvertFrom-PSGPOFileTime 'not a time' | Should -BeNullOrEmpty
            $Time = [datetime]::new(2025, 11, 1, 0, 0, 0, [System.DateTimeKind]::Utc)
            ConvertFrom-PSGPOFileTime "$($Time.ToFileTimeUtc())" | Should -Be $Time
        }
    }

    Describe 'Objects of a container' {
        It 'Gives the objects of the sample, by name, not the containers the tree shows' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Objects = @(Get-PSGPOObject -Directory $Directory -Container 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com')
            @($Objects.Name) | Should -Be @('Alice Martin', 'Bob Durand', 'Claire Petit', 'Paul Lambert (supplier)')
            ($Objects | Where-Object Name -EQ 'Claire Petit').IsDisabled | Should -BeTrue
            ($Objects | Where-Object Name -EQ 'Bob Durand').LockoutTime | Should -Not -BeNullOrEmpty
            @(Get-PSGPOObject -Directory $Directory -Container 'OU=Sites,DC=corp,DC=contoso,DC=com') | Should -BeNullOrEmpty -Because 'Paris and Lyon are containers of the tree'
            $Users = @(Get-PSGPOObject -Directory $Directory -Container 'CN=Users,DC=corp,DC=contoso,DC=com')
            ($Users | Where-Object Name -EQ 'Domain Admins').ObjectSid | Should -Be 'S-1-5-21-1004336348-1177238915-682003330-512' -Because 'the SID of the domain and the rid'
            ($Users | Where-Object Name -EQ 'Domain Admins').Scope | Should -Be ([GPOToolsGroupScope]::Global)
            (Import-PSGPODirectory -Path $SamplePath).GetObjects('CN=Users,DC=corp,DC=contoso,DC=com', $false)[0].ObjectGuid | Should -Be ($Users[0].ObjectGuid) -Because 'the GUID of an object of the sample is the same at each import'
        }

        It 'Gives only the types asked, the objects of the containers piped, and those of the advanced view with -Advanced' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            @(Get-PSGPOObject -Directory $Directory -Container 'CN=Users,DC=corp,DC=contoso,DC=com' -Type Group).Name | Should -Be @('Domain Admins', 'Domain Computers', 'Domain Users', 'Enterprise Admins')
            $All = @($Directory.GetContainers() | Get-PSGPOObject -Directory $Directory)
            $All.Count | Should -Be 24
            @($All | Where-Object { $_ -is [GPOToolsComputer] -and $_.IsDomainController }).Name | Should -Be @('DC01', 'DC02')
            @($Directory.GetContainers() | Get-PSGPOObject -Directory $Directory -Type Contact, Other).Name | Should -Be @('Paul Lambert (supplier)')

            $Hidden = [GPOToolsObject]@{ Name = 'Hidden Printer'; DistinguishedName = 'CN=Hidden Printer,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'; ObjectClass = 'printQueue'; IsAdvanced = $true }
            $null = $Directory.AddObject($Hidden)
            @(Get-PSGPOObject -Directory $Directory -Container 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com') | Should -BeNullOrEmpty
            @(Get-PSGPOObject -Directory $Directory -Container 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Advanced).Name | Should -Be @('Hidden Printer')
            { $Directory.GetObjects('', $false) } | Should -Throw '*container is required*'
        }

        It 'Reads the objects of a container over LDAP: one level, paged, not the containers of the tree, GUID and SID as bytes' {
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Directory.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch {
                (New-TestEntry "CN=Zoe,$SearchBase" @{ name = 'Zoe'; objectClass = @('top', 'person', 'organizationalPerson', 'user') })
                (New-TestEntry "CN=Admins,$SearchBase" @{ name = 'Admins'; objectClass = @('top', 'group'); groupType = '-2147483646' })
            }
            $Objects = @(Get-PSGPOObject -Directory $Directory -Container 'OU=Paris,DC=corp,DC=contoso,DC=com')
            @($Objects.Name) | Should -Be @('Admins', 'Zoe') -Because 'by name'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter {
                $SearchBase -eq 'OU=Paris,DC=corp,DC=contoso,DC=com' -and $Scope -eq 'OneLevel' -and $Filter -like '*(!(objectClass=organizationalUnit))*(!(showInAdvancedViewOnly=TRUE))*' -and
                $BinaryAttribute -contains 'objectGUID' -and $BinaryAttribute -contains 'objectSid' -and $Attribute -contains 'userAccountControl'
            }
            $null = @(Get-PSGPOObject -Directory $Directory -Container 'OU=Paris,DC=corp,DC=contoso,DC=com' -Advanced)
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $Filter -notlike '*showInAdvancedViewOnly*' }
        }

        It 'Says in the technical log why the objects of a container cannot be read' {
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Directory.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch { throw 'The server is not operational.' }
            Mock Write-PSGPOLogEntry { }
            { Get-PSGPOObject -Directory $Directory -Container 'OU=Paris,DC=corp,DC=contoso,DC=com' } | Should -Throw '*not operational*'
            Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Level -eq 'Error' -and $Message -like 'The objects of OU=Paris,DC=corp,DC=contoso,DC=com cannot be read from dc1.corp.contoso.com.' }
        }

        It 'Builds the tree of the console without a window: the domain open, the containers by name, those of the advanced view on demand' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Root = New-PSGPOContainerTree -Directory $Directory
            $Root.Header | Should -Be 'corp.contoso.com'
            $Root.IsExpanded | Should -BeTrue
            $Root.IconData | Should -Be (Get-PSGPOIconData -Name 'globe')
            @($Root.Children.Header) | Should -Not -Contain 'System'
            ($Root.Children | Where-Object Header -EQ 'Builtin').Icon | Should -Be 'library'
            ($Root.Children | Where-Object Header -EQ 'Sites').Icon | Should -Be 'organization'
            ($Root.Children | Where-Object Header -EQ 'Users').Icon | Should -Be 'folder'
            (Find-PSGPOTreeNode -Root $Root -DistinguishedName 'ou=users,ou=paris,ou=sites,dc=corp,dc=contoso,dc=com').Parent.Header | Should -Be 'Paris' -Because 'a DN is found whatever its case'
            Find-PSGPOTreeNode -Root $Root -DistinguishedName 'CN=System,DC=corp,DC=contoso,DC=com' | Should -BeNullOrEmpty
            @((New-PSGPOContainerTree -Directory $Directory -Advanced).Children.Header) | Should -Contain 'System'
        }

        It 'Gives the rows of the list without a window: the containers first, the type of each as Active Directory Users and Computers names it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Paris = $Directory.FindContainer('OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com')
            $Groups = $Directory.GetObjects('OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com', $false)
            $Rows = @(New-PSGPOObjectRow -Container @($Paris.Children) -Object $Groups)
            @($Rows.Name) | Should -Be @('Groups', 'Users', 'Workstations', 'GG-Paris-Helpdesk', 'GL-Paris-Share-RW', 'Paris - All')
            @($Rows.IsContainer) | Should -Be @($true, $true, $true, $false, $false, $false)
            @($Rows.Type) | Should -Be @('Organizational unit', 'Organizational unit', 'Organizational unit', 'Security Group - Global', 'Security Group - Domain Local', 'Distribution Group - Universal')
            $Rows[3].Item | Should -BeOfType ([GPOToolsGroup])
            $System = $Directory.FindContainer('CN=System,DC=corp,DC=contoso,DC=com')
            @(New-PSGPOObjectRow -Container @($System)) | Should -BeNullOrEmpty -Because 'kept for the advanced view'
            @(New-PSGPOObjectRow -Container @($System) -Advanced).Type | Should -Be @('Container')
            Get-PSGPOObjectTypeText -Item $Directory.FindContainer('CN=Builtin,DC=corp,DC=contoso,DC=com') | Should -Be 'Builtin domain'
        }

        It 'Shows an object as its name, class and description' {
            $Text = [GPOToolsUser]@{ Name = 'Alice Martin'; ObjectClass = 'user'; Description = 'Accounting'; SamAccountName = 'amartin' } | Format-Table | Out-String
            $Text | Should -BeLike '*Name*ObjectClass*Description*Alice Martin*user*Accounting*'
            $Text | Should -Not -BeLike '*amartin*'
        }
    }

    Describe 'Search of the objects' {
        BeforeAll {
            $Directory = Import-PSGPODirectory -Path $SamplePath
        }

        It 'Finds the objects whose name, display name, given name, surname or account begins with the text, in the domain and below' {
            @(Find-PSGPOObject -Directory $Directory -Name 'martin').Name | Should -Be @('Alice Martin', 'Alice Martin (T0)') -Because 'the surname begins with it'
            @(Find-PSGPOObject -Directory $Directory -Name 'adm-t0').Name | Should -Be @('Alice Martin (T0)') -Because 'the account begins with it'
            @(Find-PSGPOObject -Directory $Directory -Name 'Alice Martin').Name | Should -Be @('Alice Martin', 'Alice Martin (T0)') -Because 'given name and surname together'
            @(Find-PSGPOObject -Directory $Directory -Name 'Martin Alice').Name | Should -Be @('Alice Martin', 'Alice Martin (T0)') -Because 'surname and given name together'
            @(Find-PSGPOObject -Directory $Directory -Name 'lice') | Should -BeNullOrEmpty -Because 'the beginning only'
            @(Find-PSGPOObject -Directory $Directory -Name 'PAR-').Name | Should -Be @('PAR-WS-001', 'PAR-WS-002')
        }

        It 'Finds only the types asked, in the container given and below it, every object of the types without a text' {
            @(Find-PSGPOObject -Directory $Directory -Name 'domain' -Type Group).Name | Should -Be @('Domain Admins', 'Domain Computers', 'Domain Users')
            @(Find-PSGPOObject -Directory $Directory -Name 'domain' -Type User) | Should -BeNullOrEmpty
            @(Find-PSGPOObject -Directory $Directory -SearchBase 'OU=Sites,DC=corp,DC=contoso,DC=com' -Name 'martin').Name | Should -Be @('Alice Martin') -Because 'Tier 0 is not below Sites'
            @(Find-PSGPOObject -Directory $Directory -SearchBase 'OU=Sites,DC=corp,DC=contoso,DC=com' -Type Computer).Name | Should -Be @('PAR-WS-001', 'PAR-WS-002')
            @(Find-PSGPOObject -Directory $Directory -Type Contact).Name | Should -Be @('Paul Lambert (supplier)')
            @(Find-PSGPOObject -Directory $Directory -First 0).Count | Should -Be 24
        }

        It 'Gives the first objects found only, and says so' {
            $Found = @(Find-PSGPOObject -Directory $Directory -First 3 -WarningVariable Said -WarningAction SilentlyContinue)
            $Found.Count | Should -Be 3
            "$Said" | Should -BeLike 'The first 3 objects found are given*'
            { $Directory.FindObjects('', 'x', @(), $false, 0) } | Should -Throw '*container to search is required*'
        }

        It 'Finds the objects of the advanced view with -Advanced only' {
            $Hidden = Import-PSGPODirectory -Path $SamplePath
            $null = $Hidden.AddObject([GPOToolsUser]@{ Name = 'svc-hidden'; SamAccountName = 'svc-hidden'; ObjectClass = 'user'; DistinguishedName = 'CN=svc-hidden,CN=Users,DC=corp,DC=contoso,DC=com'; IsAdvanced = $true })
            @(Find-PSGPOObject -Directory $Hidden -Name 'svc') | Should -BeNullOrEmpty
            @(Find-PSGPOObject -Directory $Hidden -Name 'svc' -Advanced).Name | Should -Be @('svc-hidden')
        }

        It 'Asks the domain controller by ambiguous name resolution: the types, the text escaped, not the advanced view' {
            Get-PSGPOSearchFilter -Text 'Alice (M)' -Type User | Should -Be '(&(&(objectClass=user)(!(objectClass=computer)))(anr=Alice \28M\29)(!(showInAdvancedViewOnly=TRUE)))'
            Get-PSGPOSearchFilter -Text ' x ' -Type Group, Contact | Should -Be '(&(|(objectClass=group)(objectClass=contact))(anr=x)(!(showInAdvancedViewOnly=TRUE)))'
            Get-PSGPOSearchFilter -Text '' -Advanced | Should -Be '(&(|(&(objectClass=user)(!(objectClass=computer)))(objectClass=group)(objectClass=computer)(objectClass=contact)))'
        }

        It 'Searches the subtree of the container on the domain controller, the first objects only' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch {
                (New-TestEntry 'CN=Zoe Martin,OU=Users,OU=Paris,DC=corp,DC=contoso,DC=com' @{ name = 'Zoe Martin'; objectClass = @('top', 'person', 'organizationalPerson', 'user') })
                (New-TestEntry 'CN=Alice Martin,OU=Users,OU=Lyon,DC=corp,DC=contoso,DC=com' @{ name = 'Alice Martin'; objectClass = @('top', 'person', 'organizationalPerson', 'user') })
            }
            @(Find-PSGPOObject -Directory $Ldap -Name 'martin' -SearchBase 'OU=Sites,DC=corp,DC=contoso,DC=com' -Type User -First 50).Name | Should -Be @('Alice Martin', 'Zoe Martin') -Because 'by name'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter {
                $SearchBase -eq 'OU=Sites,DC=corp,DC=contoso,DC=com' -and $Scope -eq 'Subtree' -and $Filter -like '*(anr=martin)*' -and $Filter -like '*(objectClass=user)*' -and $First -eq 50 -and $BinaryAttribute -contains 'objectSid'
            }
        }

        It 'Names the folder of an object from its DN' {
            Get-PSGPOObjectFolder -DistinguishedName 'CN=Alice Martin,OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -DomainName 'corp.contoso.com' | Should -Be 'corp.contoso.com/Sites/Paris/Users'
            Get-PSGPOObjectFolder -DistinguishedName 'CN=Domain\, Admins,DC=corp,DC=contoso,DC=com' -DomainName 'corp.contoso.com' | Should -Be 'corp.contoso.com'
            Get-PSGPOObjectFolder -DistinguishedName 'CN=x,OU=A\,B,DC=corp,DC=contoso,DC=com' -DomainName 'corp.contoso.com' | Should -Be 'corp.contoso.com/A,B'
        }
    }
}
