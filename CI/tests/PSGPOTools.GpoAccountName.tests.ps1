#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The accounts the settings of a GPO name by their SID, shown as GPMC does (DOMAIN\name): a GPO whose
# logon rights were imported with a migration table shows the groups of the domain, and one imported
# without shows that its accounts are not of this domain. The domain is a list of accounts behind
# Get-PSGPOGpoAccount; the names of a real domain are tested in PSGPOTools.GroupPolicyLdap.tests.ps1.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        # The domain of the import, and the one of the backup.
        $Here = 'S-1-5-21-7-8-9'
        $There = 'S-1-5-21-1-2-3'

        # A security template of logon restrictions: groups denied by their SID, a well-known one, a
        # restricted group.
        function Get-LogonTemplate {
            param([string]$Domain, [int]$Tier2 = 1106)
            $Text = @(
                '[Unicode]', 'Unicode=yes'
                '[Privilege Rights]'
                "SeDenyInteractiveLogonRight = *$Domain-512,*$Domain-$Tier2,*S-1-5-32-546"
                "SeDenyRemoteInteractiveLogonRight = *$Domain-$Tier2"
                '[Group Membership]'
                "*S-1-5-32-544__Memberof ="
                "*S-1-5-32-544__Members = *$Domain-1105"
                '[Version]', 'signature="$CHICAGO$"', 'Revision=1'
            ) -join "`r`n"
            , [byte[]](@(0xFF, 0xFE) + [System.Text.Encoding]::Unicode.GetBytes($Text))
        }
        function Get-LogonFile { param([byte[]]$Template) $Files = [ordered]@{}; $Files[[GPOToolsDirectory]::SecurityTemplatePath] = $Template; $Files }

        # A backup of GPMC of such a GPO, from another domain.
        function New-LogonBackup {
            $Root = Join-Path $TestDrive "logon-$([guid]::NewGuid())"
            $BackupId = '{5AA1BA07-0000-4DB2-8691-86D935F78A95}'
            $Folder = Join-Path $Root $BackupId
            $Sysvol = Join-Path $Folder 'DomainSysvol' 'GPO' 'Machine' 'microsoft' 'windows nt' 'SecEdit'
            $null = New-Item -ItemType Directory -Path $Sysvol -Force
            [System.IO.File]::WriteAllBytes((Join-Path $Sysvol 'GptTmpl.inf'), (Get-LogonTemplate $There))
            $Group = { param([string]$Name, [string]$Rid) "<Group bkp:Source=`"FromDACL`"><Sid><![CDATA[$There-$Rid]]></Sid><SamAccountName><![CDATA[$Name]]></SamAccountName><Type><![CDATA[GlobalGroup]]></Type><NetBIOSDomainName><![CDATA[MODEL]]></NetBIOSDomainName><DnsDomainName><![CDATA[model.example]]></DnsDomainName><UPN><![CDATA[$Name@model.example]]></UPN></Group>" }
            Set-Content -LiteralPath (Join-Path $Folder 'bkupInfo.xml') -Value "<BackupInst xmlns=`"http://www.microsoft.com/GroupPolicy/GPOOperations/Manifest`"><GPOGuid><![CDATA[{11111111-2222-3333-4444-555555555555}]]></GPOGuid><GPODomain><![CDATA[model.example]]></GPODomain><BackupTime><![CDATA[2026-10-19T07:28:33]]></BackupTime><ID><![CDATA[$BackupId]]></ID><Comment><![CDATA[]]></Comment><GPODisplayName><![CDATA[Logon restrictions]]></GPODisplayName></BackupInst>"
            Set-Content -LiteralPath (Join-Path $Folder 'Backup.xml') -Value "<GroupPolicyBackupScheme xmlns=`"http://www.microsoft.com/GroupPolicy/GPOOperations`" xmlns:bkp=`"http://www.microsoft.com/GroupPolicy/GPOOperations`"><GroupPolicyObject><SecurityGroups>$(& $Group 'Domain Admins' '512')$(& $Group 'Admins-T0' '1105')$(& $Group 'Admins-T2' '1106')</SecurityGroups><GroupPolicyCoreSettings><MachineExtensionGuids><![CDATA[[{827D319E-6EAC-11D2-A4EA-00C04F79F83A}{803E14A0-B4FB-11D0-A0D0-00A0C90F574B}]]]></MachineExtensionGuids><UserExtensionGuids/></GroupPolicyCoreSettings></GroupPolicyObject></GroupPolicyBackupScheme>"
            $Root
        }
        function New-LogonTable {
            param([string]$Path, [string]$Destination = '{0}@contoso.com', [string[]]$Name = @('Domain Admins', 'Admins-T0', 'Admins-T2'))
            Save-PSGPOMigrationTable -Path $Path -Entry @(foreach ($Each in $Name) { [pscustomobject]@{ Type = 'GlobalGroup'; Source = "$Each@model.example"; Destination = $Destination -f $Each; Mode = 'Explicit' } })
            $Path
        }
    }

    Describe 'Accounts named by their SID' {
        BeforeEach {
            $script:PSGPOTexts = $null
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $Directory.Account = 'CONTOSO\admin1'
            $script:Accounts = @{ "$Here-512" = 'Domain Admins'; "$Here-1105" = 'Admins-T0'; "$Here-1106" = 'Admins-T2' }
            Mock Get-PSGPOGpoAccount {
                $Result = @{}
                foreach ($Each in $Sid) {
                    $Name = $script:Accounts[$Each]
                    $Result[$Each] = [pscustomobject]@{ Sid = $Each; Name = $(if ($Name) { $Name } else { $Each }); QualifiedName = $(if ($Name) { "CONTOSO\$Name" } else { $Each }) }
                }
                $Result
            }
        }

        Context 'The names of the accounts of a GPO' {
            It 'Reads those of the domain in its security template, and only those' {
                $Names = Get-PSGPOAccountName -Directory $Directory -Files (Get-LogonFile (Get-LogonTemplate $Here))
                $Names.Count | Should -Be 3
                $Names["$Here-1106"] | Should -Be 'CONTOSO\Admins-T2'
                (Get-PSGPOAccountName -Directory $Directory -Files (Get-LogonFile (Get-LogonTemplate $There))).Count | Should -Be 0
                Should -Invoke Get-PSGPOGpoAccount -Times 2 -Exactly -Because 'one request for a GPO'
            }

            It 'Asks nothing without a SID of a domain, and does not stop when the domain does not answer' {
                (Get-PSGPOAccountName -Directory $Directory -Text '*S-1-5-32-544', '').Count | Should -Be 0
                Should -Invoke Get-PSGPOGpoAccount -Times 0 -Exactly
                Mock Get-PSGPOGpoAccount { throw 'The LDAP server is unavailable.' }
                Mock Write-PSGPOLogEntry { }
                Get-PSGPOAccountName -Directory $Directory -Text "*$Here-512" | Should -BeNullOrEmpty
                Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly
                Get-PSGPOAccountName -Directory ([GPOToolsDirectory]::new('contoso.com')) -Text "*$Here-512" | Should -BeNullOrEmpty
            }

            It 'Shows the groups of the domain by name in the settings, as GPMC' {
                $Files = Get-LogonFile (Get-LogonTemplate $Here)
                $Rows = (Get-PSGPOFolderSetting -Files $Files -AccountName (Get-PSGPOAccountName -Directory $Directory -Files $Files)).Machine
                ($Rows | Where-Object Name -EQ 'Deny log on locally').State | Should -Be 'CONTOSO\Domain Admins, CONTOSO\Admins-T2, BUILTIN\Guests'
                ($Rows | Where-Object Name -EQ 'Deny log on through Remote Desktop Services').State | Should -Be 'CONTOSO\Admins-T2'
                ($Rows | Where-Object Path -Like '*Restricted Groups').State | Should -Be "Members: CONTOSO\Admins-T0 (*$Here-1105)"
            }

            It 'Does not take Domain Admins of another domain for those of this one' {
                $Files = Get-LogonFile (Get-LogonTemplate $There)
                $Rows = (Get-PSGPOFolderSetting -Files $Files -AccountName (Get-PSGPOAccountName -Directory $Directory -Files $Files)).Machine
                ($Rows | Where-Object Name -EQ 'Deny log on locally').State | Should -Be "Domain Admins ($There-512), $There-1106, BUILTIN\Guests"
            }

            It 'Shows them as before when the names are not known' {
                $Rows = (Get-PSGPOFolderSetting -Files (Get-LogonFile (Get-LogonTemplate $Here))).Machine
                ($Rows | Where-Object Name -EQ 'Deny log on locally').State | Should -Be "Domain Admins, $Here-1106, BUILTIN\Guests"
            }

            It 'Compares two versions by SID: Domain Admins of another domain are a change' {
                $Property = [ordered]@{ DisplayName = 'Logon'; Status = 'Enabled'; SecurityFiltering = @(); DeniedTo = @(); Links = @() }
                $Before = @(Get-PSGPOSettingReport -Files (Get-LogonFile (Get-LogonTemplate $There 1106)) -Property $Property)
                $After = @(Get-PSGPOSettingReport -Files (Get-LogonFile (Get-LogonTemplate $Here 1106)) -Property $Property)
                $Change = @(Compare-PSGPOSettingReport -Reference $Before -Difference $After) | Where-Object Name -EQ 'Deny log on locally'
                $Change.Before | Should -Be "Domain Admins ($There-512), $There-1106, BUILTIN\Guests"
                $Names = Get-PSGPOAccountName -Directory $Directory -Text $Change.Before, $Change.After
                Convert-PSGPOAccountText $Change.After $Names | Should -Be 'CONTOSO\Domain Admins, CONTOSO\Admins-T2, BUILTIN\Guests'
                Convert-PSGPOAccountText $Change.Before $Names | Should -Be $Change.Before
            }

            It 'Reads the name of the domain with the connection of the domain, which has its account and its port' {
                $script:PSGPOGpoDomainIdentities = @{}
                $Opened = [pscustomobject]@{ Name = 'the one of the directory' } | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru
                Mock New-PSGPODirectoryConnection { $Opened }
                Mock New-PSGPOLdapConnection { throw 'No identity in this session.' }
                Mock Invoke-PSGPOLdapBinarySearch { [pscustomobject]@{ Values = @{} } }
                Mock Invoke-PSGPOLdapSearch {
                    if ($SearchBase) { [pscustomobject]@{ Attributes = @{ nETBIOSName = [string[]]@('SHORT') } } } else { [pscustomobject]@{ Attributes = @{ configurationNamingContext = [string[]]@('CN=Configuration,DC=contoso,DC=com') } } }
                }
                (Get-PSGPOGpoDomainIdentity -Directory $Directory).NetBiosName | Should -Be 'SHORT'
                Should -Invoke New-PSGPOLdapConnection -Times 0 -Exactly
                $script:PSGPOGpoDomainIdentities = @{}
            }

            It 'Is found by its name and by its SID, Domain Admins included' {
                Mock Use-PSGPODomainConfiguration { }
                $Gpo = $Directory.AddExistingGpo([GPOToolsGpo]@{ DisplayName = 'Logon'; Id = [guid]::NewGuid(); DistinguishedName = 'CN={0},CN=Policies,CN=System,DC=contoso,DC=com' })
                Mock Read-PSGPOSysvolFolder { Get-LogonFile (Get-LogonTemplate $Here) }
                foreach ($Text in 'CONTOSO\Domain Admins', 'Admins-T2', "$Here-512", "$Here-1106") { (Find-PSGPO -Directory $Directory -Setting $Text).DisplayName | Should -Be 'Logon' -Because $Text }
                Find-PSGPO -Directory $Directory -Setting "$There-512" | Should -BeNullOrEmpty
            }

            It 'Keeps the SIDs of permissions, which are part of them, and the rest of a text' {
                $Names = @{ "$Here-1105" = 'CONTOSO\Admins-T0' }
                Convert-PSGPOAccountText "Automatic; D:AR(A;OICI;FA;;;$Here-1105)" $Names | Should -Be "Automatic; D:AR(A;OICI;FA;;;$Here-1105)"
                Convert-PSGPOAccountText "$Here-11055, $Here-1105" $Names | Should -Be "$Here-11055, CONTOSO\Admins-T0"
                Convert-PSGPOAccountText '' $Names | Should -BeNullOrEmpty
                Convert-PSGPOAccountText "$Here-1105" $null | Should -Be "$Here-1105"
            }
        }

        Context 'Imports of logon restrictions' {
            BeforeEach {
                $Root = New-LogonBackup
                $Target = $Directory.AddExistingGpo([GPOToolsGpo]@{ DisplayName = 'Logon'; Id = [guid]::NewGuid(); DistinguishedName = 'CN={0},CN=Policies,CN=System,DC=contoso,DC=com' })
                $Source = Select-PSGPOImportSource -Path $Root
                Mock Resolve-PSGPOApplyTo {
                    $Found = @($script:Accounts.GetEnumerator() | Where-Object Value -EQ $Name)[0]
                    if (-not $Found) { throw "No account named '$Name'." }
                    [pscustomobject]@{ Name = $Found.Value; Sid = $Found.Key }
                }
            }

            It 'Gives the rights to the groups of the domain with a migration table' {
                $Plan = Get-PSGPOImportPlan -Directory $Directory -Source $Source -MigrationTable (New-LogonTable (Join-Path $Root 'contoso.migtable'))
                $Plan.Foreign | Should -BeNullOrEmpty
                $Files = Convert-PSGPOMigratedFile -Files $Plan.Files -Plan $Plan.Plan
                $Rows = (Get-PSGPOFolderSetting -Files $Files -AccountName (Get-PSGPOAccountName -Directory $Directory -Files $Files)).Machine
                ($Rows | Where-Object Name -EQ 'Deny log on locally').State | Should -Be 'CONTOSO\Domain Admins, CONTOSO\Admins-T2, BUILTIN\Guests'
            }

            It 'Names the accounts the domain does not have, without a table or with one that does not name them' {
                (Get-PSGPOImportPlan -Directory $Directory -Source $Source).Foreign | Sort-Object | Should -Be @('Admins-T0@model.example', 'Admins-T2@model.example', 'Domain Admins@model.example')
                $Table = New-LogonTable (Join-Path $Root 'part.migtable') -Name 'Domain Admins', 'Admins-T0'
                (Get-PSGPOImportPlan -Directory $Directory -Source $Source -MigrationTable $Table).Foreign | Should -Be @('Admins-T2@model.example')
            }

            It 'Says nothing of a backup of the same domain, nor of accounts it could not look for' {
                $script:Accounts = @{ "$There-512" = 'Domain Admins'; "$There-1105" = 'Admins-T0'; "$There-1106" = 'Admins-T2' }
                (Get-PSGPOImportPlan -Directory $Directory -Source $Source).Foreign | Should -BeNullOrEmpty
                Mock Get-PSGPOGpoAccount { throw 'The LDAP server is unavailable.' }
                Mock Write-PSGPOLogEntry { }
                (Get-PSGPOImportPlan -Directory $Directory -Source $Source).Foreign | Should -BeNullOrEmpty
            }

            It 'Warns of them once the settings are imported: <_>' -ForEach 'Import-PSGPO', 'Import-GPO' {
                Mock Use-PSGPODomainConfiguration { }
                Mock Resolve-PSGPOGpoDirectory { $Directory }
                Mock Invoke-PSGPOImport { [pscustomobject]@{ Gpo = $Gpo; Migration = @(); Foreign = @('Admins-T2@model.example') } }
                Mock ConvertTo-PSGPOGpo { }
                if ($_ -eq 'Import-PSGPO') { $null = Import-PSGPO -Path $Root -TargetName 'Logon' -Directory $Directory -NoBackup -WarningVariable Warnings 3>$null }
                else { Import-GPO -BackupGpoName 'Logon restrictions' -Path $Root -TargetName 'Logon' -WarningVariable Warnings 3>$null }
                "$Warnings" | Should -BeLike "The settings imported into 'Logon' name accounts contoso.com does not have, kept as they are (give a migration table to replace them): Admins-T2@model.example."
            }

            It 'Names the accounts written by name, those of the domain of the backup only' {
                $Text = @('[Unicode]', 'Unicode=yes', '[Privilege Rights]', 'SeBackupPrivilege = MODEL\svc-backup,CONTOSO\svc-backup,NT AUTHORITY\SERVICE,OTHER\someone', '[Version]', 'signature="$CHICAGO$"', 'Revision=1') -join "`r`n"
                [System.IO.File]::WriteAllBytes((Get-ChildItem -LiteralPath $Root -Recurse -Filter 'GptTmpl.inf').FullName, [byte[]](@(0xFF, 0xFE) + [System.Text.Encoding]::Unicode.GetBytes($Text)))
                Mock Get-PSGPOGpoDomainIdentity { [pscustomobject]@{ NetBiosName = 'CONTOSO' } }
                (Get-PSGPOImportPlan -Directory $Directory -Source $Source).Foreign | Where-Object { $_ -like '*\*' } | Should -Be @('MODEL\svc-backup')
            }

            It 'Creates no GPO when the import is stopped by its table' {
                Mock Use-PSGPODomainConfiguration { }
                Mock New-PSGPODomainGpo { }
                $Table = New-LogonTable (Join-Path $Root 'wrong.migtable') -Destination 'Nobody-{0}'
                { Import-PSGPO -Path $Root -TargetName 'Not there' -CreateIfNeeded -MigrationTable $Table -Directory $Directory -NoBackup } | Should -Throw -ExpectedMessage 'The import is stopped:*'
                $Directory.FindGpo('Not there') | Should -BeNullOrEmpty
                Should -Invoke New-PSGPODomainGpo -Times 0 -Exactly
            }

            It 'Refuses a path of a model too, not the variables Windows replaces in one' {
                { Assert-PSGPOMigrationDestination -Destination '\\%domaindns%\netlogon' } | Should -Throw -ExpectedMessage '*still has %domaindns% in it*'
                { Assert-PSGPOMigrationDestination -Destination '\\%USERDNSDOMAIN%\homes\%USERNAME%' } | Should -Not -Throw
                { Assert-PSGPOMigrationDestination -Destination '\\srv1\homes\%site%' } | Should -Not -Throw
                $Reference = [pscustomobject]@{ Type = 'UNCPath'; Source = '\\model.example\netlogon\a.cmd'; Sid = $null; Name = $null; Keys = [string[]]@(); Files = @() }
                { Resolve-PSGPOMigrationPlan -Reference $Reference -Directory $Directory -Table @([pscustomobject]@{ Type = 'UNCPath'; Source = '\\model.example\netlogon'; Destination = '\\%domaindns%\netlogon'; Mode = 'Explicit' }) } |
                    Should -Throw -ExpectedMessage '*the migration table is a model*'
            }

            It 'Stops on a table that is still a model, and says so' {
                $Table = New-LogonTable (Join-Path $Root 'model.migtable') -Destination '{0}@%domaindns%'
                { Get-PSGPOImportPlan -Directory $Directory -Source $Source -MigrationTable $Table } | Should -Throw -ExpectedMessage "The import is stopped:*still has %domaindns% in it: the migration table is a model*"
            }
        }
    }
}
