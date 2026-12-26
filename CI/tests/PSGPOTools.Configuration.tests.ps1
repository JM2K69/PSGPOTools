#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Configuration of HGPM (Get-PSGPOConfiguration): the defaults of the module, the
# configuration of the domain over them (SYSVOL\<domain>\PSGPOTools\Configuration.psd1, here in a
# directory in memory), and what they set for a new GPO.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'Directory.sample.json'
        # A domain in memory with the configuration $Content (none when empty), in use.
        function Set-DomainConfiguration {
            param([string]$Content)
            $script:Domain = Import-PSGPODirectory -Path $SamplePath
            if ($Content) { $script:Domain.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes($Content)) }
            Use-PSGPODomainConfiguration -Directory $script:Domain -Force
            $script:Domain
        }
    }
    AfterAll { Use-PSGPODomainConfiguration -Directory $null }

    Describe 'Configuration of PSGPOTools' {
        It 'Has the defaults of the module when the domain has no configuration, or without a domain' {
            Use-PSGPODomainConfiguration -Directory $null
            (Get-PSGPOConfiguration).Domain | Should -BeNullOrEmpty
            $Domain = Set-DomainConfiguration $null
            $Read = Get-PSGPOConfiguration
            $Read.Domain | Should -Be 'corp.contoso.com'
            $Read.DomainFileExists | Should -BeFalse
            $Read.DefaultPath | Should -BeLike '*Resources*Configuration.psd1'
            $Groups = $Read.Configuration.NewGpo.SecurityFilteringGroups
            $Groups.Create | Should -BeFalse
            $Groups.ApplyPrefix | Should -Be 'APPLY_'
            $Groups.DenyPrefix | Should -Be 'DENY_'
            $Groups.Scope | Should -Be 'Global'
            $Read.Configuration.NewGpo.Status | Should -Be 'Enabled'
        }

        It 'Writes a change to the audit log of its own domain, whichever was read last' {
            $Folders = foreach ($Name in 'read', 'changed') { (New-Item -ItemType Directory -Path (Join-Path $TestDrive "audit-$Name")).FullName }
            $Read, $Changed = foreach ($Folder in $Folders) { Set-DomainConfiguration "@{ Audit = @{ Path = '$Folder' } }" }
            Use-PSGPODomainConfiguration -Directory $Read
            Write-PSGPOAuditEntry -Directory $Changed -Action 'SetObject' -Target 'CN=Alice,DC=corp,DC=contoso,DC=com'
            @(Get-ChildItem -LiteralPath $Folders[0]).Count | Should -Be 0
            @(Get-ChildItem -LiteralPath $Folders[1]).Count | Should -Be 1
        }

        It 'Takes the keys of the configuration of the domain, the others keeping their default' {
            $Domain = Set-DomainConfiguration "@{ NewGpo = @{ Status = 'ComputerOnly'; SecurityFilteringGroups = @{ Create = `$true; ApplyPrefix = 'GPO-A-'; Scope = 'DomainLocal' } } }"
            $Read = Get-PSGPOConfiguration
            $Read.DomainFileExists | Should -BeTrue
            $Read.DomainPath | Should -BeLike 'SYSVOL\corp.contoso.com\PSGPOTools\Configuration.psd1*'

            $Read.Configuration.NewGpo.Status | Should -Be 'ComputerOnly'
            $Read.Configuration.NewGpo.DefaultName | Should -Be 'New Group Policy Object'
            $Groups = $Read.Configuration.NewGpo.SecurityFilteringGroups
            "$($Groups.Create) $($Groups.ApplyPrefix) $($Groups.DenyPrefix) $($Groups.Scope)" | Should -Be 'True GPO-A- DENY_ DomainLocal'
            Get-PSGPOFilteringGroupName -Role Apply -GpoName 'Proxy' | Should -Be 'GPO-A-Proxy'
        }

        It 'Leaves out a configuration that <Case>, and says why' -ForEach @(
            @{ Case = 'needs a newer console'; Content = "@{ Console = @{ MinimumVersion = '99.0' } }"; Message = '*this console is HGPM *, the domain needs 99.0 at least (Console.MinimumVersion)*' }
            @{ Case = 'has a wrong minimum version'; Content = "@{ Console = @{ MinimumVersion = 'latest' } }"; Message = "*Console.MinimumVersion must be a version of HGPM (0.1.14), not 'latest'*" }
            @{ Case = 'puts a group in both roles'; Content = "@{ Workflow = @{ Enabled = `$true; Approvers = 'Domain Admins, CORP\GPO-Tier1-Admins'; Creators = 'GPO-Tier1-Admins' } }"; Message = '*GPO-Tier1-Admins is in Workflow.Approvers and Workflow.Creators: keep the roles apart*' }
            @{ Case = 'makes every account a creator'; Content = "@{ Workflow = @{ Enabled = `$true; Creators = 'Domain Users' } }"; Message = '*name groups of the domain, not Domain Users: a group of every account*' }
            @{ Case = 'has a table where a value is expected'; Content = "@{ NewGpo = @{ Status = @{ Value = 'Enabled' } } }"; Message = '*Status must be Enabled*' }
            @{ Case = 'has a wrong scope'; Content = "@{ NewGpo = @{ SecurityFilteringGroups = @{ Scope = 'Forest' } } }"; Message = "*Scope must be Global, DomainLocal or Universal, not 'Forest'*" }
            @{ Case = 'has a prefix a group name cannot hold'; Content = "@{ NewGpo = @{ SecurityFilteringGroups = @{ DenyPrefix = 'DENY:' } } }"; Message = '*DenyPrefix must not be empty, nor hold*' }
            @{ Case = 'shows what is not managed with a text'; Content = "@{ View = @{ ShowUnmanaged = 'no' } }"; Message = '*View.ShowUnmanaged must be $true or $false*' }
            @{ Case = 'runs code'; Content = "@{ NewGpo = @{ DefaultName = (Get-Date) } }"; Message = ' it is not PowerShell data: Cannot generate a PowerShell object for a ScriptBlock evaluating dynamic expressions*' }
            @{ Case = 'is not PowerShell data'; Content = "@{ NewGpo = "; Message = " it is not PowerShell data: The file 'Configuration.psd1' could not be parsed*" }
        ) {
            $Output = @(Set-DomainConfiguration $Content 3>&1)
            "$($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })" | Should -BeLike "The configuration of the domain SYSVOL\corp.contoso.com\PSGPOTools\Configuration.psd1*is not used:$Message"
            (Get-PSGPOConfiguration).Problem | Should -Not -BeNullOrEmpty
            (Get-PSGPOConfigurationData).NewGpo.SecurityFilteringGroups.Scope | Should -Be 'Global' -Because 'the defaults apply'
        }

        It 'Leaves out the settings a newer console wrote, uses the others, and keeps them when it saves' {
            $Output = @(Set-DomainConfiguration "@{ NewGpo = @{ Status = 'UserOnly'; Colour = 'blue' }; Future = @{ Mode = 'Strict'; Level = 3 } }" 3>&1)
            "$($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })" | Should -BeLike '*has settings this console does not know, left out*Future.Level, Future.Mode, NewGpo.Colour.'
            (Get-PSGPOConfiguration).Problem | Should -BeNullOrEmpty
            (Get-PSGPOConfigurationData).NewGpo.Status | Should -Be 'UserOnly' -Because 'the settings it knows are used'
            $script:PSGPOConfigurationState.Unknown['Future.Mode'] | Should -Be 'Strict'

            Save-PSGPODomainConfiguration -Directory $script:Domain -Values @{ 'NewGpo.Status' = 'ComputerOnly' } 3>$null
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $script:Domain.ReadConfigurationFile()
            $Saved.NewGpo.Status | Should -Be 'ComputerOnly'
            $Saved.NewGpo.Colour | Should -Be 'blue' -Because 'the settings of the newer console are kept'
            $Saved.Future.Mode | Should -Be 'Strict'
            $Saved.Future.Level | Should -Be 3
            { Save-PSGPODomainConfiguration -Directory $script:Domain -Values @{ 'Future.Mode' = 'Loose' } } | Should -Throw '*Unknown setting Future.Mode*' -Because 'this console does not set them'
        }

        It 'Changes the roles and the DHCP servers the domain has now, not those read before' {
            $First = Set-DomainConfiguration '@{ }'
            $Second = Import-PSGPODirectory -Path $SamplePath
            # Another console: it reads and writes the same file.
            $Other = {
                param([scriptblock]$Change)
                $Second.WriteConfigurationFile($First.ReadConfigurationFile())
                & $Change
                $First.WriteConfigurationFile($Second.ReadConfigurationFile())
                # What this console read before.
                $script:PSGPOConfigurationState = $Read
            }
            New-PSGPODelegationRole -Directory $First -Name 'R1' -Task ReadUsers -Confirm:$false
            $Read = $script:PSGPOConfigurationState
            & $Other { New-PSGPODelegationRole -Directory $Second -Name 'R2' -Task ReadUsers -Confirm:$false }
            New-PSGPODelegationRole -Directory $First -Name 'R3' -Task ReadUsers -Confirm:$false
            (Get-PSGPODelegationRole -Directory $First).Name | Should -Be @('R1', 'R2', 'R3')
            $Read = $script:PSGPOConfigurationState
            & $Other { New-PSGPODelegationRole -Directory $Second -Name 'R4' -Task ReadUsers -Confirm:$false }
            Set-PSGPODelegationRole -Directory $First -Name 'R1' -Description 'One' -Confirm:$false
            $Read = $script:PSGPOConfigurationState
            & $Other { New-PSGPODelegationRole -Directory $Second -Name 'R5' -Task ReadUsers -Confirm:$false }
            'R2', 'R3' | ForEach-Object { [pscustomobject]@{ Name = $_ } } | Remove-PSGPODelegationRole -Directory $First -Confirm:$false
            (Get-PSGPODelegationRole -Directory $First).Name | Should -Be @('R1', 'R4', 'R5')

            Register-PSGPODhcpServer -Directory $First -Name 'kea1' -KeaUri 'http://dhcp1.contoso.com:8000/' -Confirm:$false
            $Read = $script:PSGPOConfigurationState
            & $Other { Register-PSGPODhcpServer -Directory $Second -Name 'kea2' -KeaUri 'http://dhcp2.contoso.com:8000/' -Confirm:$false }
            Register-PSGPODhcpServer -Directory $First -Name 'kea3' -KeaUri 'http://dhcp3.contoso.com:8000/' -Confirm:$false
            $Read = $script:PSGPOConfigurationState
            & $Other { Register-PSGPODhcpServer -Directory $Second -Name 'kea4' -KeaUri 'http://dhcp4.contoso.com:8000/' -Confirm:$false }
            Unregister-PSGPODhcpServer -Directory $First -Name 'kea1' -Confirm:$false
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $First.ReadConfigurationFile()
            $Saved.Dhcp.Servers.Name | Should -Be @('kea2', 'kea3', 'kea4')
            @($Saved.Delegation.Roles).Count | Should -Be 3
        }

        It 'Keeps them, and the settings of a newer console, when another directory was read since' {
            $Domain = Set-DomainConfiguration "@{ NewGpo = @{ Status = 'UserOnly' }; AddOns = @{ Contoso = @{ Required = `$true } }; Future = @{ Mode = 'Strict' } }" 3>$null
            Use-PSGPODomainConfiguration -Directory (Set-DomainConfiguration '@{ }')
            Save-PSGPODomainConfiguration -Directory $Domain -Values @{ 'NewGpo.Status' = 'ComputerOnly' } 3>$null
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()
            "$($Saved.NewGpo.Status) $($Saved.AddOns.Contoso.Required) $($Saved.Future.Mode)" | Should -Be 'ComputerOnly True Strict'
        }

        It 'Keeps the settings of the add-ons as they are, when the Settings window saves too' {
            $Domain = Set-DomainConfiguration "@{ NewGpo = @{ Status = 'UserOnly' }; AddOns = @{ Contoso = @{ Required = `$true; Pattern = '^CHG\d+$' } } }"
            (Get-PSGPOConfiguration).Problem | Should -BeNullOrEmpty
            $script:PSGPOConfigurationState.Unknown.Count | Should -Be 0 -Because 'the settings of the add-ons are known as they are, each add-on checks its own'
            $Settings = Get-PSGPOAddOnConfiguration -Name 'Contoso'
            $Settings.Required | Should -BeTrue
            $Settings.Pattern | Should -Be '^CHG\d+$'
            (Get-PSGPOAddOnConfiguration -Name 'Fabrikam').Count | Should -Be 0
            @(Get-PSGPOConfigurationSetting | Where-Object Key -Like 'AddOns*') | Should -BeNullOrEmpty -Because 'the Settings window does not show them'

            # The Settings window saves the settings it shows: those of the add-ons stay.
            Save-PSGPODomainConfiguration -Directory $Domain -Values @{ 'NewGpo.Status' = 'ComputerOnly' }
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()
            $Saved.NewGpo.Status | Should -Be 'ComputerOnly'
            $Saved.AddOns.Contoso.Pattern | Should -Be '^CHG\d+$'

            # An add-on writes its own settings, the others as the domain has them.
            Save-PSGPOAddOnConfiguration -Directory $Domain -Name 'Fabrikam' -Settings @{ Level = 2 }
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()
            $Saved.NewGpo.Status | Should -Be 'ComputerOnly'
            $Saved.AddOns.Contoso.Required | Should -BeTrue
            $Saved.AddOns.Fabrikam.Level | Should -Be 2
            (Get-PSGPOAddOnConfiguration -Name 'Fabrikam').Level | Should -Be 2 -Because 'the configuration is read again'
            Save-PSGPOAddOnConfiguration -Directory $Domain -Name 'Fabrikam' -Settings @{ Level = 3 } -WhatIf
            (ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()).AddOns.Fabrikam.Level | Should -Be 2 -Because '-WhatIf writes nothing'
            $Copy = Get-PSGPOAddOnConfiguration -Name 'Fabrikam' -Directory $Domain
            $Copy.Level = 9
            (Get-PSGPOAddOnConfiguration -Name 'Fabrikam').Level | Should -Be 2 -Because 'the add-on gets a copy: its change is not a change of the configuration in use'
            Save-PSGPOAddOnConfiguration -Directory $Domain -Name 'Fabrikam' -Settings @{ Rule = @{ Required = $true }; Groups = @('Tier1-Admins') }
            $Copy = Get-PSGPOAddOnConfiguration -Name 'Fabrikam'
            $Copy.Rule.Required = $false
            $Copy.Groups[0] = 'Other'
            $Kept = Get-PSGPOAddOnConfiguration -Name 'Fabrikam'
            $Kept.Rule.Required | Should -BeTrue -Because 'its tables are copied too'
            @($Kept.Groups) | Should -Be @('Tier1-Admins') -Because 'its lists are copied too, a list of one kept a list'
            Save-PSGPOAddOnConfiguration -Directory $Domain -Name 'Contoso' -Settings $null
            @((ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()).AddOns.Keys) | Should -Be @('Fabrikam')

            $Output = @(Set-DomainConfiguration "@{ AddOns = @{ Contoso = 'yes' } }" 3>&1)
            "$($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })" | Should -BeLike '*is not used:*AddOns.Contoso must be a table*'
        }

        It 'Reads the configuration under -WhatIf without leaving its temporary copy' {
            # A command run with -WhatIf reads the domain: the copy of the file to read is not one
            # of its changes, it is deleted all the same.
            $Temp = [System.IO.Path]::GetTempPath()
            $Before = @(Get-ChildItem -LiteralPath $Temp -Filter 'PSGPOTools-*.psd1' -File -ErrorAction SilentlyContinue).FullName
            $WhatIfPreference = $true
            try {
                $Read = ConvertFrom-PSGPOConfigurationByte -Bytes ([System.Text.Encoding]::UTF8.GetBytes("@{ NewGpo = @{ Status = 'UserOnly' } }"))
            } finally {
                $WhatIfPreference = $false
            }
            $Read.NewGpo.Status | Should -Be 'UserOnly'
            @(Get-ChildItem -LiteralPath $Temp -Filter 'PSGPOTools-*.psd1' -File -ErrorAction SilentlyContinue | Where-Object FullName -NotIn $Before) | Should -BeNullOrEmpty
        }

        It 'Saves the configuration of the domain, checked first, and reads it again' {
            $Domain = Set-DomainConfiguration $null
            { Save-PSGPODomainConfiguration -Directory $Domain -Values @{ 'NewGpo.Status' = 'Sometimes' } } | Should -Throw '*Status must be Enabled*'
            $Domain.ReadConfigurationFile() | Should -BeNullOrEmpty -Because 'nothing is written when a value is wrong'
            Save-PSGPODomainConfiguration -Directory $Domain -Values @{ 'NewGpo.Status' = 'UserOnly'; 'Backup.TemplateLabel' = 'Model' }
            $Text = [System.Text.Encoding]::UTF8.GetString($Domain.ReadConfigurationFile())
            $Text | Should -BeLike '# Configuration of HGPM for the domain corp.contoso.com, for every console of the domain*'
            (Get-PSGPOConfigurationData).NewGpo.Status | Should -Be 'UserOnly'
            Get-PSGPOTemplateLabel | Should -Be 'Model'
            Save-PSGPODomainConfiguration -Directory $Domain -Values @{}
            $Text = [System.Text.Encoding]::UTF8.GetString($Domain.ReadConfigurationFile())
            $Text | Should -BeLike '# Configuration of HGPM*@{*}*' -Because 'no value: an empty configuration, the file stays'
            (ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()).Count | Should -Be 0
            (Get-PSGPOConfigurationData).NewGpo.Status | Should -Be 'Enabled'
        }

        It 'Creates the configuration of the domain at the first start, for an administrator of the domain only' {
            $Domain = Set-DomainConfiguration $null
            $Domain.IsDomainAdministrator = $false
            Initialize-PSGPODomainConfiguration -Directory $Domain | Should -BeFalse
            $Domain.ReadConfigurationFile() | Should -BeNullOrEmpty -Because 'only an administrator of the domain writes it'
            $Domain.IsDomainAdministrator = $true
            $Domain.IsReadOnly = $true
            Initialize-PSGPODomainConfiguration -Directory $Domain | Should -BeFalse
            $Domain.ReadConfigurationFile() | Should -BeNullOrEmpty
            $Domain.IsReadOnly = $false

            Initialize-PSGPODomainConfiguration -Directory $Domain | Should -BeTrue
            (ConvertFrom-PSGPOConfigurationByte -Bytes $Domain.ReadConfigurationFile()).Count | Should -Be 0 -Because 'every setting has its default'
            (Get-PSGPOConfiguration).DomainFileExists | Should -BeTrue

            # Created once: the settings saved later are kept.
            Save-PSGPODomainConfiguration -Directory $Domain -Values @{ 'NewGpo.Status' = 'UserOnly' }
            Initialize-PSGPODomainConfiguration -Directory $Domain | Should -BeFalse
            (Get-PSGPOConfigurationData).NewGpo.Status | Should -Be 'UserOnly'
        }

        It 'Leaves a configuration that cannot be read as it is' {
            $Domain = Set-DomainConfiguration 'not data ('
            Initialize-PSGPODomainConfiguration -Directory $Domain 3>$null | Should -BeFalse
            [System.Text.Encoding]::UTF8.GetString($Domain.ReadConfigurationFile()) | Should -Be 'not data ('
        }

        It 'Knows an administrator of the domain by the SIDs of Domain Admins, Enterprise Admins or Administrators' -ForEach @(
            @{ Sids = @('S-1-5-21-1-2-3-1105', 'S-1-5-21-1-2-3-512'); Expected = $true }
            @{ Sids = @('S-1-5-21-1-2-3-1105', 'S-1-5-21-9-8-7-519'); Expected = $true }
            @{ Sids = @('S-1-5-21-1-2-3-1105', 'S-1-5-32-544'); Expected = $true }
            @{ Sids = @('S-1-5-21-1-2-3-1105', 'S-1-5-21-1-2-3-513', 'S-1-5-21-1-2-3-5120'); Expected = $false }
        ) {
            Mock Get-PSGPOAccountGroupSid { , [string[]]$Sids }
            Test-PSGPODomainAdministrator -Connection 'ldap' -DomainDistinguishedName 'DC=contoso,DC=com' -Account 'CONTOSO\user1' | Should -Be $Expected
        }

        It 'Is not an administrator when its groups cannot be read, or without an account' {
            Mock Get-PSGPOAccountGroupSid { throw 'no access' }
            Test-PSGPODomainAdministrator -Connection 'ldap' -DomainDistinguishedName 'DC=contoso,DC=com' -Account 'CONTOSO\user1' | Should -BeFalse
            Test-PSGPODomainAdministrator -Connection 'ldap' -DomainDistinguishedName 'DC=contoso,DC=com' -Account 'Anonymous' | Should -BeFalse
        }

        It 'Reads the configuration of the domain of the directory used, not of another' {
            $First = Set-DomainConfiguration "@{ NewGpo = @{ DefaultName = 'First' } }"
            $Second = Import-PSGPODirectory -Path $SamplePath
            (Get-PSGPOConfigurationData).NewGpo.DefaultName | Should -Be 'New Group Policy Object' -Because 'the directory read last has no configuration'
            Use-PSGPODomainConfiguration -Directory $First
            (Get-PSGPOConfigurationData).NewGpo.DefaultName | Should -Be 'First'
        }

        It 'Reads and writes the configuration in the SYSVOL share of the domain controller' {
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $Directory.GetConfigurationPath() | Should -Be '\\dc1.contoso.com\SYSVOL\contoso.com\PSGPOTools\Configuration.psd1'
            Mock Read-PSGPOSysvolItem { , [byte[]](64, 123, 125) }
            Mock Write-PSGPOSysvolItem { }
            Mock Remove-PSGPOSysvolItem { }
            [System.Text.Encoding]::ASCII.GetString($Directory.ReadConfigurationFile()) | Should -Be '@{}'
            Should -Invoke Read-PSGPOSysvolItem -Times 1 -Exactly -ParameterFilter { $Share -eq 'SYSVOL' -and $Path -eq 'contoso.com\PSGPOTools\Configuration.psd1' }
            $Directory.WriteConfigurationFile([byte[]](1, 2))
            Should -Invoke Write-PSGPOSysvolItem -Times 1 -Exactly -ParameterFilter { $Share -eq 'SYSVOL' -and $Base -eq 'contoso.com' -and $Path -eq 'PSGPOTools\Configuration.psd1' }
            $Directory.WriteConfigurationFile($null)
            Should -Invoke Remove-PSGPOSysvolItem -Times 1 -Exactly -ParameterFilter { $Path -eq 'contoso.com\PSGPOTools\Configuration.psd1' }

            Mock Write-PSGPOSysvolItem { throw 'smbclient //dc1/SYSVOL failed: NT_STATUS_ACCESS_DENIED' }
            $Directory.Account = 'CONTOSO\tech1'
            { Save-PSGPODomainConfiguration -Directory $Directory -Values @{ 'NewGpo.Status' = 'UserOnly' } } |
                Should -Throw -ExpectedMessage 'The account CONTOSO\tech1 cannot write the configuration of the domain*only the administrators of the domain can*'
        }

        It 'Makes the container of the groups a distinguished name of the domain' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Resolve-PSGPOGroupContainer -Directory $Directory -Container '' | Should -Be 'CN=Users,DC=corp,DC=contoso,DC=com'
            Resolve-PSGPOGroupContainer -Directory $Directory -Container 'OU=GPO,OU=Groups' | Should -Be 'OU=GPO,OU=Groups,DC=corp,DC=contoso,DC=com'
            Resolve-PSGPOGroupContainer -Directory $Directory -Container 'OU=GPO,DC=other,DC=com' | Should -Be 'OU=GPO,DC=other,DC=com'
        }

        It 'Creates the groups of a new GPO with the prefixes and in the container of the configuration' {
            $Directory = Set-DomainConfiguration "@{ NewGpo = @{ SecurityFilteringGroups = @{ Container = 'OU=Servers'; ApplyPrefix = 'GPO-A-'; DenyPrefix = 'GPO-D-' } } }"
            $Groups = $Directory.NewFilteringGroups($Directory.FindGpo('C - Servers - Security Baseline'), $null)
            @($Groups.DistinguishedName) | Should -Be @(
                'CN=GPO-A-C - Servers - Security Baseline,OU=Servers,DC=corp,DC=contoso,DC=com'
                'CN=GPO-D-C - Servers - Security Baseline,OU=Servers,DC=corp,DC=contoso,DC=com')
        }

        It 'Creates a security group of the scope of the configuration, with its description' {
            $null = Set-DomainConfiguration "@{ NewGpo = @{ SecurityFilteringGroups = @{ Scope = 'DomainLocal'; ApplyDescription = 'Apply {0} (Tier 1)' } } }"
            $script:Requests = [System.Collections.Generic.List[object]]::new()
            Mock New-PSGPODirectoryConnection {
                $Connection = [pscustomobject]@{}
                $Connection | Add-Member -MemberType ScriptMethod -Name SendRequest -Value { param($Request) $script:Requests.Add($Request); throw 'stop after the request' }
                $Connection | Add-Member -MemberType ScriptMethod -Name Dispose -Value {}
                $Connection
            }
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $Gpo = [GPOToolsGpo]@{ DisplayName = 'Proxy' }
            { New-PSGPODomainFilteringGroup -Directory $Directory -Gpo $Gpo -Container 'CN=Users,DC=contoso,DC=com' } | Should -Throw
            $Add = $script:Requests[0]
            $Add.DistinguishedName | Should -Be 'CN=APPLY_Proxy,CN=Users,DC=contoso,DC=com'
            ($Add.Attributes | Where-Object Name -EQ 'groupType').GetValues([string]) | Should -Be '-2147483644'
            ($Add.Attributes | Where-Object Name -EQ 'description').GetValues([string]) | Should -Be 'Apply Proxy (Tier 1)'
        }
    }

    Describe 'Settings of the consoles of the objects' {
        BeforeAll {
            # The domain of the consoles of the objects, with a configuration.
            function Set-ObjectConfiguration {
                param([string]$Text)
                $Domain = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json')
                $Domain.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes($Text))
                Use-PSGPODomainConfiguration -Directory $Domain -Force
                $Domain
            }
        }
        AfterAll { Use-PSGPODomainConfiguration -Directory $null }

        It 'Hides what an account does not manage for the members of the groups the domain names, or for every account' {
            $Domain = Set-ObjectConfiguration "@{ View = @{ HideUnmanagedFor = 'GG-Unknown, GG-Paris-Helpdesk' } }"
            Test-PSGPOUnmanagedHidden -Directory $Domain | Should -BeFalse -Because 'an administrator of the domain sees it all'
            Test-PSGPOUnmanagedHidden -Directory $null | Should -BeFalse
            $Domain.ManagerSids = Get-PSGPOMemoryManagerSid -Directory $Domain -Principal 'GG-Paris-Helpdesk'
            Test-PSGPOUnmanagedHidden -Directory $Domain | Should -BeTrue -Because 'the account is a member of GG-Paris-Helpdesk, the unknown group left out'
            $Domain = Set-ObjectConfiguration "@{ View = @{ HideUnmanagedFor = 'GG-Tier0-Admins' } }"
            $Domain.ManagerSids = Get-PSGPOMemoryManagerSid -Directory $Domain -Principal 'GG-Paris-Helpdesk'
            Test-PSGPOUnmanagedHidden -Directory $Domain | Should -BeFalse -Because 'the account is not a member of GG-Tier0-Admins'
            $Domain = Set-ObjectConfiguration "@{ View = @{ ShowUnmanaged = `$false } }"
            $Domain.ManagerSids = Get-PSGPOMemoryManagerSid -Directory $Domain -Principal 'GG-Paris-Helpdesk'
            Test-PSGPOUnmanagedHidden -Directory $Domain | Should -BeTrue -Because 'every account sees only what it manages'
        }

        It 'Describes each setting as the window of the configuration edits it: its kind, its values, whether it holds groups' {
            Use-PSGPODomainConfiguration -Directory $null
            $Settings = @{}
            foreach ($Setting in Get-PSGPOConfigurationSetting) { $Settings[$Setting.Key] = $Setting }
            "$($Settings['Password.Kind'].Kind) $(@($Settings['Password.Kind'].Choices) -join ',')" | Should -Be 'Choice Password,Passphrase'
            $Settings['View.ShowUnmanaged'].Kind | Should -Be 'Bool'
            @($Settings.Values | Where-Object IsGroupList | ForEach-Object Key | Sort-Object) | Should -Be @(
                'Audit.Purgers', 'Audit.Readers', 'Audit.TierReaders.Tier1', 'Audit.TierReaders.Tier2', 'Audit.Tiers.Tier1', 'Audit.Tiers.Tier2', 'View.HideUnmanagedFor', 'Workflow.Approvers', 'Workflow.Creators')
            $Settings['View.HideUnmanagedFor'].Description | Should -BeLike 'Groups whose members see only what they manage in Users and Computers, *'
        }
    }
}
