#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# What OADUC, now part of HGPM, left in a domain: the roles and the DHCP servers of its configuration
# (SYSVOL\<domain>\OADUC\Configuration.psd1), used with those of HGPM until one is changed, and its
# audit log, shown with the one of HGPM. The retention of its files is in PSGPOTools.Log.tests.ps1.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'
        # A domain in memory with the configuration of OADUC $Oaduc and the one of HGPM $Hgpm (none
        # when empty), in use.
        function New-OaducDomain {
            param([string]$Oaduc, [string]$Hgpm)
            $Made = Import-PSGPODirectory -Path $SamplePath
            if ($Oaduc) { $Made.OaducConfigurationBytes = [System.Text.Encoding]::UTF8.GetBytes($Oaduc) }
            if ($Hgpm) { $Made.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes($Hgpm)) }
            Use-PSGPODomainConfiguration -Directory $Made -Force
            $Made
        }
        function Get-SavedConfiguration { param($Domain) ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile() }
        # What a call says besides its result.
        function Get-StreamText { param([object[]]$Output, [type]$Kind) @($Output | Where-Object { $_ -is $Kind } | ForEach-Object { "$_" }) }

        # As OADUC wrote it: other settings of its own are not those of HGPM.
        $OaducText = @'
@{
    Audit = @{ Path = '\\files\oaduc-audit'; Tiers = @{ Tier1 = 'GG-Tier1' } }
    Delegation = @{
        Roles = @(
            @{ Name = 'Helpdesk'; Description = 'Of OADUC'; Tasks = @('ResetUserPasswords', 'UnlockUsers') }
            @{ Name = 'Phone book'; Tasks = @(); Permissions = @(@{ rights = @('ReadProperty', 'WriteProperty'); objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }) }
        )
    }
    Dhcp = @{
        Servers = @(
            @{ Name = 'Kea lab'; Kind = 'Kea'; Uri = 'http://10.0.0.51:8000/'; UserName = 'kea-api' }
            @{ Name = 'ISC lab'; Kind = 'Isc'; Host = '10.0.0.52'; Port = 7911; KeyName = 'omapi_key'; ConfigurationPath = '\\isc\dhcp\dhcpd.conf' }
        )
    }
    Interface = @{ Colour = 'blue' }
}
'@
    }
    AfterAll { Use-PSGPODomainConfiguration -Directory $null }

    Describe 'Configuration OADUC left in the domain' {
        It 'Changes nothing in a domain OADUC was never in' {
            $Domain = New-OaducDomain
            $Read = (Get-PSGPOConfiguration).Oaduc
            $Read.Path | Should -BeLike 'SYSVOL\corp.contoso.com\OADUC\Configuration.psd1*'
            $Read.Read | Should -BeTrue
            $Read.Exists | Should -BeFalse
            $Read.Problem | Should -BeNullOrEmpty
            @(Get-PSGPODelegationRole -Directory $Domain).Count | Should -Be 0
            @(Get-PSGPODhcpServerEntry).Count | Should -Be 0

            New-PSGPODelegationRole -Directory $Domain -Name 'Readers' -Task ReadUsers
            $Saved = Get-SavedConfiguration $Domain
            @($Saved.Keys) | Should -Be @('Delegation') -Because 'nothing of OADUC to copy: nothing said of it'
        }

        It 'Reads nothing without a domain' {
            Use-PSGPODomainConfiguration -Directory $null
            $Read = (Get-PSGPOConfiguration).Oaduc
            $Read.Path | Should -BeNullOrEmpty
            $Read.Read | Should -BeFalse
            @(Get-PSGPODelegationRoleList).Count | Should -Be 0
        }

        It 'Uses the roles and the DHCP servers of OADUC as they are, its configuration read once' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            $Roles = @(Get-PSGPODelegationRole -Directory $Domain)
            $Roles.Name | Should -Be @('Helpdesk', 'Phone book')
            $Roles.Source | Should -Be @('OADUC', 'OADUC')
            $Roles[0].Tasks | Should -Be @('ResetUserPasswords', 'UnlockUsers')
            $Roles[1].Permissions[0].objectType | Should -Be 'telephoneNumber'
            (Get-PSGPODelegationRoleByName -Name 'helpdesk').Description | Should -Be 'Of OADUC'
            $Entries = @(Get-PSGPODhcpServerEntry)
            @($Entries | ForEach-Object { $_['Name'] }) | Should -Be @('Kea lab', 'ISC lab')
            (New-PSGPODhcpServerFromEntry -Entry $Entries[0] -Directory $Domain).Uri | Should -Be 'http://10.0.0.51:8000/'

            $Read = (Get-PSGPOConfiguration).Oaduc
            $Read.Exists | Should -BeTrue
            $Read.Roles | Should -Be @('Helpdesk', 'Phone book')
            $Read.DhcpServers | Should -Be @('Kea lab', 'ISC lab')
            $Read.AuditPath | Should -Be '\\files\oaduc-audit'
            (Get-PSGPOConfiguration).DomainFileExists | Should -BeFalse -Because 'reading them writes nothing'
            $Domain.ReadConfigurationFile() | Should -BeNullOrEmpty

            # Not read again for this configuration; again when the domain is.
            $Domain.OaducConfigurationBytes = $null
            @(Get-PSGPODelegationRoleList).Count | Should -Be 2
            Use-PSGPODomainConfiguration -Directory $Domain -Force
            @(Get-PSGPODelegationRoleList).Count | Should -Be 0
        }

        It 'Lists the DHCP servers of OADUC after those authorized in the domain' {
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            Mock Read-PSGPOSysvolItem { , [System.Text.Encoding]::UTF8.GetBytes($OaducText) } -ParameterFilter { $Path -eq 'contoso.com\OADUC\Configuration.psd1' }
            Mock Read-PSGPOSysvolItem { } -ParameterFilter { $Path -eq 'contoso.com\PSGPOTools\Configuration.psd1' }
            Mock Get-PSGPODhcpAuthorizedServerList { [pscustomobject]@{ DnsName = 'dhcp01.contoso.com' } }
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            $Servers = @(Get-PSGPODhcpServerList -Directory $Directory)
            $Servers.Name | Should -Be @('dhcp01.contoso.com', 'Kea lab', 'ISC lab')
            $Servers[1] | Should -BeOfType [GPOToolsKeaDhcpServer]
        }

        It 'Grants a role of OADUC, and finds who holds it' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            $Container = 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com'
            Grant-PSGPODelegation -Directory $Domain -Identity $Container -Principal 'GG-Paris-Helpdesk' -Role 'Helpdesk' -Confirm:$false
            $Held = @(Get-PSGPORoleAssignment -Directory $Domain | Where-Object { $_.Role -eq 'Helpdesk' -and $_.DistinguishedName -eq $Container })
            $Held.State | Should -Be @('Granted')
            $Domain.ReadConfigurationFile() | Should -BeNullOrEmpty -Because 'granting a role does not change it'
        }

        It 'Gives the role and the server of HGPM when both have the same name, and says so' {
            $Domain = New-OaducDomain -Oaduc $OaducText -Hgpm "@{ Delegation = @{ Roles = @(@{ Name = 'HELPDESK'; Description = 'Of HGPM'; Tasks = @('UnlockUsers') }, @{ Name = 'Readers'; Tasks = @('ReadUsers') }) }; Dhcp = @{ Servers = @(@{ Name = 'kea lab'; Kind = 'Kea'; Uri = 'http://10.0.0.99:8000/' }) } }"
            $Output = @(Get-PSGPODelegationRole -Directory $Domain -Verbose 4>&1)
            $Roles = @($Output | Where-Object { $_ -is [GPOToolsDelegationRole] })
            $Roles.Name | Should -Be @('HELPDESK', 'Readers', 'Phone book') -Because 'those of HGPM first'
            $Roles.Source | Should -Be @('HGPM', 'HGPM', 'OADUC')
            $Roles[0].Description | Should -Be 'Of HGPM'
            Get-StreamText $Output ([System.Management.Automation.VerboseRecord]) | Should -Contain "The role 'Helpdesk' of OADUC is left out: HGPM has one of the same name."
            $Entries = @(Get-PSGPODhcpServerEntry)
            @($Entries | ForEach-Object { $_['Name'] }) | Should -Be @('kea lab', 'ISC lab')
            $Entries[0]['Uri'] | Should -Be 'http://10.0.0.99:8000/'
        }

        It 'Reads one role and one server written without their list' {
            # OADUC 0.1 could write the list of one entry as the entry itself.
            $null = New-OaducDomain -Oaduc "@{ Delegation = @{ Roles = @{ Name = 'Helpdesk'; Tasks = 'UnlockUsers'; Permissions = @{ rights = 'ReadProperty'; objectType = 'mail' } } }; Dhcp = @{ Servers = @{ Name = 'Kea lab'; Kind = 'Kea'; Uri = 'http://10.0.0.51:8000/' } } }"
            $Role = @(Get-PSGPODelegationRoleList)
            $Role.Count | Should -Be 1
            $Role[0].Name | Should -Be 'Helpdesk'
            $Role[0].Tasks | Should -Be @('UnlockUsers')
            $Role[0].Permissions.Count | Should -Be 1
            @(Get-PSGPODhcpServerEntry).Count | Should -Be 1
        }

        It 'Leaves out a configuration of OADUC that <Case>, says why, and keeps that of HGPM' -ForEach @(
            @{ Case = 'is not PowerShell data'; Content = '@{ Delegation = '; Message = '*it is not PowerShell data*' }
            @{ Case = 'runs code'; Content = '@{ Delegation = @{ Roles = (Get-Date) } }'; Message = '*it is not PowerShell data*' }
            @{ Case = 'has a role without a name'; Content = "@{ Delegation = @{ Roles = @(@{ Name = 'Good'; Tasks = 'ReadUsers' }, @{ Tasks = 'ReadUsers' }) } }"; Message = '*A role of Delegation.Roles has no Name.*' }
            @{ Case = 'has a task that does not exist'; Content = "@{ Delegation = @{ Roles = @(@{ Name = 'Good'; Tasks = 'Dance' }) } }"; Message = "*has the task 'Dance'*" }
            @{ Case = 'has a value where a table is expected'; Content = "@{ Delegation = 'none' }"; Message = '*Delegation must be a table*' }
            @{ Case = 'holds a secret of a DHCP server'; Content = "@{ Delegation = @{ Roles = @(@{ Name = 'Good'; Tasks = 'ReadUsers' }) }; Dhcp = @{ Servers = @(@{ Name = 'Kea'; Kind = 'Kea'; Uri = 'http://kea:8000/'; Password = 'x' }) } }"; Message = '*has the setting Password*' }
            @{ Case = 'has a relative path for its audit log'; Content = "@{ Audit = @{ Path = 'audit' } }"; Message = "*Audit.Path must be a full path*not 'audit'*" }
        ) {
            $Domain = New-OaducDomain -Oaduc $Content -Hgpm "@{ Delegation = @{ Roles = @(@{ Name = 'Readers'; Tasks = @('ReadUsers') }) }; NewGpo = @{ Status = 'UserOnly' } }"
            $Output = @(Get-PSGPODelegationRole -Directory $Domain 3>&1)
            $Warning = @(Get-StreamText $Output ([System.Management.Automation.WarningRecord]))
            $Warning.Count | Should -Be 1
            $Warning[0] | Should -BeLike "The configuration of OADUC SYSVOL\corp.contoso.com\OADUC\Configuration.psd1*is not used, its roles and its DHCP servers are left out: $Message"
            @($Output | Where-Object { $_ -is [GPOToolsDelegationRole] }).Name | Should -Be @('Readers')
            (Get-PSGPOConfiguration).Problem | Should -BeNullOrEmpty
            (Get-PSGPOConfiguration).Oaduc.Problem | Should -BeLike $Message
            (Get-PSGPOConfigurationData).NewGpo.Status | Should -Be 'UserOnly'

            # Nothing is copied, and its configuration is still read once it is right.
            New-PSGPODelegationRole -Directory $Domain -Name 'Lockouts' -Task UnlockUsers 3>$null
            $Saved = Get-SavedConfiguration $Domain
            @($Saved.Delegation.Roles).Name | Should -Be @('Readers', 'Lockouts')
            $Saved.ContainsKey('Oaduc') | Should -BeFalse
            $Domain.OaducConfigurationBytes = [System.Text.Encoding]::UTF8.GetBytes($OaducText)
            Use-PSGPODomainConfiguration -Directory $Domain -Force
            @(Get-PSGPODelegationRoleList).Name | Should -Be @('Readers', 'Lockouts', 'Helpdesk', 'Phone book')
        }

        It 'Leaves it out when it cannot be read' {
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            Mock Read-PSGPOSysvolItem { } -ParameterFilter { $Path -like '*\PSGPOTools\*' }
            Mock Read-PSGPOSysvolItem { throw 'smbclient //dc1/SYSVOL failed: NT_STATUS_ACCESS_DENIED' } -ParameterFilter { $Path -like '*\OADUC\*' }
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            "$(@(Get-PSGPODelegationRoleList 3>&1))" | Should -BeLike 'The configuration of OADUC \\dc1.contoso.com\SYSVOL\contoso.com\OADUC\Configuration.psd1 is not used*NT_STATUS_ACCESS_DENIED'
            @(Get-PSGPODhcpServerEntry 3>&1).Count | Should -Be 0 -Because 'read, and said, once'
            Should -Invoke Read-PSGPOSysvolItem -Times 1 -Exactly -ParameterFilter { $Path -like '*\OADUC\*' }
        }

        It 'Does not read it when the configuration of HGPM cannot be: it may say not to' {
            $Domain = New-OaducDomain -Oaduc $OaducText -Hgpm '@{ NewGpo = ' 3>$null
            @(Get-PSGPODelegationRoleList).Count | Should -Be 0
            (Get-PSGPOConfiguration).Oaduc.Read | Should -BeFalse
            { New-PSGPODelegationRole -Directory $Domain -Name 'Readers' -Task ReadUsers 3>$null } | Should -Throw '*cannot be read, its roles are not saved*'
        }

        It 'Reads it in the SYSVOL share of the domain controller, beside the one of HGPM' {
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $Directory.GetOaducConfigurationPath() | Should -Be '\\dc1.contoso.com\SYSVOL\contoso.com\OADUC\Configuration.psd1'
            Mock Read-PSGPOSysvolItem { , [byte[]](64, 123, 125) }
            [System.Text.Encoding]::ASCII.GetString($Directory.ReadOaducConfigurationFile()) | Should -Be '@{}'
            Should -Invoke Read-PSGPOSysvolItem -Times 1 -Exactly -ParameterFilter { $Share -eq 'SYSVOL' -and $Path -eq 'contoso.com\OADUC\Configuration.psd1' }
        }

        It 'Shares what it read with the worker of a window' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            $Clone = (Get-PSGPOConfigurationState).Clone()
            $Before = Get-PSGPOConfigurationState
            try {
                Set-PSGPOConfigurationState -State $Clone
                @(Get-PSGPODelegationRoleList).Count | Should -Be 2
            } finally { Set-PSGPOConfigurationState -State $Before }
            $Domain.OaducConfigurationBytes = $null
            @(Get-PSGPODelegationRoleList).Count | Should -Be 2 -Because 'the window does not read it again'
        }

        It 'Refuses a wrong Oaduc.Read or Oaduc.AuditPath' {
            $Base = Import-PowerShellDataFile (Get-PSGPODefaultConfigurationPath)
            "$(@(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Oaduc = @{ Read = 'yes' } })))" | Should -Be 'Oaduc.Read must be $true or $false.'
            "$(@(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Oaduc = @{ AuditPath = 'audit' } })))" | Should -BeLike 'Oaduc.AuditPath must be a full path*'
            @(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Oaduc = @{ AuditPath = '//files/oaduc-audit' } })).Count | Should -Be 0
        }
    }

    Describe 'Roles and DHCP servers of OADUC taken over by HGPM' {
        It 'Copies them all with the first change of a role, and reads those of OADUC no more' {
            $Domain = New-OaducDomain -Oaduc $OaducText -Hgpm "@{ NewGpo = @{ Status = 'UserOnly' }; Dhcp = @{ Servers = @(@{ Name = 'KEA LAB'; Kind = 'Kea'; Uri = 'http://10.0.0.99:8000/' }) } }"
            $Before = [System.Convert]::ToHexString($Domain.OaducConfigurationBytes)
            Set-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk' -Task ReadUsers
            $Saved = Get-SavedConfiguration $Domain
            @($Saved.Delegation.Roles | ForEach-Object { $_.Name }) | Should -Be @('Helpdesk', 'Phone book')
            $Saved.Delegation.Roles[0].Tasks | Should -Be @('ReadUsers')
            $Saved.Delegation.Roles[0].Description | Should -Be 'Of OADUC'
            $Saved.Delegation.Roles[1].Permissions[0].objectType | Should -Be 'telephoneNumber'
            @($Saved.Dhcp.Servers | ForEach-Object { $_.Name }) | Should -Be @('KEA LAB', 'ISC lab') -Because 'the server of HGPM wins'
            $Saved.Dhcp.Servers[0].Uri | Should -Be 'http://10.0.0.99:8000/'
            $Saved.Dhcp.Servers[1].Port | Should -Be 7911
            $Saved.NewGpo.Status | Should -Be 'UserOnly' -Because 'the other settings are kept'
            $Saved.Oaduc.Read | Should -BeFalse
            $Saved.Oaduc.AuditPath | Should -Be '\\files\oaduc-audit' -Because 'its history stays shown'

            @(Get-PSGPODelegationRole -Directory $Domain).Source | Should -Be @('HGPM', 'HGPM')
            (Get-PSGPOConfiguration).Oaduc.Read | Should -BeFalse
            (Get-PSGPOConfiguration).Oaduc.AuditPath | Should -Be '\\files\oaduc-audit'
            [System.Convert]::ToHexString($Domain.OaducConfigurationBytes) | Should -Be $Before -Because 'the configuration of OADUC is never written'
        }

        It 'Does not bring back a role deleted' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            Remove-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk'
            Use-PSGPODomainConfiguration -Directory $Domain -Force
            @(Get-PSGPODelegationRoleList).Name | Should -Be @('Phone book')
            Remove-PSGPODelegationRole -Directory $Domain -Name 'Phone book'
            @(Get-PSGPODelegationRole -Directory $Domain).Count | Should -Be 0
            @(Get-PSGPODhcpServerEntry | ForEach-Object { $_['Name'] }) | Should -Be @('Kea lab', 'ISC lab')
        }

        It 'Does not bring back the role of OADUC that one of HGPM hid' {
            $Domain = New-OaducDomain -Oaduc $OaducText -Hgpm "@{ Delegation = @{ Roles = @(@{ Name = 'Helpdesk'; Tasks = @('UnlockUsers') }) } }"
            Remove-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk'
            @(Get-PSGPODelegationRole -Directory $Domain).Name | Should -Be @('Phone book')
        }

        It 'Copies them with a new role, the predefined ones, or a DHCP server registered or removed' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            New-PSGPODelegationRole -Directory $Domain -Name 'Readers' -Task ReadUsers
            @((Get-SavedConfiguration $Domain).Delegation.Roles | ForEach-Object { $_.Name }) | Should -Be @('Helpdesk', 'Phone book', 'Readers')
            { New-PSGPODelegationRole -Directory (New-OaducDomain -Oaduc $OaducText) -Name 'helpdesk' -Task ReadUsers } | Should -Throw '*already defined*' -Because 'the role of OADUC has this name'

            $Domain = New-OaducDomain -Oaduc $OaducText
            $Added = @(New-PSGPODelegationRole -Directory $Domain -Predefined -PassThru)
            $Added.Name | Should -Not -Contain 'Helpdesk' -Because 'the domain has it, of OADUC'
            (Get-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk').Description | Should -Be 'Of OADUC'

            $Domain = New-OaducDomain -Oaduc $OaducText
            Register-PSGPODhcpServer -Directory $Domain -Name 'kea lab' -KeaUri http://10.0.0.60:8000/
            $Saved = Get-SavedConfiguration $Domain
            @($Saved.Dhcp.Servers | ForEach-Object { "$($_.Name) $($_.Uri)".Trim() }) | Should -Be @('ISC lab', 'kea lab http://10.0.0.60:8000/')
            @($Saved.Delegation.Roles).Count | Should -Be 2 -Because 'the roles of OADUC with its servers'
            $Saved.Oaduc.Read | Should -BeFalse

            $Domain = New-OaducDomain -Oaduc $OaducText
            Unregister-PSGPODhcpServer -Directory $Domain -Name 'Kea lab' -Confirm:$false
            @(Get-PSGPODhcpServerEntry | ForEach-Object { $_['Name'] }) | Should -Be @('ISC lab')
            @(Get-PSGPODelegationRole -Directory $Domain).Name | Should -Be @('Helpdesk', 'Phone book')
        }

        It 'Copies the only role as a list of one' {
            $Domain = New-OaducDomain -Oaduc "@{ Delegation = @{ Roles = @{ Name = 'Helpdesk'; Tasks = 'UnlockUsers' } } }"
            Register-PSGPODhcpServer -Directory $Domain -Name 'Kea lab' -KeaUri http://10.0.0.51:8000/
            $Saved = Get-SavedConfiguration $Domain
            , $Saved.Delegation.Roles | Should -BeOfType [System.Array]
            @(Get-PSGPODelegationRole -Directory $Domain).Name | Should -Be @('Helpdesk')
            $Saved.Oaduc.ContainsKey('AuditPath') | Should -BeFalse -Because 'OADUC named no folder for its log'
        }

        It 'Writes nothing with -WhatIf, which says what would be copied' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            Mock Save-PSGPODomainConfiguration { }
            Remove-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk' -WhatIf
            Unregister-PSGPODhcpServer -Directory $Domain -Name 'Kea lab' -WhatIf
            Should -Invoke Save-PSGPODomainConfiguration -Times 0 -Exactly
            Get-PSGPOOaducTakeOverText | Should -Be ', and copy there the roles (2) and the DHCP servers (2) of OADUC'
            $null = New-OaducDomain
            Get-PSGPOOaducTakeOverText | Should -Be ''
        }

        It 'Leaves them where they are when another setting is saved' {
            $Domain = New-OaducDomain -Oaduc $OaducText
            Save-PSGPODomainConfiguration -Directory $Domain -Values @{ 'NewGpo.Status' = 'UserOnly' }
            @((Get-SavedConfiguration $Domain).Keys) | Should -Be @('NewGpo')
            @(Get-PSGPODelegationRoleList).Source | Should -Be @('OADUC', 'OADUC')
        }

        It 'Does not name the folder of its audit log when HGPM reads it already, in <Path>' -ForEach @(
            @{ Path = '\\files\oaduc-audit' }, @{ Path = '//FILES/oaduc-audit/' }, @{ Path = '\\files\oaduc-audit\' }
        ) {
            $Domain = New-OaducDomain -Oaduc $OaducText -Hgpm "@{ Audit = @{ Enabled = `$false; Path = '$Path' } }"
            Set-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk' -Task ReadUsers
            $Saved = Get-SavedConfiguration $Domain
            $Saved.Oaduc.Read | Should -BeFalse
            $Saved.Oaduc.ContainsKey('AuditPath') | Should -BeFalse
        }
    }

    Describe 'Audit log of OADUC, shown with the one of HGPM' {
        BeforeAll {
            # A file of the log of $Format: its lines chained, a change per time (yyyy-MM-dd HH:mm).
            function Write-AuditFile {
                param([string]$Path, [string]$Format, [string[]]$Time, [string]$Action = 'ResetPassword', [string]$Tier = 'Tier1')
                $null = New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force
                $Previous = $null
                $Lines = foreach ($One in $Time) {
                    $When = [datetime]::SpecifyKind([datetime]::ParseExact($One, 'yyyy-MM-dd HH:mm', [cultureinfo]::InvariantCulture), 'Utc')
                    $Entry = [ordered]@{ Format = $Format; Time = $When.ToString('o'); Domain = 'corp.contoso.com'; Account = 'CORP\tech1'; Computer = 'PC1'; Action = $Action; Target = 'CN=Alice'; ObjectClass = 'user'; ObjectName = 'Alice'; Tier = $Tier; Details = @{ MustChange = $true } }
                    $Previous = Add-PSGPOAuditChain -Line (ConvertTo-Json -InputObject $Entry -Compress) -Previous $Previous
                    $Previous
                }
                [System.IO.File]::WriteAllText($Path, ($Lines -join "`n") + "`n")
            }
            $DataBefore = $env:OADUC_DATA_PATH
        }
        BeforeEach {
            $Root = Join-Path $TestDrive "log-$([guid]::NewGuid())"
            $Hgpm = Join-Path $Root 'hgpm'
            $Own = Join-Path $Root 'oaduc'
            # The data of OADUC on this computer: none unless a test makes it.
            $env:OADUC_DATA_PATH = Join-Path $Root 'data'
            Write-AuditFile -Path (Join-Path $Hgpm 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1.jsonl') -Format 'PSGPOTools.Audit/1' -Time '2026-12-01 10:00', '2026-12-03 10:00' -Action 'SaveGpoFile'
        }
        AfterAll { $env:OADUC_DATA_PATH = $DataBefore }

        It 'Lists the changes of both in one folder, each with what wrote it, checked the same way' {
            $File = Join-Path $Hgpm 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1-oaduc.jsonl'
            Write-AuditFile -Path $File -Format 'OADUC.Audit/1' -Time '2026-12-02 10:00', '2026-12-04 10:00'
            $Read = @(Get-PSGPOAuditLog -Path $Hgpm)
            $Read.Module | Should -Be @('OADUC', 'HGPM', 'OADUC', 'HGPM') -Because 'newest first'
            $Read[0].Action | Should -Be 'ResetPassword'
            $Read[0].ObjectName | Should -Be 'Alice'
            $Read[0].Details.MustChange | Should -BeTrue
            @($Read | Where-Object Check -NE 'Verified').Count | Should -Be 0
            Get-PSGPOAuditActionText -Action $Read[0].Action | Should -Not -Be 'ResetPassword' -Because 'its actions have a text'

            # A line of OADUC changed is found too.
            $Lines = [System.IO.File]::ReadAllLines($File)
            $Lines[0] = $Lines[0].Replace('Alice', 'Mallory')
            [System.IO.File]::WriteAllLines($File, $Lines)
            @(Get-PSGPOAuditLog -Path $Hgpm | Where-Object Module -EQ 'OADUC').Check | Should -Be @('Altered', 'Verified')
        }

        It 'Leaves out the lines of a format it does not know' {
            Write-AuditFile -Path (Join-Path $Hgpm 'Tier1' 'other.jsonl') -Format 'Other.Audit/1' -Time '2026-12-02 10:00'
            @(Get-PSGPOAuditLog -Path $Hgpm).Module | Should -Be @('HGPM', 'HGPM')
        }

        It 'Reads the folder the configuration of OADUC names, by default only' {
            Write-AuditFile -Path (Join-Path $Own 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1-oaduc.jsonl') -Format 'OADUC.Audit/1' -Time '2026-12-02 10:00'
            # A file of HGPM there is not of OADUC: another log.
            Write-AuditFile -Path (Join-Path $Own 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1.jsonl') -Format 'PSGPOTools.Audit/1' -Time '2026-12-02 11:00'
            $null = New-OaducDomain -Oaduc "@{ Audit = @{ Path = '$Own' } }" -Hgpm "@{ Audit = @{ Path = '$Hgpm' } }"
            @(Get-PSGPOAuditLog).Module | Should -Be @('HGPM', 'OADUC', 'HGPM')
            @(Get-PSGPOAuditLog -Action 'Reset*').Count | Should -Be 1 -Because 'the filters apply to it'
            @(Get-PSGPOAuditLog -Domain 'other.contoso.com').Count | Should -Be 0
            @(Get-PSGPOAuditLog -Path $Hgpm).Module | Should -Be @('HGPM', 'HGPM') -Because 'the folder given is read alone'
        }

        It 'Reads the folder of Oaduc.AuditPath once HGPM took over the roles of OADUC' {
            Write-AuditFile -Path (Join-Path $Own 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1-oaduc.jsonl') -Format 'OADUC.Audit/1' -Time '2026-12-02 10:00'
            $Domain = New-OaducDomain -Oaduc "@{ Audit = @{ Path = '$Own' }; Delegation = @{ Roles = @(@{ Name = 'Helpdesk'; Tasks = @('UnlockUsers') }) } }" -Hgpm "@{ Audit = @{ Path = '$Hgpm'; Enabled = `$false } }"
            Remove-PSGPODelegationRole -Directory $Domain -Name 'Helpdesk'
            (Get-SavedConfiguration $Domain).Oaduc.AuditPath | Should -Be $Own
            $Domain.OaducConfigurationBytes = $null
            @(Get-PSGPOAuditLog).Module | Should -Be @('HGPM', 'OADUC', 'HGPM') -Because 'the folder of OADUC in SYSVOL may be deleted'
        }

        It 'Reads the folder of its data on the computer when OADUC had no central log' {
            Write-AuditFile -Path (Join-Path $env:OADUC_DATA_PATH 'Audit' 'corp.contoso.com-2026-12.jsonl') -Format 'OADUC.Audit/1' -Time '2026-12-02 10:00' -Tier ''
            $null = New-OaducDomain -Hgpm "@{ Audit = @{ Path = '$Hgpm' } }"
            @(Get-PSGPOAuditLog).Module | Should -Be @('HGPM', 'OADUC', 'HGPM')
        }

        It 'Does not list a change twice when both name the same folder, or the same share by another name' {
            Write-AuditFile -Path (Join-Path $Hgpm 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1-oaduc.jsonl') -Format 'OADUC.Audit/1' -Time '2026-12-02 10:00'
            $null = New-OaducDomain -Oaduc "@{ Audit = @{ Path = '$Hgpm' } }" -Hgpm "@{ Audit = @{ Path = '$Hgpm' } }"
            Get-PSGPOOaducAuditPath -Path $Hgpm | Should -BeNullOrEmpty
            Get-PSGPOOaducAuditPath -Path $Root | Should -BeNullOrEmpty -Because 'a folder below it is read with it'
            Get-PSGPOOaducAuditPath -Path (Join-Path $Hgpm 'Tier1') | Should -Be $Hgpm
            @(Get-PSGPOAuditLog).Count | Should -Be 3
            Mock Get-PSGPOOaducAuditPath { $Hgpm }
            @(Get-PSGPOAuditLog).Count | Should -Be 3
        }

        It 'Lists the changes of HGPM when the folder of OADUC is not there, and says so' {
            $null = New-OaducDomain -Oaduc "@{ Audit = @{ Path = '$Own' } }" -Hgpm "@{ Audit = @{ Path = '$Hgpm' } }"
            $Output = @(Get-PSGPOAuditLog 3>&1)
            Get-StreamText $Output ([System.Management.Automation.WarningRecord]) | Should -Be @("The audit log of OADUC is not read: the folder $Own is not there.")
            @($Output | Where-Object Module -EQ 'HGPM').Count | Should -Be 2
        }

        It 'Says what wrote each change in the CSV file' {
            Write-AuditFile -Path (Join-Path $Hgpm 'Tier1' 'corp.contoso.com-2026-12-CORP_tech1-PC1-oaduc.jsonl') -Format 'OADUC.Audit/1' -Time '2026-12-04 10:00'
            $Csv = Join-Path $Root 'log.csv'
            $null = Export-PSGPOAuditLogCsv -Entry @(Get-PSGPOAuditLog -Path $Hgpm) -Path $Csv
            @(Import-Csv -LiteralPath $Csv).Module | Should -Be @('OADUC', 'HGPM', 'HGPM')
        }

        It 'Imports and deletes the files of HGPM only' {
            $Old = Join-Path $Root 'old'
            Write-AuditFile -Path (Join-Path $Old 'contoso.com-2026-11.jsonl') -Format 'OADUC.Audit/1' -Time '2026-11-02 10:00'
            Write-AuditFile -Path (Join-Path $Old 'contoso.com-2026-10-oaduc.jsonl') -Format 'OADUC.Audit/1' -Time '2026-10-02 10:00'
            Mock New-PSGPODirectoryConnection { [System.IO.MemoryStream]::new() }
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            Mock Read-PSGPOSysvolItem { }
            $Output = @(Import-PSGPOAuditLog -Path $Old -Destination (Join-Path $Root 'central') -Directory $Directory -Remove -Confirm:$false 3>&1)
            Get-StreamText $Output ([System.Management.Automation.WarningRecord]) | Should -BeLike '2 file(s) not written by HGPM left as they are*'
            @(Get-ChildItem -LiteralPath $Old -File).Count | Should -Be 2 -Because '-Remove does not delete what is not imported'
            Test-Path -LiteralPath (Join-Path $Root 'central') | Should -BeFalse
        }
    }
}
