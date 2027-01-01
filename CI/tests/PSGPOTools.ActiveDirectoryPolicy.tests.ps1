#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The password policies as the ActiveDirectory module has them (Get-ADFineGrainedPasswordPolicy,
# Set-ADDefaultDomainPasswordPolicy...), and what is only read: the trusts, the optional features,
# the service accounts, the groups of the token of an account. The requests go to a domain controller
# made for the tests (Fixtures/LdapServer.ps1). Nothing here needs a domain.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'LdapServer.ps1')
        $Domain = 'DC=hardenbox,DC=labo'
        $Container = "CN=Password Settings Container,CN=System,$Domain"
        $Paris = "OU=Paris,OU=Sites,$Domain"
        $Never = '-9223372036854775808'
        # The error a block throws
        function Get-TestError {
            param([scriptblock]$Block)
            try { $null = & $Block } catch { return $_ }
            $null
        }
        Mock Use-PSGPODomainConfiguration { }
        Mock Write-PSGPOLogEntry { }
        Mock Write-PSGPOAuditEntry { }
    }

    Describe 'The policies of the ActiveDirectory commands' {
        BeforeEach {
            Clear-PSGPOActiveDirectoryCache
            $Fake = New-TestLdapServer
            Add-TestLdapForest $Fake
            $Ldap = Get-TestLdapDirectory $Fake
            Mock Get-PSGPODirectory { $Ldap }
            Mock New-PSGPODirectoryConnection { New-TestLdapConnection $Fake }
        }
        AfterAll { Clear-PSGPOActiveDirectoryCache }

        Context 'Reading the fine-grained password policies' {
            It 'Gives the settings with the types and the names of Microsoft''s module' {
                $Policy = Get-ADFineGrainedPasswordPolicy -Identity Admins
                $Policy.PSObject.TypeNames[0] | Should -Be 'Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy'
                @($Policy.PSObject.Properties.Name) | Should -Be @('AppliesTo', 'ComplexityEnabled', 'DistinguishedName', 'LockoutDuration', 'LockoutObservationWindow', 'LockoutThreshold', 'MaxPasswordAge', 'MinPasswordAge',
                    'MinPasswordLength', 'Name', 'ObjectClass', 'ObjectGUID', 'PasswordHistoryCount', 'Precedence', 'ReversibleEncryptionEnabled')
                $Policy.Precedence | Should -Be 10
                $Policy.MinPasswordLength | Should -Be 16
                $Policy.MinPasswordAge | Should -Be ([timespan]::FromDays(1))
                $Policy.MaxPasswordAge | Should -Be ([timespan]::Zero) -Because 'zero is never, as in Microsoft''s module'
                $Policy.ComplexityEnabled | Should -BeTrue
                $Policy.ReversibleEncryptionEnabled | Should -BeFalse
                @($Policy.AppliesTo) | Should -Be @("CN=Staff,$Paris")
            }

            It 'Finds a policy by its name, its DN, its GUID, or the object itself' {
                $Policy = Get-ADFineGrainedPasswordPolicy -Identity Admins
                foreach ($Identity in 'admins', "CN=Admins,$Container", $Policy.ObjectGUID, $Policy) { (Get-ADFineGrainedPasswordPolicy -Identity $Identity).Name | Should -Be 'Admins' }
                (Get-TestError { Get-ADFineGrainedPasswordPolicy -Identity nothing }).Exception.GetType().Name | Should -Be 'ADIdentityNotFoundException'
                Get-ADFineGrainedPasswordPolicy -Identity nothing -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            }

            It 'Compares the durations of a filter as durations: <Filter>' -ForEach @(
                @{ Filter = 'MaxPasswordAge -eq 0'; Count = 1 }
                @{ Filter = 'MaxPasswordAge -gt "10.00:00:00"'; Count = 1 }
                @{ Filter = 'LockoutDuration -le "00:30:00" -and MinPasswordLength -ge 16'; Count = 1 }
                @{ Filter = 'LockoutDuration -gt "00:30:00"'; Count = 0 }
                @{ Filter = 'MinPasswordAge -lt "1.00:00:00"'; Count = 0 }
                @{ Filter = 'AppliesTo -eq "Staff" -and ComplexityEnabled -eq $true'; Count = 1 }
                @{ Filter = 'Precedence -lt 10'; Count = 0 }
            ) {
                @(Get-ADFineGrainedPasswordPolicy -Filter $Filter).Count | Should -Be $Count
            }

            It 'Gives the users and groups of a policy' {
                $Subject = @(Get-ADFineGrainedPasswordPolicySubject -Identity Admins)
                $Subject.Name | Should -Be 'Staff'
                $Subject[0].ObjectClass | Should -Be 'group'
                $Subject[0].SID.Value | Should -BeLike 'S-1-5-21-1-2-3-*'
            }
        }

        Context 'Changing the fine-grained password policies' {
            It 'Makes a policy whole, then its other attributes' {
                $Policy = New-ADFineGrainedPasswordPolicy -Name Services -Precedence 20 -MinPasswordLength 30 -MaxPasswordAge 0 -DisplayName 'Service accounts' -PassThru
                $Policy.Name | Should -Be 'Services'
                $Policy.MaxPasswordAge | Should -Be ([timespan]::Zero)
                @($Fake.Requests.Kind) | Should -Be @('Add', 'Modify')
                $Added = $Fake.Requests[0]
                $Added.DistinguishedName | Should -Be "CN=Services,$Container"
                $Added.Attribute['msDS-PasswordSettingsPrecedence'] | Should -Be '20'
                $Added.Attribute['msDS-MinimumPasswordLength'] | Should -Be '30'
                $Added.Attribute['msDS-MaximumPasswordAge'] | Should -Be $Never
                $Added.Attribute['msDS-MinimumPasswordAge'] | Should -Be '-864000000000'
                $Added.Attribute['msDS-PasswordReversibleEncryptionEnabled'] | Should -Be 'FALSE' -Because 'reversible encryption is only turned on when it is asked for'
                $Fake.Requests[1].Attribute['displayName'] | Should -Be 'Service accounts'
            }

            It 'Leaves nothing behind when the domain controller refuses the other attributes' {
                $Fake.Refuse = @{ Modify = 'ConstraintViolation' }
                (Get-TestError { New-ADFineGrainedPasswordPolicy -Name Undone -Precedence 30 -DisplayName x }).Exception.GetType().Name | Should -Be 'ADException'
                @($Fake.Requests.Kind) | Should -Be @('Add', 'Modify', 'Delete')
                $Fake.Entries.Contains("CN=Undone,$Container") | Should -BeFalse
            }

            It 'Refuses settings that do not go together, and a name that is taken, before it writes' {
                Get-TestError { New-ADFineGrainedPasswordPolicy -Name Bad -Precedence 20 -MinPasswordAge 50.00:00:00 } | Should -Not -BeNullOrEmpty
                (Get-TestError { New-ADFineGrainedPasswordPolicy -Name Admins -Precedence 20 }).Exception.GetType().Name | Should -Be 'ADIdentityAlreadyExistsException'
                $Fake.Requests.Count | Should -Be 0
            }

            It 'Writes only what changes' {
                Set-ADFineGrainedPasswordPolicy -Identity Admins -LockoutThreshold 3 -Precedence 10
                $Fake.Requests.Count | Should -Be 1
                @($Fake.Requests[0].Attribute.Keys) | Should -Be @('msDS-LockoutThreshold')
                $Fake.Requests[0].Attribute['msDS-LockoutThreshold'] | Should -Be '3'
                Set-ADFineGrainedPasswordPolicy -Identity Admins -LockoutThreshold 3
                $Fake.Requests.Count | Should -Be 1
                Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -Because 'a policy that did not change is not in the audit log'
            }

            It 'Writes the properties changed in an object with -Instance, and refuses AppliesTo there' {
                $Policy = Get-ADFineGrainedPasswordPolicy -Identity Admins
                $Policy.MinPasswordLength = 25
                Set-ADFineGrainedPasswordPolicy -Instance $Policy
                @($Fake.Requests[0].Attribute.Keys) | Should -Be @('msDS-MinimumPasswordLength')
                $Policy = Get-ADFineGrainedPasswordPolicy -Identity Admins
                $Policy.AppliesTo = 'x'
                (Get-TestError { Set-ADFineGrainedPasswordPolicy -Instance $Policy }).Exception.GetType().Name | Should -Be 'ADInvalidOperationException'
            }

            It 'Adds and removes users and groups in one change' {
                Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects amartin, Everybody
                $Fake.Requests.Count | Should -Be 1
                @($Fake.Requests[0].Attribute['msDS-PSOAppliesTo']) | Should -Be @("CN=Alice Martin,$Paris", "CN=Everybody,$Paris")
                Get-ADUser -Identity bdurand | Add-ADFineGrainedPasswordPolicySubject -Identity Admins
                Remove-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects amartin, Staff -Confirm:$false
                @((Get-ADFineGrainedPasswordPolicy -Identity Admins).AppliesTo) | Should -Be @("CN=Everybody,$Paris", "CN=Bob Durand,$Paris")
            }

            It 'Refuses a computer or an unknown name, and writes nothing of the call' {
                (Get-TestError { Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects amartin, nobody }).Exception.GetType().Name | Should -Be 'ADIdentityNotFoundException'
                (Get-TestError { Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects amartin, 'PC1$' }).Exception.GetType().Name | Should -Be 'ADInvalidOperationException'
                $Fake.Requests.Count | Should -Be 0
            }

            It 'Warns for a group whose members do not get the policy: <Type>' -ForEach @(@{ Type = 'Samba AD'; Count = 0 }, @{ Type = 'Windows'; Count = 1 }) {
                $Ldap.ServerType = $Type
                Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects Everybody -WarningVariable Warned -WarningAction SilentlyContinue
                @($Warned).Count | Should -Be $Count -Because 'Windows applies a policy through global groups, Samba through the domain local ones too'
            }

            It 'Deletes a policy, and nothing with -WhatIf' {
                Remove-ADFineGrainedPasswordPolicy -Identity Admins -WhatIf
                $Fake.Requests.Count | Should -Be 0
                Remove-ADFineGrainedPasswordPolicy -Identity Admins -Confirm:$false
                $Fake.Requests[0].Kind | Should -Be 'Delete'
                Get-ADFineGrainedPasswordPolicy -Filter * | Should -BeNullOrEmpty
            }
        }

        Context 'The policy that a user gets' {
            It 'Is the one the domain controller computed' {
                $Fake.Entries["CN=Alice Martin,$Paris"]['msDS-ResultantPSO'] = [object[]]@("CN=Admins,$Container")
                (Get-ADUserResultantPasswordPolicy -Identity amartin).Name | Should -Be 'Admins'
            }

            It 'Is nothing when the policy of the domain applies, and an error for an unknown user' {
                Get-ADUserResultantPasswordPolicy -Identity bdurand | Should -BeNullOrEmpty
                (Get-TestError { Get-ADUserResultantPasswordPolicy -Identity nobody }).Exception.GetType().Name | Should -Be 'ADIdentityNotFoundException'
            }
        }

        Context 'The password policy of the domain' {
            It 'Is read from the head of the domain' {
                $Policy = Get-ADDefaultDomainPasswordPolicy
                $Policy.PSObject.TypeNames[0] | Should -Be 'Microsoft.ActiveDirectory.Management.ADDefaultDomainPasswordPolicy'
                $Policy.DistinguishedName | Should -Be $Domain
                $Policy.MinPasswordLength | Should -Be 7
                $Policy.MaxPasswordAge | Should -Be ([timespan]::FromDays(42))
                $Policy.ComplexityEnabled | Should -BeTrue
                $Policy.ReversibleEncryptionEnabled | Should -BeFalse
                (Get-ADDefaultDomainPasswordPolicy -Identity hardenbox.labo).PasswordHistoryCount | Should -Be 24
            }

            It 'Is changed in one request, and the other bits of pwdProperties stay' {
                Set-ADDefaultDomainPasswordPolicy -Identity hardenbox.labo -MinPasswordLength 12 -ComplexityEnabled $false -ReversibleEncryptionEnabled $true -MaxPasswordAge 0 -WarningAction SilentlyContinue
                $Fake.Requests.Count | Should -Be 1
                $Fake.Requests[0].DistinguishedName | Should -Be $Domain
                $Fake.Requests[0].Attribute['pwdProperties'] | Should -Be '24' -Because 'bit 8 is not a setting of the command'
                $Fake.Requests[0].Attribute['minPwdLength'] | Should -Be '12'
                $Fake.Requests[0].Attribute['maxPwdAge'] | Should -Be $Never
            }

            It 'Is not written when nothing changes, when a value is wrong, or with -WhatIf' {
                Set-ADDefaultDomainPasswordPolicy -Identity HARDENBOX -MinPasswordLength 7 -ComplexityEnabled $null
                Get-TestError { Set-ADDefaultDomainPasswordPolicy -Identity HARDENBOX -MinPasswordAge 1.00:00:00 -MaxPasswordAge 1.00:00:00 } | Should -Not -BeNullOrEmpty
                Set-ADDefaultDomainPasswordPolicy -Identity HARDENBOX -MinPasswordLength 14 -WhatIf
                $Fake.Requests.Count | Should -Be 0
            }

            It 'Warns that a group policy puts its values back, on Windows only: <Type>' -ForEach @(@{ Type = 'Samba AD'; Count = 0 }, @{ Type = 'Windows'; Count = 1 }) {
                $Ldap.ServerType = $Type
                Set-ADDefaultDomainPasswordPolicy -Identity HARDENBOX -MinPasswordLength 12 -WarningVariable Warned -WarningAction SilentlyContinue
                @($Warned).Count | Should -Be $Count
            }
        }

        Context 'What is only read' {
            It 'Gives the optional features and where they are enabled' {
                $Feature = Get-ADOptionalFeature -Identity 'Recycle Bin Feature'
                $Feature.FeatureGUID | Should -Be ([guid]'766ddcd8-acd0-445e-f3b9-a7f9b6744f2a')
                @($Feature.EnabledScopes).Count | Should -Be 2
                @($Feature.FeatureScope) | Should -Be @('ForestOrConfigurationSet')
                "$($Feature.RequiredForestMode)" | Should -Be 'Windows2008R2Forest'
                (Get-ADOptionalFeature -Identity 766ddcd8-acd0-445e-f3b9-a7f9b6744f2a).Name | Should -Be 'Recycle Bin Feature'
            }

            It 'Gives a trust by its name or its NetBIOS name, and filters by its direction' {
                $Trust = Get-ADTrust -Identity fabrikam.com
                "$($Trust.Direction)" | Should -Be 'BiDirectional'
                "$($Trust.TrustType)" | Should -Be 'Uplevel'
                $Trust.ForestTransitive | Should -BeTrue
                $Trust.SelectiveAuthentication | Should -BeTrue
                $Trust.Source | Should -Be $Domain
                (Get-ADTrust -Identity FABRIKAM).Name | Should -Be 'fabrikam.com'
                @(Get-ADTrust -Filter "Direction -eq 'BiDirectional' -and ForestTransitive -eq `$true").Count | Should -Be 1
                (Get-TestError { Get-ADTrust -Filter "Direction -eq 'Up'" }).Exception.GetType().Name | Should -Be 'ADFilterParsingException'
            }

            It 'Gives the service accounts, and those of a computer' {
                @(Get-ADServiceAccount -Filter *).Name | Should -Be @('svc-web', 'svc-old')
                (Get-ADServiceAccount -Identity svc-web -Properties ManagedPasswordIntervalInDays).ManagedPasswordIntervalInDays | Should -Be 30
                (Get-ADServiceAccount -Identity 'svc-old$').ObjectClass | Should -Be 'msDS-ManagedServiceAccount'
                (Get-ADServiceAccount -Filter 'HostComputers -eq "PC1$"').Name | Should -Be 'svc-old'
                (Get-ADComputerServiceAccount -Identity PC1).Name | Should -Be 'svc-old'
            }

            It 'Gives the groups of the token of an account' {
                $Fake.Entries["CN=Alice Martin,$Paris"]['tokenGroups'] = (ConvertTo-TestLdapValue @(, [GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-5-21-1-2-3-513'))).ToArray()
                (Get-ADAccountAuthorizationGroup -Identity amartin).Name | Should -Be 'Domain Users'
            }

            It 'Says that a writable domain controller has no password replication policy' {
                (Get-TestError { Get-ADDomainControllerPasswordReplicationPolicy -Identity DC1 -Allowed }).Exception.GetType().Name | Should -Be 'ADInvalidOperationException'
            }

            It 'Leaves the writes that have no command here to those of the objects, as the documentation says' {
                $Configuration = "CN=Configuration,$Domain"
                Set-ADObject -Identity "CN=Partitions,$Configuration" -Add @{ uPNSuffixes = 'contoso.com' }
                Set-ADObject -Identity $Domain -Replace @{ managedBy = "CN=Alice Martin,$Paris" }
                Set-ADObject -Identity "CN=PC1,$Paris" -Add @{ 'msDS-HostServiceAccount' = "CN=svc-web,CN=Managed Service Accounts,$Domain" }
                Set-ADObject -Identity "CN=DC1,OU=Sites,$Domain" -Add @{ 'msDS-RevealOnDemandGroup' = "CN=Staff,$Paris" }
                Get-ADServiceAccount -Identity svc-web | Set-ADObject -Description Web
                Get-ADServiceAccount -Identity svc-web | Disable-ADAccount
                Get-ADServiceAccount -Identity svc-old | Remove-ADObject -Confirm:$false
                @($Fake.Requests | ForEach-Object { "$($_.Kind) $(@($_.Attribute.Keys) -join ',')".Trim() }) | Should -Be @('Modify uPNSuffixes', 'Modify managedBy', 'Modify msDS-HostServiceAccount', 'Modify msDS-RevealOnDemandGroup',
                    'Modify description', 'Modify userAccountControl', 'Delete')
            }

        }
    }
}
