#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

BeforeAll {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    $PolicyDefinitions = (Resolve-Path (Join-Path $PSScriptRoot '..' '..' 'sources' 'PolicyDefinitions')).Path
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

Describe 'Module manifest' {
    It 'Targets PowerShell 7.4+ Core' {
        $Manifest = Test-ModuleManifest -Path $ModuleManifest
        $Manifest.PowerShellVersion | Should -Be ([version]'7.4')
        $Manifest.CompatiblePSEditions | Should -Be @('Core')
    }

    It 'Exports only the public functions' {
        (Get-Module HMAD).ExportedCommands.Keys | Sort-Object |
            Should -Be @('Add-ADFineGrainedPasswordPolicySubject', 'Add-ADGroupMember', 'Add-ADPrincipalGroupMembership', 'Add-PSGPODhcpAuthorizedServer', 'Add-PSGPODhcpClass', 'Add-PSGPODhcpOptionDefinition', 'Add-PSGPODhcpReservation', 'Add-PSGPODnsRecord', 'Add-PSGPOFineGrainedPasswordPolicySubject', 'Add-PSGPOGroupMember', 'Add-PSGPOObjectPermission', 'Approve-PSGPO', 'Backup-GPO', 'Backup-PSGPO', 'Clear-ADAccountExpiration', 'Compare-PSGPOBackup', 'Compare-PSGPOPolicyRuleSet', 'Convert-PSGPODnsZone', 'Copy-GPO', 'Copy-PSGPO', 'Disable-ADAccount', 'Disable-PSGPOAccount', 'Disable-PSGPOObjectInheritance', 'Enable-ADAccount', 'Enable-PSGPOAccount', 'Enable-PSGPOObjectInheritance', 'Export-PSGPOForm', 'Export-PSGPOPolicyRuleComparison', 'Export-PSGPOPolicyRuleSet', 'Export-PSGPOWmiFilter', 'Find-PSGPO', 'Find-PSGPOObject', 'Get-ADAccountAuthorizationGroup', 'Get-ADComputer', 'Get-ADComputerServiceAccount', 'Get-ADDefaultDomainPasswordPolicy', 'Get-ADDomain', 'Get-ADDomainController', 'Get-ADDomainControllerPasswordReplicationPolicy', 'Get-ADFineGrainedPasswordPolicy', 'Get-ADFineGrainedPasswordPolicySubject', 'Get-ADForest', 'Get-ADGroup', 'Get-ADGroupMember', 'Get-ADObject', 'Get-ADOptionalFeature', 'Get-ADOrganizationalUnit', 'Get-ADPrincipalGroupMembership', 'Get-ADReplicationConnection', 'Get-ADReplicationPartnerMetadata', 'Get-ADReplicationSite', 'Get-ADReplicationSiteLink', 'Get-ADReplicationSiteLinkBridge', 'Get-ADReplicationSubnet', 'Get-ADReplicationUpToDatenessVectorTable', 'Get-ADRootDSE', 'Get-ADServiceAccount', 'Get-ADTrust', 'Get-ADUser', 'Get-ADUserResultantPasswordPolicy', 'Get-GPInheritance', 'Get-GPO', 'Get-GPOReport', 'Get-GPPermission', 'Get-GPPermissions', 'Get-GPPrefRegistryValue', 'Get-GPRegistryValue', 'Get-GPResultantSetOfPolicy', 'Get-GPStarterGPO', 'Get-PSGPOAddOnConfiguration', 'Get-PSGPOAuditLog', 'Get-PSGPOBackup', 'Get-PSGPOCategory', 'Get-PSGPOConfiguration', 'Get-PSGPODefaultPasswordPolicy', 'Get-PSGPODelegation', 'Get-PSGPODelegationRole', 'Get-PSGPODelegationTask', 'Get-PSGPODhcpAuthorizedServer', 'Get-PSGPODhcpClass', 'Get-PSGPODhcpLease', 'Get-PSGPODhcpOption', 'Get-PSGPODhcpOptionDefinition', 'Get-PSGPODhcpPolicy', 'Get-PSGPODhcpReservation', 'Get-PSGPODhcpScope', 'Get-PSGPODhcpServer', 'Get-PSGPODirectory', 'Get-PSGPODirectoryEntry', 'Get-PSGPODnsRecord', 'Get-PSGPODnsZone', 'Get-PSGPODrift', 'Get-PSGPOFineGrainedPasswordPolicy', 'Get-PSGPOForm', 'Get-PSGPOGpmcBackup', 'Get-PSGPOInheritance', 'Get-PSGPOInterfaceLanguage', 'Get-PSGPOLapsPassword', 'Get-PSGPOMigrationEntry', 'Get-PSGPOMigrationTable', 'Get-PSGPOModeling', 'Get-PSGPOObject', 'Get-PSGPOObjectPermission', 'Get-PSGPOObjectProperty', 'Get-PSGPOObjectSecurity', 'Get-PSGPOPermission', 'Get-PSGPOPolicy', 'Get-PSGPOPolicyRuleSet', 'Get-PSGPOProductAdmx', 'Get-PSGPOReplicationConnection', 'Get-PSGPOReplicationServer', 'Get-PSGPOReplicationSite', 'Get-PSGPOReplicationSiteLink', 'Get-PSGPOReplicationSiteLinkBridge', 'Get-PSGPOReplicationStatus', 'Get-PSGPOReplicationSubnet', 'Get-PSGPOReplicationTransport', 'Get-PSGPOReport', 'Get-PSGPOResult', 'Get-PSGPOResultantPasswordPolicy', 'Get-PSGPORoleAssignment', 'Get-PSGPOStarterGpo', 'Get-PSGPOSupportedOn', 'Get-PSGPOWmiFilter', 'Get-PSGPOWmiFilterPermission', 'Get-PSGPOWmiQueryTemplate', 'Grant-PSGPODelegation', 'Import-GPO', 'Import-PSGPO', 'Import-PSGPOAuditLog', 'Import-PSGPODirectory', 'Import-PSGPOForm', 'Import-PSGPOPolicyRuleSet', 'Import-PSGPOWmiFilter', 'Initialize-PSGPOAdmx', 'Initialize-PSGPOAuditShare', 'Initialize-PSGPOBackupShare', 'Initialize-PSGPOWorkflow', 'Install-PSGPOAdmx', 'Install-PSGPOProductAdmx', 'Invoke-GPUpdate', 'Invoke-PSGPOAuditRetention', 'Invoke-PSGPOUpdate', 'Move-ADDirectoryServer', 'Move-ADObject', 'Move-PSGPODnsZone', 'Move-PSGPOObject', 'Move-PSGPOReplicationServer', 'New-ADComputer', 'New-ADFineGrainedPasswordPolicy', 'New-ADGroup', 'New-ADObject', 'New-ADOrganizationalUnit', 'New-ADReplicationSite', 'New-ADReplicationSiteLink', 'New-ADReplicationSiteLinkBridge', 'New-ADReplicationSubnet', 'New-ADUser', 'New-GPLink', 'New-GPO', 'New-GPStarterGPO', 'New-PSGPO', 'New-PSGPOComputer', 'New-PSGPOContact', 'New-PSGPODelegationRole', 'New-PSGPODhcpPolicy', 'New-PSGPODhcpScope', 'New-PSGPODnsZone', 'New-PSGPOFineGrainedPasswordPolicy', 'New-PSGPOGroup', 'New-PSGPOLink', 'New-PSGPOMigrationTable', 'New-PSGPOOrganizationalUnit', 'New-PSGPOPassword', 'New-PSGPOReplicationConnection', 'New-PSGPOReplicationSite', 'New-PSGPOReplicationSiteLink', 'New-PSGPOReplicationSiteLinkBridge', 'New-PSGPOReplicationSubnet', 'New-PSGPOStarterGpo', 'New-PSGPOUser', 'New-PSGPOWmiFilter', 'Register-PSGPOAddOn', 'Register-PSGPODhcpServer', 'Register-PSGPOEventSource', 'Remove-ADComputer', 'Remove-ADFineGrainedPasswordPolicy', 'Remove-ADFineGrainedPasswordPolicySubject', 'Remove-ADGroup', 'Remove-ADGroupMember', 'Remove-ADObject', 'Remove-ADOrganizationalUnit', 'Remove-ADPrincipalGroupMembership', 'Remove-ADReplicationSite', 'Remove-ADReplicationSiteLink', 'Remove-ADReplicationSiteLinkBridge', 'Remove-ADReplicationSubnet', 'Remove-ADUser', 'Remove-GPLink', 'Remove-GPO', 'Remove-GPPrefRegistryValue', 'Remove-GPRegistryValue', 'Remove-PSGPO', 'Remove-PSGPOBackup', 'Remove-PSGPODelegationRole', 'Remove-PSGPODhcpAuthorizedServer', 'Remove-PSGPODhcpClass', 'Remove-PSGPODhcpLease', 'Remove-PSGPODhcpOption', 'Remove-PSGPODhcpOptionDefinition', 'Remove-PSGPODhcpPolicy', 'Remove-PSGPODhcpReservation', 'Remove-PSGPODhcpScope', 'Remove-PSGPODnsRecord', 'Remove-PSGPODnsZone', 'Remove-PSGPOFineGrainedPasswordPolicy', 'Remove-PSGPOFineGrainedPasswordPolicySubject', 'Remove-PSGPOForm', 'Remove-PSGPOGroupMember', 'Remove-PSGPOLink', 'Remove-PSGPOObject', 'Remove-PSGPOObjectPermission', 'Remove-PSGPOReplicationConnection', 'Remove-PSGPOReplicationSite', 'Remove-PSGPOReplicationSiteLink', 'Remove-PSGPOReplicationSiteLinkBridge', 'Remove-PSGPOReplicationSubnet', 'Remove-PSGPOStarterGpo', 'Remove-PSGPOWmiFilter', 'Rename-ADObject', 'Rename-GPO', 'Rename-PSGPOObject', 'Repair-PSGPODnsPartition', 'Restore-GPO', 'Restore-PSGPO', 'Revoke-PSGPODelegation', 'Save-PSGPOAddOnConfiguration', 'Search-ADAccount', 'Set-ADAccountControl', 'Set-ADAccountExpiration', 'Set-ADAccountPassword', 'Set-ADComputer', 'Set-ADDefaultDomainPasswordPolicy', 'Set-ADFineGrainedPasswordPolicy', 'Set-ADGroup', 'Set-ADObject', 'Set-ADOrganizationalUnit', 'Set-ADReplicationConnection', 'Set-ADReplicationSite', 'Set-ADReplicationSiteLink', 'Set-ADReplicationSiteLinkBridge', 'Set-ADReplicationSubnet', 'Set-ADUser', 'Set-GPInheritance', 'Set-GPLink', 'Set-GPPermission', 'Set-GPPermissions', 'Set-GPPrefRegistryValue', 'Set-GPRegistryValue', 'Set-PSGPO', 'Set-PSGPOAccountPassword', 'Set-PSGPOBackup', 'Set-PSGPODelegationRole', 'Set-PSGPODhcpClass', 'Set-PSGPODhcpOption', 'Set-PSGPODhcpOptionDefinition', 'Set-PSGPODhcpPolicy', 'Set-PSGPODhcpReservation', 'Set-PSGPODhcpScope', 'Set-PSGPODnsRecord', 'Set-PSGPODnsZone', 'Set-PSGPOFineGrainedPasswordPolicy', 'Set-PSGPOInheritance', 'Set-PSGPOLapsPasswordExpiration', 'Set-PSGPOLink', 'Set-PSGPOObject', 'Set-PSGPOObjectOwner', 'Set-PSGPOPermission', 'Set-PSGPOReplicationConnection', 'Set-PSGPOReplicationServer', 'Set-PSGPOReplicationSite', 'Set-PSGPOReplicationSiteLink', 'Set-PSGPOReplicationSiteLinkBridge', 'Set-PSGPOReplicationSubnet', 'Set-PSGPOReplicationTransport', 'Set-PSGPOWmiFilter', 'Set-PSGPOWmiFilterPermission', 'Show-AuditLogAvalonia', 'Show-ConfigurationAvalonia', 'Show-DelegationAvalonia', 'Show-DhcpManagerAvalonia', 'Show-DirectoryEditorAvalonia', 'Show-DnsManagerAvalonia', 'Show-GPOManagerAvalonia', 'Show-PolicyAnalyzerAvalonia', 'Show-PSOManagerAvalonia', 'Show-SitesAndServicesAvalonia', 'Show-UsersAndComputersAvalonia', 'Show-WmiFilterCreatorAvalonia', 'Start-HGPM', 'Start-HMAD', 'Sync-ADObject', 'Sync-PSGPOReplication', 'Test-PSGPOForm', 'Test-PSGPOHealth', 'Test-PSGPOSecurityPosture', 'Test-PSGPOUpdate', 'Test-PSGPOWmiFilter', 'Unlock-ADAccount', 'Unlock-PSGPOAccount', 'Unregister-PSGPODhcpServer')
        (Get-Module HMAD).ExportedVariables.Count | Should -Be 0
    }

    It 'Defines each function once: the build would keep the last one of a name' {
        $Code = Join-Path $PSScriptRoot '..' '..' 'Code'
        $Names = @(Get-ChildItem -LiteralPath $Code -Recurse -Filter '*.ps1' | ForEach-Object { [regex]::Matches((Get-Content -LiteralPath $_.FullName -Raw), '(?m)^function ([\w-]+)') | ForEach-Object { $_.Groups[1].Value } })
        $Names.Count | Should -BeGreaterThan 100
        @($Names | Group-Object | Where-Object Count -GT 1 | ForEach-Object { $_.Name }) | Should -BeNullOrEmpty
    }

    It 'Points to this repository, its license and its changes' {
        $Data = (Import-PowerShellDataFile -Path $ModuleManifest).PrivateData.PSData
        $Data.ProjectUri | Should -Be 'https://jm2k69.github.io/HMAD/' -Because 'the Project Site of the PowerShell Gallery is the documentation'
        $Data.IconUri | Should -Be 'https://raw.githubusercontent.com/JM2K69/HMAD/master/docs/assets/logo/hmad-85.png' -Because 'the logo of HMAD, in the repository'
        $Data.LicenseUri | Should -BeLike 'https://github.com/JM2K69/HMAD/*LICENSE'
        $Data.ReleaseNotes | Should -Be 'https://jm2k69.github.io/HMAD/en/changelog/' -Because 'the Changelog page of the site, made from CHANGELOG.md'
    }

    It 'Has a section of CHANGELOG.md for its version, which the release publishes' {
        $Data = Import-PowerShellDataFile -Path $ModuleManifest
        $Prerelease = "$($Data.PrivateData.PSData.Prerelease)".Trim()
        $Heading = '## {0}{1}' -f $Data.ModuleVersion, $(if ($Prerelease) { " - $Prerelease" })
        $Changelog = Join-Path (Split-Path -Path (Split-Path -Path $ModuleManifest -Parent) -Parent) 'CHANGELOG.md'
        @(Get-Content -LiteralPath $Changelog) | Should -Contain $Heading -Because 'CI/04_Publish.ps1 refuses a version without its notes'
    }
}

Describe 'Commands that write' {
    It '<Command> supports -WhatIf and -Confirm' -ForEach @(
        (Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1')).FunctionsToExport |
            Where-Object { $_ -match '^(New|Set|Remove|Restore|Approve|Backup|Install|Add|Move|Rename|Enable|Disable|Unlock|Grant|Revoke|Save|Initialize-PSGPOWorkflow)' } |
            # New-PSGPOPassword generates a text: it writes nothing.
            Where-Object { $_ -ne 'New-PSGPOPassword' } | ForEach-Object { @{ Command = $_ } }
    ) {
        # PSScriptAnalyzer leaves the private functions out of this rule: the commands ask.
        (Get-Command $Command).Parameters.Keys | Should -Contain 'WhatIf'
        (Get-Command $Command).Parameters.Keys | Should -Contain 'Confirm'
    }
}

Describe 'Parameters of the commands' {
    It 'Chooses the configuration of its domain where it works, not only before the command upstream' {
        $Early = foreach ($Command in Get-Command -Module HMAD -CommandType Function) {
            $Body = $Command.ScriptBlock.Ast.Body
            $Calls = { param($Block) $Block -and $Block.Extent.Text -match 'Use-PSGPODomainConfiguration' }
            if ((& $Calls $Body.BeginBlock) -and -not (& $Calls $Body.ProcessBlock) -and -not (& $Calls $Body.EndBlock)) { $Command.Name }
        }
        $Early | Should -BeNullOrEmpty
    }

    It 'Takes the domain controller and the account by position, as before -Directory: <Name>' -ForEach @(
        @{ Name = 'Get-PSGPODefaultPasswordPolicy'; Parameters = 'Server', 'Credential' }
        @{ Name = 'Show-PSOManagerAvalonia'; Parameters = 'Server', 'Credential', 'View', 'Language' }
    ) {
        $Domain = (Get-Command -Name $Name).ParameterSets | Where-Object Name -EQ 'Domain'
        @($Domain.Parameters | Where-Object Position -GE 0 | Sort-Object Position).Name | Should -Be $Parameters
    }
}

Describe 'Help of the commands' {
    BeforeAll {
        # Read from the file of each command, loaded in the module (its classes are there): Get-Help
        # parses the whole file of a command, a second for each one of HMAD.psm1.
        $CommandHelp = & (Get-Module HMAD) {
            param([string]$Folder)
            $Found = @{}
            foreach ($File in Get-ChildItem -LiteralPath $Folder -Filter '*.ps1') { . $File.FullName; $Found[$File.BaseName] = Get-Help -Name $File.BaseName -Full }
            $Found
        } (Join-Path $PSScriptRoot '..' '..' 'Code' 'Functions' 'Public')
    }

    It 'Gives the help of the files with Get-Help on the module built from them' {
        foreach ($Command in 'Get-PSGPODirectory', 'Start-HMAD') {
            (Get-Help -Name $Command -Full | Out-String) | Should -Be ($CommandHelp[$Command] | Out-String)
        }
    }

    It '<Command> has a synopsis, an example, the help of each of its parameters, and opens its page of the documentation site' -ForEach @(
        # At discovery: the module is imported after it.
        (Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1')).FunctionsToExport | ForEach-Object { @{ Command = $_ } }
    ) {
        $Help = $CommandHelp[$Command]
        "$($Help.Synopsis)".Trim() | Should -Not -BeLike "$Command*" -Because 'a command without help shows its syntax as synopsis'
        @($Help.Examples.Example).Count | Should -BeGreaterThan 0
        $Common = [System.Management.Automation.Cmdlet]::CommonParameters + [System.Management.Automation.Cmdlet]::OptionalCommonParameters
        foreach ($Parameter in (Get-Command $Command).Parameters.Keys | Where-Object { $_ -notin $Common }) {
            $Text = @($Help.Parameters.Parameter | Where-Object Name -EQ $Parameter)[0].Description.Text
            "$Text".Trim() | Should -Not -BeNullOrEmpty -Because "-$Parameter of $Command is described"
        }
        # Get-Help -Online opens the first link of the help.
        @($Help.relatedLinks.navigationLink)[0].uri | Should -Be "https://jm2k69.github.io/HMAD/en/reference/commands/$($Command.ToLowerInvariant())/"
    }

    It 'Has the page of each command on the documentation site, as its help is, in its menu and its table' {
        $Generated = Join-Path $TestDrive 'pages'
        $Script = Join-Path $PSScriptRoot '..' 'Update-CommandReference.ps1'
        # In another session: the script imports the module again.
        $null = pwsh -NoProfile -NonInteractive -File $Script -OutputPath $Generated
        $LASTEXITCODE | Should -Be 0
        $Commands = @((Get-Module HMAD).ExportedFunctions.Keys)
        foreach ($Language in 'en', 'fr') {
            $Pages = Join-Path $PSScriptRoot '..' '..' 'docs' $Language 'reference' 'commands'
            @(Get-ChildItem -LiteralPath $Pages -Filter '*.md').Count | Should -Be $Commands.Count
            $Menu = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '..' '..' $(if ($Language -eq 'en') { 'zensical.toml' } else { 'zensical.fr.toml' }))
            $Table = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '..' '..' 'docs' $Language 'reference' 'commands.md')
            foreach ($Command in $Commands) {
                $Page = "$($Command.ToLowerInvariant()).md"
                ((Get-Content -Raw -LiteralPath (Join-Path $Pages $Page)) -replace "`r") | Should -Be ((Get-Content -Raw -LiteralPath (Join-Path $Generated $Language $Page)) -replace "`r") -Because "the page of $Command is its help: run CI/Update-CommandReference.ps1 after a change of the help"
                $Menu | Should -BeLike "*""reference/commands/$Page""*"
                $Table.Contains("[``$Command``](commands/$Page)") | Should -BeTrue -Because "the table links $Command to its page"
            }
        }
    }
}

Describe 'Before Initialize-PSGPOAdmx' {
    BeforeAll {
        InModuleScope HMAD { [GPOToolsUtility]::RemoveAll() }
    }

    It '<Command> warns that nothing is loaded' -ForEach @(
        @{ Command = 'Get-PSGPOPolicy' }
        @{ Command = 'Get-PSGPOCategory' }
        @{ Command = 'Get-PSGPOSupportedOn' }
    ) {
        $Result = & $Command -WarningVariable Warn 3>$null
        $Result | Should -BeNullOrEmpty
        $Warn | Should -Not -BeNullOrEmpty
    }
}

Describe 'After Initialize-PSGPOAdmx' {
    BeforeAll {
        Initialize-PSGPOAdmx -Path $PolicyDefinitions -UICulture 'en-US' 3>$null
        $AllPolicies = @(Get-PSGPOPolicy)
    }

    It 'Loads policies, categories and SupportedOn definitions' {
        $AllPolicies.Count | Should -BeGreaterThan 3000
        @(Get-PSGPOCategory).Count | Should -BeGreaterThan 400
        @(Get-PSGPOSupportedOn).Count | Should -BeGreaterThan 0
    }

    It 'Get-PSGPOPolicy without -Scope returns every scope' {
        $User = @(Get-PSGPOPolicy -Scope User)
        $Machine = @(Get-PSGPOPolicy -Scope Machine)
        $User.Count | Should -BeGreaterThan 0
        $Machine.Count | Should -BeGreaterThan 0
        $AllPolicies.Count | Should -Be ($User.Count + $Machine.Count)
        $User.Scope | Sort-Object -Unique | Should -Be 'User'
        $Machine.Scope | Sort-Object -Unique | Should -Be 'Machine'
    }

    It 'Every policy has a category and a path under its scope' {
        # TerminalServer.admx (Windows 11 26H2) puts AutoSubscription in a category AutoSubscription
        # that no ADMX defines: it has none, and the editor shows it under its scope.
        @($AllPolicies | Where-Object { $null -eq $_.Category } | ForEach-Object ID | Sort-Object -Unique) | Should -Be @('AutoSubscription')
        @($AllPolicies | Where-Object { $_.Path -notlike "$($_.Scope)\*" }).Count | Should -Be 0
    }

    It 'Category names are unique per namespace' {
        # Not per prefix: GroupPolicyPreferencesLogging.admx and grouppolicypreferences.admx both
        # use the prefix pref, for two namespaces, and both define CSE_Logging.
        @(Get-PSGPOCategory | Group-Object Name, { $_.target.namespace } | Where-Object Count -GT 1).Count | Should -Be 0
    }

    It 'Resolves the parent of <Category> (<Case>)' -ForEach @(
        # netcon:NetworkConnections, where NetworkConnections.admx declares the prefix networkconnections
        @{ Category = 'WF_Category'; Parent = 'NetworkConnections'; Case = 'prefix alias resolved through using' }
        @{ Category = 'MMC_Preferences'; Parent = 'MMC_GroupPolicy'; Case = 'prefix alias resolved through using' }
        # backup:Backup, where the using namespace has no file: fall back to the prefix rule
        @{ Category = 'BackupServer'; Parent = 'Backup'; Case = 'using namespace not available' }
    ) {
        (Get-PSGPOCategory | Where-Object Name -EQ $Category).ParentCategory.Name | Should -Be $Parent
    }

    It 'Resolves a known policy' {
        $Policy = $AllPolicies | Where-Object ID -EQ 'DisableAntiSpywareDefender'
        $Policy | Should -Not -BeNullOrEmpty
        $Policy.Scope | Should -Be 'Machine'
        $Policy.Registry.Path | Should -Be 'HKLM:\Software\Policies\Microsoft\Windows Defender'
        $Policy.Registry.Key | Should -Be 'DisableAntiSpyware'
    }

    It 'Reinitializing does not duplicate objects' {
        Initialize-PSGPOAdmx -Path $PolicyDefinitions -UICulture 'en-US' 3>$null
        @(Get-PSGPOPolicy).Count | Should -Be $AllPolicies.Count
    }

    Context 'GUI policy tree (New-PSGPOPolicyTree)' {
        It 'Places every policy under its own category, in Policies > Administrative Templates' {
            InModuleScope HMAD {
                $Roots = New-PSGPOPolicyTree
                $Roots.Header | Should -Be @('Computer Configuration', 'User Configuration')
                # As the Group Policy editor: Policies (Windows Settings, Administrative Templates), then Preferences.
                @($Roots[0].Children.Header) | Should -Be @('Policies', 'Preferences')
                @($Roots[0].Children[0].Children.Header) | Should -Be @('Windows Settings', 'Administrative Templates')
                @($Roots[1].Children[0].Children.Header) | Should -Be @('Windows Settings', 'Administrative Templates') -Because 'Windows Settings > Security Settings > Public Key Policies'

                $PolicyNodes = 0
                $Stack = [System.Collections.Generic.Stack[object]]::new()
                foreach ($Root in $Roots) { $Stack.Push($Root) }
                while ($Stack.Count) {
                    $Node = $Stack.Pop()
                    foreach ($Child in $Node.Children) { $Stack.Push($Child) }
                    if ($Node.Tag -is [GPOToolsPolicy]) {
                        $PolicyNodes++
                        # A policy without a category is under the Administrative Templates of its scope.
                        $Expected = if ($Node.Tag.Category) { $Node.Tag.Category } else { "AdministrativeTemplates:$($Node.Tag.Scope)" }
                        if ($Node.Tag.Category) { [object]::ReferenceEquals($Node.Parent.Tag, $Expected) | Should -BeTrue } else { $Node.Parent.Tag | Should -Be $Expected }
                    }
                }
                $PolicyNodes | Should -Be ([GPOToolsUtility]::Policies.Count)
            }
        }

        It 'Filters on the display name, case-insensitively and without wildcards' {
            InModuleScope HMAD {
                $Expected = @([GPOToolsUtility]::Policies | Where-Object { $_.DisplayName -like '*bitlocker*' }).Count
                $Expected | Should -BeGreaterThan 0

                $Count = 0
                $Stack = [System.Collections.Generic.Stack[object]]::new()
                foreach ($Root in (New-PSGPOPolicyTree -Filter 'BITLOCKER')) { $Stack.Push($Root) }
                while ($Stack.Count) {
                    $Node = $Stack.Pop()
                    foreach ($Child in $Node.Children) { $Stack.Push($Child) }
                    if ($Node.Tag -is [GPOToolsPolicy]) { $Count++ }
                }
                $Count | Should -Be $Expected

                { New-PSGPOPolicyTree -Filter '[' } | Should -Not -Throw
                (New-PSGPOPolicyTree -Filter 'no policy has this name').Count | Should -Be 0
            }
        }

        It 'Says on Administrative Templates where the ADMX files come from: the central store in a colour of its own' {
            InModuleScope HMAD -Parameters @{ PolicyDefinitions = $PolicyDefinitions } {
                param($PolicyDefinitions)
                $Loaded = $script:PSGPOAdmxFolder
                $Loaded.Path | Should -Be (Get-Item -LiteralPath $PolicyDefinitions).FullName -Because 'Initialize-PSGPOAdmx keeps the folder it loaded'
                $Loaded.UICulture | Should -Be 'en-US'
                $Loaded.CentralStore | Should -BeFalse -Because 'sources/PolicyDefinitions is a copy, not SYSVOL\<domain>\Policies\PolicyDefinitions'
                $Templates = @((New-PSGPOPolicyTree)[0].Children[0].Children | Where-Object Tag -EQ 'AdministrativeTemplates:Machine')[0]
                $Templates.IconBrush | Should -Be $script:PSGPOIconBrush['folder']
                $Templates.ToolTip | Should -BeLike '*retrieved from a folder of this computer, not from the central store*'
                "$Templates" | Should -Be $Templates.ToolTip -Because 'the tooltip of the tree shows the node'
                try {
                    $script:PSGPOAdmxFolder = [pscustomobject]@{ Path = '\\dc.hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions'; UICulture = 'en-US'; CentralStore = $true }
                    $Templates = @((New-PSGPOPolicyTree)[1].Children[0].Children | Where-Object Tag -EQ 'AdministrativeTemplates:User')[0]
                    $Templates.IconBrush | Should -Be $script:PSGPOIconBrush['folder-central-store']
                    $Templates.IconBrush | Should -Not -Be $script:PSGPOIconBrush['folder']
                    $Templates.ToolTip | Should -Be 'Policy definitions (ADMX files) retrieved from the central store: \\dc.hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions'
                    # The other folders keep their header as tooltip.
                    $Category = $Templates.Children[0]
                    "$Category" | Should -Be $Category.Header
                } finally {
                    $script:PSGPOAdmxFolder = $Loaded
                }
            }
        }
    }
}
