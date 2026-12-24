#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The password policies of a domain (GPOToolsPasswordPolicy.ps1, the model of HGPM): the values of the
# directory, the PSO that applies to an account and why, the checks of the settings of a PSO, the
# policies of a directory in memory and over LDAP, read and changed (mocked here; PSGPOTools.Ldap.tests.ps1
# reads and changes a real domain controller), and the commands; on the accounts and the PSOs of the
# tests of HGPM (PSGPOTools.PasswordPolicy.sample.json).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'PasswordPolicy.sample.json'
        $DirectorySample = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        # A binary search entry, as Invoke-PSGPOLdapBinarySearch returns it.
        function New-BinaryEntry {
            param([string]$DistinguishedName, [hashtable]$Text, [hashtable]$Binary = @{})
            $values = @{}
            foreach ($name in $Text.Keys) { $values[$name] = @(foreach ($value in @($Text[$name])) { , [System.Text.Encoding]::UTF8.GetBytes([string]$value) }) }
            foreach ($name in $Binary.Keys) { $values[$name] = @(, [byte[]]$Binary[$name]) }
            [pscustomobject]@{ DistinguishedName = $DistinguishedName; Values = $values }
        }
        function New-TestStore {
            New-PSGPOMemoryPasswordPolicyStore -Directory (Import-PSGPODirectory -Path $SamplePath)
        }
        # A connection to a domain controller that keeps the requests it is sent: their kind, the
        # values added, the changes ("Add name value"), the new name; one of a kind in $script:Refuse
        # fails with its result code.
        function New-TestConnection {
            [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                    param($Request)
                    $Kind = $Request.GetType().Name -replace 'Request$', ''
                    $Values = [ordered]@{}
                    if ($Kind -eq 'Add') { foreach ($Attribute in $Request.Attributes) { $Values[$Attribute.Name] = @($Attribute.GetValues([string])) } }
                    $Changes = @(if ($Kind -eq 'Modify') { foreach ($Change in $Request.Modifications) { '{0} {1} {2}' -f $Change.Operation, $Change.Name, (@($Change.GetValues([string])) -join '|') } })
                    $script:Requests.Add([pscustomobject]@{ Kind = $Kind; DistinguishedName = $Request.DistinguishedName; Values = $Values; Changes = $Changes; NewName = $(if ($Kind -eq 'ModifyDN') { $Request.NewName }) })
                    if ($script:Refuse.ContainsKey($Kind)) {
                        $Problem = [System.Exception]::new('Refused')
                        $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = $script:Refuse[$Kind]; ErrorMessage = $script:Refuse[$Kind] })
                        throw $Problem
                    }
                } -PassThru
        }
    }

    Describe 'Values of the directory' {
        It 'Reads and writes the durations, "never" included' {
            ConvertFrom-PSGPODirectoryInterval '-864000000000' | Should -Be ([TimeSpan]::FromDays(1))
            ConvertFrom-PSGPODirectoryInterval '-9223372036854775808' | Should -Be ([TimeSpan]::Zero)
            ConvertFrom-PSGPODirectoryInterval '0' | Should -Be ([TimeSpan]::Zero)
            ConvertFrom-PSGPODirectoryInterval '' | Should -Be ([TimeSpan]::Zero)
            ConvertTo-PSGPODirectoryInterval -Value ([TimeSpan]::FromMinutes(30)) | Should -Be '-18000000000'
            ConvertTo-PSGPODirectoryInterval -Value ([TimeSpan]::Zero) | Should -Be '0'
            ConvertTo-PSGPODirectoryInterval -Value ([TimeSpan]::Zero) -ZeroIsNever | Should -Be '-9223372036854775808'
        }

        It 'Gives the values a PSO is written with' {
            $Policy = [GPOToolsPasswordPolicy]::NewDefault()
            $Policy.Precedence = 20
            $Policy.MaxPasswordAge = [TimeSpan]::Zero
            $Policy.AppliesTo.Add('CN=G,DC=x')
            $Values = Get-PSGPOPasswordPolicyValue -Policy $Policy
            $Values['msDS-PasswordSettingsPrecedence'] | Should -Be '20'
            $Values['msDS-PasswordComplexityEnabled'] | Should -Be 'TRUE'
            $Values['msDS-PasswordReversibleEncryptionEnabled'] | Should -Be 'FALSE'
            $Values['msDS-MaximumPasswordAge'] | Should -Be '-9223372036854775808'
            $Values['msDS-MinimumPasswordAge'] | Should -Be '-864000000000'
            $Values['msDS-PSOAppliesTo'] | Should -Be @('CN=G,DC=x')
        }

        It 'Reads a PSO of the directory: its settings, rights, subjects and protection' {
            $Descriptor = [GPOToolsSecurityDescriptor]::new()
            $Descriptor.Owner = 'S-1-5-32-544'
            $Descriptor.Group = 'S-1-5-32-544'
            $Descriptor.Control = [GPOToolsSecurityDescriptor]::DaclPresent -bor [GPOToolsSecurityDescriptor]::SelfRelative
            $Descriptor.Dacl = [System.Collections.Generic.List[GPOToolsAce]]::new()
            $Descriptor.AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessAllowed, 0, 0xF01FF, 'S-1-5-32-544', [guid]::Empty))
            $Descriptor.AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessDenied, 0, 0x10040, 'S-1-1-0', [guid]::Empty))
            $Id = [guid]'0a6f3c51-7d2e-4b8a-9c41-1f0e2d3c4b99'
            $Entry = New-BinaryEntry -DistinguishedName 'CN=PSO - T1,CN=Password Settings Container,CN=System,DC=contoso,DC=com' -Text @{
                name = 'PSO - T1'; 'msDS-PasswordSettingsPrecedence' = '20'; 'msDS-MinimumPasswordLength' = '16'; 'msDS-PasswordHistoryLength' = '24'
                'msDS-PasswordComplexityEnabled' = 'TRUE'; 'msDS-PasswordReversibleEncryptionEnabled' = 'FALSE'; 'msDS-MinimumPasswordAge' = '-864000000000'
                'msDS-MaximumPasswordAge' = '-9223372036854775808'; 'msDS-LockoutThreshold' = '10'; 'msDS-LockoutDuration' = '-9223372036854775808'
                'msDS-LockoutObservationWindow' = '-18000000000'; description = 'Servers'
                'msDS-PSOAppliesTo' = @('CN=A,DC=contoso,DC=com', 'CN=B,DC=contoso,DC=com')
                allowedAttributesEffective = @('description', 'msDS-PasswordSettingsPrecedence'); whenChanged = '20261020101500.0Z'
            } -Binary @{ objectGUID = $Id.ToByteArray(); nTSecurityDescriptor = $Descriptor.ToBytes() }
            $Policy = ConvertTo-PSGPOPasswordPolicy -Entry $Entry -EffectiveRights
            $Policy.Name | Should -Be 'PSO - T1'
            $Policy.Id | Should -Be $Id
            $Policy.Precedence | Should -Be 20
            $Policy.MinPasswordLength | Should -Be 16
            $Policy.MaxPasswordAge | Should -Be ([TimeSpan]::Zero) -Because 'the passwords never expire'
            $Policy.LockoutDuration | Should -Be ([TimeSpan]::Zero) -Because 'locked out until an administrator unlocks the account'
            $Policy.LockoutObservationWindow | Should -Be ([TimeSpan]::FromMinutes(30))
            $Policy.AppliesTo | Should -Be @('CN=A,DC=contoso,DC=com', 'CN=B,DC=contoso,DC=com')
            $Policy.CanEdit | Should -BeTrue
            $Policy.ProtectedFromAccidentalDeletion | Should -BeTrue
            $Policy.Modified | Should -Be ([datetime]::new(2026, 10, 20, 10, 15, 0, [System.DateTimeKind]::Utc))

            $Entry.Values['allowedAttributesEffective'] = @(, [System.Text.Encoding]::UTF8.GetBytes('description'))
            $Entry.Values.Remove('nTSecurityDescriptor')
            $Read = ConvertTo-PSGPOPasswordPolicy -Entry $Entry -EffectiveRights
            $Read.CanEdit | Should -BeFalse
            $Read.ProtectedFromAccidentalDeletion | Should -BeFalse
        }

        It 'Reads the password policy of the domain from its domain object' {
            $Entry = [pscustomobject]@{ DistinguishedName = 'DC=contoso,DC=com'; Attributes = @{
                    minPwdLength = @('14'); pwdHistoryLength = @('24'); pwdProperties = @('17'); minPwdAge = @('-864000000000'); maxPwdAge = @('-311040000000000')
                    lockoutThreshold = @('0'); lockoutDuration = @('-18000000000'); lockOutObservationWindow = @('-18000000000') } }
            $Policy = ConvertTo-PSGPODomainPasswordPolicy -Entry $Entry
            $Policy.IsDefault | Should -BeTrue
            $Policy.MinPasswordLength | Should -Be 14
            $Policy.ComplexityEnabled | Should -BeTrue
            $Policy.ReversibleEncryptionEnabled | Should -BeTrue
            $Policy.MaxPasswordAge | Should -Be ([TimeSpan]::FromDays(360))
        }
    }

    Describe 'The PSO that applies' {
        BeforeEach { $Store = New-TestStore }

        It 'Applies the PSO of the group of a user' {
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('amartin')
            $Result.AppliedPolicy | Should -Be 'PSO - Tier 0 Admins'
            $Result.Source | Should -Be 'Computed' -Because 'no domain controller to ask in memory'
            $Result.Settings.MinPasswordLength | Should -Be 20
            $Result.Candidates.Name | Should -Be @('PSO - Tier 0 Admins', 'Default domain password policy')
            $Result.Candidates.Status | Should -Be @('Applied', 'LowerPriority')
        }

        It 'Takes the lowest precedence, through nested groups too' {
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')
            $Result.AppliedPolicy | Should -Be 'PSO - Tier 1 Admins'
            $It50 = $Result.Candidates | Where-Object Name -EQ 'PSO - IT Staff'
            $It50.AppliesThrough | Should -Be @('Tier 1 Admins > IT Staff')
            $It50.Status | Should -Be 'LowerPriority'
        }

        It 'Ignores a domain local group, whatever its precedence (Windows)' {
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('jdupont')
            $Result.AppliedPolicy | Should -Be 'Default domain password policy'
            $Vpn = $Result.Candidates | Where-Object Name -EQ 'PSO - VPN Users'
            $Vpn.Status | Should -Be 'GroupIgnored'
            $Vpn.IgnoredGroups | Should -Be @('VPN Users')
            $Vpn.Reason | Should -BeLike '*only global security groups do*'
        }

        It 'Lets a domain local group pass its PSO on with Samba AD' {
            $Store.GroupRule = 'Security'
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('jdupont')
            $Result.AppliedPolicy | Should -Be 'PSO - VPN Users'
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')).AppliedPolicy | Should -Be 'PSO - VPN Users' -Because 'precedence 5 wins once its group counts'
        }

        It 'Prefers a PSO applied directly to the user to those of its groups' {
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('svc-backup')
            $Result.AppliedPolicy | Should -Be 'PSO - Backup account'
            ($Result.Candidates | Where-Object Name -EQ 'PSO - Service Accounts').Status | Should -Be 'DirectWins'
            ($Result.Candidates | Where-Object Name -EQ 'PSO - Backup account').AppliesThrough | Should -Be @('Direct')
        }

        It 'Breaks a tie of precedence with the smallest GUID' {
            $T1 = $Store.FindPolicy('PSO - Tier 1 Admins')
            $It = $Store.FindPolicy('PSO - IT Staff')
            $It.Precedence = $T1.Precedence
            $Store.SortPolicies()
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')).AppliedPolicy | Should -Be 'PSO - Tier 1 Admins' -Because '...4b02 is smaller than ...4b05'
            $It.Id = [guid]'00000000-0000-0000-0000-000000000001'
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')).AppliedPolicy | Should -Be 'PSO - IT Staff'
        }

        It 'Gives a group the PSO its members get through it' {
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('T1-Admins')
            $Result.Kind | Should -Be 'Group'
            $Result.AppliedPolicy | Should -Be 'PSO - Tier 1 Admins'
            ($Result.Candidates | Where-Object Name -EQ 'PSO - IT Staff').Status | Should -Be 'LowerPriority' -Because 'for its members, both reach them through groups'
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('VPN-Users')).AppliedPolicy | Should -Be 'Default domain password policy'
        }

        It 'Keeps the answer of the domain controller, and says when it differs' {
            $Account = $Store.ResolveAccount('amartin')
            $Other = $Store.FindPolicy('PSO - IT Staff')
            $Store | Add-Member -MemberType ScriptMethod -Name GetServerResultant -Value { param($Account) 'CN=PSO - IT Staff,CN=Password Settings Container,CN=System,DC=corp,DC=contoso,DC=com' } -Force
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Account
            $Result.Source | Should -Be 'DomainController'
            $Result.AppliedPolicy | Should -Be $Other.Name
            $Result.ComputedPolicy | Should -Be 'PSO - Tier 0 Admins'
            $Result.Differs | Should -BeTrue
        }

        It 'Finds a user or a group by name, account name or distinguished name' {
            $Store.ResolveAccount('CORP\amartin').Name | Should -Be 'Alice Martin'
            $Store.ResolveAccount('Alice Martin').SamAccountName | Should -Be 'amartin'
            $Store.ResolveAccount($Store.ResolveAccount('IT-Staff').DistinguishedName).Name | Should -Be 'IT Staff'
            { $Store.ResolveAccount('nobody') } | Should -Throw -ExpectedMessage "*No user or group named 'nobody'*"
            @($Store.FindAccounts('Tier')).Count | Should -Be 3
        }
    }

    Describe 'Policies of a directory' {
        It 'Reads them in memory from the users and groups of the directory and the policies of its description' {
            $Store = New-TestStore
            $Store.Policies.Count | Should -Be 7
            $Store.Policies[0].Name | Should -Be 'PSO - VPN Users' -Because 'by order of priority'
            $Store.Policies[0].DistinguishedName | Should -Be 'CN=PSO - VPN Users,CN=Password Settings Container,CN=System,DC=corp,DC=contoso,DC=com'
            $Store.DomainPolicy.MaxPasswordAge | Should -Be ([TimeSpan]::FromDays(42))
            $Store.ResolveAccount('amartin').PrimaryGroup | Should -Be 'CN=Domain Users,CN=Users,DC=corp,DC=contoso,DC=com' -Because 'its primary group by its SID'
            $Store.ResolveAccount('VPN-Users').GroupScope | Should -Be 'DomainLocal'
            $Store.FindPolicy('PSO - Service Accounts').MaxPasswordAge | Should -Be ([TimeSpan]::Zero)
        }

        It 'Reads them once for a directory, the sample of the module with its PSO' {
            $Directory = Import-PSGPODirectory -Path $DirectorySample
            $Store = Get-PSGPOPasswordPolicyStore -Directory $Directory
            [object]::ReferenceEquals((Get-PSGPOPasswordPolicyStore -Directory $Directory), $Store) | Should -BeTrue
            [object]::ReferenceEquals((Get-PSGPOPasswordPolicyStore -Directory $Directory -Force), $Store) | Should -BeFalse
            $Store.DomainPolicy.MinPasswordLength | Should -Be 10
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('adm-t0-amartin')).AppliedPolicy | Should -Be 'PSO - Tier 0 Admins'
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('amartin')).AppliedPolicy | Should -Be 'Default domain password policy'
            $Bare = Get-PSGPOPasswordPolicyStore -Directory ([GPOToolsDirectory]::new('corp.contoso.com'))
            $Bare.Policies.Count | Should -Be 0
            $Bare.DomainPolicy.MinPasswordLength | Should -Be 7 -Because 'a new domain'
        }

        It 'Reads the users and groups of a directory in memory again: an account made, a member added since' {
            $Directory = Import-PSGPODirectory -Path $DirectorySample
            $Store = Get-PSGPOPasswordPolicyStore -Directory $Directory
            $Group = $Directory.FindObject('GG-Tier0-Admins')
            $null = $Directory.AddGroupMember($Group, @($Directory.FindObject('bdurand')))
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')).AppliedPolicy | Should -Be 'Default domain password policy' -Because 'not read again yet'
            $Store.Refresh()
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')).AppliedPolicy | Should -Be 'PSO - Tier 0 Admins'
            $Store.Policies.Count | Should -Be 1 -Because 'the policies stay those of the store'
            (Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Directory.FindObject('bdurand')).Name | Should -Be 'PSO - Tier 0 Admins'
            $New = $Directory.NewObject($Group.GetParentDistinguishedName(), [GPOToolsUser]@{ Name = 'Zoe Martin'; ObjectClass = 'user'; SamAccountName = 'zmartin' }, $null, $false)
            $null = $Directory.AddGroupMember($Group, @($New))
            (Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $New).MinPasswordLength | Should -Be 20 -Because 'a new account of the group, read again for the generator'
        }

        It 'Says which account of a PSO of the description is unknown' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.PasswordPolicyData.Policies[0].appliesTo = @('ghost')
            { New-PSGPOMemoryPasswordPolicyStore -Directory $Directory } | Should -Throw "*applies to an unknown account: ghost*"
        }

        It 'Reads them from the domain controller: the policy of the domain object, the PSOs of the container, the rule of Samba AD' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'DC=corp,DC=contoso,DC=com' } {
                [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ minPwdLength = [string[]]@('12'); pwdProperties = [string[]]@('1'); maxPwdAge = [string[]]@('-9223372036854775808') } }
            }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'CN=Password Settings Container,*' } { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ cn = [string[]]@('Password Settings Container') } } }
            Mock Invoke-PSGPOLdapBinarySearch {
                New-BinaryEntry -DistinguishedName "CN=PSO - B,$SearchBase" -Text @{ name = 'PSO - B'; 'msDS-PasswordSettingsPrecedence' = '20'; 'msDS-MinimumPasswordLength' = '18' } -Binary @{ objectGUID = [guid]::NewGuid().ToByteArray() }
                New-BinaryEntry -DistinguishedName "CN=PSO - A,$SearchBase" -Text @{ name = 'PSO - A'; 'msDS-PasswordSettingsPrecedence' = '10'; 'msDS-MinimumPasswordLength' = '24' } -Binary @{ objectGUID = [guid]::NewGuid().ToByteArray() }
            }
            $Store = Get-PSGPOPasswordPolicyStore -Directory $Ldap
            $Store | Should -BeOfType ([GPOToolsLdapPasswordPolicyStore])
            $Store.GroupRule | Should -Be 'Security'
            $Store.DomainPolicy.MinPasswordLength | Should -Be 12
            $Store.DomainPolicy.MaxPasswordAge | Should -Be ([TimeSpan]::Zero)
            @($Store.Policies.Name) | Should -Be @('PSO - A', 'PSO - B')
            Should -Invoke Invoke-PSGPOLdapBinarySearch -Times 1 -Exactly -ParameterFilter {
                $Scope -eq 'OneLevel' -and $Filter -eq '(objectClass=msDS-PasswordSettings)' -and $Attribute -contains 'msDS-PSOAppliesTo' -and $SecurityMasks -eq 'Dacl'
            }
        }

        It 'Reads no PSO from a domain without a Password Settings Container' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Active Directory')
            $Ldap.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'DC=corp,DC=contoso,DC=com' } { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ minPwdLength = [string[]]@('7') } } }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'CN=Password Settings Container,*' } { }
            Mock Invoke-PSGPOLdapBinarySearch { }
            $Store = Get-PSGPOPasswordPolicyStore -Directory $Ldap
            $Store.Policies.Count | Should -Be 0
            $Store.GroupRule | Should -Be 'GlobalSecurity'
            Should -Invoke Invoke-PSGPOLdapBinarySearch -Times 0 -Exactly
        }

        It 'Says in the technical log why the policies cannot be read' {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Active Directory')
            $Ldap.ContainersRead = $true
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Invoke-PSGPOLdapSearch { throw 'The server is not operational.' }
            Mock Write-PSGPOLogEntry { }
            { Get-PSGPOPasswordPolicyStore -Directory $Ldap } | Should -Throw '*not operational*'
            Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Level -eq 'Error' -and $Message -eq 'The password policies of corp.contoso.com cannot be read from dc1.corp.contoso.com.' }
        }
    }

    Describe 'Checks of the settings' {
        BeforeEach {
            $Policy = [GPOToolsPasswordPolicy]::NewDefault()
            $Policy.Name = 'PSO'
            $Policy.Precedence = 1
        }

        It 'Accepts the settings of a new PSO of the Administrative Center' {
            @(Test-PSGPOPasswordPolicy -Policy $Policy) | Should -BeNullOrEmpty
        }

        It 'Refuses <Case>' -ForEach @(
            @{ Case = 'a PSO without name'; Change = { $Policy.Name = ' ' }; Message = 'The name is required.' }
            @{ Case = 'a name of 65 characters'; Change = { $Policy.Name = 'x' * 65 }; Message = 'The name has 64 characters at most.' }
            @{ Case = 'a precedence of 0'; Change = { $Policy.Precedence = 0 }; Message = 'The precedence is a number of 1 or more.' }
            @{ Case = 'a length of 256'; Change = { $Policy.MinPasswordLength = 256 }; Message = 'The minimum password length is between 0 and 255 characters.' }
            @{ Case = 'a history of 1025'; Change = { $Policy.PasswordHistoryCount = 1025 }; Message = 'The password history is between 0 and 1024 passwords.' }
            @{ Case = 'a threshold of 65536'; Change = { $Policy.LockoutThreshold = 65536 }; Message = 'The number of failed logon attempts is between 0 and 65535.' }
            @{ Case = 'a minimum age as long as the maximum'; Change = { $Policy.MinPasswordAge = $Policy.MaxPasswordAge }; Message = 'The minimum password age is shorter than the maximum password age.' }
            @{ Case = 'a reset after more than the lockout'; Change = { $Policy.LockoutThreshold = 5; $Policy.LockoutObservationWindow = [TimeSpan]::FromMinutes(60) }; Message = 'The failed logon attempts count is reset after a time no longer than the lockout duration.' }
            @{ Case = 'a lockout without reset'; Change = { $Policy.LockoutThreshold = 5; $Policy.LockoutObservationWindow = [TimeSpan]::Zero }; Message = 'With a lockout, the failed logon attempts count is reset after one minute or more.' }
            @{ Case = 'a negative duration'; Change = { $Policy.MinPasswordAge = [TimeSpan]::FromDays(-1) }; Message = 'A duration cannot be negative.' }
        ) {
            & $Change
            @(Test-PSGPOPasswordPolicy -Policy $Policy) | Should -Contain $Message
        }

        It 'Accepts a password that never expires, and a lockout until an administrator unlocks the account' {
            $Policy.MaxPasswordAge = [TimeSpan]::Zero
            $Policy.MinPasswordAge = [TimeSpan]::FromDays(5)
            $Policy.LockoutThreshold = 5
            $Policy.LockoutDuration = [TimeSpan]::Zero
            $Policy.LockoutObservationWindow = [TimeSpan]::FromDays(1)
            @(Test-PSGPOPasswordPolicy -Policy $Policy) | Should -BeNullOrEmpty
        }

        It 'Says it in the language of the interface' {
            $Policy.Name = ''
            try {
                $null = Set-PSGPOLanguage -Language 'fr-FR'
                @(Test-PSGPOPasswordPolicy -Policy $Policy -Localized) | Should -Be @('Le nom est obligatoire.')
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }

        It 'Copies a PSO, its subjects apart, with the values read from the domain' {
            $Policy.AppliesTo.Add('CN=A,DC=corp')
            $Policy.DirectoryValues = @{ 'msDS-MinimumPasswordLength' = '7' }
            $Copy = $Policy.Clone()
            $Copy.AppliesTo.Add('CN=B,DC=corp')
            $Policy.AppliesTo.Count | Should -Be 1
            $Copy.Name | Should -Be 'PSO'
            $Copy.MaxPasswordAge | Should -Be ([TimeSpan]::FromDays(42))
            $Copy.DirectoryValues['msDS-MinimumPasswordLength'] | Should -Be '7'
        }
    }

    Describe 'Changes of the policies in memory' {
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Store = Get-PSGPOPasswordPolicyStore -Directory $Directory
        }

        It 'Creates a PSO in the container, once checked, with a name of its own' {
            $Policy = [GPOToolsPasswordPolicy]::NewDefault()
            $Policy.Name = 'PSO, new'
            $Policy.Precedence = 1
            $New = $Store.NewPolicy($Policy)
            $New.DistinguishedName | Should -Be 'CN=PSO\, new,CN=Password Settings Container,CN=System,DC=corp,DC=contoso,DC=com'
            $New.Id | Should -Not -Be ([guid]::Empty)
            $Store.Policies[0].Name | Should -Be 'PSO, new' -Because 'the list is by order of priority'
            { $Store.NewPolicy($Policy) } | Should -Throw -ExpectedMessage '*already exists*'
            $Policy.Name = 'Other'; $Policy.Precedence = 0
            { $Store.NewPolicy($Policy) } | Should -Throw -ExpectedMessage '*precedence*'
            $Store.CanCreate = $false
            $Policy.Precedence = 3
            { $Store.NewPolicy($Policy) } | Should -Throw -ExpectedMessage '*cannot create*'
        }

        It 'Changes, renames and applies a PSO, and keeps one protected from deletion' {
            $Policy = $Store.FindPolicy('PSO - Tier 0 Admins')
            $Changed = $Policy.Clone()
            $Changed.Name = 'PSO - T0'
            $Changed.MinPasswordLength = 24
            $null = $Store.SetPolicy($Policy, $Changed)
            $Policy.Name | Should -Be 'PSO - T0'
            $Policy.MinPasswordLength | Should -Be 24
            $Policy.DistinguishedName | Should -BeLike 'CN=PSO - T0,CN=Password Settings Container,*'
            $Store.AddSubject($Policy, $Store.ResolveAccount('jdupont'))
            $Policy.AppliesTo.Count | Should -Be 2
            $Store.RemoveSubject($Policy, $Store.ResolveAccount('T0-Admins').DistinguishedName)
            $Policy.AppliesTo | Should -Be @($Store.ResolveAccount('jdupont').DistinguishedName)
            { $Store.RemovePolicy($Policy) } | Should -Throw -ExpectedMessage '*protected from accidental deletion*'
            $Unprotected = $Policy.Clone(); $Unprotected.ProtectedFromAccidentalDeletion = $false
            $null = $Store.SetPolicy($Policy, $Unprotected)
            $Store.RemovePolicy($Policy)
            $Store.FindPolicy('PSO - T0') | Should -BeNullOrEmpty
        }

        It 'Changes nothing in a directory read only' {
            $Directory.IsReadOnly = $true
            $Policy = $Store.FindPolicy('PSO - Tier 2 Admins')
            $Changed = $Policy.Clone()
            $Changed.MinPasswordLength = 18
            { $Store.SetPolicy($Policy, $Changed) } | Should -Throw '*read-only*'
            $Policy.MinPasswordLength | Should -Be 14
            $New = [GPOToolsPasswordPolicy]::NewDefault(); $New.Name = 'X'; $New.Precedence = 1
            { $Store.NewPolicy($New) } | Should -Throw '*read-only*'
            $Store.FindPolicy('X') | Should -BeNullOrEmpty
            { $Store.RemovePolicy($Policy) } | Should -Throw '*read-only*'
        }

        It 'Gives a user the PSO applied to it at once: the generator follows it' {
            $New = [GPOToolsPasswordPolicy]::NewDefault()
            $New.Name = 'PSO - Helpdesk'
            $New.Precedence = 1
            $New.MinPasswordLength = 22
            $New.AppliesTo.Add($Store.ResolveAccount('jdupont').DistinguishedName)
            $null = $Store.NewPolicy($New)
            (Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('jdupont')).AppliedPolicy | Should -Be 'PSO - Helpdesk'
            (New-PSGPOPassword -Directory $Directory -Identity 'jdupont').Length | Should -BeGreaterOrEqual 22
        }

        It 'Keeps in the audit log what a change changed' {
            $Policy = $Store.FindPolicy('PSO - Tier 2 Admins')
            $Changed = $Policy.Clone()
            $Changed.MinPasswordLength = 15
            $Changed.AppliesTo.Add('CN=X,DC=corp')
            $Details = Get-PSGPOPasswordPolicyAuditDetail -Policy $Changed -Before $Policy
            $Details.Keys | Should -Be @('Name', 'MinPasswordLength', 'AddedSubjects')
            $Details.MinPasswordLength.Before | Should -Be 14
            $Details.MinPasswordLength.After | Should -Be 15
            $All = Get-PSGPOPasswordPolicyAuditDetail -Policy $Policy
            $All.MaxPasswordAge | Should -Be $Policy.MaxPasswordAge.ToString()
            $All.AppliesTo | Should -Be @($Policy.AppliesTo)
        }
    }

    Describe 'Changes of the policies over LDAP' {
        BeforeEach {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            $script:Refuse = @{}
            $script:Guid = [guid]::NewGuid()
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Set-PSGPODomainDeletionProtection { }
            Mock Invoke-PSGPOLdapBinarySearch -ParameterFilter { $Scope -eq 'Base' } { New-BinaryEntry -DistinguishedName $SearchBase -Text @{} -Binary @{ objectGUID = $script:Guid.ToByteArray() } }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
            Mock Invoke-PSGPOAddOnBeforeChange { }
            $Store = [GPOToolsLdapPasswordPolicyStore]::new($Ldap)
            $Store.CanCreate = $true
            $script:T1 = 'CN=T1-Admins,CN=Users,DC=corp,DC=contoso,DC=com'
            # A PSO as the domain controller gives it: its values as the domain has them.
            $script:Read = New-BinaryEntry -DistinguishedName "CN=PSO - T1,$($Store.GetContainer())" -Text @{
                name = 'PSO - T1'; 'msDS-PasswordSettingsPrecedence' = '20'; 'msDS-MinimumPasswordLength' = '16'; 'msDS-PasswordHistoryLength' = '24'
                'msDS-PasswordComplexityEnabled' = 'TRUE'; 'msDS-PasswordReversibleEncryptionEnabled' = 'FALSE'; 'msDS-MinimumPasswordAge' = '-864000000000'
                'msDS-MaximumPasswordAge' = '-155520000000000'; 'msDS-LockoutThreshold' = '10'; 'msDS-LockoutDuration' = '-18000000000'
                'msDS-LockoutObservationWindow' = '-18000000000'; 'msDS-PSOAppliesTo' = @($script:T1); allowedAttributesEffective = @('msDS-PasswordSettingsPrecedence', 'description')
            } -Binary @{ objectGUID = [guid]::NewGuid().ToByteArray() }
            $Policy = ConvertTo-PSGPOPasswordPolicy -Entry $script:Read -EffectiveRights
            $Store.Policies.Add($Policy)
        }

        It 'Reads whether the account may create PSOs, and the values of each one as the domain has them' {
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -eq 'DC=corp,DC=contoso,DC=com' } { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ minPwdLength = [string[]]@('7') } } }
            Mock Invoke-PSGPOLdapSearch -ParameterFilter { $SearchBase -like 'CN=Password Settings Container,*' } {
                [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ cn = [string[]]@('Password Settings Container'); allowedChildClassesEffective = [string[]]@('msDS-PasswordSettings') } }
            }
            Mock Invoke-PSGPOLdapBinarySearch -ParameterFilter { $Scope -eq 'OneLevel' } { $script:Read }
            $Store.CanCreate = $false
            $Store.Refresh()
            $Store.CanCreate | Should -BeTrue
            $Store.Policies[0].CanEdit | Should -BeTrue
            $Store.Policies[0].MaxPasswordAge | Should -Be ([TimeSpan]::FromDays(180))
            $Store.Policies[0].DirectoryValues['msDS-MinimumPasswordLength'] | Should -Be '16'
            $Store.Policies[0].DirectoryValues['msDS-PSOAppliesTo'] | Should -Be @($script:T1)
        }

        It 'Creates a PSO: its attributes, its protection, the GUID the domain gave, the add-ons and the audit log' {
            $New = [GPOToolsPasswordPolicy]::NewDefault()
            $New.Name = 'PSO - New'
            $New.Precedence = 7
            $New.ProtectedFromAccidentalDeletion = $true
            $New.MaxPasswordAge = [TimeSpan]::Zero
            $New.AppliesTo.Add($script:T1)
            $Made = $Store.NewPolicy($New)
            $script:Requests[0].Kind | Should -Be 'Add'
            $script:Requests[0].DistinguishedName | Should -Be "CN=PSO - New,$($Store.GetContainer())"
            $script:Requests[0].Values['msDS-PasswordSettingsPrecedence'] | Should -Be '7'
            $script:Requests[0].Values['msDS-MaximumPasswordAge'] | Should -Be '-9223372036854775808' -Because 'never, as the Administrative Center writes it'
            $script:Requests[0].Values['msDS-MinimumPasswordAge'] | Should -Be '-864000000000'
            $script:Requests[0].Values['msDS-PSOAppliesTo'] | Should -Be @($script:T1)
            $script:Requests[0].Values.Contains('description') | Should -BeFalse -Because 'no empty value is written'
            $Made.Id | Should -Be $script:Guid
            $Made.DirectoryValues['msDS-PasswordSettingsPrecedence'] | Should -Be '7'
            Should -Invoke Set-PSGPODomainDeletionProtection -Times 1 -Exactly -ParameterFilter { $Protected -and $DistinguishedName -eq $Made.DistinguishedName }
            Should -Invoke Invoke-PSGPOAddOnBeforeChange -Times 1 -Exactly
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter {
                $Action -eq 'NewPasswordPolicy' -and $ObjectClass -eq 'msDS-PasswordSettings' -and $ObjectName -eq 'PSO - New' -and $Details.Precedence -eq 7 -and $Details.AppliesTo -contains $script:T1
            }
        }

        It 'Changes only the values changed, from those the domain has: the subjects added and removed, the protection, a rename' {
            $Bob = 'CN=bdurand,CN=Users,DC=corp,DC=contoso,DC=com'
            $Changed = $Policy.Clone()
            $Changed.MinPasswordLength = 18
            $Changed.AppliesTo.Clear()
            $Changed.AppliesTo.Add($Bob)
            $Changed.Name = 'PSO - Tier 1'
            $Changed.ProtectedFromAccidentalDeletion = $true
            $null = $Store.SetPolicy($Policy, $Changed)
            $script:Requests[0].Kind | Should -Be 'Modify'
            $script:Requests[0].Changes | Should -Be @('Delete msDS-MinimumPasswordLength 16', 'Add msDS-MinimumPasswordLength 18', "Delete msDS-PSOAppliesTo $($script:T1)", "Add msDS-PSOAppliesTo $Bob")
            $script:Requests[1].Kind | Should -Be 'ModifyDN'
            $script:Requests[1].NewName | Should -Be 'CN=PSO - Tier 1'
            $Policy.DistinguishedName | Should -Be "CN=PSO - Tier 1,$($Store.GetContainer())"
            $Policy.DirectoryValues['msDS-MinimumPasswordLength'] | Should -Be '18' -Because 'the next change starts from the values written'
            Should -Invoke Set-PSGPODomainDeletionProtection -Times 1 -Exactly -ParameterFilter { $Protected -and $DistinguishedName -eq "CN=PSO - T1,$($Store.GetContainer())" }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter {
                $Action -eq 'SetPasswordPolicy' -and $Target -eq "CN=PSO - Tier 1,$($Store.GetContainer())" -and $Details.MinPasswordLength.After -eq 18 -and
                $Details.AddedSubjects -contains $Bob -and $Details.RemovedSubjects -contains $script:T1 -and -not $Details.Contains('Precedence')
            }
        }

        It 'Sends nothing when nothing changed: a PSO opened and saved as it was' {
            $null = $Store.SetPolicy($Policy, $Policy.Clone())
            $script:Requests.Count | Should -Be 0
        }

        It 'Says when the domain changed meanwhile, and why a deletion is refused' {
            $script:Refuse = @{ Modify = 'NoSuchAttribute' }
            $Changed = $Policy.Clone()
            $Changed.MinPasswordLength = 18
            { $Store.SetPolicy($Policy, $Changed) } | Should -Throw '*it changed in the domain meanwhile. Read the domain again, then try again.*'
            $Policy.MinPasswordLength | Should -Be 16 -Because 'nothing changed'
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
            $script:Refuse = @{ Delete = 'InsufficientAccessRights' }
            { $Store.RemovePolicy($Policy) } | Should -Throw "*The account cannot delete the password settings object 'PSO - T1'*Is it protected from accidental deletion?*"
            $Store.Policies | Should -Contain $Policy
            Should -Invoke Write-PSGPOLogEntry -Times 2 -Exactly -ParameterFilter { $Level -eq 'Error' -and $Source -eq 'LDAP' }
        }

        It 'Deletes a PSO, and says it in the audit log' {
            $Store.RemovePolicy($Policy)
            $script:Requests[0].Kind | Should -Be 'Delete'
            $script:Requests[0].DistinguishedName | Should -Be "CN=PSO - T1,$($Store.GetContainer())"
            $Store.Policies.Count | Should -Be 0
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'RemovePasswordPolicy' -and $ObjectName -eq 'PSO - T1' -and $Details.AppliesTo -contains $script:T1 }
        }

        It 'Asks the add-ons before any change' {
            Mock Invoke-PSGPOAddOnBeforeChange { throw 'Contoso: a ticket is required.' }
            $Changed = $Policy.Clone()
            $Changed.MinPasswordLength = 18
            { $Store.SetPolicy($Policy, $Changed) } | Should -Throw '*ticket is required*'
            { $Store.RemovePolicy($Policy) } | Should -Throw '*ticket is required*'
            $script:Requests.Count | Should -Be 0
        }
    }

    Describe 'Commands' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Lists the PSOs by order of priority, and the password policy of the domain' {
            $All = @(Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory)
            $All.Count | Should -Be 7
            $All[0].Name | Should -Be 'PSO - VPN Users'
            $All[0].PSObject.TypeNames[0] | Should -Be 'PSGPOTools.FineGrainedPasswordPolicy'
            @(Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier*').Count | Should -Be 3
            $Default = Get-PSGPODefaultPasswordPolicy -Directory $Directory
            $Default.MinPasswordLength | Should -Be 7
            $Default.PSObject.TypeNames[0] | Should -Be 'PSGPOTools.DefaultPasswordPolicy'
            $Default.PSObject.Properties.Name | Should -Not -Contain 'Precedence'
        }

        It 'Tells which PSO applies to a user, and why the others do not' {
            $Result = Get-PSGPOResultantPasswordPolicy -Directory $Directory -Identity bdurand
            $Result.PSObject.TypeNames[0] | Should -Be 'PSGPOTools.ResultantPasswordPolicy'
            $Result.AppliedPolicy | Should -Be 'PSO - Tier 1 Admins'
            $Result.Settings.MinPasswordLength | Should -Be 16
            $Result.Candidates.Status | Should -Be @('GroupIgnored', 'Applied', 'LowerPriority', 'LowerPriority')
            $Result.Candidates[0].PSObject.Properties.Name | Should -Not -Contain 'Policy'
            @('amartin', 'cpetit' | Get-PSGPOResultantPasswordPolicy -Directory $Directory).AppliedPolicy | Should -Be @('PSO - Tier 0 Admins', 'PSO - Tier 2 Admins')
            Get-PSGPOResultantPasswordPolicy -Directory $Directory -Identity nobody -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike '*No user or group*'
        }

        It 'Reads the domain of -Server' {
            Mock Get-PSGPODirectory { Import-PSGPODirectory -Path $SamplePath }
            (Get-PSGPODefaultPasswordPolicy -Server 'dc1.corp.contoso.com').MinPasswordLength | Should -Be 7
            @(Get-PSGPOFineGrainedPasswordPolicy -Server 'dc1.corp.contoso.com').Count | Should -Be 7
            (Get-PSGPOResultantPasswordPolicy -Server 'dc1.corp.contoso.com' -Identity 'svc-sql').AppliedPolicy | Should -Be 'PSO - Service Accounts'
            Should -Invoke Get-PSGPODirectory -Times 3 -Exactly -ParameterFilter { $Server -eq 'dc1.corp.contoso.com' }
        }

        It 'Creates a PSO with the settings of the Administrative Center, and applies it' {
            $New = New-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Helpdesk' -Precedence 25 -MinPasswordLength 12 -MaxPasswordAge 90.00:00:00 -AppliesTo 'jdupont', 'IT-Staff' -Confirm:$false
            $New.PSObject.TypeNames[0] | Should -Be 'PSGPOTools.FineGrainedPasswordPolicy'
            $New.PasswordHistoryCount | Should -Be 24
            $New.ComplexityEnabled | Should -BeTrue
            $New.ProtectedFromAccidentalDeletion | Should -BeTrue
            $New.MaxPasswordAge | Should -Be ([TimeSpan]::FromDays(90))
            $New.AppliesTo.Count | Should -Be 2
            (Get-PSGPOResultantPasswordPolicy -Directory $Directory -Identity jdupont).AppliedPolicy | Should -Be 'PSO - Helpdesk'
            { New-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Helpdesk' -Precedence 3 } | Should -Throw '*already exists*'
            { New-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - X' -Precedence 3 -AppliesTo 'nobody' } | Should -Throw '*No user or group*'
        }

        It 'Changes only what -WhatIf does not stop' {
            $null = Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 2 Admins' -MinPasswordLength 18 -WhatIf
            (Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 2 Admins').MinPasswordLength | Should -Be 14
            $null = New-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'X' -Precedence 1 -WhatIf
            Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'X' | Should -BeNullOrEmpty
            Remove-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - IT Staff' -WhatIf
            $null = Add-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - IT Staff' -Subject 'jdupont' -WhatIf
            (Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - IT Staff').AppliesTo.Count | Should -Be 1
        }

        It 'Changes, renames, applies and deletes PSOs' {
            $Set = Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 2 Admins' -NewName 'PSO - T2' -LockoutDuration 0 -ProtectedFromAccidentalDeletion $false -Confirm:$false
            $Set.Name | Should -Be 'PSO - T2'
            $Set.LockoutDuration | Should -Be ([TimeSpan]::Zero)
            $Set.LockoutThreshold | Should -Be 10 -Because 'what is not given does not change'
            (Add-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - T2' -Subject 'jdupont' -Confirm:$false).AppliesTo.Count | Should -Be 2
            (Add-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - T2' -Subject 'jdupont' -Confirm:$false).AppliesTo.Count | Should -Be 2 -Because 'it applies to it already'
            (Remove-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - T2' -Subject 'T2-Admins' -Confirm:$false).AppliesTo.Count | Should -Be 1
            (Remove-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - T2' -Subject 'CN=Gone,CN=Users,DC=corp,DC=contoso,DC=com' -Confirm:$false).AppliesTo.Count | Should -Be 1
            Remove-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - T2' -Confirm:$false
            Get-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - T2' | Should -BeNullOrEmpty
            Remove-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 0 Admins' -Confirm:$false -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike "*The password settings object 'PSO - Tier 0 Admins' is not deleted*protected from accidental deletion*"
            Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Nothing' -MinPasswordLength 1 -Confirm:$false -ErrorVariable Missing -ErrorAction SilentlyContinue
            "$Missing" | Should -BeLike "*No password settings object named 'PSO - Nothing'*"
            { Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier*' -NewName 'Y' -Confirm:$false } | Should -Throw '*renames one password settings object*'
            Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - IT Staff' -Precedence 5 -MinPasswordAge 120.00:00:00 -Confirm:$false -ErrorVariable Refused -ErrorAction SilentlyContinue
            "$Refused" | Should -BeLike '*The minimum password age is shorter than the maximum password age.*'
        }
    }

    Describe 'Texts of the PSO Manager' {
        AfterEach { $null = Set-PSGPOLanguage -Language 'en-US' }

        It 'Shows the settings of a PSO, singular and "never" included' {
            $Policy = [GPOToolsPasswordPolicy]::NewDefault()
            $Policy.Precedence = 3
            $Policy.MaxPasswordAge = [TimeSpan]::Zero
            $Policy.LockoutThreshold = 5
            $Policy.LockoutDuration = [TimeSpan]::Zero
            $Rows = @(Get-PSGPOPasswordPolicySettingRow -Policy $Policy)
            ($Rows | Where-Object Key -EQ 'Minimum password age').Value | Should -Be '1 day'
            ($Rows | Where-Object Key -EQ 'Maximum password age').Value | Should -Be 'The password never expires'
            ($Rows | Where-Object Key -EQ 'Account will be locked out').Value | Should -Be 'Until an administrator manually unlocks the account'
            Get-PSGPOPasswordPolicySummary -Policy $Policy | Should -Be '7 characters, history 24, never expires, locked out after 5 attempts'
            $null = Set-PSGPOLanguage -Language 'fr-FR'
            $Rows = @(Get-PSGPOPasswordPolicySettingRow -Policy $Policy)
            ($Rows | Where-Object Key -EQ 'Longueur minimale du mot de passe').Value | Should -Be '7 caractères'
            ($Rows | Where-Object Key -EQ 'Priorité').Value | Should -Be '3'
        }

        It 'Says what a group is, and why a PSO does not apply' {
            $Store = Get-PSGPOPasswordPolicyStore -Directory (Import-PSGPODirectory -Path $SamplePath)
            Get-PSGPOPasswordAccountKindText -Account $Store.ResolveAccount('VPN-Users') | Should -Be 'Domain local security group'
            Get-PSGPOPasswordAccountKindText -Account $Store.ResolveAccount('amartin') | Should -Be 'User'
            $Result = Resolve-PSGPOPasswordPolicy -Store $Store -Account $Store.ResolveAccount('bdurand')
            $Rows = @(foreach ($Candidate in $Result.Candidates) { ConvertTo-PSGPOPasswordCandidateRow -Candidate $Candidate -Result $Result -Store $Store })
            $Rows[0].Status | Should -Be 'Ignored'
            $Rows[0].Through | Should -Be 'Through VPN Users'
            $Rows[1].IsApplied | Should -BeTrue
            $Rows[2].Reason | Should -Be 'Not applied: PSO - Tier 1 Admins comes first (a lower precedence, or the same one and a smaller GUID).'
            $Rows[3].Name | Should -Be 'Default domain password policy'
            $null = Set-PSGPOLanguage -Language 'fr-FR'
            (ConvertTo-PSGPOPasswordCandidateRow -Candidate $Result.Candidates[0] -Result $Result -Store $Store).Reason |
                Should -Be 'Non appliqué : VPN Users ne transmet pas de paramètres de mot de passe. Seuls les groupes de sécurité globaux le font.'
        }
    }
}
