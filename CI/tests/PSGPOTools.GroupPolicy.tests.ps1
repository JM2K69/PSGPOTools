#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The commands named as those of the GroupPolicy module of Microsoft, for the GPO objects: Get-GPO,
# New-GPO, Remove-GPO, Rename-GPO, Copy-GPO, Import-GPO, Backup-GPO, Restore-GPO, Get-GPStarterGPO,
# New-GPStarterGPO and Get-GPOReport (Code/HMAD). On the sample directory changed in memory; the
# domain kept between two commands, on LDAP entries without a domain controller; the backups GPMC
# wrote on the Windows lab (Fixtures\GpmcBackup).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json'
        $Fixture = Join-Path $PSScriptRoot 'Fixtures' 'GpmcBackup'
        $Lab = 'S-1-5-21-204864384-581126797-2929775416'
        $Unicode = [System.Text.UnicodeEncoding]::new($false, $true)

        function New-TestDirectory {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.IsReadOnly = $false
            $Directory
        }
        # A registry policy with one DWORD value.
        function Get-TestPol {
            param([int]$Value = 1, [string]$Key = 'Software\Policies\Contoso\Kiosk')
            $Pol = [GPOToolsRegistryPol]::new()
            $Pol.Entries.Add([GPOToolsPolEntry]::new($Key, 'ShowClock', [GPOToolsPolType]::DWord, [BitConverter]::GetBytes([uint32]$Value)))
            , $Pol.ToBytes()
        }
        function Get-TestTemplate {
            param([string]$Sid = 'S-1-5-32-551')
            , ($Unicode.GetPreamble() + $Unicode.GetBytes((@('[Unicode]', 'Unicode=yes', '[System Access]', 'MinimumPasswordLength = 14', '[Privilege Rights]', "SeBackupPrivilege = *$Sid"
                            '[Version]', 'signature="$CHICAGO$"', 'Revision=1', '') -join "`r`n")))
        }
        function New-TestFolder {
            $Folder = Join-Path $TestDrive "folder-$([guid]::NewGuid())"
            $null = New-Item -ItemType Directory -Path $Folder
            $Folder
        }
        function Get-PermissionText {
            param($Directory, $Gpo)
            @($Directory.GetGpoPermissions($Gpo) | Where-Object { -not $_.Inherited } | ForEach-Object { "$($_.Sid)=$($_.Permission)/$($_.Applies)" } | Sort-Object)
        }
        # A command that must fail without stopping: its errors.
        function Get-CommandError {
            param([scriptblock]$Script)
            # A test stops at its errors: the commands obey the preference of what calls them.
            $ErrorActionPreference = 'Continue'
            @(& $Script 2>&1 | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
        }
        # The approval workflow of a creator who approves nothing.
        function New-TestWorkflow {
            [pscustomobject]@{
                Enabled = $true; Problem = $null; IsApprover = $false; IsCreator = $true
                Approvers = @('Domain Admins'); ApproverSids = @('S-1-5-21-1-2-3-512'); Creators = @('GPO-Tier1-Admins'); CreatorSids = @('S-1-5-21-1-2-3-1500')
                AccountCreatorSids = @('S-1-5-21-1-2-3-1500'); ApprovedOwner = 'Domain Admins'; ApprovedOwnerSid = 'S-1-5-21-1-2-3-512'; CreatorRights = 'ReadOnly'
            }
        }
        $Kiosks = 'C - Kiosks - Assigned Access'
        $KiosksId = [guid]'8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E35'
    }

    Describe 'The GPO commands, on a directory in memory' {
        BeforeEach {
            $script:TestDirectory = New-TestDirectory
            $Directory = $script:TestDirectory
            $script:TestAsked = [System.Collections.Generic.List[string]]::new()
            Mock Get-PSGPOGpoDirectory { $script:TestAsked.Add("$Domain|$Server"); $script:TestDirectory }
        }

        Describe 'Parameters of the commands' {
            It 'Has the help of <_>: a synopsis, two examples, each parameter, its page' -ForEach @(
                'Get-GPO', 'New-GPO', 'Remove-GPO', 'Rename-GPO', 'Copy-GPO', 'Import-GPO', 'Backup-GPO', 'Restore-GPO', 'Get-GPStarterGPO', 'New-GPStarterGPO', 'Get-GPOReport'
            ) {
                $Help = Get-Help -Name $_ -Full
                "$($Help.Synopsis)".Trim() | Should -Not -BeLike "$_*" -Because 'a command without help shows its syntax as synopsis'
                @($Help.Examples.Example).Count | Should -BeGreaterThan 1
                $Common = [System.Management.Automation.Cmdlet]::CommonParameters + [System.Management.Automation.Cmdlet]::OptionalCommonParameters
                foreach ($Parameter in (Get-Command -Name $_ -Module HMAD).Parameters.Keys | Where-Object { $_ -notin $Common }) {
                    "$(@($Help.Parameters.Parameter | Where-Object Name -EQ $Parameter)[0].Description.Text)".Trim() | Should -Not -BeNullOrEmpty -Because "-$Parameter of $_ is described"
                }
                $Links = @($Help.relatedLinks.navigationLink)
                $Links[0].uri | Should -Be "https://jm2k69.github.io/HMAD/en/reference/commands/$("$_".ToLowerInvariant())/"
                (Get-Command -Name $Links[1].linkText -Module HMAD) | Should -Not -BeNullOrEmpty -Because 'the second link is the command of HMAD'
            }

            It '<Command>: <Name> of Microsoft (<Alias>), position <Position>, pipeline <ByValue>/<ByName>' -ForEach @(
                @{ Command = 'Get-GPO'; Name = 'Guid'; Alias = 'Id'; Position = 0; ByValue = $false; ByName = $true }
                @{ Command = 'Get-GPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0; ByValue = $true; ByName = $false }
                @{ Command = 'Get-GPO'; Name = 'Domain'; Alias = 'DomainName'; ByName = $true }
                @{ Command = 'Get-GPO'; Name = 'Server'; Alias = 'DC' }
                @{ Command = 'New-GPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0 }
                @{ Command = 'New-GPO'; Name = 'StarterGpoGuid'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Remove-GPO'; Name = 'Guid'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Remove-GPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0; ByValue = $true; ByName = $true }
                @{ Command = 'Remove-GPO'; Name = 'KeepLinks' }
                @{ Command = 'Rename-GPO'; Name = 'Guid'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Rename-GPO'; Name = 'TargetName' }
                @{ Command = 'Copy-GPO'; Name = 'SourceGuid'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Copy-GPO'; Name = 'SourceName'; Alias = 'DisplayName'; Position = 0; ByValue = $true }
                @{ Command = 'Copy-GPO'; Name = 'SourceDomain'; Alias = 'DomainName'; ByName = $true }
                @{ Command = 'Import-GPO'; Name = 'BackupId'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Import-GPO'; Name = 'BackupGpoName'; Alias = 'DisplayName'; ByValue = $true; ByName = $true }
                @{ Command = 'Import-GPO'; Name = 'Path'; Alias = 'BackupLocation', 'BackupDirectory'; ByName = $true }
                @{ Command = 'Backup-GPO'; Name = 'Guid'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Backup-GPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0; ByValue = $true }
                @{ Command = 'Backup-GPO'; Name = 'Path'; Alias = 'BackupLocation' }
                @{ Command = 'Restore-GPO'; Name = 'BackupId'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Restore-GPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0 }
                @{ Command = 'Restore-GPO'; Name = 'Path'; Alias = 'BackupLocation', 'BackupDirectory'; ByName = $true }
                @{ Command = 'Get-GPStarterGPO'; Name = 'Guid'; Alias = 'Id'; ByName = $true }
                @{ Command = 'Get-GPStarterGPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0; ByValue = $true }
                @{ Command = 'New-GPStarterGPO'; Name = 'Name'; Alias = 'DisplayName'; Position = 0 }
                @{ Command = 'Get-GPOReport'; Name = 'Guid'; Alias = 'Id'; Position = 0; ByName = $true }
                @{ Command = 'Get-GPOReport'; Name = 'ReportType'; Position = 1 }
                @{ Command = 'Get-GPOReport'; Name = 'Path'; Position = 2 }
            ) {
                $Parameter = (Get-Command -Name $Command -Module HMAD).Parameters[$Name]
                $Parameter | Should -Not -BeNullOrEmpty
                foreach ($One in $Alias) { $Parameter.Aliases | Should -Contain $One }
                $Set = @($Parameter.ParameterSets.Values)[0]
                if ($null -ne $Position) { $Set.Position | Should -Be $Position }
                $Set.ValueFromPipeline | Should -Be ([bool]$ByValue)
                $Set.ValueFromPipelineByPropertyName | Should -Be ([bool]$ByName)
            }

            It 'Asks before it changes something: <_>' -ForEach 'New-GPO', 'Remove-GPO', 'Rename-GPO', 'Copy-GPO', 'Import-GPO', 'Backup-GPO', 'Restore-GPO', 'New-GPStarterGPO' {
                (Get-Command -Name $_ -Module HMAD).Parameters.Keys | Should -Contain 'WhatIf'
            }

            It 'Keeps the confirmation for itself: the temporary files of <Name> are not asked for' -ForEach @(
                @{ Name = 'a read, with $ConfirmPreference = Low'; Command = { $ConfirmPreference = 'Low'; Get-GPO -Name $Kiosks } }
                @{ Name = 'a change, with -Confirm'; Command = { Rename-GPO -Name $Kiosks -TargetName 'C - Other' -Confirm } }
            ) {
                # Stopped before the command asks for its own change.
                Mock Get-PSGPOGpoDirectory { $script:SeenPreference = "$ConfirmPreference"; throw 'stopped by the test' }
                $script:SeenPreference = $null
                try { & $Command } catch { Write-Verbose "$_" }
                $script:SeenPreference | Should -BeExactly 'None'
            }

            It 'Does not stop a script to ask for a confirmation, as the commands of Microsoft: <_>' -ForEach 'Remove-GPO', 'Remove-GPLink', 'Remove-GPRegistryValue', 'Remove-GPPrefRegistryValue' {
                (Get-Command -Name $_ -Module HMAD).ScriptBlock.Attributes.Where({ $_ -is [System.Management.Automation.CmdletBindingAttribute] }).ConfirmImpact | Should -Not -Be 'High'
            }
        }

        Describe 'Get-GPO' {
            It 'Gets a GPO by its exact name, whatever its case, and never by the start of a name or a pattern' {
                $null = $Directory.NewGpo('HAD-LoginRestrictions-PawT0')
                $Errors = Get-CommandError { Get-GPO -Name 'HAD-LoginRestrictions-Paw' }
                $Errors.Count | Should -Be 1
                $null = $Directory.NewGpo('HAD-LoginRestrictions-Paw')
                (Get-GPO -Name 'had-loginrestrictions-paw').DisplayName | Should -BeExactly 'HAD-LoginRestrictions-Paw'
                (Get-CommandError { Get-GPO -Name 'HAD-*' }).Count | Should -Be 1
            }

            It 'Gets a GPO by its GUID, written <_>' -ForEach '8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E35', '{8f4c1b2e-3d5a-4c7b-9e61-0a2b3c4d5e35}', '8f4c1b2e3d5a4c7b9e610a2b3c4d5e35' {
                (Get-GPO -Guid $_).DisplayName | Should -BeExactly $Kiosks
                (Get-GPO -Id $_).DisplayName | Should -BeExactly $Kiosks
            }

            It 'Gets every GPO with -All, and those of the pipeline: objects, names, GUIDs' {
                $All = @(Get-GPO -All)
                $All.Count | Should -Be $Directory.Gpos.Count
                @($All | Get-GPO).Id | Should -Be $All.Id
                @('U - Lyon - Printers', $Kiosks | Get-GPO).DisplayName | Should -Be 'U - Lyon - Printers', $Kiosks
                @($All[0..1].Id | Get-GPO).Id | Should -Be $All[0..1].Id
                @([pscustomobject]@{ DisplayName = 'x'; Id = $KiosksId } | Get-GPO).DisplayName | Should -Be $Kiosks
            }

            It 'Gives the object of Microsoft: the properties scripts read' {
                $Directory.WriteGpoComment($Directory.FindGpo($Kiosks), 'Kiosks of the halls')
                $Gpo = Get-GPO -Name $Kiosks
                $Gpo.Id | Should -BeOfType ([guid])
                $Gpo.Id.Guid | Should -BeExactly "$KiosksId" -Because 'HardenAD reads .Id.guid'
                $Gpo.DomainName | Should -Be 'corp.contoso.com'
                $Gpo.Description | Should -BeExactly 'Kiosks of the halls'
                $Gpo.GpoStatus | Should -Be 'AllSettingsEnabled'
                "$($Gpo.GpoStatus)" | Should -BeExactly 'AllSettingsEnabled'
                $Gpo.Path | Should -Be "cn={8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E35},cn=policies,cn=system,DC=corp,DC=contoso,DC=com"
                $Gpo.Computer.DSVersion | Should -Be 9
                $Gpo.Computer.SysvolVersion | Should -Be 9
                $Gpo.User.DSVersion | Should -Be 4
                $Gpo.User.Enabled | Should -BeTrue
                "$($Gpo.UserVersion)" | Should -Be 'AD Version: 4, SysVol Version: 4'
                $Gpo.WmiFilter | Should -BeNullOrEmpty
                $Gpo.Owner | Should -Not -BeNullOrEmpty
                "$Gpo" | Should -BeExactly $Kiosks
                $Gpo.PSObject.TypeNames | Should -Contain 'Microsoft.GroupPolicy.Gpo'
                $Gpo.Source | Should -Be $Directory.FindGpo($Kiosks) -Because 'the GPO of HMAD stays reachable'
            }

            It 'Shows the properties of Microsoft' {
                $Text = Get-GPO -Name $Kiosks | Out-String
                foreach ($Name in 'DisplayName', 'DomainName', 'Owner', 'Id', 'GpoStatus', 'Description', 'CreationTime', 'ModificationTime', 'UserVersion', 'ComputerVersion', 'WmiFilter') { $Text | Should -Match "(?m)^$Name\s+:" }
                $Text | Should -Not -Match 'Source|Directory'
            }

            It 'Makes a GPO that does not exist an error that does not stop, silent when asked' {
                Get-GPO -Name 'No such GPO' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
                $Errors = Get-CommandError { Get-GPO -Name 'No such GPO' }
                $Errors[0].FullyQualifiedErrorId | Should -Be 'GpoWithNameNotFound,Get-GPO'
                $Errors[0].CategoryInfo.Category | Should -Be 'ObjectNotFound'
                $Errors[0].Exception | Should -BeOfType ([System.ArgumentException])
                (Get-CommandError { Get-GPO -Guid ([guid]::Empty) })[0].FullyQualifiedErrorId | Should -Be 'GpoWithIdNotFound,Get-GPO'
                { Get-GPO -Name 'No such GPO' -ErrorAction Stop } | Should -Throw "*'No such GPO' was not found*"
                @('No such GPO', $Kiosks | Get-GPO -ErrorAction SilentlyContinue).DisplayName | Should -Be $Kiosks -Because 'the others are given'
            }

            It 'Refuses to choose between two GPOs of one name, and names them' {
                $Other = $Directory.NewGpo('Twin')
                $Other.DisplayName = $Kiosks
                $Errors = Get-CommandError { Get-GPO -Name $Kiosks }
                $Errors[0].FullyQualifiedErrorId | Should -Be 'GpoNameNotUnique,Get-GPO'
                "$($Errors[0])" | Should -BeLike "*$KiosksId*"
            }

            It 'Reads the domain of -Domain and -Server, and stops when it cannot, even silently' {
                $null = Get-GPO -Name $Kiosks -Domain corp.contoso.com -Server dc1
                $script:TestAsked | Should -Be 'corp.contoso.com|dc1'
                Mock Get-PSGPOGpoDirectory { throw 'The LDAP server is unavailable.' }
                { Get-GPO -Name $Kiosks -Domain other.test -ErrorAction SilentlyContinue } | Should -Throw '*other.test cannot be read*unavailable*'
            }
        }

        Describe 'The GPO objects' {
            It 'Has script properties out of the module, which would stay in memory with them once a runspace is closed' {
                # Not Get-TypeData: it gives copies of the blocks, which are never of a module. The last ones of
                # each property: those of an HMAD this session had before stay in the list.
                $Blocks = @{}
                foreach ($Type in [runspace]::DefaultRunspace.InitialSessionState.Types | ForEach-Object TypeData | Where-Object TypeName -Like 'PSGPO*') {
                    foreach ($Member in $Type.Members.Values | Where-Object { $_ -is [System.Management.Automation.Runspaces.ScriptPropertyData] }) {
                        $Blocks["$($Type.TypeName).$($Member.Name)"] = @($Member.GetScriptBlock, $Member.SetScriptBlock | Where-Object { $_ })
                    }
                }
                $Blocks.Count | Should -BeGreaterThan 20
                @($Blocks.Keys | Where-Object { @($Blocks[$_] | Where-Object { $_.Module }).Count }) | Should -BeNullOrEmpty
            }

            It 'Sets GpoStatus to <Text>, given as <Value>' -ForEach @(
                @{ Value = 'UserSettingsDisabled'; Text = 'UserSettingsDisabled'; Flags = 1 }
                @{ Value = 'computersettingsdisabled'; Text = 'ComputerSettingsDisabled'; Flags = 2 }
                @{ Value = 0; Text = 'AllSettingsDisabled'; Flags = 3 }
                @{ Value = 'AllSettingsEnabled'; Text = 'AllSettingsEnabled'; Flags = 0 }
            ) {
                $Gpo = Get-GPO -Name 'OLD - Windows 10 Baseline'
                $Gpo.GpoStatus = $Value
                "$($Gpo.GpoStatus)" | Should -BeExactly $Text
                $Directory.FindGpo('OLD - Windows 10 Baseline').Flags -band 3 | Should -Be $Flags
                "$((Get-GPO -Name 'OLD - Windows 10 Baseline').GpoStatus)" | Should -BeExactly $Text
            }

            It 'Refuses a status that does not exist' {
                $Gpo = Get-GPO -Name $Kiosks
                { $Gpo.GpoStatus = 'UserDisabled' } | Should -Throw "*Unknown GPO status 'UserDisabled'*"
                $Gpo.GpoStatus | Should -Be 'AllSettingsEnabled'
            }

            It 'Sets the status of one configuration, the comment and the name' {
                $Gpo = Get-GPO -Name $Kiosks
                $Gpo.User.Enabled = $false
                $Gpo.GpoStatus | Should -Be 'UserSettingsDisabled'
                $Gpo.Computer.Enabled = $false
                $Gpo.GpoStatus | Should -Be 'AllSettingsDisabled'
                $Gpo.User.Enabled = $true
                $Gpo.GpoStatus | Should -Be 'ComputerSettingsDisabled'
                $Gpo.Description = 'New comment'
                $Gpo.Description | Should -BeExactly 'New comment'
                $Directory.ReadGpoComment($Gpo.Source) | Should -BeExactly 'New comment'
                $Gpo.DisplayName = 'C - Kiosks'
                $Directory.FindGpo('C - Kiosks').Id | Should -Be $KiosksId
            }

            It 'Sets the WMI filter: one of a GPO, of HMAD, by its name, and $null for none' {
                $Filter = $Directory.NewWmiFilter('Kiosks', 'Kiosk computers', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_ComputerSystem' }))
                $Gpo = Get-GPO -Name $Kiosks
                $Gpo.WmiFilter = $Filter
                $Gpo.WmiFilter.Name | Should -BeExactly 'Kiosks'
                $Gpo.WmiFilter.Description | Should -BeExactly 'Kiosk computers'
                $Gpo.WmiFilter.Path | Should -BeExactly "MSFT_SomFilter.ID=""{$("$($Filter.Id)".ToUpperInvariant())}"",Domain=""corp.contoso.com"""
                $Gpo.WmiFilter.GetQueryList() | Should -Be 'root\CIMv2;SELECT * FROM Win32_ComputerSystem'
                $Other = Get-GPO -Name 'U - Lyon - Printers'
                $Other.WmiFilter = $Gpo.WmiFilter
                $Other.Source.WmiFilterId | Should -Be $Filter.Id
                $Gpo.WmiFilter = $null
                $Gpo.WmiFilter | Should -BeNullOrEmpty
                $Gpo.Source.WmiFilterId | Should -BeNullOrEmpty
                $Gpo.WmiFilter = 'Kiosks'
                $Gpo.Source.WmiFilterId | Should -Be $Filter.Id
                { $Gpo.WmiFilter = 'No such filter' } | Should -Throw "*'No such filter' is not in the domain*"
            }

            It 'Has the methods of Microsoft: reports, name, permissions, deletion' {
                $Gpo = Get-GPO -Name $Kiosks
                ([xml]$Gpo.GenerateReport('Xml')).GPO.Name | Should -BeExactly $Kiosks
                $Gpo.GenerateReport('Html') | Should -BeLike '*<html*'
                $File = Join-Path (New-TestFolder) 'report.xml'
                $Gpo.GenerateReportToFile('Xml', $File)
                ([xml](Get-Content -LiteralPath $File -Raw)).GPO.Name | Should -BeExactly $Kiosks
                $Gpo.IsAclConsistent() | Should -BeTrue
                $Gpo.Rename('C - Kiosks')
                $Gpo.DisplayName | Should -BeExactly 'C - Kiosks'
                $Gpo.Delete()
                $Directory.FindGpo('C - Kiosks') | Should -BeNullOrEmpty
            }

            It 'Gives its permissions as GetSecurityInfo of Microsoft' {
                $Gpo = Get-GPO -Name $Kiosks
                $Directory.SetGpoPermission($Gpo.Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                $Row = @($Gpo.GetSecurityInfo() | Where-Object { "$($_.Trustee.Sid)" -eq 'S-1-5-21-1-2-3-1500' })
                $Row.Count | Should -Be 1
                "$($Row[0].Permission)" | Should -Be 'GpoEdit'
                $Row[0].Denied | Should -BeFalse
                $Row[0].Trustee.Sid.Value | Should -BeExactly 'S-1-5-21-1-2-3-1500'
                @($Gpo.GetSecurityInfo() | Where-Object { $_.Trustee.Name -eq 'Authenticated Users' }).Permission | Should -Be 'GpoApply'
            }

            It 'Is taken by the commands of HMAD through the pipeline' {
                Get-GPO -Name $Kiosks | Set-PSGPO -Directory $Directory -Status ComputerOnly -Confirm:$false
                $Directory.FindGpo($Kiosks).Flags -band 3 | Should -Be 1
            }
        }

        Describe 'New-GPO' {
            It 'Creates a GPO with its comment, and gives it' {
                $Gpo = New-GPO -Name 'C - New' -Comment 'Made by a script'
                $Gpo.DisplayName | Should -BeExactly 'C - New'
                $Gpo.Description | Should -BeExactly 'Made by a script'
                $Directory.FindGpo('C - New').Id | Should -Be $Gpo.Id
                @($Directory.GetLinksOf($Gpo.Source)) | Should -BeNullOrEmpty
            }

            It 'Creates a GPO when the script found none, as HardenAD does' {
                $Gpo = Get-GPO -Name 'HAD-Paw' -ErrorAction SilentlyContinue
                if (-not $Gpo) { $Gpo = New-GPO 'HAD-Paw' }
                $Gpo.Id.Guid | Should -BeExactly "$($Directory.FindGpo('HAD-Paw').Id)"
            }

            It 'Refuses a name taken, whatever its case, without stopping' {
                $Count = $Directory.Gpos.Count
                $Errors = Get-CommandError { New-GPO -Name $Kiosks.ToUpperInvariant() }
                $Errors[0].FullyQualifiedErrorId | Should -Be 'GpoAlreadyExists,New-GPO'
                $Errors[0].CategoryInfo.Category | Should -Be 'ResourceExists'
                $Directory.Gpos.Count | Should -Be $Count
            }

            It 'Creates nothing with -WhatIf' {
                New-GPO -Name 'C - New' -WhatIf 6>$null | Should -BeNullOrEmpty
                $Directory.FindGpo('C - New') | Should -BeNullOrEmpty
            }

            It 'Gives the error of the directory without stopping' {
                $Directory.CanCreateGpo = $false
                $Errors = Get-CommandError { New-GPO -Name 'C - New' }
                $Errors.Count | Should -Be 1
                $Errors[0].FullyQualifiedErrorId | Should -Be 'NewGpoFailed,New-GPO'
            }

            It 'Starts a GPO from a Starter GPO: by its name, its GUID and the pipeline' {
                $Source = $Directory.FindGpo($Kiosks)
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol))
                $null = New-PSGPOStarterGpo -Name 'Base' -FromGpo $Kiosks -Directory $Directory -Confirm:$false
                $Starter = Get-GPStarterGPO -Name 'Base'
                $Created = @(
                    New-GPO -Name 'S1' -StarterGpoName 'base'
                    New-GPO -Name 'S2' -StarterGpoGuid $Starter.Id
                    $Starter | New-GPO -Name 'S3'
                )
                $Created.DisplayName | Should -Be 'S1', 'S2', 'S3'
                foreach ($Gpo in $Created) { [GPOToolsRegistryPol]::Parse($Directory.ReadGpoFile($Gpo.Source, 'Machine\Registry.pol')).Entries[0].Key | Should -Be 'Software\Policies\Contoso\Kiosk' }
                (Get-CommandError { New-GPO -Name 'S4' -StarterGpoName 'No such' })[0].FullyQualifiedErrorId | Should -Be 'StarterGpoWithNameNotFound,New-GPO'
                $Directory.FindGpo('S4') | Should -BeNullOrEmpty
            }
        }

        Describe 'Remove-GPO' {
            It 'Deletes a GPO and its links, by its name' {
                @($Directory.GetLinksOf($Directory.FindGpo('C - Servers - Remote Desktop'))).Count | Should -Be 2
                Remove-GPO -Name 'C - Servers - Remote Desktop' -Confirm:$false | Should -BeNullOrEmpty
                $Directory.FindGpo('C - Servers - Remote Desktop') | Should -BeNullOrEmpty
                @((Get-PSGPOGpoSomTable -Directory $Directory).Values.Links | Where-Object { $_.GpoDistinguishedName -like '*8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E21*' }) | Should -BeNullOrEmpty
            }

            It 'Deletes the GPOs of the pipeline, and leaves the links with -KeepLinks' {
                Get-GPO -Name 'C - Servers - Remote Desktop' | Remove-GPO -Confirm:$false -KeepLinks
                'U - Lyon - Printers' | Remove-GPO -Confirm:$false
                $Directory.FindGpo('C - Servers - Remote Desktop') | Should -BeNullOrEmpty
                $Directory.FindGpo('U - Lyon - Printers') | Should -BeNullOrEmpty
                @((Get-PSGPOGpoSomTable -Directory $Directory).Values.Links | Where-Object { $_.GpoDistinguishedName -like '*8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E21*' }).Count | Should -Be 2
            }

            It 'Says the links the account cannot delete' {
                $Pair = @($Directory.GetLinksOf($Directory.FindGpo('C - Servers - Remote Desktop')))[0]
                $Pair.Som.CanLink = $false
                Remove-GPO -Name 'C - Servers - Remote Desktop' -Confirm:$false -WarningVariable Warnings 3>$null
                "$Warnings" | Should -BeLike "*cannot delete its links to $($Pair.Som.Name)*"
                $Directory.FindGpo('C - Servers - Remote Desktop') | Should -BeNullOrEmpty
            }

            It 'Refuses the default GPOs, a missing one, and changes nothing with -WhatIf' {
                (Get-CommandError { Remove-GPO -Name 'Default Domain Policy' -Confirm:$false })[0].FullyQualifiedErrorId | Should -Be 'RemoveGpoFailed,Remove-GPO'
                $Directory.FindGpo('Default Domain Policy') | Should -Not -BeNullOrEmpty
                (Get-CommandError { Remove-GPO -Name 'No such GPO' -Confirm:$false })[0].FullyQualifiedErrorId | Should -Be 'GpoWithNameNotFound,Remove-GPO'
                Remove-GPO -Name $Kiosks -WhatIf 6>$null
                $Directory.FindGpo($Kiosks) | Should -Not -BeNullOrEmpty
            }
        }

        Describe 'Rename-GPO' {
            It 'Renames a GPO and gives it' {
                (Rename-GPO -Name $Kiosks -TargetName 'C - Kiosks').DisplayName | Should -BeExactly 'C - Kiosks'
                (Get-GPO -Name 'C - Kiosks' | Rename-GPO -TargetName 'c - kiosks').DisplayName | Should -BeExactly 'c - kiosks' -Because 'its case may change'
                (Rename-GPO -Guid $KiosksId -TargetName $Kiosks).Id | Should -Be $KiosksId
            }

            It 'Refuses a name taken, and changes nothing with -WhatIf' {
                (Get-CommandError { Rename-GPO -Name $Kiosks -TargetName 'U - Lyon - Printers' })[0].FullyQualifiedErrorId | Should -Be 'GpoAlreadyExists,Rename-GPO'
                Rename-GPO -Name $Kiosks -TargetName 'C - Kiosks' -WhatIf 6>$null | Should -BeNullOrEmpty
                $Directory.FindGpo($Kiosks) | Should -Not -BeNullOrEmpty
            }
        }

        Describe 'Copy-GPO' {
            BeforeEach {
                $Source = $Directory.FindGpo($Kiosks)
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol))
                $Directory.WriteSecurityTemplate($Source, (Get-TestTemplate "$Lab-1108"))
                $Directory.SetGpoStatus($Source, 1)
            }

            It 'Copies a GPO in its domain: settings, status, WMI filter, the permissions of a new GPO' {
                $Filter = $Directory.NewWmiFilter('Kiosks', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_ComputerSystem' }))
                $Directory.SetWmiFilter($Source, $Filter)
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                $Copy = Copy-GPO -SourceName $Kiosks -TargetName 'C - Copy'
                $Copy.DisplayName | Should -BeExactly 'C - Copy'
                $Copy.Id | Should -Not -Be $KiosksId
                $Copy.GpoStatus | Should -Be 'UserSettingsDisabled'
                $Copy.WmiFilter.Name | Should -BeExactly 'Kiosks'
                $Directory.ReadGpoFile($Copy.Source, 'Machine\Registry.pol') | Should -Be (Get-TestPol)
                Get-PermissionText $Directory $Copy.Source | Should -Not -Contain 'S-1-5-21-1-2-3-1500=GpoEdit/False'
                @($Directory.GetLinksOf($Copy.Source)) | Should -BeNullOrEmpty
            }

            It 'Gives the copy the permissions of the source with -CopyAcl, from the pipeline' {
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                $Copy = Get-GPO -Name $Kiosks | Copy-GPO -TargetName 'C - Copy' -CopyAcl
                Get-PermissionText $Directory $Copy.Source | Should -Be (Get-PermissionText $Directory $Source)
            }

            It 'Keeps the security filtering of an editor with -CopyAcl, with a migration table as without one' {
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoApply')
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1600', 'GpoEdit')
                $Expected = @('S-1-5-21-1-2-3-1500=GpoEdit/True', 'S-1-5-21-1-2-3-1600=GpoEdit/False')
                @(Get-PermissionText $Directory $Source | Where-Object { $_ -like '*-1[56]00=*' }) | Should -Be $Expected
                $Table = Join-Path (New-TestFolder) 'empty.migtable'
                Set-Content -LiteralPath $Table -Encoding utf8 -Value '<MigrationTable xmlns="http://www.microsoft.com/GroupPolicy/GPOOperations/MigrationTable" />'
                foreach ($With in @{ TargetName = 'C - Copy' }, @{ TargetName = 'C - Copy 2'; MigrationTable = $Table }) {
                    $Copy = Copy-GPO -SourceName $Kiosks -CopyAcl @With -WarningAction SilentlyContinue
                    @(Get-PermissionText $Directory $Copy.Source | Where-Object { $_ -like '*-1[56]00=*' }) | Should -Be $Expected -Because "$($With.TargetName) is a copy of the permissions"
                }
            }

            It 'Refuses a target that exists, -CopyAcl to a creator of the workflow, and creates nothing with -WhatIf' {
                (Get-CommandError { Copy-GPO -SourceName $Kiosks -TargetName 'U - Lyon - Printers' })[0].FullyQualifiedErrorId | Should -Be 'GpoAlreadyExists,Copy-GPO'
                Copy-GPO -SourceName $Kiosks -TargetName 'C - Copy' -WhatIf 6>$null | Should -BeNullOrEmpty
                $Directory.Workflow = New-TestWorkflow
                "$(Get-CommandError { Copy-GPO -SourceName $Kiosks -TargetName 'C - Copy' -CopyAcl })" | Should -BeLike '*without -CopyAcl*'
                $Directory.FindGpo('C - Copy') | Should -BeNullOrEmpty
            }

            It 'Copies a GPO to another domain: its settings, with a warning for what stays behind' {
                $script:OtherDirectory = [GPOToolsDirectory]::new('fabrikam.com')
                $script:OtherDirectory.IsReadOnly = $false
                Mock Get-PSGPOGpoDirectory { if ($Domain -eq 'fabrikam.com') { $script:OtherDirectory } else { $script:TestDirectory } }
                $Filter = $Directory.NewWmiFilter('Kiosks', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_ComputerSystem' }))
                $Directory.SetWmiFilter($Source, $Filter)
                $Copy = Copy-GPO -SourceName $Kiosks -TargetName $Kiosks -TargetDomain fabrikam.com -WarningVariable Warnings 3>$null
                $Copy.DomainName | Should -Be 'fabrikam.com'
                $Copy.GpoStatus | Should -Be 'UserSettingsDisabled'
                $script:OtherDirectory.ReadGpoFile($Copy.Source, 'Machine\Registry.pol') | Should -Be (Get-TestPol)
                $Copy.WmiFilter | Should -BeNullOrEmpty
                "$Warnings" | Should -BeLike "*WMI filter 'Kiosks'*"
            }

            It 'Changes the accounts of the settings with a migration table' {
                $Table = Join-Path (New-TestFolder) 'one.migtable'
                Set-Content -LiteralPath $Table -Encoding utf8 -Value @"
<?xml version="1.0" encoding="utf-16"?>
<MigrationTable xmlns="http://www.microsoft.com/GroupPolicy/GPOOperations/MigrationTable"><Mapping><Type>GlobalGroup</Type><Source>$Lab-1108</Source><Destination>Administrators</Destination></Mapping></MigrationTable>
"@
                $Copy = Copy-GPO -SourceName $Kiosks -TargetName 'C - Copy' -MigrationTable $Table
                $Text = $Unicode.GetString($Directory.ReadGpoFile($Copy.Source, 'Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf'))
                $Text | Should -Match 'SeBackupPrivilege = \*S-1-5-32-544'
                $Text | Should -Not -Match '-1108'
            }
        }

        Describe 'Backup-GPO' {
            BeforeEach {
                $Root = New-TestFolder
                $Source = $Directory.FindGpo($Kiosks)
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol))
                $Directory.WritePolicyFile($Source, 'User', (Get-TestPol 2))
                $Directory.WriteSecurityTemplate($Source, (Get-TestTemplate))
                $Directory.WriteGpoComment($Source, 'Kiosks <of> the halls')
                $Directory.SetGpoStatus($Source, 1)
            }

            It 'Writes the folder of GPMC: manifest.xml, bkupInfo.xml, Backup.xml, gpreport.xml, DomainSysvol' {
                $Backup = Backup-GPO -Name $Kiosks -Path $Root -Comment 'Before <the> change & more'
                $Backup.DisplayName | Should -BeExactly $Kiosks
                $Backup.GpoId | Should -Be $KiosksId
                $Backup.BackupDirectory | Should -Be $Root
                $Backup.Comment | Should -BeExactly 'Before <the> change & more'
                $Folder = Join-Path $Root "{$("$($Backup.Id)".ToUpperInvariant())}"
                foreach ($File in 'Backup.xml', 'bkupInfo.xml', 'gpreport.xml', 'DomainSysvol/GPO/Machine/registry.pol', 'DomainSysvol/GPO/User/registry.pol', 'DomainSysvol/GPO/GPO.cmt', 'DomainSysvol/GPO/Machine/microsoft/windows nt/SecEdit/GptTmpl.inf') {
                    Join-Path $Folder $File | Should -Exist
                }
                Join-Path $Folder 'DomainSysvol/GPO/GPT.INI' | Should -Not -Exist -Because 'its version is not the one of the target'
                [System.IO.File]::ReadAllBytes((Join-Path $Folder 'DomainSysvol/GPO/Machine/registry.pol')) | Should -Be (Get-TestPol)
                [System.IO.File]::ReadAllBytes((Join-Path $Folder 'gpreport.xml'))[0..1] | Should -Be 0xFF, 0xFE -Because 'GPMC reads the report in UTF-16'

                $Manifest = [xml](Get-Content -LiteralPath (Join-Path $Root 'manifest.xml') -Raw)
                $Manifest.Backups.BackupInst.GPODisplayName.'#cdata-section' | Should -BeExactly $Kiosks
                $Manifest.Backups.BackupInst.ID.'#cdata-section' | Should -BeExactly "{$("$($Backup.Id)".ToUpperInvariant())}"
                $Document = [xml](Get-Content -LiteralPath (Join-Path $Folder 'Backup.xml') -Raw)
                $Core = $Document.GroupPolicyBackupScheme.GroupPolicyObject.GroupPolicyCoreSettings
                $Core.ID.'#cdata-section' | Should -BeExactly '{8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E35}'
                $Core.Options.'#cdata-section' | Should -Be '1'
                $Core.MachineVersionNumber.'#cdata-section' | Should -Be "$(($Source.GetComputerVersion() -shl 16) -bor $Source.GetComputerVersion())"
                $Core.SecurityDescriptor | Should -Match '^([0-9a-f]{2} ?)+$'
            }

            It 'Has the elements of a backup GPMC wrote' {
                $null = Backup-GPO -Guid $KiosksId -Path $Root
                $Names = {
                    param($File)
                    $Document = [xml](Get-Content -LiteralPath $File -Raw)
                    @($Document.SelectNodes('//*') | ForEach-Object { $Path = $_.LocalName; $Node = $_.ParentNode; while ($Node -is [System.Xml.XmlElement]) { $Path = "$($Node.LocalName)/$Path"; $Node = $Node.ParentNode }; $Path } | Sort-Object -Unique)
                }
                $Real = & $Names (Join-Path $Fixture '{80F43592-2458-436C-8E1A-2E8CBFC4C6AE}' 'Backup.xml')
                $Mine = & $Names (Get-ChildItem -LiteralPath $Root -Recurse -Filter Backup.xml).FullName
                $Real | Where-Object { $_ -notin $Mine } | Should -BeNullOrEmpty
                # The same order: the reader of GPMC takes the settings one after the other.
                $Order = { param($File) @(([xml](Get-Content -LiteralPath $File -Raw)).GroupPolicyBackupScheme.GroupPolicyObject.GroupPolicyCoreSettings.ChildNodes.LocalName | Where-Object { $_ -ne 'WMIFilterName' }) }
                & $Order (Get-ChildItem -LiteralPath $Root -Recurse -Filter Backup.xml).FullName | Should -Be (& $Order (Join-Path $Fixture '{80F43592-2458-436C-8E1A-2E8CBFC4C6AE}' 'Backup.xml'))
            }

            It 'Is read by Get-PSGPOGpmcBackup, with the permissions and the files of the GPO' {
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                $Backup = Get-GPO -Name $Kiosks | Backup-GPO -Path $Root
                $Read = @(Get-PSGPOGpmcBackup -Path $Root)
                $Read.Count | Should -Be 1
                $Read[0].DisplayName | Should -BeExactly $Kiosks
                $Read[0].BackupId | Should -Be $Backup.Id
                $Read[0].Domain | Should -Be 'corp.contoso.com'
                $Read[0].MachineExtensionNames | Should -BeExactly $Source.MachineExtensionNames
                $State = Read-PSGPOGpoBackupState -Source $Read[0]
                $State.Flags | Should -Be 1
                @($State.Files.Keys).Count | Should -Be 4
                @($State.Descriptor.Dacl | Where-Object Sid -EQ 'S-1-5-21-1-2-3-1500').Count | Should -BeGreaterThan 0
            }

            It 'Adds each backup to the manifest, the newest and those GPMC wrote' {
                Copy-Item -Path (Join-Path $Fixture '*') -Destination $Root -Recurse
                $null = $Kiosks, 'U - Lyon - Printers' | Backup-GPO -Path $Root
                $Manifest = [xml](Get-Content -LiteralPath (Join-Path $Root 'manifest.xml') -Raw)
                @($Manifest.Backups.BackupInst).Count | Should -Be 6
                @($Manifest.Backups.BackupInst.GPODisplayName.'#cdata-section') | Should -Contain 'TEST'
                @($Manifest.Backups.BackupInst.GPODisplayName.'#cdata-section') | Should -Contain 'U - Lyon - Printers'
            }

            It 'Backs up every GPO with -All: one that fails is an error, not the end' {
                $script:TestFailure = $KiosksId
                Mock New-PSGPOGpoReport { '<GPO/>' }
                Mock Get-PSGPOGpmcBackupInfo { if ($Gpo.Id -eq $script:TestFailure) { throw 'Access denied' }; [ordered]@{ GPOGuid = "{$($Gpo.Id)}"; ID = "{$BackupId}"; GPODisplayName = $Gpo.DisplayName } }
                $ErrorActionPreference = 'Continue'
                $Output = @(Backup-GPO -All -Path $Root 2>&1)
                @($Output | Where-Object { $_ -is [PSGPOGpoBackup] }).Count | Should -Be ($Directory.Gpos.Count - 1)
                $Failed = @($Output | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
                $Failed.Count | Should -Be 1
                "$($Failed[0])" | Should -BeLike "*'$Kiosks' is not backed up: Access denied*"
                @(Get-ChildItem -LiteralPath $Root -Directory).Count | Should -Be ($Directory.Gpos.Count - 1) -Because 'a backup cut is not kept'
            }

            It 'Wants a folder that exists, and writes nothing with -WhatIf' {
                { Backup-GPO -Name $Kiosks -Path (Join-Path $Root 'missing') } | Should -Throw '*does not exist*'
                Backup-GPO -Name $Kiosks -Path $Root -WhatIf 6>$null | Should -BeNullOrEmpty
                Get-ChildItem -LiteralPath $Root | Should -BeNullOrEmpty
                (Get-CommandError { Backup-GPO -Name 'No such GPO' -Path $Root })[0].FullyQualifiedErrorId | Should -Be 'GpoWithNameNotFound,Backup-GPO'
            }

            It 'Gives a backup whose report is read and that can be deleted' {
                $Backup = Backup-GPO -Name $Kiosks -Path $Root
                $Kept = Backup-GPO -Name 'U - Lyon - Printers' -Path $Root
                ([xml]$Backup.GenerateReport('Xml')).GPO.Name | Should -BeExactly $Kiosks
                $Backup.Delete()
                @(Get-PSGPOGpmcBackup -Path $Root).BackupId | Should -Be $Kept.Id
                ([xml](Get-Content -LiteralPath (Join-Path $Root 'manifest.xml') -Raw)).Backups.BackupInst.GPODisplayName.'#cdata-section' | Should -Be 'U - Lyon - Printers'
            }
        }

        Describe 'Import-GPO' {
            It 'Imports a backup of GPMC by its ID, <_>' -ForEach '{80F43592-2458-436C-8E1A-2E8CBFC4C6AE}', '80f43592-2458-436c-8e1a-2e8cbfc4c6ae' {
                $Gpo = Import-GPO -BackupId $_ -Path $Fixture -TargetName $Kiosks
                $Gpo.Id | Should -Be $KiosksId
                $Gpo.DisplayName | Should -BeExactly $Kiosks -Because 'an import keeps the name'
                $Unicode.GetString($Directory.ReadGpoFile($Gpo.Source, 'Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf')) | Should -Match 'MinimumPasswordLength'
            }

            It 'Creates the target with -CreateIfNeeded only, as HardenAD calls it' {
                $Errors = Get-CommandError { Import-GPO -BackupGpoName 'Default Domain Policy' -Path $Fixture -TargetName 'HAD-New' }
                $Errors[0].FullyQualifiedErrorId | Should -Be 'GpoWithNameNotFound,Import-GPO'
                $Directory.FindGpo('HAD-New') | Should -BeNullOrEmpty
                $Gpo = Import-GPO -BackupGpoName 'Default Domain Policy' -Path $Fixture -TargetName 'HAD-New' -CreateIfNeeded
                $Gpo.DisplayName | Should -BeExactly 'HAD-New'
                $Gpo.Id.Guid | Should -BeExactly "$($Directory.FindGpo('HAD-New').Id)"
                @($Directory.ReadGpoFolder($Gpo.Source).Keys) | Should -Contain 'Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf'
            }

            It 'Makes no backup of the target, keeps its status and its links' {
                Mock Invoke-PSGPOImport { [pscustomobject]@{ Gpo = $Gpo; Migration = @() } }
                $null = Import-GPO -BackupGpoName 'TEST' -Path $Fixture -TargetName $Kiosks
                Should -Invoke Invoke-PSGPOImport -Times 1 -Exactly -ParameterFilter { $NoBackup }
            }

            It 'Reads a migration table rewritten in UTF-8 that still declares utf-16' {
                $Table = Join-Path (New-TestFolder) 'lab.migtable'
                $Entries = foreach ($Sid in "$Lab-512", "$Lab-519") { "<Mapping><Type>Unknown</Type><Source>$Sid</Source><Destination>Administrators</Destination></Mapping>" }
                Set-Content -LiteralPath $Table -Encoding utf8 -Value "<?xml version=""1.0"" encoding=""utf-16""?>`n<MigrationTable xmlns=""http://www.microsoft.com/GroupPolicy/GPOOperations/MigrationTable"">$(-join $Entries)</MigrationTable>"
                $Errors = Get-CommandError { Import-GPO -BackupGpoName 'Default Domain Policy' -Path $Fixture -TargetName 'HAD-New' -CreateIfNeeded -MigrationTable $Table }
                $Errors | Should -BeNullOrEmpty
                $Directory.FindGpo('HAD-New') | Should -Not -BeNullOrEmpty
            }

            It 'Leaves no empty GPO when the migration table is wrong' {
                $Table = Join-Path (New-TestFolder) 'bad.migtable'
                Set-Content -LiteralPath $Table -Encoding utf8 -Value 'not a table'
                (Get-CommandError { Import-GPO -BackupGpoName 'TEST' -Path $Fixture -TargetName 'HAD-New' -CreateIfNeeded -MigrationTable $Table })[0].FullyQualifiedErrorId | Should -Be 'BackupNotRead,Import-GPO'
                $Directory.FindGpo('HAD-New') | Should -BeNullOrEmpty
            }

            It 'Reads a relative path from the location of the script' {
                Push-Location -LiteralPath (Split-Path $Fixture)
                try { (Import-GPO -BackupGpoName 'TEST' -Path ./GpmcBackup -TargetName $Kiosks).DisplayName | Should -BeExactly $Kiosks } finally { Pop-Location }
            }

            It 'Imports a backup of HMAD, by the name of the GPO and by its folder' {
                $Root = New-TestFolder
                $Source = $Directory.FindGpo($Kiosks)
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol 7))
                $Backup = Backup-PSGPO -Name $Kiosks -Path $Root -Directory $Directory
                $Gpo = Import-GPO -BackupGpoName $Kiosks -Path $Root -TargetName 'C - Copy' -CreateIfNeeded
                $Directory.ReadGpoFile($Gpo.Source, 'Machine\Registry.pol') | Should -Be (Get-TestPol 7)
                $Gpo = Import-GPO -BackupId (Split-Path $Backup.Path -Leaf) -Path $Root -TargetName 'C - Copy 2' -CreateIfNeeded
                $Directory.ReadGpoFile($Gpo.Source, 'Machine\Registry.pol') | Should -Be (Get-TestPol 7)
            }

            It 'Imports the backups of the pipeline' {
                $Root = New-TestFolder
                $Backup = Backup-GPO -Name $Kiosks -Path $Root
                ($Backup | Import-GPO -TargetName 'C - Copy' -CreateIfNeeded).DisplayName | Should -BeExactly 'C - Copy'
                ('TEST' | Import-GPO -Path $Fixture -TargetName 'C - Test' -CreateIfNeeded).DisplayName | Should -BeExactly 'C - Test'
            }

            It 'Gives the errors of Microsoft: no backup, no target, no folder' {
                (Get-CommandError { Import-GPO -BackupGpoName 'No such' -Path $Fixture -TargetName $Kiosks })[0].FullyQualifiedErrorId | Should -Be 'BackupNotFound,Import-GPO'
                (Get-CommandError { Import-GPO -BackupId ([guid]::Empty) -Path $Fixture -TargetName $Kiosks })[0].FullyQualifiedErrorId | Should -Be 'BackupNotFound,Import-GPO'
                (Get-CommandError { Import-GPO -BackupGpoName 'TEST' -Path $Fixture })[0].FullyQualifiedErrorId | Should -Be 'TargetGpoRequired,Import-GPO'
                (Get-CommandError { Import-GPO -BackupGpoName 'TEST' -Path (Join-Path $TestDrive 'missing') -TargetName $Kiosks })[0].FullyQualifiedErrorId | Should -Be 'BackupNotRead,Import-GPO'
                Import-GPO -BackupGpoName 'TEST' -Path $Fixture -TargetName 'HAD-New' -CreateIfNeeded -WhatIf 6>$null | Should -BeNullOrEmpty
                $Directory.FindGpo('HAD-New') | Should -BeNullOrEmpty
            }
        }

        Describe 'Restore-GPO' {
            BeforeEach {
                $Root = New-TestFolder
                $Source = $Directory.FindGpo($Kiosks)
                $Filter = $Directory.NewWmiFilter('Kiosks', '', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_ComputerSystem' }))
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol 1))
                $Directory.SetGpoStatus($Source, 1)
                $Directory.SetWmiFilter($Source, $Filter)
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                # The sample names the groups of the domain, which have a SID in a real one.
                foreach ($Ace in $Directory.LoadGpoDescriptor($Source).Dacl) { if ($Ace.Sid -eq 'Domain Admins') { $Ace.Sid = 'S-1-5-21-1-2-3-512' } elseif ($Ace.Sid -eq 'Enterprise Admins') { $Ace.Sid = 'S-1-5-21-1-2-3-519' } }
                $Before = Get-PermissionText $Directory $Source
                # Changes everything a backup restores, and a link.
                function Edit-TestGpo {
                    $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol 2))
                    $Directory.WritePolicyFile($Source, 'User', (Get-TestPol 2))
                    $Directory.SetGpoStatus($Source, 0)
                    $Directory.SetWmiFilter($Source, $null)
                    $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'None')
                    $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1600', 'GpoRead')
                    $Directory.RenameGpo($Source, 'C - Renamed')
                }
                function Assert-TestRestored {
                    param($Gpo)
                    $Gpo.Id | Should -Be $KiosksId
                    $Gpo.DisplayName | Should -BeExactly $Kiosks
                    $Gpo.GpoStatus | Should -Be 'UserSettingsDisabled'
                    $Gpo.WmiFilter.Name | Should -BeExactly 'Kiosks'
                    $Directory.ReadGpoFile($Source, 'Machine\Registry.pol') | Should -Be (Get-TestPol 1)
                    $Directory.ReadGpoFile($Source, 'User\Registry.pol') | Should -BeNullOrEmpty -Because 'what the backup does not have goes'
                    Get-PermissionText $Directory $Source | Should -Be $Before
                }
            }

            It 'Puts a GPO back from a backup of GPMC: settings, name, status, WMI filter, permissions; not its links' {
                $Backup = Backup-GPO -Name $Kiosks -Path $Root
                Edit-TestGpo
                $Links = @($Directory.GetLinksOf($Source)).Count
                $Gpo = $Backup | Restore-GPO -WarningVariable Warnings
                Assert-TestRestored $Gpo
                $Warnings | Should -BeNullOrEmpty
                @($Directory.GetLinksOf($Source)).Count | Should -Be $Links
            }

            It 'Puts back the security filtering of an editor, and the rights a level does not say' {
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoApply')
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                # Apply Group Policy only, without the right to read: a custom entry.
                $Descriptor = $Directory.LoadGpoDescriptor($Source)
                $Descriptor.AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessAllowedObject, 0, [GPOToolsSecurityDescriptor]::ControlAccess, 'S-1-5-21-1-2-3-1700', [GPOToolsSecurityDescriptor]::ApplyGroupPolicy))
                $Before = @(Get-PSGPOPermissionFromDescriptor -Descriptor $Descriptor | ForEach-Object { "$($_.Sid) $($_.Permission) $($_.Applies) $($_.Mask)" } | Sort-Object)
                "$Before" | Should -BeLike '*-1700 GpoCustom True 0*'
                $null = Backup-GPO -Name $Kiosks -Path $Root
                $Directory.SetGpoSecurityFiltering($Source, 'S-1-5-21-1-2-3-1500', $false)
                $null = Restore-GPO -Name $Kiosks -Path $Root
                @(Get-PSGPOPermissionFromDescriptor -Descriptor $Directory.LoadGpoDescriptor($Source) | ForEach-Object { "$($_.Sid) $($_.Permission) $($_.Applies) $($_.Mask)" } | Sort-Object) | Should -Be $Before
                # A right added to the custom entry, one on a property, a denial: the levels stay the same.
                $Entries = @($Directory.LoadGpoDescriptor($Source).Dacl | ForEach-Object { $_.ToSddl() } | Sort-Object)
                foreach ($Ace in @(
                        [GPOToolsAce]::new([GPOToolsAce]::AccessAllowed, 0, 0x28, 'S-1-5-21-1-2-3-1700', [guid]::Empty)
                        [GPOToolsAce]::new([GPOToolsAce]::AccessAllowedObject, 0, 0x20, 'S-1-5-21-1-2-3-1700', [guid]'f30e3bc1-9ff0-11d1-b603-0000f80367c1')
                    )) {
                    $Directory.LoadGpoDescriptor($Source).AddAce($Ace)
                    $null = Restore-GPO -Name $Kiosks -Path $Root
                    @($Directory.LoadGpoDescriptor($Source).Dacl | ForEach-Object { $_.ToSddl() } | Sort-Object) | Should -Be $Entries
                }
            }

            It 'Puts back the security filtering of an editor from a backup of HMAD' {
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoApply')
                $Directory.SetGpoPermission($Source, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
                $Before = Get-PermissionText $Directory $Source
                $Before | Should -Contain 'S-1-5-21-1-2-3-1500=GpoEdit/True'
                $null = Backup-PSGPO -Name $Kiosks -Path $Root -Directory $Directory
                $Directory.SetGpoSecurityFiltering($Source, 'S-1-5-21-1-2-3-1500', $false)
                $null = Restore-GPO -Name $Kiosks -Path $Root -WarningVariable Warnings
                Get-PermissionText $Directory $Source | Should -Be $Before
                $Warnings | Should -BeNullOrEmpty
                # Nothing to give back: nothing is asked of the approval workflow.
                $Directory.Workflow = New-TestWorkflow
                $Directory.Workflow.IsApprover = $true
                $null = Restore-GPO -Name $Kiosks -Path $Root -WarningVariable Warnings
                "$Warnings" | Should -Not -BeLike '*permissions*'
            }

            It 'Gives an editor back its security filtering when it was denied the GPO meanwhile: <Applies>' -ForEach @(@{ Applies = $true }, @{ Applies = $false }) {
                $Editor = 'S-1-5-21-1-2-3-1500'
                if ($Applies) { $Directory.SetGpoPermission($Source, $Editor, 'GpoApply') }
                $Directory.SetGpoPermission($Source, $Editor, 'GpoEdit')
                $Before = Get-PermissionText $Directory $Source
                $Before | Should -Contain "$Editor=GpoEdit/$Applies"
                $null = Backup-PSGPO -Name $Kiosks -Path $Root -Directory $Directory
                $Directory.SetGpoSecurityFiltering($Source, $Editor, $true)
                $Directory.LoadGpoDescriptor($Source).AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessDeniedObject, 0, [GPOToolsSecurityDescriptor]::ControlAccess, $Editor, [GPOToolsSecurityDescriptor]::ApplyGroupPolicy))
                $null = Restore-GPO -Name $Kiosks -Path $Root -WarningVariable Warnings
                Get-PermissionText $Directory $Source | Should -Be $Before
                @($Directory.LoadGpoDescriptor($Source).Dacl | Where-Object { $_.Sid -eq $Editor -and $_.IsDeny() }).Count | Should -Be 0
                $Warnings | Should -BeNullOrEmpty
            }

            It 'Says the denial given since to an account the backup of HMAD does not know: it stays' {
                $null = Backup-PSGPO -Name $Kiosks -Path $Root -Directory $Directory
                $Directory.LoadGpoDescriptor($Source).AddAce([GPOToolsAce]::new([GPOToolsAce]::AccessDenied, 0, 0x14, 'S-1-5-21-1-2-3-1701', [guid]::Empty))
                $null = Restore-GPO -Name $Kiosks -Path $Root -WarningVariable Warnings -WarningAction SilentlyContinue
                "$Warnings" | Should -BeLike "Not restored on the GPO '$Kiosks': the removal of the permission of S-1-5-21-1-2-3-1701 (GpoCustom, denied), given since."
            }

            It 'Puts a GPO back from a backup of HMAD' {
                $null = Backup-PSGPO -Name $Kiosks -Path $Root -Directory $Directory
                Edit-TestGpo
                Assert-TestRestored (Restore-GPO -Guid $KiosksId -Path $Root)
            }

            It 'Takes the newest backup of a GPO, by the name it had' {
                $null = Backup-GPO -Name $Kiosks -Path $Root
                Start-Sleep -Milliseconds 1100
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol 5))
                $null = Backup-GPO -Name $Kiosks -Path $Root
                Edit-TestGpo
                $null = Restore-GPO -Name $Kiosks -Path $Root
                $Directory.ReadGpoFile($Source, 'Machine\Registry.pol') | Should -Be (Get-TestPol 5)
            }

            It 'Restores the newest backup of each GPO with -All, a deleted GPO is an error' {
                $null = $Kiosks, 'U - Lyon - Printers', 'TEST - Edge Policies' | Backup-GPO -Path $Root
                Edit-TestGpo
                Remove-GPO -Name 'TEST - Edge Policies' -Confirm:$false
                $ErrorActionPreference = 'Continue'
                $Output = @(Restore-GPO -All -Path $Root 2>&1)
                @($Output | Where-Object { $_ -is [PSGPOGpo] }).DisplayName | Sort-Object | Should -Be $Kiosks, 'U - Lyon - Printers'
                $Failed = @($Output | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
                $Failed.Count | Should -Be 1
                $Failed[0].FullyQualifiedErrorId | Should -Be 'GpoWithIdNotFound,Restore-GPO'
            }

            It 'Refuses a backup of another domain, a missing one, and changes nothing with -WhatIf' {
                (Get-CommandError { Restore-GPO -Name 'Default Domain Policy' -Path $Fixture })[0].FullyQualifiedErrorId | Should -Be 'BackupOfAnotherDomain,Restore-GPO'
                (Get-CommandError { Restore-GPO -Name $Kiosks -Path $Root })[0].FullyQualifiedErrorId | Should -Be 'BackupNotFound,Restore-GPO'
                $null = Backup-GPO -Name $Kiosks -Path $Root
                Edit-TestGpo
                Restore-GPO -Guid $KiosksId -Path $Root -WhatIf 6>$null | Should -BeNullOrEmpty
                $Source.DisplayName | Should -BeExactly 'C - Renamed'
            }

            It 'Leaves the permissions to the approval workflow, and says so' {
                $Backup = Backup-GPO -Name $Kiosks -Path $Root
                Edit-TestGpo
                $Changed = Get-PermissionText $Directory $Source
                $Directory.Workflow = New-TestWorkflow
                $Directory.Workflow.IsApprover = $true
                $null = Restore-GPO -BackupId $Backup.Id -Path $Root -WarningVariable Warnings 3>$null
                "$Warnings" | Should -BeLike '*permissions, which the approval workflow gives*'
                Get-PermissionText $Directory $Source | Should -Be $Changed
            }
        }

        Describe 'Get-GPStarterGPO and New-GPStarterGPO' {
            It 'Creates a Starter GPO and gives it: name, comment, versions' {
                $Starter = New-GPStarterGPO -Name 'Base' -Comment 'Start here'
                $Starter.DisplayName | Should -BeExactly 'Base'
                $Starter.Description | Should -BeExactly 'Start here'
                "$($Starter.StarterGpoType)" | Should -Be 'Custom'
                $Read = Get-GPStarterGPO -Name 'BASE'
                $Read.Id | Should -Be $Starter.Id
                (Get-GPStarterGPO -Guid $Starter.Id).DisplayName | Should -BeExactly 'Base'
                @(Get-GPStarterGPO -All).Count | Should -Be @(Get-PSGPOStarterGpo -Directory $Directory).Count
            }

            It 'Refuses a name taken, a missing Starter GPO, and creates nothing with -WhatIf' {
                $null = New-GPStarterGPO -Name 'Base'
                (Get-CommandError { New-GPStarterGPO -Name 'base' })[0].FullyQualifiedErrorId | Should -Be 'StarterGpoAlreadyExists,New-GPStarterGPO'
                (Get-CommandError { Get-GPStarterGPO -Name 'No such' })[0].FullyQualifiedErrorId | Should -Be 'StarterGpoWithNameNotFound,Get-GPStarterGPO'
                New-GPStarterGPO -Name 'Other' -WhatIf 6>$null | Should -BeNullOrEmpty
                Get-GPStarterGPO -Name 'Other' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            }
        }

        Describe 'Get-GPOReport' {
            BeforeEach {
                $Source = $Directory.FindGpo('C - Servers - Remote Desktop')
                $Directory.WritePolicyFile($Source, 'Machine', (Get-TestPol))
                $Directory.WriteSecurityTemplate($Source, (Get-TestTemplate))
            }

            It 'Does not report a security template with nothing but its header' {
                $Directory.WriteSecurityTemplate($Source, [byte[]]($Unicode.GetPreamble() + $Unicode.GetBytes("[Unicode]`r`nUnicode=yes`r`n[Version]`r`nsignature=`"`$CHICAGO`$`"`r`nRevision=1`r`n[System Access]`r`n")))
                @(([xml](Get-GPOReport -Name $Source.DisplayName -ReportType Xml)).GPO.Computer.ExtensionData.Name) | Should -Be 'Registry'
            }

            It 'Gives the elements scripts read' {
                $Filter = $Directory.NewWmiFilter('Servers', 'All servers', @([pscustomobject]@{ Namespace = 'root\CIMv2'; Query = 'SELECT * FROM Win32_ComputerSystem' }))
                $Directory.SetWmiFilter($Source, $Filter)
                $Text = Get-GPOReport -Name $Source.DisplayName -ReportType Xml
                $Text | Should -BeOfType ([string])
                $Text | Should -BeLike '<?xml version="1.0" encoding="utf-16"?>*'
                $Report = [xml]$Text
                $Report.GPO.NamespaceURI | Should -Be 'http://www.microsoft.com/GroupPolicy/Settings'
                $Report.GPO.Name | Should -BeExactly 'C - Servers - Remote Desktop'
                $Report.GPO.Identifier.Identifier.'#text' | Should -BeExactly '{8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E21}'
                $Report.GPO.Identifier.Domain.'#text' | Should -Be 'corp.contoso.com'
                @($Report.GPO.LinksTo.SOMPath | Sort-Object) | Should -Be 'corp.contoso.com/Servers/RDS', 'corp.contoso.com/Servers/SQL Servers'
                @($Report.GPO.LinksTo.Enabled) | Should -Be 'true', 'true'
                @($Report.GPO.LinksTo.NoOverride) | Should -Be 'false', 'false'
                $Report.GPO.Computer.Enabled | Should -Be 'true'
                $Report.GPO.User.Enabled | Should -Be 'false'
                $Report.GPO.Computer.VersionDirectory | Should -Be "$($Source.GetComputerVersion())"
                $Report.GPO.FilterName | Should -BeExactly 'Servers'
                $Report.GPO.SecurityDescriptor.Owner.Name.'#text' | Should -Not -BeNullOrEmpty
                @($Report.GPO.SecurityDescriptor.Permissions.TrusteePermissions).Count | Should -BeGreaterThan 0
                @($Report.GPO.Computer.ExtensionData.Name) | Should -Be 'Security', 'Registry'
                $Security = $Report.GPO.Computer.ExtensionData[0].Extension
                $Security.type | Should -Match ':SecuritySettings$'
                @($Security.Account | Where-Object Name -EQ 'MinimumPasswordLength').SettingNumber | Should -Be '14'
                @($Security.UserRightsAssignment).Name | Should -Be 'SeBackupPrivilege'
                $Registry = $Report.GPO.Computer.ExtensionData[1].Extension
                $Registry.RegistrySetting.KeyPath | Should -Be 'Software\Policies\Contoso\Kiosk'
                $Registry.RegistrySetting.Value.Number | Should -Be '1'
            }

            It 'Gives each line of a multi-line text whole, with its commas' {
                $Template = [GPOToolsSecurityTemplate]::new()
                $Template.SetValue('Registry Values', 'MACHINE\Software\Microsoft\Windows\CurrentVersion\Policies\System\LegalNoticeText', '7,Tier 2"," logged access,Line two')
                $Directory.WriteSecurityTemplate($Source, $Template.ToBytes())
                $Report = [xml](Get-GPOReport -Name $Source.DisplayName -ReportType Xml)
                $Option = @($Report.GPO.Computer.ExtensionData | Where-Object Name -EQ 'Security').Extension.SecurityOptions
                @($Option.Display.DisplayStrings.Value) | Should -BeExactly @('Tier 2, logged access', 'Line two')
            }

            It 'Gives one report for each name of the pipeline' {
                @($Kiosks, 'U - Lyon - Printers' | Get-GPOReport -ReportType Xml | ForEach-Object { ([xml]$_).GPO.Name }) | Should -Be $Kiosks, 'U - Lyon - Printers'
            }

            It 'Has no LinksTo for a GPO linked nowhere' {
                $null = $Directory.NewGpo('C - Alone')
                ([xml](Get-GPOReport -Name 'C - Alone' -ReportType Xml)).GPO.LinksTo | Should -BeNullOrEmpty
            }

            It 'Gives a report for every GPO with -All' {
                $Report = [xml](Get-GPOReport -All -ReportType Xml)
                @($Report.report.GPO).Count | Should -Be $Directory.Gpos.Count
                @($Report.report.GPO.Name) | Should -Contain $Kiosks
            }

            It 'Writes a file with -Path and gives nothing' {
                $File = Join-Path (New-TestFolder) 'report.html'
                Get-GPO -Name $Kiosks | Get-GPOReport -ReportType Html -Path $File | Should -BeNullOrEmpty
                Get-Content -LiteralPath $File -Raw | Should -BeLike "*$Kiosks*"
                $File = Join-Path (Split-Path $File) 'report.xml'
                Get-GPOReport $Kiosks Xml $File
                [System.IO.File]::ReadAllBytes($File)[0..1] | Should -Be 0xFF, 0xFE
                ([xml](Get-Content -LiteralPath $File -Raw)).GPO.Name | Should -BeExactly $Kiosks
            }

            It 'Leaves out the characters XML refuses, and says a GPO that does not exist' {
                $Source.DisplayName = "C - Bell $([char]7)"
                ([xml](Get-GPOReport -Guid $Source.Id -ReportType Xml)).GPO.Name | Should -BeExactly 'C - Bell '
                (Get-CommandError { Get-GPOReport -Name 'No such GPO' -ReportType Xml })[0].FullyQualifiedErrorId | Should -Be 'GpoWithNameNotFound,Get-GPOReport'
            }
        }
    }
}

# Called as a script calls them: outside the module, with the preference variables of the script.
Describe 'The preferences of the calling script' {
    BeforeAll {
        $global:PSGPOTestDirectory = InModuleScope HMAD -Parameters @{ Path = (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json') } {
            param($Path)
            $Directory = Import-PSGPODirectory -Path $Path
            $Directory.IsReadOnly = $false
            $Directory
        }
        Mock Get-PSGPOGpoDirectory { $global:PSGPOTestDirectory } -ModuleName HMAD
    }
    AfterAll { Remove-Variable -Name PSGPOTestDirectory -Scope Global -ErrorAction Ignore }

    It 'Stops with $ErrorActionPreference = Stop, and -ErrorAction wins over it' {
        $ErrorActionPreference = 'Stop'
        $Caught = $null
        try { Get-GPO -Name 'No such GPO' } catch { $Caught = $_ }
        $Caught.FullyQualifiedErrorId | Should -Be 'GpoWithNameNotFound,Get-GPO'
        { Get-GPO -Name 'No such GPO' -ErrorAction SilentlyContinue } | Should -Not -Throw
    }

    It 'Changes nothing with $WhatIfPreference' {
        $WhatIfPreference = $true
        New-GPO -Name 'C - What if' 6>$null | Should -BeNullOrEmpty
        $WhatIfPreference = $false
        $global:PSGPOTestDirectory.FindGpo('C - What if') | Should -BeNullOrEmpty
    }

    It 'Reads the same with $WhatIfPreference: the accounts of a report' {
        $Expected = Get-GPOReport -Name 'C - Kiosks - Assigned Access' -ReportType Html
        $WhatIfPreference = $true
        $Report = Get-GPOReport -Name 'C - Kiosks - Assigned Access' -ReportType Html
        $WhatIfPreference = $false
        $Report | Should -Match 'Authenticated Users'
        $Report.Length | Should -Be $Expected.Length
    }

    It 'Deletes without asking with $ConfirmPreference = None' {
        $null = New-GPO -Name 'C - To delete'
        $ConfirmPreference = 'None'
        Remove-GPO -Name 'C - To delete'
        $global:PSGPOTestDirectory.FindGpo('C - To delete') | Should -BeNullOrEmpty
    }

    It 'Reads and sets the properties of a GPO outside the module' {
        $Gpo = Get-GPO -Name 'C - Kiosks - Assigned Access'
        "$($Gpo.GpoStatus)" | Should -BeExactly 'AllSettingsEnabled'
        $Gpo.GpoStatus = 'UserSettingsDisabled'
        $Gpo.Description = 'From a script'
        $Gpo.WmiFilter = $null
        "$($Gpo.GpoStatus)" | Should -BeExactly 'UserSettingsDisabled'
        $Gpo.Description | Should -BeExactly 'From a script'
        $Gpo.WmiFilter | Should -BeNullOrEmpty
        $Gpo.Computer.SysvolVersion | Should -Be 9
        { $Gpo.GpoStatus = 'No such status' } | Should -Throw '*Unknown GPO status*'
    }
}

InModuleScope -ModuleName HMAD {
    Describe 'The domain kept between two commands' {
        BeforeAll {
            . (Join-Path $PSScriptRoot 'Fixtures' 'LdapDirectory.ps1')
            $WorkstationsDN = Get-TestLdapGpoDN $TestLdapWorkstationsPolicy
        }
        BeforeEach {
            Clear-PSGPOGpoDirectoryCache
            $script:LdapUsn = 100
            $script:LdapEntries = Get-TestLdapEntrySet
            # The changes: the USN of an object, by its name. 1 for the others.
            $script:LdapChanged = @{}
            $script:LdapDeleted = @()
            $script:LdapNew = @()
            $script:TestLdap = New-TestLdapDirectory
            $script:TestLdap.IsReadOnly = $false
            Mock Get-PSGPOPlatform { [pscustomobject]@{ DomainName = 'hardenbox.labo' } }
            Mock Use-PSGPODomainConfiguration { }
            Mock Get-PSGPODirectory { $script:TestLdap = New-TestLdapDirectory; $script:TestLdap }
            Mock Find-PSGPOGpoServer { @{ Server = 'dc.hardenbox.labo'; DomainName = 'hardenbox.labo'; DistinguishedName = $TestLdapDomainDN; Configuration = $null; Usn = [long]$script:LdapUsn } }
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Get-PSGPODomainSecurityDescriptor { [GPOToolsSecurityDescriptor]::new() }
            Mock Invoke-PSGPOLdapSearch {
                if (-not $SearchBase) { return New-TestLdapEntry '' @{ highestCommittedUSN = "$script:LdapUsn" } }
                $All = @($script:LdapEntries.Domain) + @($script:LdapEntries.Gpos) + @($script:LdapEntries.Ous) + @($script:LdapNew) | Where-Object { $_.DistinguishedName -notin $script:LdapDeleted }
                if ("$Scope" -eq 'Base') { return @($All | Where-Object DistinguishedName -EQ $SearchBase)[0] }
                foreach ($Entry in $All) {
                    $Class = if ($Entry.DistinguishedName -like 'cn=*') { 'groupPolicyContainer' } elseif ($Entry.DistinguishedName -like 'OU=*') { 'organizationalUnit' } else { 'domainDNS' }
                    New-TestLdapEntry $Entry.DistinguishedName @{ objectClass = 'top', $Class; uSNChanged = "$(if ($script:LdapChanged.ContainsKey($Entry.DistinguishedName)) { $script:LdapChanged[$Entry.DistinguishedName] } else { 1 })" }
                }
            }
        }
        AfterAll { Clear-PSGPOGpoDirectoryCache }

        It 'Reads the domain once for several commands' {
            $First = Get-PSGPOGpoDirectory
            Get-PSGPOGpoDirectory | Should -Be $First
            Get-PSGPOGpoDirectory -Domain 'HARDENBOX.labo' | Should -Be $First -Because 'it is the domain of the computer'
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly
        }

        It 'Follows a GPO another program changed, in the objects a script holds' {
            $Read = Get-PSGPOGpoDirectory
            $Gpo = @($Read.Gpos | Where-Object { $_.DistinguishedName -eq $WorkstationsDN })[0]
            $Entry = @($script:LdapEntries.Gpos | Where-Object DistinguishedName -EQ $WorkstationsDN)[0]
            $Entry.Attributes['displayname'] = [string[]]@('Renamed elsewhere')
            $Entry.Attributes['flags'] = [string[]]@('3')
            $script:LdapChanged[$WorkstationsDN] = 101
            $script:LdapUsn = 101
            $After = Get-PSGPOGpoDirectory
            $After | Should -Be $Read
            $Gpo.DisplayName | Should -BeExactly 'Renamed elsewhere'
            $Gpo.Flags | Should -Be 3
            $After.FindGpo('Renamed elsewhere') | Should -Be $Gpo
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly
        }

        It 'Sees a GPO and a link made by another program' {
            $Read = Get-PSGPOGpoDirectory
            $Count = $Read.Gpos.Count
            $NewDN = Get-TestLdapGpoDN '{8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5EFF}'
            $script:LdapNew = @(New-TestLdapEntry $NewDN @{ cn = '{8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5EFF}'; displayName = 'Made elsewhere'; versionNumber = '1'; flags = '0'
                    gPCFileSysPath = '\\hardenbox.labo\sysvol\hardenbox.labo\Policies\{8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5EFF}' })
            $Ou = "OU=Lyon,$TestLdapDomainDN"
            @($script:LdapEntries.Ous | Where-Object DistinguishedName -EQ $Ou)[0].Attributes['gplink'] = [string[]]@("[LDAP://$NewDN;0]")
            $script:LdapChanged[$NewDN] = 102
            $script:LdapChanged[$Ou] = 103
            $script:LdapUsn = 103
            $After = Get-PSGPOGpoDirectory
            $After.Gpos.Count | Should -Be ($Count + 1)
            $Gpo = $After.FindGpo('Made elsewhere')
            @($After.GetLinksOf($Gpo)).Som.Name | Should -Be 'Lyon'
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly
        }

        It 'Reads the domain again when a GPO is gone, after a time, and on another database' {
            $Read = Get-PSGPOGpoDirectory
            $script:LdapDeleted = @($WorkstationsDN)
            $script:LdapUsn = 110
            $After = Get-PSGPOGpoDirectory
            [object]::ReferenceEquals($After, $Read) | Should -BeFalse
            Should -Invoke Get-PSGPODirectory -Times 2 -Exactly
            $script:LdapDeleted = @()
            $script:LdapUsn = 50
            $null = Get-PSGPOGpoDirectory
            Should -Invoke Get-PSGPODirectory -Times 3 -Exactly -Because 'a lower number is another database'
            foreach ($Entry in $script:PSGPOGpoDirectories.Values) { $Entry.Read = $Entry.Read.AddMinutes(-6) }
            $null = Get-PSGPOGpoDirectory
            Should -Invoke Get-PSGPODirectory -Times 4 -Exactly -Because 'the domain is kept for five minutes'
        }

        It 'Keeps nothing with the approval workflow, nor when the domain controller does not answer' {
            Mock Get-PSGPODirectory { $script:TestLdap = New-TestLdapDirectory; $script:TestLdap.Workflow = [pscustomobject]@{ Enabled = $true }; $script:TestLdap }
            $null = Get-PSGPOGpoDirectory
            $null = Get-PSGPOGpoDirectory
            Should -Invoke Get-PSGPODirectory -Times 2 -Exactly
            $script:PSGPOGpoDirectories.Count | Should -Be 0
        }

        It 'Refuses a server of another domain' {
            { Get-PSGPOGpoDirectory -Domain other.test -Server dc.hardenbox.labo } | Should -Throw '*is in the domain hardenbox.labo, not in other.test*'
        }
    }
}
