#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The actions on an account (PSGPOAccount.ps1, the methods of the directory, Enable-, Disable-,
# Unlock-PSGPOAccount, Set-PSGPOAccountPassword): in memory on the sample, the password checked as a
# domain controller would; over LDAP mocked, the requests and the audit log (PSGPOTools.Ldap.tests.ps1
# changes an account of the test OU of a real domain controller).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        $Alice = 'CN=Alice Martin,OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
        function ConvertTo-TestSecureString {
            param([string]$Text)
            $Secure = [securestring]::new()
            foreach ($Character in $Text.ToCharArray()) { $Secure.AppendChar($Character) }
            $Secure
        }
        # A connection that keeps the requests sent to it, in $script:Requests: their DN and their
        # values by attribute, the password as its text (the code clears its bytes once sent).
        function New-TestConnection {
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                    param($Request)
                    $Values = [ordered]@{}
                    foreach ($Modification in $Request.Modifications) {
                        $Values[$Modification.Name] = if ($Modification.Name -eq 'unicodePwd') { [System.Text.Encoding]::Unicode.GetString([byte[]]$Modification[0]) } else { "$($Modification[0])" }
                    }
                    $script:Requests.Add([pscustomobject]@{ DistinguishedName = $Request.DistinguishedName; Values = $Values })
                } -PassThru
        }
    }

    Describe 'Accounts of a directory in memory' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Finds an account by its DN, its account name, its user principal name or its name' {
            $Directory.FindAccount('amartin').DistinguishedName | Should -Be $Alice
            $Directory.FindAccount('CORP\amartin').DistinguishedName | Should -Be $Alice
            $Directory.FindAccount('amartin@corp.contoso.com').DistinguishedName | Should -Be $Alice
            $Directory.FindAccount($Alice.ToUpperInvariant()).Name | Should -Be 'Alice Martin'
            $Directory.FindAccount('Alice Martin').SamAccountName | Should -Be 'amartin' -Because 'not Alice Martin (T0)'
            $Directory.FindAccount('PAR-WS-001$').Name | Should -Be 'PAR-WS-001'
            $Directory.FindAccount('PAR-WS-001') | Should -BeOfType ([GPOToolsComputer])
            { $Directory.FindAccount('nobody') } | Should -Throw "*No user or computer 'nobody' in corp.contoso.com*"
            { $Directory.FindAccount('Domain Admins') } | Should -Throw '*No user or computer*' -Because 'a group has no account to act on'
            { $Directory.FindAccount(' ') } | Should -Throw '*account is required*'
            $null = $Directory.AddObject([GPOToolsUser]@{ Name = 'Alice Martin'; SamAccountName = 'amartin2'; ObjectClass = 'user'; DistinguishedName = 'CN=Alice Martin,OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' })
            { $Directory.FindAccount('Alice Martin') } | Should -Throw "*Several accounts are named 'Alice Martin'*give the distinguished name*"
        }

        It 'Disables and enables an account, a user or a computer, and only an account' {
            $Account = $Directory.FindAccount('amartin')
            $Directory.SetAccountEnabled($Account, $false)
            $Account.IsDisabled | Should -BeTrue
            $Account.UserAccountControl -band 0x2 | Should -Be 2
            $Directory.FindAccount('amartin').IsDisabled | Should -BeTrue -Because 'the object of the directory'
            $Directory.SetAccountEnabled($Account, $true)
            $Account.IsDisabled | Should -BeFalse
            $Account.UserAccountControl | Should -Be 0x200
            $Computer = $Directory.FindAccount('PAR-WS-001')
            $Directory.SetAccountEnabled($Computer, $false)
            $Computer.IsDisabled | Should -BeTrue
            $Group = @($Directory.GetObjects('CN=Users,DC=corp,DC=contoso,DC=com', $false) | Where-Object Name -EQ 'Domain Admins')[0]
            { $Directory.SetAccountEnabled($Group, $false) } | Should -Throw '*Domain Admins is not an account*'
            $Directory.IsReadOnly = $true
            { $Directory.SetAccountEnabled($Account, $false) } | Should -Throw '*read-only*'
            $Account.IsDisabled | Should -BeFalse
        }

        It 'Unlocks a user, and only a user' {
            $Account = $Directory.FindAccount('amartin')
            $Account.LockoutTime = [datetime]::UtcNow
            $Directory.UnlockAccount($Account)
            $Account.LockoutTime | Should -BeNullOrEmpty
            { $Directory.UnlockAccount($Directory.FindAccount('PAR-WS-001')) } | Should -Throw '*is not a user*'
        }

        It 'Resets the password of a user as the policy of the account asks, to change at the next logon, unlocked' {
            $Account = $Directory.FindAccount('amartin')
            $Account.LockoutTime = [datetime]::UtcNow
            { $Directory.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#w'), $true, $false) } | Should -Throw "*policy 'Default domain password policy' of the account asks 10 characters at least*"
            { $Directory.ResetPassword($Account, (ConvertTo-TestSecureString 'abcdefghijkl'), $true, $false) } | Should -Throw '*three of uppercase letters, lowercase letters, digits and symbols, and not a name of the account*'
            { $Directory.ResetPassword($Account, (ConvertTo-TestSecureString 'Amartin#2026x'), $true, $false) } | Should -Throw '*not a name of the account*'
            { $Directory.ResetPassword($Account, [securestring]::new(), $true, $false) } | Should -Throw '*new password is required*'
            $Directory.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $true, $false)
            $Account.PasswordLastSet | Should -BeNullOrEmpty -Because 'to change at the next logon'
            $Account.LockoutTime | Should -Not -BeNullOrEmpty -Because 'not unlocked'
            $Directory.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $false, $true)
            $Account.PasswordLastSet | Should -Not -BeNullOrEmpty
            $Account.LockoutTime | Should -BeNullOrEmpty
            $Admin = $Directory.FindAccount('adm-t0-amartin')
            { $Directory.ResetPassword($Admin, (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $true, $false) } | Should -Throw "*policy 'PSO - Tier 0 Admins' of the account asks 20 characters at least*"
            { $Directory.ResetPassword($Directory.FindAccount('PAR-WS-001'), (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $true, $false) } | Should -Throw '*is not a user*'
        }

        It 'Gives the policy of an account: its PSO, else the policy of the domain' {
            (Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Directory.FindAccount('adm-t0-amartin')).Name | Should -Be 'PSO - Tier 0 Admins'
            (Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Directory.FindAccount('amartin')).IsDefault | Should -BeTrue
            (Get-PSGPOAccountPasswordPolicy -Directory $Directory -Account $Directory.FindAccount('PAR-WS-001')).IsDefault | Should -BeTrue -Because 'a computer is not an account the policies know'
        }
    }

    Describe 'Accounts over LDAP' {
        BeforeEach {
            $Ldap = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Ldap.ContainersRead = $true
            $Ldap.Account = 'CORP\admin'
            $Account = [GPOToolsUser]@{ Name = 'Alice Martin'; SamAccountName = 'amartin'; ObjectClass = 'user'; DistinguishedName = $Alice; UserAccountControl = 0x200 }
            Mock New-PSGPODirectoryConnection { New-TestConnection }
            Mock Write-PSGPOAuditEntry { }
            Mock Write-PSGPOLogEntry { }
        }

        It 'Finds an account by its DN on the domain controller, or by its names below the domain' {
            Mock Invoke-PSGPOLdapSearch {
                [pscustomobject]@{ DistinguishedName = $Alice; Attributes = @{ objectClass = [string[]]@('top', 'person', 'organizationalPerson', 'user'); name = [string[]]@('Alice Martin'); sAMAccountName = [string[]]@('amartin') } }
                [pscustomobject]@{ DistinguishedName = 'CN=amartin,CN=Users,DC=corp,DC=contoso,DC=com'; Attributes = @{ objectClass = [string[]]@('top', 'user'); name = [string[]]@('amartin'); sAMAccountName = [string[]]@('amartin-old') } }
            }
            $Ldap.FindAccount('CORP\amartin').DistinguishedName | Should -Be $Alice -Because 'its account name, of the two found'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter {
                $Scope -eq 'Subtree' -and $SearchBase -eq 'DC=corp,DC=contoso,DC=com' -and $Filter -eq '(&(objectClass=user)(|(sAMAccountName=amartin)(sAMAccountName=amartin$)(userPrincipalName=amartin)(cn=amartin)))'
            }
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ objectClass = [string[]]@('top', 'user'); name = [string[]]@('Alice Martin'); sAMAccountName = [string[]]@('amartin') } } }
            $Ldap.FindAccount($Alice).Name | Should -Be 'Alice Martin'
            Should -Invoke Invoke-PSGPOLdapSearch -Times 1 -Exactly -ParameterFilter { $Scope -eq 'Base' -and $SearchBase -eq $Alice -and $Filter -eq '(objectClass=user)' -and $AllowMissing }
        }

        It 'Disables an account from its userAccountControl on the domain controller, and says it in the audit log' {
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ userAccountControl = [string[]]@('66048') } } }
            $Ldap.SetAccountEnabled($Account, $false)
            $script:Requests.Count | Should -Be 1
            $script:Requests[0].DistinguishedName | Should -Be $Alice
            $script:Requests[0].Values.userAccountControl | Should -Be '66050' -Because 'ACCOUNTDISABLE added to what the domain has'
            $Account.IsDisabled | Should -BeTrue
            $Account.UserAccountControl | Should -Be 66050
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter {
                $Action -eq 'DisableAccount' -and $Target -eq $Alice -and $ObjectClass -eq 'user' -and $ObjectName -eq 'Alice Martin' -and $Details.UserAccountControl.Before -eq 66048 -and $Details.UserAccountControl.After -eq 66050
            }
        }

        It 'Leaves an account already enabled as it is, without a line in the audit log' {
            Mock Invoke-PSGPOLdapSearch { [pscustomobject]@{ DistinguishedName = $SearchBase; Attributes = @{ userAccountControl = [string[]]@('512') } } }
            $Ldap.SetAccountEnabled($Account, $true)
            $script:Requests.Count | Should -Be 0
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Unlocks a user: its lockoutTime set to 0' {
            $Ldap.UnlockAccount($Account)
            $script:Requests[0].Values.lockoutTime | Should -Be '0'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'UnlockAccount' -and $Target -eq $Alice }
        }

        It 'Resets a password in one request, between quotes in UTF-16, and never says it' {
            $Ldap.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $true, $true)
            $script:Requests.Count | Should -Be 1
            $Values = $script:Requests[0].Values
            $Values.unicodePwd | Should -BeExactly '"Kp7#Wq2@xyzQ"'
            $Values.pwdLastSet | Should -Be '0' -Because 'to change at the next logon'
            $Values.lockoutTime | Should -Be '0' -Because 'unlocked'
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter {
                $Action -eq 'ResetPassword' -and $Details.MustChangePassword -and $Details.Unlocked -and (ConvertTo-Json $Details -Compress) -notmatch 'Kp7'
            }
            $Ldap.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $false, $false)
            @($script:Requests[0].Values.Keys) | Should -Be @('unicodePwd')
        }

        It 'Says why the domain controller refused a change, in the error and the technical log, and writes nothing to the audit log' {
            Mock New-PSGPODirectoryConnection {
                [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SendRequest -Value {
                        $Problem = [System.Exception]::new('A value in the request is invalid.')
                        $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = 'ConstraintViolation'; ErrorMessage = '0000052D: Constraint violation - check_password_restrictions: the password is too short.' })
                        throw $Problem
                    } -PassThru
            }
            { $Ldap.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#'), $true, $false) } | Should -Throw '*The password of Alice Martin was refused: a value does not meet the rules of the domain*the password is too short*'
            Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Level -eq 'Error' -and $Message -like "ResetPassword of $Alice on dc1.corp.contoso.com failed." }
            Should -Invoke Write-PSGPOAuditEntry -Times 0 -Exactly
        }

        It 'Explains the refusals of a domain controller' -ForEach @(
            @{ Code = 'InsufficientAccessRights'; Expected = '*Disabling Alice Martin was refused: the account CORP\admin has not the right to make it. Denied*' }
            @{ Code = 'UnwillingToPerform'; Expected = '*refused: the domain controller does not make it (a password needs an encrypted connection*' }
            @{ Code = 'NoSuchObject'; Expected = '*refused: the object is no longer in the directory*' }
            @{ Code = 'Other'; Expected = '*Disabling Alice Martin was refused: Denied' }
        ) {
            $Problem = [System.Exception]::new('Denied')
            $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = $Code; ErrorMessage = 'Denied' })
            Get-PSGPOLdapChangeErrorMessage -ErrorRecord ([System.Management.Automation.ErrorRecord]::new($Problem, 'x', 'NotSpecified', $null)) -Change 'Disabling Alice Martin' -Directory $Ldap | Should -BeLike $Expected
        }

        It 'Explains a password Samba 4.25 refuses with UnwillingToPerform as the policy it is, not as a connection in clear' {
            $Problem = [System.Exception]::new('The server cannot handle directory requests.')
            $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = 'UnwillingToPerform'; ErrorMessage = '0000052D: Unwilling to perform - check_password_restrictions: the password is too short.' })
            $Message = Get-PSGPOLdapChangeErrorMessage -ErrorRecord ([System.Management.Automation.ErrorRecord]::new($Problem, 'x', 'NotSpecified', $null)) -Change 'The password of Alice Martin' -Directory $Ldap
            $Message | Should -BeLike 'The password of Alice Martin was refused: a value does not meet the rules of the domain*the password is too short.'
            $Message | Should -Not -BeLike '*encrypted*'
        }

        It 'Asks the add-ons before any change, and writes nothing when one refuses' {
            Mock Invoke-PSGPOAddOnBeforeChange { throw 'Contoso: a ticket is required.' }
            { $Ldap.SetAccountEnabled($Account, $false) } | Should -Throw '*a ticket is required*'
            { $Ldap.ResetPassword($Account, (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ'), $true, $false) } | Should -Throw '*a ticket is required*'
            Should -Invoke New-PSGPODirectoryConnection -Times 0 -Exactly
            $Account.IsDisabled | Should -BeFalse
        }
    }

    Describe 'Commands' {
        BeforeEach { $Directory = Import-PSGPODirectory -Path $SamplePath }

        It 'Disables, enables and unlocks accounts, -WhatIf changing nothing' {
            Disable-PSGPOAccount -Directory $Directory -Identity amartin -WhatIf
            $Directory.FindAccount('amartin').IsDisabled | Should -BeFalse
            (Disable-PSGPOAccount -Directory $Directory -Identity amartin -PassThru).IsDisabled | Should -BeTrue
            Get-PSGPOObject -Directory $Directory -Container 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type User | Disable-PSGPOAccount -Directory $Directory
            @(Get-PSGPOObject -Directory $Directory -Container 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type User | Where-Object { -not $_.IsDisabled }) | Should -BeNullOrEmpty
            Enable-PSGPOAccount -Directory $Directory -Identity 'CORP\amartin'
            $Directory.FindAccount('amartin').IsDisabled | Should -BeFalse
            $Directory.FindAccount('amartin').LockoutTime = [datetime]::UtcNow
            (Unlock-PSGPOAccount -Directory $Directory -Identity amartin -PassThru).LockoutTime | Should -BeNullOrEmpty
            Disable-PSGPOAccount -Directory $Directory -Identity nobody -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike "*No user or computer 'nobody'*"
        }

        It 'Resets a password typed, or generated as long as the policy of the user asks, given once' {
            Set-PSGPOAccountPassword -Directory $Directory -Identity amartin -NewPassword (ConvertTo-TestSecureString 'Kp7#Wq2@xyzQ') -ChangePasswordAtLogon
            $Directory.FindAccount('amartin').PasswordLastSet | Should -BeNullOrEmpty
            $Generated = Set-PSGPOAccountPassword -Directory $Directory -Identity adm-t0-amartin -Generate -Unlock
            $Generated.PSObject.TypeNames[0] | Should -Be 'PSGPOTools.GeneratedPassword'
            $Generated.Password.Length | Should -BeGreaterOrEqual 20 -Because 'PSO - Tier 0 Admins'
            $Generated.MustChangePassword | Should -BeFalse
            $Directory.FindAccount('adm-t0-amartin').PasswordLastSet | Should -Not -BeNullOrEmpty
            (Set-PSGPOAccountPassword -Directory $Directory -Identity amartin -Generate -Kind Passphrase).Password | Should -MatchExactly '^([A-Z][a-z]+-){5}[A-Z][a-z]+\d$'
            $Before = $Directory.FindAccount('bdurand').PasswordLastSet
            Set-PSGPOAccountPassword -Directory $Directory -Identity bdurand -Generate -WhatIf | Should -BeNullOrEmpty
            $Directory.FindAccount('bdurand').PasswordLastSet | Should -Be $Before
            Set-PSGPOAccountPassword -Directory $Directory -Identity amartin -NewPassword (ConvertTo-TestSecureString 'short') -ErrorVariable Refused -ErrorAction SilentlyContinue
            "$Refused" | Should -BeLike '*asks 10 characters at least*'
            { Set-PSGPOAccountPassword -Directory $Directory -Server 'dc1' -Identity amartin -Generate } | Should -Throw '*not both*'
        }
    }
}
