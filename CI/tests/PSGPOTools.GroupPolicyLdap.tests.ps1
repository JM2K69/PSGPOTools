#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The commands named after the modules GroupPolicy and ActiveDirectory of Microsoft, called as the
# scripts written for these modules call them, against a real domain controller: only when
# PSGPOTOOLS_TEST_LDAP_SERVER names one of the domain of this computer and PSGPOTOOLS_TEST_LDAP_WRITE=1
# (with a Kerberos ticket on Linux). They write in one organizational unit only, made then deleted: OU=HGPM Tests at the root of
# the domain, or OU=HGPM Tests below the unit PSGPOTOOLS_TEST_OU gives (its distinguished name); and GPOs
# named 'HGPM Tests *', linked to that unit and to a site made then deleted, HGPM-Tests-<process>.
#   PSGPOTOOLS_TEST_LDAP_SERVER=dc.hardenbox.labo PSGPOTOOLS_TEST_LDAP_WRITE=1 PSGPOTOOLS_TEST_OU='OU=Lab,DC=hardenbox,DC=labo' \
#       pwsh -File CI/Invoke-Tests.ps1 -Path CI/tests/PSGPOTools.GroupPolicyLdap.tests.ps1
BeforeDiscovery {
    $Run = $env:PSGPOTOOLS_TEST_LDAP_SERVER -and $env:PSGPOTOOLS_TEST_LDAP_WRITE -eq '1'
}

BeforeAll {
    Get-Module HGPM | Remove-Module -Force
    Import-Module (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1') -Force

    # A password no policy of a domain refuses, made for each run and written nowhere.
    function New-TestPassword {
        $Text = -join @((1..10 | ForEach-Object { [char](Get-Random -Minimum 97 -Maximum 123) }), (1..6 | ForEach-Object { [char](Get-Random -Minimum 65 -Maximum 91) }), (1..5 | ForEach-Object { Get-Random -Maximum 10 }), '#%' | ForEach-Object { $_ })
        ConvertTo-SecureString $Text -AsPlainText -Force
    }

    # The unit of the tests, made for a block and deleted with what is below it.
    function New-TestUnit {
        param([string]$Name)
        $Root = (Get-ADDomain).DistinguishedName
        # These tests give no -Server, as the scripts do: they would write in the domain of this computer.
        $Asked = (Get-ADDomain -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER).DistinguishedName
        if ($Asked -ne $Root) { throw "PSGPOTOOLS_TEST_LDAP_SERVER is a domain controller of $Asked, and this computer is in $Root." }
        $Parent = if ($env:PSGPOTOOLS_TEST_OU) { $env:PSGPOTOOLS_TEST_OU } else { $Root }
        $Unit = "OU=$Name,$Parent"
        if (Get-ADOrganizationalUnit -Filter "Name -eq '$Name'" -SearchBase $Parent -SearchScope OneLevel) { Remove-TestUnit $Unit }
        New-ADOrganizationalUnit -Name $Name -Path $Parent -Description 'Tests of HGPM, deleted at the end' -ProtectedFromAccidentalDeletion $false
        $Unit
    }
    function Remove-TestUnit {
        param([string]$Unit)
        Get-ADObject -Filter * -SearchBase $Unit -Properties ProtectedFromAccidentalDeletion | Where-Object ProtectedFromAccidentalDeletion |
            ForEach-Object { Set-ADObject -Identity $_.DistinguishedName -ProtectedFromAccidentalDeletion $false }
        Remove-ADOrganizationalUnit -Identity $Unit -Recursive -Confirm:$false
    }
}

Describe 'The commands of ActiveDirectory against a domain controller' -Skip:(-not $Run) {
    BeforeAll {
        $Unit = New-TestUnit -Name 'HGPM Tests AD'
        $Secret = New-TestPassword
        $Dns = (Get-ADDomain).DNSRoot
    }
    AfterAll { if ($Unit) { Remove-TestUnit $Unit } }

    Context 'Accounts' {
        It 'Creates an organizational unit and reads it' {
            New-ADOrganizationalUnit -Name 'Other' -Path $Unit -Description 'one' -ProtectedFromAccidentalDeletion $false
            $Read = Get-ADOrganizationalUnit -Identity "OU=Other,$Unit" -Properties Description
            $Read.Name | Should -Be 'Other'
            $Read.Description | Should -Be 'one'
        }

        It 'Creates a user with its password, its properties and other attributes' {
            New-ADUser -Name 'Hgpm One' -SamAccountName 'hgpm.one' -GivenName 'Hgpm' -Surname 'One' -DisplayName 'Hgpm One' -UserPrincipalName "hgpm.one@$Dns" -Path $Unit `
                -AccountPassword $Secret -Enabled $true -Department 'IT' -Title 'Engineer' -OtherAttributes @{ info = 'a note'; otherTelephone = '1', '2' }
            $Read = Get-ADUser -Identity 'hgpm.one' -Properties Department, Title, info, otherTelephone, DisplayName
            $Read.DistinguishedName | Should -Be "CN=Hgpm One,$Unit"
            $Read.Enabled | Should -BeTrue
            $Read.GivenName | Should -Be 'Hgpm'
            $Read.Surname | Should -Be 'One'
            $Read.UserPrincipalName | Should -Be "hgpm.one@$Dns"
            $Read.ObjectClass | Should -Be 'user'
            $Read.Department | Should -Be 'IT'
            $Read.Title | Should -Be 'Engineer'
            $Read.info | Should -Be 'a note'
            @($Read.otherTelephone | Sort-Object) | Should -Be @('1', '2')
            $Read.ObjectGUID | Should -BeOfType ([guid])
            "$($Read.SID)" | Should -Match '^S-1-5-21-'
        }

        It 'Creates a disabled user without a password, returned by -PassThru, and users from a CSV' {
            $New = New-ADUser -Name 'Hgpm Two' -SamAccountName 'hgpm.two' -Path $Unit -PassThru
            $New.SamAccountName | Should -Be 'hgpm.two'
            $New.Enabled | Should -BeFalse
            "Name,SamAccountName,Path,Department`nHgpm Three,hgpm.three,""$Unit"",HR" | ConvertFrom-Csv | New-ADUser
            (Get-ADUser 'hgpm.three' -Properties Department).Department | Should -Be 'HR'
        }

        It 'Reads by name, distinguished name, GUID, SID and object' {
            $One = Get-ADUser 'hgpm.one'
            (Get-ADUser -Identity $One.DistinguishedName).SamAccountName | Should -Be 'hgpm.one'
            (Get-ADUser -Identity $One.ObjectGUID).SamAccountName | Should -Be 'hgpm.one'
            (Get-ADUser -Identity "$($One.SID)").SamAccountName | Should -Be 'hgpm.one'
            ($One | Get-ADUser).SamAccountName | Should -Be 'hgpm.one'
        }

        It 'Fails as ActiveDirectory does on an identity that does not exist: caught by its type' {
            $Caught = $null
            try { Get-ADUser -Identity 'hgpm.none' } catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] { $Caught = $_ }
            $Caught | Should -Not -BeNullOrEmpty
        }

        It 'Filters as ActiveDirectory: a text, a script block, a variable, a date, -LDAPFilter' {
            @(Get-ADUser -Filter "SamAccountName -like 'hgpm.*'" -SearchBase $Unit).Count | Should -Be 3
            (Get-ADUser -Filter { Department -eq 'IT' -and Enabled -eq $true } -SearchBase $Unit).SamAccountName | Should -Be 'hgpm.one'
            $Name = 'hgpm.two'
            (Get-ADUser -Filter "SamAccountName -eq '$Name'").Name | Should -Be 'Hgpm Two'
            (Get-ADUser -Filter { SamAccountName -eq $Name }).Name | Should -Be 'Hgpm Two'
            @(Get-ADUser -Filter 'Enabled -eq $false' -SearchBase $Unit).Count | Should -Be 2
            $Since = (Get-Date).AddHours(-1)
            @(Get-ADUser -Filter { whenCreated -gt $Since } -SearchBase $Unit).Count | Should -Be 3
            @(Get-ADUser -Filter { -not (Department -like '*') } -SearchBase $Unit).SamAccountName | Should -Be 'hgpm.two'
            (Get-ADUser -LDAPFilter '(department=HR)' -SearchBase $Unit).SamAccountName | Should -Be 'hgpm.three'
            @(Get-ADUser -Filter "SamAccountName -eq 'hgpm.none'") | Should -BeNullOrEmpty
        }

        It 'Reads every property with -Properties *' {
            $Read = Get-ADUser 'hgpm.one' -Properties *
            $Read.PasswordLastSet | Should -BeOfType ([datetime])
            $Read.whenCreated | Should -BeOfType ([datetime])
            $Read.LockedOut | Should -BeFalse
            $Read.CanonicalName | Should -BeLike "$Dns/*Hgpm One"
        }

        It 'Changes a user: its parameters, -Add, -Replace, -Remove and -Clear' {
            Set-ADUser 'hgpm.one' -Title 'Lead' -Office 'Paris' -Manager 'hgpm.two' -Replace @{ info = 'two' } -Add @{ otherTelephone = '3' }
            $Read = Get-ADUser 'hgpm.one' -Properties Title, Office, Manager, info, otherTelephone
            $Read.Title | Should -Be 'Lead'
            $Read.Office | Should -Be 'Paris'
            $Read.Manager | Should -Be "CN=Hgpm Two,$Unit"
            $Read.info | Should -Be 'two'
            @($Read.otherTelephone).Count | Should -Be 3
            Set-ADUser 'hgpm.one' -Clear info -Remove @{ otherTelephone = '1' }
            $Read = Get-ADUser 'hgpm.one' -Properties info, otherTelephone
            $Read.info | Should -BeNullOrEmpty
            @($Read.otherTelephone | Sort-Object) | Should -Be @('2', '3')
        }

        It 'Changes a user by -Instance, and by the pipeline' {
            $Read = Get-ADUser 'hgpm.three' -Properties Description
            $Read.Description = 'by instance'
            Set-ADUser -Instance $Read
            (Get-ADUser 'hgpm.three' -Properties Description).Description | Should -Be 'by instance'
            Get-ADUser -Filter "Department -eq 'HR'" -SearchBase $Unit | Set-ADUser -Description 'by pipeline'
            (Get-ADUser 'hgpm.three' -Properties Description).Description | Should -Be 'by pipeline'
        }

        It 'Disables, enables, unlocks, expires and protects an account' {
            Disable-ADAccount 'hgpm.one'
            (Get-ADUser 'hgpm.one').Enabled | Should -BeFalse
            Get-ADUser 'hgpm.one' | Enable-ADAccount
            (Get-ADUser 'hgpm.one').Enabled | Should -BeTrue
            Unlock-ADAccount 'hgpm.one'
            Set-ADAccountExpiration 'hgpm.one' -DateTime '2035-01-01'
            (Get-ADUser 'hgpm.one' -Properties AccountExpirationDate).AccountExpirationDate | Should -Be ([datetime]'2035-01-01')
            Clear-ADAccountExpiration 'hgpm.one'
            (Get-ADUser 'hgpm.one' -Properties AccountExpirationDate).AccountExpirationDate | Should -BeNullOrEmpty
            Set-ADAccountControl 'hgpm.one' -PasswordNeverExpires $true -AccountNotDelegated $true
            $Read = Get-ADUser 'hgpm.one' -Properties PasswordNeverExpires, AccountNotDelegated
            $Read.PasswordNeverExpires | Should -BeTrue
            $Read.AccountNotDelegated | Should -BeTrue
        }

        It 'Resets a password, and says when the policy of the domain refuses one' {
            $Before = (Get-ADUser 'hgpm.one' -Properties PasswordLastSet).PasswordLastSet
            Start-Sleep -Milliseconds 1200
            Set-ADAccountPassword 'hgpm.one' -Reset -NewPassword (New-TestPassword)
            (Get-ADUser 'hgpm.one' -Properties PasswordLastSet).PasswordLastSet | Should -BeGreaterThan $Before
            { Set-ADAccountPassword 'hgpm.one' -Reset -NewPassword (ConvertTo-SecureString 'a' -AsPlainText -Force) -ErrorAction Stop } | Should -Throw '*password*'
        }

        It 'Finds the disabled accounts' {
            @(Search-ADAccount -AccountDisabled -SearchBase $Unit).SamAccountName | Should -Contain 'hgpm.two'
            @(Search-ADAccount -AccountDisabled -SearchBase $Unit).SamAccountName | Should -Not -Contain 'hgpm.one'
        }
    }

    Context 'Groups' {
        It 'Creates groups, adds and removes members, and reads them, nested ones too' {
            New-ADGroup -Name 'hgpm-global' -SamAccountName 'hgpm-global' -GroupScope Global -GroupCategory Security -Path $Unit
            New-ADGroup 'hgpm-local' -GroupScope DomainLocal -Path $Unit -Description 'one'
            Add-ADGroupMember -Identity 'hgpm-global' -Members 'hgpm.one', 'hgpm.two'
            Add-ADGroupMember 'hgpm-local' -Members (Get-ADGroup 'hgpm-global')
            @((Get-ADGroupMember 'hgpm-global').SamAccountName | Sort-Object) | Should -Be @('hgpm.one', 'hgpm.two')
            (Get-ADGroupMember 'hgpm-local').objectClass | Should -Be 'group'
            @((Get-ADGroupMember 'hgpm-local' -Recursive).SamAccountName | Sort-Object) | Should -Be @('hgpm.one', 'hgpm.two')
            (Get-ADPrincipalGroupMembership 'hgpm.one').Name | Should -Contain 'hgpm-global'
            Remove-ADGroupMember 'hgpm-global' -Members 'hgpm.two' -Confirm:$false
            (Get-ADGroupMember 'hgpm-global').SamAccountName | Should -Be 'hgpm.one'
        }

        It 'Reads and changes a group' {
            $Read = Get-ADGroup 'hgpm-global' -Properties Members, MemberOf
            "$($Read.GroupScope)" | Should -Be 'Global'
            "$($Read.GroupCategory)" | Should -Be 'Security'
            @($Read.Members) | Should -Be @("CN=Hgpm One,$Unit")
            @($Read.MemberOf) | Should -Be @("CN=hgpm-local,$Unit")
            Set-ADGroup 'hgpm-local' -Description 'two' -ManagedBy 'hgpm.one'
            $Read = Get-ADGroup 'hgpm-local' -Properties Description, ManagedBy
            $Read.Description | Should -Be 'two'
            $Read.ManagedBy | Should -Be "CN=Hgpm One,$Unit"
        }

        It 'Adds and removes the groups of an account' {
            Add-ADPrincipalGroupMembership 'hgpm.three' -MemberOf 'hgpm-global'
            (Get-ADGroupMember 'hgpm-global').SamAccountName | Should -Contain 'hgpm.three'
            Remove-ADPrincipalGroupMembership 'hgpm.three' -MemberOf 'hgpm-global' -Confirm:$false
            (Get-ADGroupMember 'hgpm-global').SamAccountName | Should -Not -Contain 'hgpm.three'
        }
    }

    Context 'Computers and other objects' {
        It 'Creates, reads, changes and deletes a computer' {
            New-ADComputer -Name 'HGPMTESTPC' -SamAccountName 'HGPMTESTPC' -Path $Unit
            (Get-ADComputer 'HGPMTESTPC').SamAccountName | Should -Be 'HGPMTESTPC$'
            Set-ADComputer 'HGPMTESTPC' -Description 'a computer'
            (Get-ADComputer -Filter "Name -eq 'HGPMTESTPC'" -Properties Description).Description | Should -Be 'a computer'
            Remove-ADComputer 'HGPMTESTPC' -Confirm:$false
            Get-ADComputer -Filter "Name -eq 'HGPMTESTPC'" | Should -BeNullOrEmpty
        }

        It 'Renames and moves an object' {
            Rename-ADObject -Identity "CN=Hgpm Three,$Unit" -NewName 'Hgpm Four'
            (Get-ADUser 'hgpm.three').Name | Should -Be 'Hgpm Four'
            Get-ADUser 'hgpm.three' | Move-ADObject -TargetPath "OU=Other,$Unit"
            (Get-ADUser 'hgpm.three').DistinguishedName | Should -Be "CN=Hgpm Four,OU=Other,$Unit"
        }

        It 'Protects a unit from its deletion' {
            Set-ADOrganizationalUnit "OU=Other,$Unit" -ProtectedFromAccidentalDeletion $true
            (Get-ADOrganizationalUnit "OU=Other,$Unit" -Properties ProtectedFromAccidentalDeletion).ProtectedFromAccidentalDeletion | Should -BeTrue
            { Remove-ADOrganizationalUnit "OU=Other,$Unit" -Recursive -Confirm:$false -ErrorAction Stop } | Should -Throw
            Get-ADOrganizationalUnit "OU=Other,$Unit" | Should -Not -BeNullOrEmpty
            Set-ADOrganizationalUnit "OU=Other,$Unit" -ProtectedFromAccidentalDeletion $false
        }

        It 'Reads the domain, the forest, a domain controller, the root and the password policy' {
            $Domain = Get-ADDomain
            $Domain.DNSRoot | Should -Not -BeNullOrEmpty
            $Domain.NetBIOSName | Should -Not -BeNullOrEmpty
            "$($Domain.DomainSID)" | Should -Match '^S-1-5-21-'
            $Domain.PDCEmulator | Should -Not -BeNullOrEmpty
            (Get-ADForest).RootDomain | Should -Be $Domain.DNSRoot
            (Get-ADDomainController).Domain | Should -Be $Domain.DNSRoot
            (Get-ADRootDSE).defaultNamingContext | Should -Be $Domain.DistinguishedName
        }

        It 'Takes -Server, changes nothing with -WhatIf, and deletes' {
            (Get-ADUser 'hgpm.one' -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER).Name | Should -Be 'Hgpm One'
            Remove-ADUser 'hgpm.one' -WhatIf
            Get-ADUser 'hgpm.one' | Should -Not -BeNullOrEmpty
            Remove-ADUser 'hgpm.one' -Confirm:$false
            Get-ADUser 'hgpm.two' | Remove-ADUser -Confirm:$false
            Remove-ADGroup 'hgpm-local' -Confirm:$false
            @(Get-ADUser -Filter * -SearchBase $Unit).SamAccountName | Should -Be 'hgpm.three'
        }
    }
}

Describe 'The commands of GroupPolicy against a domain controller' -Skip:(-not $Run) {
    BeforeAll {
        $Unit = New-TestUnit -Name 'HGPM Tests GP'
        New-ADGroup -Name 'hgpm-gp-apply' -GroupScope Global -Path $Unit
        $First = "HGPM Tests A $PID"; $Second = "HGPM Tests B $PID"; $Third = "HGPM Tests C $PID"; $Renamed = "HGPM Tests D $PID"
        $Key = 'HKLM\Software\Policies\PSGPOTests'
        $Backups = Join-Path $TestDrive 'gpo'
        $null = New-Item -ItemType Directory -Path $Backups -Force
    }
    AfterAll {
        foreach ($Gpo in @(Get-GPO -All | Where-Object DisplayName -Match "^HGPM Tests [A-D] $PID$")) { Remove-GPO -Guid $Gpo.Id -Confirm:$false }
        Get-ADReplicationSite -Filter "Name -eq 'HGPM-Tests-$PID'" | Remove-ADReplicationSite -Confirm:$false
        if ($Unit) { Remove-TestUnit $Unit }
    }

    It 'Get-GPO on a name that does not exist: an error that does not stop, silent as HardenAD asks' {
        Get-GPO -Name $First -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        { Get-GPO -Name $First -ErrorAction Stop } | Should -Throw
    }

    It 'New-GPO creates a GPO, and refuses a name taken' {
        $Gpo = New-GPO -Name $First -Comment 'Tests of HGPM'
        $Gpo.DisplayName | Should -Be $First
        $Gpo.Id | Should -BeOfType ([guid])
        $Gpo.Id.Guid | Should -Match '^[0-9a-f-]{36}$'
        "$($Gpo.GpoStatus)" | Should -Be 'AllSettingsEnabled'
        $Gpo.Description | Should -Be 'Tests of HGPM'
        { New-GPO -Name $First -ErrorAction Stop } | Should -Throw
    }

    It 'Get-GPO reads by the exact name, by GUID, and all of them' {
        $Gpo = Get-GPO -Name $First
        (Get-GPO -Guid $Gpo.Id).DisplayName | Should -Be $First
        (Get-GPO -All).DisplayName | Should -Contain $First
        # Not a search: a part of the name finds nothing.
        Get-GPO -Name 'HGPM Tests' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'Set-, Get- and Remove-GPRegistryValue write the registry policies' {
        $null = Set-GPRegistryValue -Name $First -Key $Key -ValueName 'Number' -Type DWord -Value 7
        $null = Set-GPRegistryValue -Name $First -Key 'HKCU\Software\Policies\PSGPOTests' -ValueName 'Text' -Type String -Value 'é à'
        $null = Set-GPRegistryValue -Name $First -Key $Key -ValueName 'Many' -Type MultiString -Value 'a', 'b'
        (Get-GPRegistryValue -Name $First -Key $Key -ValueName 'Number').Value | Should -Be 7
        (Get-GPRegistryValue -Name $First -Key 'HKCU\Software\Policies\PSGPOTests' -ValueName 'Text').Value | Should -Be 'é à'
        @(Get-GPRegistryValue -Name $First -Key $Key).Count | Should -Be 2
        $null = Remove-GPRegistryValue -Name $First -Key $Key -ValueName 'Many'
        @(Get-GPRegistryValue -Name $First -Key $Key).Count | Should -Be 1
        $Gpo = Get-GPO -Name $First
        $Gpo.Computer.DSVersion | Should -BeGreaterThan 0
        $Gpo.Computer.SysvolVersion | Should -Be $Gpo.Computer.DSVersion
    }

    It 'Set-, Get- and Remove-GPPrefRegistryValue write the registry preferences' {
        $null = Set-GPPrefRegistryValue -Name $First -Context Computer -Action Update -Key 'HKLM\Software\PSGPOTests' -ValueName 'Pref' -Type DWord -Value 3
        @(Get-GPPrefRegistryValue -Name $First -Context Computer -Key 'HKLM\Software\PSGPOTests' -ValueName 'Pref')[0].Value | Should -Be 3
        $null = Remove-GPPrefRegistryValue -Name $First -Context Computer -Key 'HKLM\Software\PSGPOTests' -ValueName 'Pref'
        Get-GPPrefRegistryValue -Name $First -Context Computer -Key 'HKLM\Software\PSGPOTests' -ValueName 'Pref' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'New-GPLink and Set-GPLink take Yes and No, as HardenAD gives them' {
        $Link = New-GPLink -Name $First -Target $Unit -LinkEnabled Yes -Enforced No -Order 1
        $Link.Enabled | Should -BeTrue
        $Link.Enforced | Should -BeFalse
        $Link.Order | Should -Be 1
        { New-GPLink -Name $First -Target $Unit -ErrorAction Stop } | Should -Throw
        $Link = Set-GPLink -Name $First -Target $Unit -LinkEnabled No -Enforced Yes
        $Link.Enabled | Should -BeFalse
        $Link.Enforced | Should -BeTrue
        $null = Set-GPLink -Name $First -Target $Unit -LinkEnabled Yes -Enforced No
    }

    It 'Get- and Set-GPInheritance read and block the inheritance' {
        $Read = Get-GPInheritance -Target $Unit
        @($Read.GpoLinks).DisplayName | Should -Be $First
        @($Read.InheritedGpoLinks).Count | Should -BeGreaterThan 0
        (Set-GPInheritance -Target $Unit -IsBlocked Yes).GpoInheritanceBlocked | Should -BeTrue
        (Set-GPInheritance -Target $Unit -IsBlocked No).GpoInheritanceBlocked | Should -BeFalse
    }

    It 'Set-GPPermission filters a GPO as HardenAD does, and Get-GPPermission reads it' {
        $null = Set-GPPermission -Name $First -PermissionLevel GpoRead -TargetName 'Authenticated Users' -TargetType Group -Replace -Confirm:$false
        $null = Set-GPPermission -Name $First -PermissionLevel GpoApply -TargetName 'hgpm-gp-apply' -TargetType Group -Confirm:$false
        "$((Get-GPPermission -Name $First -TargetName 'hgpm-gp-apply' -TargetType Group).Permission)" | Should -Be 'GpoApply'
        "$((Get-GPPermission -Name $First -TargetName 'Authenticated Users' -TargetType Group).Permission)" | Should -Be 'GpoRead'
        @(Get-GPPermission -Name $First -All).Count | Should -BeGreaterThan 3
    }

    It 'Get-GPOReport gives the XML, and writes the HTML' {
        ([xml](Get-GPOReport -Name $First -ReportType Xml)).DocumentElement.LocalName | Should -Be 'GPO'
        $File = Join-Path $TestDrive 'report.html'
        Get-GPOReport -Name $First -ReportType Html -Path $File
        Get-Content -Raw -LiteralPath $File | Should -BeLike "*$First*"
    }

    It 'Backup-GPO, Restore-GPO and Import-GPO bring the settings back' {
        $Backup = Backup-GPO -Name $First -Path $Backups -Comment 'one'
        $Backup.Id | Should -BeOfType ([guid])
        $null = Set-GPRegistryValue -Name $First -Key $Key -ValueName 'Number' -Type DWord -Value 8
        $null = Restore-GPO -Name $First -Path $Backups -Confirm:$false
        (Get-GPRegistryValue -Name $First -Key $Key -ValueName 'Number').Value | Should -Be 7
        (Import-GPO -BackupId $Backup.Id -Path $Backups -TargetName $Second -CreateIfNeeded -Confirm:$false).DisplayName | Should -Be $Second
        (Get-GPRegistryValue -Name $Second -Key $Key -ValueName 'Number').Value | Should -Be 7
    }

    It 'Copy-GPO, and Rename-GPO by the pipeline' {
        (Copy-GPO -SourceName $First -TargetName $Third -Confirm:$false).DisplayName | Should -Be $Third
        (Get-GPO -Name $Third | Rename-GPO -TargetName $Renamed).DisplayName | Should -Be $Renamed
        Get-GPO -Name $Third -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'Writes the status and the comment set on the object, as GroupPolicy' {
        $Gpo = Get-GPO -Name $Second
        $Gpo.GpoStatus = 'UserSettingsDisabled'
        $Gpo.Description = 'changed'
        $Again = Get-GPO -Name $Second
        "$($Again.GpoStatus)" | Should -Be 'UserSettingsDisabled'
        $Again.Description | Should -Be 'changed'
    }

    It 'Changes nothing with -WhatIf, removes a link, then the GPOs' {
        Remove-GPO -Name $First -WhatIf
        Get-GPO -Name $First | Should -Not -BeNullOrEmpty
        $null = Get-GPO -Name $First | Remove-GPLink -Target $Unit -Confirm:$false
        @((Get-GPInheritance -Target $Unit).GpoLinks) | Should -BeNullOrEmpty
        Remove-GPO -Guid (Get-GPO -Name $First).Id -Confirm:$false
        Get-GPO -Name $Second | Remove-GPO -Confirm:$false
        Get-GPO -Name $First -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        Get-GPO -Name $Second -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'Deletes with a GPO the links the directory did not know of, the one of a site included: <_>' -ForEach 'Remove-PSGPO', 'Remove-GPO' {
        $Gpo = New-GPO -Name $First
        $Id = "$($Gpo.Id)".ToUpperInvariant()
        $Links = { @((@(Get-ADOrganizationalUnit -Identity $Unit -Properties gPLink) + @(Get-ADObject -Identity $Site -Properties gPLink)).gPLink | Where-Object { $_ -like "*$Id*" }) }
        # A site of the test, without subnet nor server, and another GPO linked to it.
        $Kept = "[LDAP://cn={31B2F340-016D-11D2-945F-00C04FB984F9},cn=policies,cn=system,$((Get-ADDomain).DistinguishedName);1]"
        New-ADReplicationSite -Name "HGPM-Tests-$PID"
        $Site = (Get-ADReplicationSite -Identity "HGPM-Tests-$PID").DistinguishedName
        Set-ADObject -Identity $Site -Replace @{ gPLink = $Kept }
        $Directory = Get-PSGPODirectory
        # As another administrator links it, the directory being read.
        foreach ($Target in $Unit, $Site) {
            $Old = "$((Get-ADObject -Identity $Target -Properties gPLink).gPLink)"
            Set-ADObject -Identity $Target -Replace @{ gPLink = "[LDAP://cn={$Id},cn=policies,cn=system,$((Get-ADDomain).DistinguishedName);0]$Old" }
        }
        (& $Links).Count | Should -Be 2
        if ($_ -eq 'Remove-PSGPO') { @((Remove-PSGPO -Name $First -Directory $Directory -NoBackup -Confirm:$false).Links).Count | Should -Be 2 }
        else { Remove-GPO -Name $First -WarningVariable Warnings; $Warnings | Should -BeNullOrEmpty }
        Get-GPO -Name $First -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        & $Links | Should -BeNullOrEmpty
        "$((Get-ADObject -Identity $Site -Properties gPLink).gPLink)" | Should -Be $Kept -Because 'the other links of the site stay'
        Remove-ADReplicationSite -Identity "HGPM-Tests-$PID" -Confirm:$false
    }

    It 'Names the accounts of the settings as GPMC, and not those of another domain' {
        $Group = Get-ADGroup -Identity 'hgpm-gp-apply'
        $Domain = Get-ADDomain
        $Names = & (Get-Module HGPM) { param($Text) Get-PSGPOAccountName -Directory (Get-PSGPODirectory) -Text $Text } @("*$($Group.SID),*$($Domain.DomainSID)-512", '*S-1-5-21-1-2-3-512')
        $Names.Count | Should -Be 2
        $Names["$($Group.SID)"] | Should -Be "$($Domain.NetBIOSName)\hgpm-gp-apply"
        $Names["$($Domain.DomainSID)-512"] | Should -BeLike "$($Domain.NetBIOSName)\*"
    }
}
