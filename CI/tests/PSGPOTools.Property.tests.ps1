#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The properties of an object (PSGPOProperty.ps1, Get-PSGPOObjectProperty): its attributes read
# when they are asked for, turned into the pages Active Directory Users and Computers shows for its
# kind; the pages built without a domain controller, the sample read in memory, the reading over
# LDAP mocked (PSGPOTools.Ldap.tests.ps1 reads a real one).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        # The attributes of an object as a domain controller gives them: the values of each name.
        function New-TestAttribute {
            param([hashtable]$Values)
            $attributes = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
            foreach ($name in $Values.Keys) { $attributes[$name] = [object[]]@($Values[$name]) }
            $attributes
        }
        # A field of a page of the pages given.
        function Get-TestField {
            param([object[]]$Pages, [string]$Page, [string]$Label)
            @(@($Pages | Where-Object Name -EQ $Page)[0].Fields | Where-Object Label -EQ $Label)[0]
        }
        function Get-TestPage {
            param([object[]]$Pages, [string]$Page)
            @($Pages | Where-Object Name -EQ $Page)[0]
        }
        # A search entry as Invoke-PSGPOLdapSearch gives it.
        function New-TestEntry {
            param([string]$Dn, [hashtable]$Attributes)
            [pscustomobject]@{ DistinguishedName = $Dn; Attributes = $Attributes }
        }
        $Domain = 'DC=corp,DC=contoso,DC=com'
        $Time = { param([string]$Text) ([datetime]::ParseExact($Text, 'yyyy-MM-dd HH:mm:ss', [cultureinfo]::InvariantCulture, 'AssumeUniversal,AdjustToUniversal')).ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss', [cultureinfo]::InvariantCulture) }
    }
    Describe 'Pages of the properties' {
        AfterEach { $null = Set-PSGPOLanguage -Language 'en-US' }

        It 'Shows a user as Active Directory Users and Computers: its pages, its account, its organization, its groups' {
            $Attributes = New-TestAttribute @{
                objectClass = @('top', 'person', 'organizationalPerson', 'user'); name = 'Zoe Martin'; distinguishedName = "CN=Zoe Martin,OU=Users,OU=Paris,$Domain"
                givenName = 'Zoe'; sn = 'Martin'; displayName = 'Zoe Martin'; mail = 'zoe.martin@contoso.com'; telephoneNumber = '+33 1 23 45 67 89'
                l = 'Paris'; co = 'France'; sAMAccountName = 'zmartin'; userPrincipalName = 'zmartin@corp.contoso.com'
                # Normal account, disabled, password never expires, not delegated
                userAccountControl = "$(0x200 -bor 0x2 -bor 0x10000 -bor 0x100000)"; 'msDS-User-Account-Control-Computed' = '16'; pwdLastSet = '0'
                accountExpires = '9223372036854775807'; whenCreated = '20250102030405.0Z'; whenChanged = '20250203040506.0Z'; uSNCreated = '12345'; uSNChanged = '23456'
                profilePath = '\\fs\profiles\zmartin'; homeDrive = 'H:'; mobile = '+33 6 00 00 00 00'; title = 'Accountant'; department = 'Finance'
                manager = "CN=Alice Martin,OU=Users,OU=Paris,$Domain"; directReports = @("CN=Paul Durand,OU=Users,OU=Lyon,$Domain")
                memberOf = @("CN=Paris - All,OU=Groups,OU=Paris,$Domain", "CN=GL-Paris-Share-RW,OU=Groups,OU=Paris,$Domain")
                canonicalName = 'corp.contoso.com/Paris/Users/Zoe Martin'
            }
            $Pages = @(New-PSGPOPropertyPage -Attributes $Attributes -DomainName 'corp.contoso.com' -NetBiosName 'CORP' -PrimaryGroup "CN=Domain Users,CN=Users,$Domain")
            @($Pages.Name) | Should -Be @('General', 'Address', 'Account', 'Profile', 'Telephones', 'Organization', 'Member Of', 'Object', 'Attributes')
            (Get-TestField $Pages 'General' 'Display name').Value | Should -Be 'Zoe Martin'
            (Get-TestField $Pages 'General' 'Telephone number').Value | Should -Be '+33 1 23 45 67 89'
            (Get-TestField $Pages 'Address' 'Country/region').Value | Should -Be 'France'
            (Get-TestField $Pages 'Account' 'User logon name').Value | Should -Be 'zmartin@corp.contoso.com'
            $Logon = Get-TestField $Pages 'Account' 'User logon name (pre-Windows 2000)'
            "$($Logon.Prefix)$($Logon.Value)" | Should -Be 'CORP\zmartin' -Because 'the account, after the NetBIOS name of the domain'
            $Flags = @((Get-TestPage $Pages 'Account').Fields | Where-Object IsFlag)
            $Flags.Count | Should -Be 8
            @($Flags | Where-Object Checked).Label | Should -Be @(
                'Unlock account. This account is currently locked out', 'User must change password at next logon', 'Password never expires',
                'Account is disabled', 'Account is sensitive and cannot be delegated')
            (Get-TestField $Pages 'Account' 'Account expires').Value | Should -Be 'Never'
            (Get-TestField $Pages 'Account' 'Password last set').Value | Should -Be '' -Because 'to be changed at the next logon'
            (Get-TestField $Pages 'Profile' 'Profile path').Value | Should -Be '\\fs\profiles\zmartin'
            (Get-TestField $Pages 'Telephones' 'Mobile').Value | Should -Be '+33 6 00 00 00 00'
            (Get-TestField $Pages 'Organization' 'Manager').Value | Should -Be 'Alice Martin'
            @((Get-TestPage $Pages 'Organization').Items.Name) | Should -Be @('Paul Durand') -Because 'the direct reports'
            $MemberOf = Get-TestPage $Pages 'Member Of'
            $MemberOf.IsList | Should -BeTrue
            @($MemberOf.Items.Name) | Should -Be @('Domain Users', 'GL-Paris-Share-RW', 'Paris - All') -Because 'by name, the primary group with the others'
            @($MemberOf.Items | Where-Object IsPrimary).Name | Should -Be @('Domain Users')
            $MemberOf.Items[1].Folder | Should -Be 'corp.contoso.com/Paris/Groups'
            (Get-TestField $Pages 'Object' 'Canonical name of object').Value | Should -Be 'corp.contoso.com/Paris/Users/Zoe Martin'
            (Get-TestField $Pages 'Object' 'Object class').Value | Should -Be 'user'
            (Get-TestField $Pages 'Object' 'Created').Value | Should -Be (& $Time '2025-01-02 03:04:05') -Because 'in local time'
            (Get-TestField $Pages 'Object' 'Update Sequence Numbers (USNs): Current').Value | Should -Be '23456'
        }

        It 'Says the words of a value in the language of the interface' {
            $null = Set-PSGPOLanguage -Language 'fr-FR'
            $Pages = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'user'); accountExpires = '0' }) -DomainName 'corp.contoso.com')
            (Get-TestField $Pages 'Account' 'Account expires').Value | Should -Be 'Jamais'
            $Group = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'group'); groupType = '-2147483646' }) -DomainName 'corp.contoso.com')
            (Get-TestField $Group 'General' 'Group type').Value | Should -Be "S$([char]0xE9)curit$([char]0xE9)"
            (Get-TestPage $Group 'General').Name | Should -Be 'General' -Because 'the window translates the names of the pages and the labels'
        }

        It 'Reads the lock of an account from lockoutTime when the domain controller does not compute it' {
            $Locked = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'user'); lockoutTime = '133000000000000000' }) -DomainName 'corp.contoso.com')
            (Get-TestField $Locked 'Account' 'Unlock account. This account is currently locked out').Checked | Should -BeTrue
            $Computed = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'user'); lockoutTime = '133000000000000000'; 'msDS-User-Account-Control-Computed' = '0' }) -DomainName 'corp.contoso.com')
            (Get-TestField $Computed 'Account' 'Unlock account. This account is currently locked out').Checked | Should -BeFalse -Because 'the lockout has ended'
            (Get-TestField $Computed 'Account' 'User must change password at next logon').Checked | Should -BeFalse -Because 'pwdLastSet is not read'
        }

        It 'Shows a group <Case>: its scope, its type, its members' -ForEach @(
            @{ Case = 'global security'; GroupType = '-2147483646'; Scope = 'Global'; Type = 'Security' }
            @{ Case = 'domain local security'; GroupType = '-2147483644'; Scope = 'Domain Local'; Type = 'Security' }
            @{ Case = 'universal distribution'; GroupType = '8'; Scope = 'Universal'; Type = 'Distribution' }
        ) {
            $Attributes = New-TestAttribute @{
                objectClass = @('top', 'group'); name = 'Admins'; sAMAccountName = 'Admins'; groupType = $GroupType; info = 'A note'
                member = @("CN=Zoe Martin,OU=Users,OU=Paris,$Domain", "CN=Alice Martin,OU=Users,OU=Paris,$Domain"); managedBy = "CN=Alice Martin,OU=Users,OU=Paris,$Domain"
            }
            $Pages = @(New-PSGPOPropertyPage -Attributes $Attributes -DomainName 'corp.contoso.com')
            @($Pages.Name) | Should -Be @('General', 'Members', 'Member Of', 'Managed By', 'Object', 'Attributes')
            (Get-TestField $Pages 'General' 'Group scope').Value | Should -Be $Scope
            (Get-TestField $Pages 'General' 'Group type').Value | Should -Be $Type
            (Get-TestField $Pages 'General' 'Notes').Value | Should -Be 'A note'
            @((Get-TestPage $Pages 'Members').Items.Name) | Should -Be @('Alice Martin', 'Zoe Martin')
            (Get-TestPage $Pages 'Member Of').IsList | Should -BeTrue
            (Get-TestPage $Pages 'Member Of').Items.Count | Should -Be 0 -Because 'a member of no group'
            (Get-TestField $Pages 'Managed By' 'Name').Value | Should -Be 'Alice Martin'
            (Get-TestField $Pages 'Managed By' 'Folder').Value | Should -Be 'corp.contoso.com/Paris/Users'
        }

        It 'Shows a computer as <Role>: its name, its system, its groups' -ForEach @(
            @{ Role = 'Workstation or server'; Control = 0x1000 }
            @{ Role = 'Domain controller'; Control = 0x82000 }
            @{ Role = 'Read-only domain controller'; Control = 0x4001000 }
        ) {
            $Attributes = New-TestAttribute @{
                objectClass = @('top', 'person', 'organizationalPerson', 'user', 'computer'); name = 'PAR-WS-001'; sAMAccountName = 'PAR-WS-001$'
                dNSHostName = 'par-ws-001.corp.contoso.com'; userAccountControl = "$Control"; operatingSystem = 'Windows 11 Enterprise'
                operatingSystemVersion = '10.0 (26100)'; location = 'Paris, floor 2'
            }
            $Pages = @(New-PSGPOPropertyPage -Attributes $Attributes -DomainName 'corp.contoso.com' -PrimaryGroup "CN=Domain Computers,CN=Users,$Domain")
            @($Pages.Name) | Should -Be @('General', 'Operating System', 'Member Of', 'Location', 'Managed By', 'Object', 'Attributes')
            (Get-TestField $Pages 'General' 'Computer name (pre-Windows 2000)').Value | Should -Be 'PAR-WS-001'
            (Get-TestField $Pages 'General' 'Role').Value | Should -Be $Role
            (Get-TestField $Pages 'General' 'Account is disabled').Checked | Should -BeFalse
            (Get-TestField $Pages 'Operating System' 'Name').Value | Should -Be 'Windows 11 Enterprise'
            (Get-TestField $Pages 'Operating System' 'Version').Value | Should -Be '10.0 (26100)'
            @((Get-TestPage $Pages 'Member Of').Items | Where-Object IsPrimary).Name | Should -Be @('Domain Computers')
            (Get-TestField $Pages 'Location' 'Location').Value | Should -Be 'Paris, floor 2'
            (Get-TestField $Pages 'Managed By' 'Name').Value | Should -Be ''
        }

        It 'Shows the LAPS of a computer: Windows LAPS first, else legacy LAPS, when its password expires' {
            $Expires = [datetime]::new(2026, 12, 18, 7, 45, 10, [DateTimeKind]::Utc)
            $Computer = @{ objectClass = @('top', 'person', 'organizationalPerson', 'user', 'computer'); name = 'PAR-WS-001'; userAccountControl = '4096' }
            $Pages = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute ($Computer + @{ 'msLAPS-PasswordExpirationTime' = "$($Expires.ToFileTimeUtc())"; 'ms-Mcs-AdmPwdExpirationTime' = '0' })) -DomainName 'corp.contoso.com')
            @($Pages.Name) | Should -Be @('General', 'Operating System', 'Member Of', 'Location', 'Managed By', 'LAPS', 'Object', 'Attributes')
            (Get-TestField $Pages 'LAPS' 'Type').Value | Should -Be 'Windows LAPS'
            (Get-TestField $Pages 'LAPS' 'Current LAPS password expiration').Value | Should -Be (& $Time '2026-12-18 07:45:10')
            @((Get-TestPage $Pages 'LAPS').Fields.Label) | Should -Not -Contain 'LAPS password' -Because 'the password is read when it is asked for, by the window'
            $Legacy = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute ($Computer + @{ 'ms-Mcs-AdmPwdExpirationTime' = '0' })) -DomainName 'corp.contoso.com')
            (Get-TestField $Legacy 'LAPS' 'Type').Value | Should -Be 'Legacy Microsoft LAPS'
            (Get-TestField $Legacy 'LAPS' 'Current LAPS password expiration').Value | Should -Be 'None'
            @(New-PSGPOPropertyPage -Attributes (New-TestAttribute $Computer) -DomainName 'corp.contoso.com').Name | Should -Not -Contain 'LAPS'
            $Group = New-TestAttribute @{ objectClass = @('top', 'group'); 'msLAPS-PasswordExpirationTime' = '0' }
            @(New-PSGPOPropertyPage -Attributes $Group -DomainName 'corp.contoso.com').Name | Should -Not -Contain 'LAPS' -Because 'only a computer has LAPS'
        }

        It 'Shows on the page Object whether it is protected from accidental deletion, when it is known' {
            $Unit = New-TestAttribute @{ objectClass = @('top', 'organizationalUnit'); name = 'Staging' }
            (Get-TestField @(New-PSGPOPropertyPage -Attributes $Unit -DomainName 'corp.contoso.com' -Protected $true) 'Object' 'Protect object from accidental deletion').Checked | Should -BeTrue
            $Field = Get-TestField @(New-PSGPOPropertyPage -Attributes $Unit -DomainName 'corp.contoso.com' -Protected $false) 'Object' 'Protect object from accidental deletion'
            $Field.IsFlag | Should -BeTrue
            $Field.Checked | Should -BeFalse
            Get-TestField @(New-PSGPOPropertyPage -Attributes $Unit -DomainName 'corp.contoso.com') 'Object' 'Protect object from accidental deletion' | Should -BeNullOrEmpty -Because 'not read'
        }

        It 'Shows a contact, an organizational unit and another object as their kind' {
            $Contact = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'person', 'organizationalPerson', 'contact'); givenName = 'Paul' }) -DomainName 'corp.contoso.com')
            @($Contact.Name) | Should -Be @('General', 'Address', 'Telephones', 'Organization', 'Member Of', 'Object', 'Attributes')
            (Get-TestField $Contact 'General' 'First name').Value | Should -Be 'Paul'
            $Unit = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'organizationalUnit'); description = 'Paris'; l = 'Paris' }) -DomainName 'corp.contoso.com')
            @($Unit.Name) | Should -Be @('General', 'Managed By', 'Object', 'Delegation', 'Attributes')
            (Get-TestField $Unit 'General' 'City').Value | Should -Be 'Paris'
            # What a container or the domain delegates, not the builtin domain.
            @((New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'container') }) -DomainName 'corp.contoso.com').Name) | Should -Be @('General', 'Object', 'Delegation', 'Attributes')
            @((New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'domain', 'domainDNS') }) -DomainName 'corp.contoso.com' -Advanced).Name) | Should -Be @('General', 'Object', 'Delegation', 'Security', 'Attributes')
            @((New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'builtinDomain') }) -DomainName 'corp.contoso.com').Name) | Should -Be @('General', 'Object', 'Attributes')
            $Other = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'printQueue'); description = 'Floor 2' }) -DomainName 'corp.contoso.com')
            @($Other.Name) | Should -Be @('General', 'Object', 'Attributes')
            (Get-TestField $Other 'Object' 'Object class').Value | Should -Be 'printQueue'
        }

        It 'Names the canonical name of an object from its DN when the domain controller does not give it' {
            $Pages = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'user'); name = 'Zoe Martin'; distinguishedName = "CN=Zoe Martin,OU=Users,OU=Paris,$Domain" }) -DomainName 'corp.contoso.com')
            (Get-TestField $Pages 'Object' 'Canonical name of object').Value | Should -Be 'corp.contoso.com/Paris/Users/Zoe Martin'
            (Get-TestField $Pages 'Account' 'User logon name (pre-Windows 2000)').Value | Should -Be '' -Because 'neither the account nor the NetBIOS name is known'
        }

        It 'Adds the page of every attribute, Security in the advanced view: their names as the schema writes them, their values in words' {
            $Attributes = New-TestAttribute @{
                objectClass = @('top', 'group'); name = 'Admins'; member = @('CN=B', 'CN=A'); grouptype = '-2147483646'; whencreated = '20261127102324.0Z'
                allowedAttributes = @('groupType', 'member', 'name', 'objectClass', 'whenCreated', 'info'); allowedAttributesEffective = @('member', 'info')
            }
            @(New-PSGPOPropertyPage -Attributes $Attributes -DomainName 'corp.contoso.com').Name | Should -Not -Contain 'Security'
            $Pages = @(New-PSGPOPropertyPage -Attributes $Attributes -DomainName 'corp.contoso.com' -Advanced)
            @($Pages[-2].Name, $Pages[-1].Name) | Should -Be @('Security', 'Attributes')
            @($Pages[-1].Fields.Label) | Should -Be @('groupType', 'member', 'name', 'objectClass', 'whenCreated') -Because 'as the schema writes them, not the lists of what it may have'
            (Get-TestField $Pages 'Attributes' 'member').Value | Should -Be 'CN=B; CN=A' -Because 'as the domain controller gives them'
            (Get-TestField $Pages 'Attributes' 'objectClass').ToString() | Should -Be 'objectClass: top; group'
            (Get-TestField $Pages 'Attributes' 'groupType').Value | Should -Be '0x80000002 = ( ACCOUNT_GROUP | SECURITY_ENABLED )'
            (Get-TestField $Pages 'Attributes' 'whenCreated').Value | Should -Be ([datetime]::new(2026, 11, 27, 10, 23, 24, [DateTimeKind]::Utc).ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss'))
        }

        It 'Says the values of the Attribute Editor in words: <Name> <Value>' -ForEach @(
            @{ Name = 'accountExpires'; Value = '9223372036854775807'; Shown = '(never)' }
            @{ Name = 'accountExpires'; Value = '0'; Shown = '(never)' }
            @{ Name = 'lockoutTime'; Value = '0'; Shown = '0' }
            @{ Name = 'userAccountControl'; Value = '66050'; Shown = '0x10202 = ( ACCOUNTDISABLE | NORMAL_ACCOUNT | DONT_EXPIRE_PASSWORD )' }
            @{ Name = 'description'; Value = 'Helpdesk'; Shown = 'Helpdesk' }
        ) {
            Format-PSGPOAttributeValue -Name $Name -Value $Value | Should -Be $Shown
        }

        It 'Says what each field changes: its attribute, and how' {
            $Pages = @(New-PSGPOPropertyPage -Attributes (New-TestAttribute @{ objectClass = @('top', 'user'); sAMAccountName = 'zmartin'; userAccountControl = '512'; manager = "CN=Bob Durand,OU=Users,$Domain" }) -DomainName 'corp.contoso.com' -NetBiosName 'CORP')
            $Logon = Get-TestField $Pages 'Account' 'User logon name (pre-Windows 2000)'
            @($Logon.Prefix, $Logon.Value, $Logon.Attribute) | Should -Be @('CORP\', 'zmartin', 'sAMAccountName')
            $Disabled = Get-TestField $Pages 'Account' 'Account is disabled'
            @($Disabled.Attribute, $Disabled.Kind, $Disabled.Bit) | Should -Be @('userAccountControl', 'Flag', 2)
            @((Get-TestField $Pages 'Account' 'User must change password at next logon').Kind, (Get-TestField $Pages 'Account' 'Account expires').Kind) | Should -Be @('MustChange', 'Expires')
            $Manager = Get-TestField $Pages 'Organization' 'Manager'
            @($Manager.Kind, $Manager.Value, $Manager.Raw) | Should -Be @('Reference', 'Bob Durand', "CN=Bob Durand,OU=Users,$Domain")
            (Get-TestField $Pages 'Object' 'GUID').Attribute | Should -BeNullOrEmpty -Because 'read only'
        }

        It 'Shows a time as the pages do, in local time, and no time for 0 or never' {
            Format-PSGPOAttributeTime '' | Should -Be ''
            Format-PSGPOAttributeTime '0' | Should -Be ''
            Format-PSGPOAttributeTime '9223372036854775807' | Should -Be ''
            Format-PSGPOAttributeTime 'not a time' | Should -Be ''
            Format-PSGPOAttributeTime '20250102030405.0Z' | Should -Be (& $Time '2025-01-02 03:04:05')
            $FileTime = [datetime]::new(2025, 6, 7, 8, 9, 10, [DateTimeKind]::Utc).ToFileTimeUtc()
            Format-PSGPOAttributeTime "$FileTime" | Should -Be (& $Time '2025-06-07 08:09:10')
        }

        It 'Shows the bytes of an attribute as a GUID, a SID, else in hexadecimal' {
            $Guid = [guid]'2c050a15-57ca-0e52-fadb-ffed87395f86'
            ConvertFrom-PSGPOBinaryAttribute -Name 'objectGUID' -Bytes $Guid.ToByteArray() | Should -Be '2c050a15-57ca-0e52-fadb-ffed87395f86'
            $Sid = 'S-1-5-21-1004336348-1177238915-682003330-512'
            ConvertFrom-PSGPOBinaryAttribute -Name 'objectSid' -Bytes ([GPOToolsSecurityDescriptor]::ConvertSidToBytes($Sid)) | Should -Be $Sid
            ConvertFrom-PSGPOBinaryAttribute -Name 'objectGUID' -Bytes ([byte[]](1, 2, 3)) | Should -Be '0x010203' -Because 'not 16 bytes'
            ConvertFrom-PSGPOBinaryAttribute -Name 'logonHours' -Bytes ([byte[]]@(255) * 3) | Should -Be '0xFFFFFF'
            ConvertFrom-PSGPOBinaryAttribute -Name 'thumbnailPhoto' -Bytes ([byte[]]::new(100)) | Should -Be ('0x' + ('00' * 64) + '... (100 bytes)')
            ConvertFrom-PSGPOBinaryAttribute -Name 'thumbnailPhoto' -Bytes ([byte[]]@()) | Should -Be '0x'
        }
    }

    Describe 'Properties of an object of a directory' {
        BeforeAll {
            $Users = "OU=Users,OU=Paris,OU=Sites,$Domain"
        }

        It 'Reads the properties of an object of the sample: its pages, its primary group, the members of a group' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Sheet = Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName "CN=Alice Martin,$Users"
            $Sheet | Should -BeOfType ([GPOToolsPropertySheet])
            $Sheet.Name | Should -Be 'Alice Martin'
            "$Sheet" | Should -Be 'Alice Martin'
            $Sheet.ObjectClass | Should -Be 'user'
            $Sheet.Attributes['SAMACCOUNTNAME'] | Should -Be @('amartin') -Because 'the attributes by their name, whatever its case'
            $Logon = Get-TestField $Sheet.Pages 'Account' 'User logon name (pre-Windows 2000)'
            "$($Logon.Prefix)$($Logon.Value)" | Should -Be 'CORP\amartin'
            $MemberOf = $Sheet.GetPage('Member Of')
            @($MemberOf.Items.Name) | Should -Be @('Domain Users', 'GL-Paris-Share-RW')
            @($MemberOf.Items | Where-Object IsPrimary).Name | Should -Be @('Domain Users') -Because 'the RID of its primaryGroupID in the domain of its SID'
            $Sheet.GetPage('Security') | Should -BeNullOrEmpty -Because 'the advanced view only'
            $Sheet.Pages[-1].Name | Should -Be 'Attributes'
            $Group = Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName "CN=GL-Paris-Share-RW,OU=Groups,OU=Paris,OU=Sites,$Domain" -Advanced
            @($Group.GetPage('Members').Items.Name) | Should -Contain 'Alice Martin' -Because 'the objects whose memberOf has it'
            $Group.Pages[-1].Name | Should -Be 'Attributes'
            (Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName "OU=Paris,OU=Sites,$Domain").ObjectClass | Should -Be 'organizationalUnit'
        }

        It 'Reads whether an object of the sample is protected from accidental deletion, not for the domain' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Staging = "OU=Staging,$Domain"
            (Get-TestField (Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Staging).Pages 'Object' 'Protect object from accidental deletion').Checked | Should -BeFalse
            $Directory.SetDeletionProtection($Directory.FindObject($Staging), $true)
            (Get-TestField (Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Staging).Pages 'Object' 'Protect object from accidental deletion').Checked | Should -BeTrue
            (Get-TestField (Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName "CN=Alice Martin,$Users").Pages 'Object' 'Protect object from accidental deletion').IsFlag | Should -BeTrue -Because 'an object too'
            Get-TestField (Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Domain).Pages 'Object' 'Protect object from accidental deletion' | Should -BeNullOrEmpty -Because 'the domain is never deleted'
        }

        It 'Reads the properties of the objects piped' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Sheets = @(Get-PSGPOObject -Directory $Directory -Container $Users | Get-PSGPOObjectProperty -Directory $Directory)
            $Sheets.Count | Should -BeGreaterThan 1
            @($Sheets.Name) | Should -Contain 'Alice Martin'
        }

        It 'Reads the LAPS of a computer of the sample with its properties, never its password' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Sheet = Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Directory.FindObject('PAR-WS-001').DistinguishedName
            (Get-TestField $Sheet.Pages 'LAPS' 'Type').Value | Should -Be 'Windows LAPS'
            (Get-TestField $Sheet.Pages 'LAPS' 'Current LAPS password expiration').Value | Should -Be (& $Time '2026-12-18 07:45:10')
            $Legacy = Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Directory.FindObject('PAR-WS-002').DistinguishedName -Advanced
            (Get-TestField $Legacy.Pages 'LAPS' 'Type').Value | Should -Be 'Legacy Microsoft LAPS'
            @($Legacy.Attributes.Keys) | Should -Contain 'ms-Mcs-AdmPwdExpirationTime'
            "$(@($Legacy.GetPage('Attributes').Fields.Value))" | Should -Not -BeLike '*Hn7$pB3%cX9&*'
            (Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName $Directory.FindObject('NEW-WS-1234').DistinguishedName).GetPage('LAPS') | Should -BeNullOrEmpty
        }

        It 'Says why the properties of an object cannot be read' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            { Get-PSGPOObjectProperty -Directory $Directory -DistinguishedName "CN=Nobody,$Domain" } | Should -Throw '*not in the directory*'
            { $Directory.ReadAttributes('') } | Should -Throw '*object is required*'
            $Directory.FindDistinguishedNameBySid('') | Should -BeNullOrEmpty
        }

        It 'Reads every attribute over LDAP: one base search, the bytes as text, the members range by range, the primary group by its SID' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Active Directory')
            $Ldap.ContainersRead = $true
            $Ldap.NetBiosName = 'CORP'
            $script:TestGuid = [guid]::NewGuid()
            $script:TestSid = 'S-1-5-21-1004336348-1177238915-682003330-1104'
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $Attribute -contains '*' } {
                New-TestEntry $SearchBase @{
                    objectClass = [object[]]@('top', 'person', 'organizationalPerson', 'user'); name = [object[]]@('Zoe Martin'); sAMAccountName = [object[]]@('zmartin')
                    objectGUID = [object[]]@(, $script:TestGuid.ToByteArray()); objectSid = [object[]]@(, [GPOToolsSecurityDescriptor]::ConvertSidToBytes($script:TestSid))
                    primaryGroupID = [object[]]@('513'); 'member;range=0-1' = [object[]]@('CN=A,DC=corp,DC=contoso,DC=com', 'CN=B,DC=corp,DC=contoso,DC=com')
                }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { "$Attribute" -eq 'member;range=2-*' } {
                New-TestEntry $SearchBase @{ 'member;range=2-*' = [object[]]@('CN=C,DC=corp,DC=contoso,DC=com') }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $Filter -like '(objectSid=*' } {
                New-TestEntry 'CN=Domain Users,CN=Users,DC=corp,DC=contoso,DC=com' @{ distinguishedName = [object[]]@('CN=Domain Users,CN=Users,DC=corp,DC=contoso,DC=com') }
            }
            $Sheet = Get-PSGPOObjectProperty -Directory $Ldap -DistinguishedName "CN=Zoe Martin,$Users"
            $Sheet.Attributes['objectGUID'] | Should -Be @($script:TestGuid.ToString())
            $Sheet.Attributes['objectSid'] | Should -Be @($script:TestSid)
            $Sheet.Attributes['member'] | Should -Be @('CN=A,DC=corp,DC=contoso,DC=com', 'CN=B,DC=corp,DC=contoso,DC=com', 'CN=C,DC=corp,DC=contoso,DC=com')
            $Sheet.Attributes.ContainsKey('member;range=0-1') | Should -BeFalse
            @($Sheet.GetPage('Member Of').Items | Where-Object IsPrimary).Name | Should -Be @('Domain Users')
            (Get-TestField $Sheet.Pages 'Object' 'SID').Value | Should -Be $script:TestSid
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter {
                $SearchBase -eq "CN=Zoe Martin,$Users" -and $Scope -eq 'Base' -and $BinaryAttribute -contains 'objectSid' -and $Attribute -contains 'canonicalName' -and $Attribute -contains 'msDS-User-Account-Control-Computed'
            }
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { "$Attribute" -eq 'member;range=2-*' }
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter {
                $Filter -like '(objectSid=*' -and $Scope -eq 'Subtree' -and $SearchBase -eq 'DC=corp,DC=contoso,DC=com' -and $First -eq 1
            }
        }

        It 'Never gives a LAPS password with the attributes of a computer, even to an account that may read it' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Active Directory')
            $Ldap.ContainersRead = $true
            $script:TestExpires = [datetime]::new(2026, 12, 18, 7, 45, 10, [DateTimeKind]::Utc).ToFileTimeUtc()
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $Attribute -contains '*' } {
                New-TestEntry $SearchBase @{
                    objectClass = [object[]]@('top', 'person', 'organizationalPerson', 'user', 'computer'); name = [object[]]@('PAR-WS-001')
                    'msLAPS-PasswordExpirationTime' = [object[]]@("$script:TestExpires"); 'msLAPS-Password' = [object[]]@('{"n":"Administrator","t":"1dd0000","p":"Kq7#x"}')
                    'msLAPS-EncryptedPassword' = [object[]]@(, [byte[]](1..40)); 'msLAPS-EncryptedPasswordHistory' = [object[]]@(, [byte[]](1..40))
                    'ms-Mcs-AdmPwd' = [object[]]@('Hn7$pB3%cX9&'); 'ms-mcs-admpwdexpirationtime' = [object[]]@('0')
                }
            }
            $Sheet = Get-PSGPOObjectProperty -Directory $Ldap -DistinguishedName "CN=PAR-WS-001,OU=Workstations,$Domain" -Advanced
            foreach ($Name in $script:PSGPOLapsSecretAttribute) { $Sheet.Attributes.ContainsKey($Name) | Should -BeFalse -Because "$Name holds a password" }
            "$(@($Sheet.GetPage('Attributes').Fields.Value))" | Should -Not -BeLike '*Kq7#x*'
            (Get-TestField $Sheet.Pages 'LAPS' 'Type').Value | Should -Be 'Windows LAPS'
            (Get-TestField $Sheet.Pages 'LAPS' 'Current LAPS password expiration').Value | Should -Be (& $Time '2026-12-18 07:45:10')
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $BinaryAttribute -contains 'msLAPS-EncryptedPassword' -and $BinaryAttribute -contains 'msLAPS-EncryptedDSRMPasswordHistory' } -Because 'an encrypted password is not a text'
        }

        It 'Says in the technical log why the attributes of an object cannot be read' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch { throw 'The server is not operational.' }
            Mock Write-PSGPOLogEntry { }
            { Get-PSGPOObjectProperty -Directory $Ldap -DistinguishedName "CN=Zoe Martin,$Users" } | Should -Throw '*not operational*'
            Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Level -eq 'Error' -and $Message -eq "The attributes of CN=Zoe Martin,$Users cannot be read from dc1.corp.contoso.com." }
            Mock Invoke-PSGPOLdapSearch { }
            { Get-PSGPOObjectProperty -Directory $Ldap -DistinguishedName "CN=Nobody,$Domain" } | Should -Throw '*not in the directory*'
        }
    }

    Describe 'Attributes changed' {
        BeforeAll { $Alice = "CN=Alice Martin,OU=Users,OU=Paris,OU=Sites,$Domain" }

        It 'Replaces, adds, removes and clears values in memory, the properties of the object with them, then the audit log' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }
            Set-PSGPOObject -Directory $Directory -Identity amartin -Replace @{ title = 'Accountant'; otherTelephone = '01', '02'; displayName = 'Alice M.' }
            Set-PSGPOObject -Directory $Directory -Identity amartin -Add @{ otherTelephone = '03', '01' } -Remove @{ otherTelephone = '02' }
            $Read = $Directory.ReadAttributes($Alice)
            @($Read['title'][0], $Read['displayName'][0]) | Should -Be @('Accountant', 'Alice M.')
            $Read['otherTelephone'] | Should -Be @('01', '03') -Because 'a value there already is not added twice'
            $Directory.FindObject('amartin').DisplayName | Should -Be 'Alice M.' -Because 'the property of the object'
            Set-PSGPOObject -Directory $Directory -Identity amartin -Clear title, otherTelephone
            $Read = $Directory.ReadAttributes($Alice)
            @($Read.ContainsKey('title'), $Read.ContainsKey('otherTelephone')) | Should -Be @($false, $false)
            Set-PSGPOObject -Directory $Directory -Identity amartin -Replace @{ userAccountControl = '514' }
            $Directory.FindObject('amartin').IsDisabled | Should -BeTrue
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -ParameterFilter { $Action -eq 'SetAttributes' -and $ObjectName -eq 'Alice Martin' -and $Details.title.After -eq 'Accountant' -and $Details.title.Before -eq '' }
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'the name of the object'; Replace = @{ name = 'Alice' }; Message = "*'name' is the name of the object: Rename-PSGPOObject*" }
            @{ Case = 'its groups'; Replace = @{ memberOf = 'CN=X' }; Message = "*'memberOf' is kept by the domain controller from the members of the groups*" }
            @{ Case = 'a password'; Replace = @{ unicodePwd = 'x' }; Message = "*'unicodePwd' is a password: Set-PSGPOAccountPassword*" }
            @{ Case = 'what the domain controller keeps'; Replace = @{ objectGUID = 'x' }; Message = "*'objectGUID' is kept by the domain controller*" }
            @{ Case = 'an account name used twice'; Replace = @{ sAMAccountName = 'bdurand' }; Message = "*'bdurand' is the one of Bob Durand already*" }
            @{ Case = 'a number that is not one'; Replace = @{ userAccountControl = 'many' }; Message = '*userAccountControl is a number*' }
        ) {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Set-PSGPOObject -Directory $Directory -Identity amartin -Replace $Replace -ErrorVariable Refused -ErrorAction SilentlyContinue
            $Refused[0].Exception.Message | Should -BeLike $Message
        }

        It 'Changes nothing with -WhatIf, says what changes, and refuses nothing to change' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Set-PSGPOObject -Directory $Directory -Identity amartin -Replace @{ title = 'Accountant' } -WhatIf
            $Directory.ReadAttributes($Alice).ContainsKey('title') | Should -BeFalse
            Set-PSGPOObject -Directory $Directory -Identity amartin -ErrorVariable Nothing -ErrorAction SilentlyContinue
            $Nothing[0].Exception.Message | Should -BeLike 'Give what changes*'
        }

        It 'Sends one modify request over LDAP: values replaced, added, deleted, an attribute cleared only when it has values; then the audit log' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Active Directory')
            $Ldap.ContainersRead = $true
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru | Add-Member -MemberType ScriptMethod -Name SendRequest -Value { param($Request) $script:Requests.Add($Request) } -PassThru }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $Attribute -contains '*' } { New-TestEntry $SearchBase @{ objectClass = [object[]]@('top', 'user'); name = [object[]]@('Alice Martin'); title = [object[]]@('Clerk'); otherTelephone = [object[]]@('01') } }
            Mock Write-PSGPOAuditEntry { }
            $Item = [GPOToolsObject]@{ Name = 'Alice Martin'; DistinguishedName = $Alice; ObjectClass = 'user' }
            $Ldap.SetAttributes($Item, @{ title = 'Accountant'; pager = @(); department = @() }, @{ otherTelephone = '02' }, @{ otherTelephone = '01' })
            $script:Requests.Count | Should -Be 1
            @($script:Requests[0].Modifications | ForEach-Object { "$($_.Operation) $($_.Name) $(@($_.GetValues([string])) -join ',')" } | Sort-Object) | Should -Be @('Add otherTelephone 02', 'Delete otherTelephone 01', 'Replace title Accountant') -Because 'pager and department have no value to clear'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'SetAttributes' -and $Details.title.Before -eq 'Clerk' -and $Details.title.After -eq 'Accountant' -and $Details.otherTelephone.After -eq '02' }
        }

        It 'Says why the domain controller refused a change of attributes, and writes nothing to the audit log' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Domain, 'dc1.corp.contoso.com', 'Active Directory')
            $Ldap.ContainersRead = $true
            Mock New-PSGPODirectoryConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru | Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                    $Problem = [System.Exception]::new('Refused')
                    $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = 'InsufficientAccessRights'; ErrorMessage = '00002098: SecErr' })
                    throw $Problem
                } -PassThru
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $Attribute -contains '*' } { New-TestEntry $SearchBase @{ objectClass = [object[]]@('top', 'user'); name = [object[]]@('Alice Martin') } }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            $Item = [GPOToolsObject]@{ Name = 'Alice Martin'; DistinguishedName = $Alice; ObjectClass = 'user' }
            { $Ldap.SetAttributes($Item, @{ title = 'Accountant' }, @{}, @{}) } | Should -Throw '*The change of Alice Martin (title)*'
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Checks the values typed for the syntax of an attribute' {
            Test-PSGPOAttributeValue -Schema @{ Name = 'badPwdCount'; IsSingleValued = $true; Syntax = '2.5.5.9' } -Value 'x' | Should -BeLike '*is a number*'
            Test-PSGPOAttributeValue -Schema @{ Name = 'flag'; IsSingleValued = $true; Syntax = '2.5.5.8' } -Value 'yes' | Should -BeLike '*TRUE or FALSE*'
            Test-PSGPOAttributeValue -Schema @{ Name = 'manager'; IsSingleValued = $true; Syntax = '2.5.5.1' } -Value 'Bob' | Should -BeLike '*distinguished name*'
            Test-PSGPOAttributeValue -Schema @{ Name = 'title'; IsSingleValued = $true; Syntax = '2.5.5.12' } -Value 'a', 'b' | Should -Be 'title has one value.'
            Test-PSGPOAttributeValue -Schema @{ Name = 'url'; IsSingleValued = $false; Syntax = '2.5.5.12' } -Value 'a', 'b' | Should -BeNullOrEmpty
            Test-PSGPOBinaryAttributeSyntax -Schema @{ Syntax = '2.5.5.10' } | Should -BeTrue
            (Get-PSGPOAttributeSchema -Directory (Import-PSGPODirectory -Path $SamplePath) -Name 'otherTelephone').IsSingleValued | Should -BeFalse
        }
    }
}
