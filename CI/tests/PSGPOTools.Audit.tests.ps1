#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Audit log: each change a domain accepted is a line of the log, read by Get-PSGPOAuditLog.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    Describe 'Audit log of the changes' {
        BeforeEach {
            $script:Log = Join-Path $TestDrive "audit-$([guid]::NewGuid())"
            Mock Get-PSGPOAuditPath { $script:Log }
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $Directory.Account = 'CONTOSO\admin1'
            $Ou = $Directory.AddOrganizationalUnit($Directory.Domain, 'Servers')
            $Gpo = $Directory.AddGpo('C - Servers - Baseline', [guid]::Empty)
        }
        AfterEach { Remove-Item -LiteralPath (Get-PSGPOAuditSpoolPath) -Force -ErrorAction SilentlyContinue }

        It 'Writes a change once the domain accepted it: when, who, from where, what, on what' {
            Mock Set-PSGPODomainBlockInheritance { $true }
            Mock Add-PSGPODomainGpLink { }
            $Directory.SetBlockInheritance($Ou, $true)
            $null = $Directory.NewLink($Ou, $Gpo)

            $Entries = @(Get-PSGPOAuditLog)
            $Entries.Count | Should -Be 2
            $Entries[0].Action | Should -Be 'NewLink' -Because 'the newest first'
            $Entries[0].GpoName | Should -Be 'C - Servers - Baseline'
            $Entries[0].GpoId | Should -Be $Gpo.Id
            $Entries[1].Action | Should -Be 'SetBlockInheritance'
            $Entries[1].Target | Should -Be 'OU=Servers,DC=contoso,DC=com'
            $Entries[1].Details.Blocked | Should -BeTrue
            $Entries[1].Account | Should -Be 'CONTOSO\admin1'
            $Entries[1].Server | Should -Be 'dc1.contoso.com'
            $Entries[1].Computer | Should -Be ([Environment]::MachineName)
            $Entries[1].Time | Should -BeGreaterThan ([datetime]::UtcNow.AddMinutes(-1))
            @(Get-ChildItem $script:Log).Name | Should -Be @("contoso.com-$([datetime]::UtcNow.ToString('yyyy-MM')).jsonl")
        }

        It 'Writes nothing when the domain refused the change' {
            Mock Set-PSGPODomainBlockInheritance { throw 'The account cannot block the inheritance of Servers.' }
            { $Directory.SetBlockInheritance($Ou, $true) } | Should -Throw
            @(Get-PSGPOAuditLog).Count | Should -Be 0
        }

        It 'Keeps the change when the log cannot be written, and says so' {
            Mock Set-PSGPODomainBlockInheritance { $true }
            # A file where the folder should be.
            Set-Content -LiteralPath $script:Log -Value 'not a folder'
            $Warnings = @($Directory.SetBlockInheritance($Ou, $true) 3>&1)
            "$Warnings" | Should -BeLike '*is done, but not written to the audit log yet*1 change(s) wait in*audit-waiting.jsonl, written with the next change.'
            $Ou.BlockInheritance | Should -BeTrue
            @(Read-PSGPOAuditSpool).Count | Should -Be 1 -Because 'it waits in the local file'

            # The folder back: the change that waited is written before the next one, in their order.
            Remove-Item -LiteralPath $script:Log -Force
            $Warnings = @($Directory.SetBlockInheritance($Ou, $false) 3>&1)
            $Warnings | Should -BeNullOrEmpty
            @(Read-PSGPOAuditSpool) | Should -BeNullOrEmpty
            @((Get-PSGPOAuditLog | Sort-Object Time).Details.Blocked) | Should -Be @($true, $false)
        }

        It 'Writes a change to the log of the system first, even when the audit log cannot be written' {
            Mock Set-PSGPODomainBlockInheritance { $true }
            Mock Write-PSGPOAuditSystemLog { }
            Set-Content -LiteralPath $script:Log -Value 'not a folder'
            $null = @($Directory.SetBlockInheritance($Ou, $true) 3>&1)
            Should -Invoke Write-PSGPOAuditSystemLog -Times 1 -Exactly
        }

        It 'Chains each line to the previous one of its file, and finds a line changed in the middle' {
            Mock Set-PSGPODomainBlockInheritance { $true }
            foreach ($Blocked in $true, $false, $true) { $Directory.SetBlockInheritance($Ou, $Blocked) }
            $File = (Get-ChildItem -LiteralPath $script:Log -File)[0].FullName
            $Lines = [System.IO.File]::ReadAllLines($File)
            $Lines[0] | Should -BeLike '{"Seq":1,"PrevHash":"",*'
            $Lines[1] | Should -BeLike ('{"Seq":2,"PrevHash":"' + (Get-PSGPOAuditLineHash -Line $Lines[0]) + '",*')
            @((Get-PSGPOAuditLog).Check | Sort-Object -Unique) | Should -Be @('Verified')

            # The second line changed with another tool: the line after it says so.
            [System.IO.File]::WriteAllLines($File, [string[]]@($Lines[0], ($Lines[1] -replace '"Blocked":false', '"Blocked":true'), $Lines[2]))
            $Read = @(Get-PSGPOAuditLog | Sort-Object Time)
            @($Read.Check) | Should -Be @('Verified', 'Verified', 'Altered')
            # A line removed: the same.
            [System.IO.File]::WriteAllLines($File, [string[]]@($Lines[0], $Lines[2]))
            @((Get-PSGPOAuditLog | Sort-Object Time).Check) | Should -Be @('Verified', 'Altered')
        }

        It 'Checks the tier of an entry with the folder of its file, and its account with the owner of its file' {
            $Folder = Join-Path $script:Log 'Tier1'
            $null = New-Item -ItemType Directory -Path $Folder -Force
            $Make = {
                param([string]$Tier, [string]$Sid, [string]$ImportedBySid)
                $Entry = [ordered]@{ Format = 'PSGPOTools.Audit/1'; Time = [datetime]::UtcNow.ToString('o'); Domain = 'contoso.com'; Account = 'CONTOSO\tiers1'; AccountSid = $Sid; Action = 'SetLink'; Target = 'OU=Servers'; Tier = $Tier; Details = @{} }
                if ($ImportedBySid) { $Entry.ImportedBy = 'CONTOSO\admin1'; $Entry.ImportedBySid = $ImportedBySid }
                Add-PSGPOAuditChain -Line (ConvertTo-Json -InputObject $Entry -Compress) -Previous $null
            }
            $Cases = [ordered]@{
                'right.jsonl' = (& $Make 'Tier1' 'S-1-5-21-1-2-3-1105' $null)
                'tier.jsonl' = (& $Make 'Tier0' 'S-1-5-21-1-2-3-1105' $null)
                'owner.jsonl' = (& $Make 'Tier1' 'S-1-5-21-1-2-3-1106' $null)
                'imported.jsonl' = (& $Make 'Tier1' 'S-1-5-21-1-2-3-1106' 'S-1-5-21-1-2-3-1105')
                'old.jsonl' = '{"Format":"PSGPOTools.Audit/1","Time":"2026-10-01T10:00:00.0000000Z","Domain":"contoso.com","Account":"CONTOSO\\tiers1","Action":"SetLink","Target":"OU=Servers","Tier":"Tier1","Details":{}}'
            }
            $Owners = @{}
            $Files = foreach ($Name in $Cases.Keys) {
                $Path = Join-Path $Folder $Name
                [System.IO.File]::WriteAllText($Path, $Cases[$Name] + "`n")
                $Owners[$Path] = 'S-1-5-21-1-2-3-1105'
                [System.IO.FileInfo]::new($Path)
            }
            $Read = @(Read-PSGPOAuditFile -File $Files -Owner $Owners)
            $Check = @{}
            foreach ($Entry in $Read) { $Check[$Entry.File] = $Entry.Check }
            $Check['right.jsonl'] | Should -Be 'Verified'
            $Check['tier.jsonl'] | Should -Be 'TierMismatch' -Because 'a line of Tier 0 in the folder of Tier 1'
            $Check['owner.jsonl'] | Should -Be 'OwnerMismatch' -Because 'another account owns its file'
            $Check['imported.jsonl'] | Should -Be 'Verified' -Because 'the account that imported it owns the file'
            $Check['old.jsonl'] | Should -Be 'NotChained'

            # A file an administrator made belongs to Administrators: right for a line of Tier 0 only.
            $Admins = Join-Path $script:Log 'Tier0'
            $null = New-Item -ItemType Directory -Path $Admins -Force
            $Tier0 = Join-Path $Admins 'admin.jsonl'
            [System.IO.File]::WriteAllText($Tier0, (& $Make 'Tier0' 'S-1-5-21-1-2-3-500' $null) + "`n")
            $Tier1 = Join-Path $Folder 'not-admin.jsonl'
            [System.IO.File]::WriteAllText($Tier1, (& $Make 'Tier1' 'S-1-5-21-1-2-3-1105' $null) + "`n")
            $Read = @(Read-PSGPOAuditFile -File ([System.IO.FileInfo]::new($Tier0)), ([System.IO.FileInfo]::new($Tier1)) -Owner @{ $Tier0 = 'S-1-5-32-544'; $Tier1 = 'S-1-5-32-544' })
            ($Read | Where-Object File -EQ 'admin.jsonl').Check | Should -Be 'Verified'
            ($Read | Where-Object File -EQ 'not-admin.jsonl').Check | Should -Be 'OwnerMismatch'
            Get-PSGPOAuditCheckText -Check 'Altered' | Should -Be 'Altered'
            Get-PSGPOAuditCheckText -Check 'Altered' -Reason | Should -BeLike 'A line before it in its file was changed or removed*'
        }

        It 'Filters on the GPO, the action, the account and the dates, and skips a damaged line' {
            Mock Set-PSGPODomainGpoStatus { }
            Mock Set-PSGPODomainBlockInheritance { $true }
            $Directory.SetGpoStatus($Gpo, 1)
            $Directory.SetBlockInheritance($Ou, $true)
            Add-Content -LiteralPath (Get-ChildItem $script:Log -File)[0].FullName -Value '{ damaged'

            @(Get-PSGPOAuditLog -Name 'C - Servers*' 3>$null).Action | Should -Be @('SetGpoStatus')
            @(Get-PSGPOAuditLog -Action 'Set*' 3>$null).Count | Should -Be 2
            @(Get-PSGPOAuditLog -Account 'CONTOSO\other' 3>$null).Count | Should -Be 0
            @(Get-PSGPOAuditLog -After (Get-Date).AddMinutes(1) 3>$null).Count | Should -Be 0
            @(Get-PSGPOAuditLog -Before (Get-Date).AddMinutes(1) 3>$null).Count | Should -Be 2
            "$(@(Get-PSGPOAuditLog 3>&1 | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }))" | Should -BeLike '*is not an entry of the audit log*'
        }

        It 'Logs a saved file with its hash and the new version' {
            Mock Save-PSGPODomainGpoFile { $Gpo.Version = 1 }
            $Directory.WritePolicyFile($Gpo, 'Machine', [byte[]](1, 2, 3))
            $Entry = Get-PSGPOAuditLog | Select-Object -First 1
            $Entry.Action | Should -Be 'SaveGpoFile'
            $Entry.Details.Path | Should -Be 'Machine\Registry.pol'
            $Entry.Details.Sha256 | Should -Be ([Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData([byte[]](1, 2, 3))))
            $Entry.Details.Version | Should -Be 1
        }

        It 'Is on by default, and writes nothing once Audit.Enabled is $false in the configuration of the domain' {
            (Get-PSGPOConfigurationData).Audit.Enabled | Should -BeTrue
            $Before = $script:PSGPOConfigurationState
            try {
                # The configuration of this domain: a change reads the one of the domain changed.
                $script:PSGPOConfigurationState = $Before.Clone()
                $script:PSGPOConfigurationState.Directory = $Directory
                $script:PSGPOConfigurationState.Override = @{ Audit = @{ Enabled = $false } }
                Mock Set-PSGPODomainBlockInheritance { $true }
                $Directory.SetBlockInheritance($Ou, $true)
                @(Get-PSGPOAuditLog).Count | Should -Be 0
                $Ou.BlockInheritance | Should -BeTrue -Because 'the change is made, only not logged'
                (Get-PSGPOConfigurationSetting | Where-Object Key -EQ 'Audit.Enabled').Kind | Should -Be 'Bool' -Because 'the Settings window offers it'
            } finally {
                $script:PSGPOConfigurationState = $Before
            }
        }

        It 'Names the actions, shows the details and exports the changes to CSV' {
            Mock Save-PSGPODomainGpoFile { $Gpo.Version = 3 }
            $Directory.WritePolicyFile($Gpo, 'Machine', [byte[]](1, 2, 3))
            $Entry = Get-PSGPOAuditLog | Select-Object -First 1
            Get-PSGPOAuditActionText -Action 'SaveGpoFile' | Should -Be 'Settings of a GPO saved'
            Get-PSGPOAuditActionText -Action 'SomethingNew' | Should -Be 'SomethingNew'
            $Lines = (Format-PSGPOAuditDetail -Details $Entry.Details) -split [Environment]::NewLine
            $Lines | Should -Contain 'Path: Machine\Registry.pol'
            $Lines | Should -Contain 'Version: 3'
            # Every action the module writes has its name.
            $Written = @(Select-String -Path (Join-Path $PSScriptRoot '..' '..' 'Code' '*' '*.ps1'), (Join-Path $PSScriptRoot '..' '..' 'Code' '*' '*' '*.ps1') -Pattern "-Action '(\w+)'" -AllMatches | Where-Object Line -NotLike '*OADUC*' | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
            $Written += 'SetGpoPermission', 'SetGpoSecurityFiltering'
            # Those of the commands named after ActiveDirectory that change the entries themselves.
            $Written += @(Select-String -Path (Join-Path $PSScriptRoot '..' '..' 'Code' 'Functions' '*' '*.ps1') -Pattern "\.ChangeEntries\('(\w+)'" -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $_.Groups[1].Value })
            $Written | Should -Contain 'ChangePassword'
            @($Written | Where-Object { -not $script:PSGPOAuditActionText.Contains($_) }) | Should -BeNullOrEmpty

            $Csv = Join-Path $TestDrive 'export\audit.csv'
            $File = Export-PSGPOAuditLogCsv -Entry @($Entry) -Path $Csv
            $File.FullName | Should -Be (Get-Item -LiteralPath $Csv).FullName
            $Read = @(Import-Csv -LiteralPath $Csv)
            $Read.Count | Should -Be 1
            $Read[0].Action | Should -Be 'SaveGpoFile'
            $Read[0].GpoName | Should -Be 'C - Servers - Baseline'
            $Read[0].Time | Should -Be $Entry.Time.ToUniversalTime().ToString('o')
            ($Read[0].Details | ConvertFrom-Json).Version | Should -Be 3
        }
    }

    Describe 'Audit.Path of the configuration' {
        It 'Refuses a relative path, takes a share written as on Windows or on Linux' {
            $Base = Import-PowerShellDataFile (Get-PSGPODefaultConfigurationPath)
            $Errors = @(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Audit = @{ Path = 'audit' } }))
            "$Errors" | Should -BeLike '*Audit.Path must be a full path*'
            foreach ($Share in '\\files\gpo-audit', '//files/gpo-audit/logs') {
                @(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Audit = @{ Path = $Share } })) | Should -BeNullOrEmpty
            }
            Get-PSGPOAuditShare -Path '//files/gpo-audit/logs/2026' | Should -BeLike '*Server=files; Share=gpo-audit; Folder=logs\2026*'
            Get-PSGPOAuditShare -Path '\\files\gpo-audit' | Should -BeLike '*Folder=}'
            Get-PSGPOAuditShare -Path '/srv/gpo-audit' | Should -BeNullOrEmpty
        }
    }

    Describe 'Central audit log, a folder per tier' {
        BeforeEach {
            $script:Central = Join-Path $TestDrive "central-$([guid]::NewGuid())"
            $script:Before = $script:PSGPOConfigurationState
            $script:PSGPOConfigurationState = $script:Before.Clone()
            $script:PSGPOConfigurationState.Override = @{ Audit = @{ Path = $script:Central; Tiers = @{ Tier1 = 'GPO-Tier1-Admins'; Tier2 = 'GPO-Tier2-Admins' }; Readers = 'GPO-Auditors' } }
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $script:PSGPOConfigurationState.Directory = $Directory
            $Directory.Account = 'CONTOSO\tiers1'
            $Directory.IsDomainAdministrator = $false
            $Ou = $Directory.AddOrganizationalUnit($Directory.Domain, 'Servers')
        }
        AfterEach { $script:PSGPOConfigurationState = $script:Before }

        It 'Finds the tier of the account in its groups: Tier 0 the administrators and the approvers, then Audit.Tiers' {
            Mock Get-PSGPOAccountGroupSid { , [string[]]@('S-1-5-21-1-2-3-1105', 'S-1-5-21-1-2-3-2001') }
            Mock Find-PSGPODomainAccount {
                switch ($Name) {
                    'Domain Admins' { [pscustomobject]@{ Name = $Name; Sid = 'S-1-5-21-1-2-3-512' } }
                    'GPO-Tier1-Admins' { [pscustomobject]@{ Name = $Name; Sid = 'S-1-5-21-1-2-3-2001' } }
                    'GPO-Tier2-Admins' { [pscustomobject]@{ Name = $Name; Sid = 'S-1-5-21-1-2-3-2002' } }
                    default { throw "No account named '$Name' in the domain." }
                }
            }
            $Connection = [pscustomobject]@{}
            Update-PSGPOAuditTier -Connection $Connection -Directory $Directory
            $Directory.AuditTier | Should -Be 'Tier1'
            $Directory.IsDomainAdministrator = $true
            Update-PSGPOAuditTier -Connection $Connection -Directory $Directory
            $Directory.AuditTier | Should -Be 'Tier0'
            $Directory.IsDomainAdministrator = $false
            Mock Get-PSGPOAccountGroupSid { , [string[]]@('S-1-5-21-1-2-3-1106') }
            $script:PSGPOConfigurationState.Override.Audit.Tiers.Tier2 = 'GPO-Missing, GPO-Tier2-Admins'
            $Warnings = @(Update-PSGPOAuditTier -Connection $Connection -Directory $Directory 3>&1)
            $Directory.AuditTier | Should -Be 'Unassigned' -Because 'an account in no tier'
            "$Warnings" | Should -BeLike "*No account named 'GPO-Missing'*"
        }

        It 'Writes each account in its own file of the folder of its tier, and reads every tier it can' {
            Mock Set-PSGPODomainBlockInheritance { $true }
            $Directory.AuditTier = 'Tier1'
            $Directory.SetBlockInheritance($Ou, $true)
            $Other = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            $Other.Account = 'CONTOSO\tiers2'
            $Other.AuditTier = 'Tier2'
            $OtherOu = $Other.AddOrganizationalUnit($Other.Domain, 'Workstations')
            # The same domain read by another account: the same configuration.
            $script:PSGPOConfigurationState.Directory = $Other
            $Other.SetBlockInheritance($OtherOu, $true)

            $Month = [datetime]::UtcNow.ToString('yyyy-MM')
            $Computer = [Environment]::MachineName -replace '[^\w.-]', '_'
            @(Get-ChildItem -LiteralPath $script:Central -Recurse -File | ForEach-Object { $_.FullName.Substring($script:Central.Length + 1) -replace '\\', '/' } | Sort-Object) |
                Should -Be @("Tier1/contoso.com-$Month-CONTOSO_tiers1-$Computer.jsonl", "Tier2/contoso.com-$Month-CONTOSO_tiers2-$Computer.jsonl")
            $Entries = @(Get-PSGPOAuditLog)
            @($Entries.Tier | Sort-Object) | Should -Be @('Tier1', 'Tier2')
            @(Get-PSGPOAuditLog -Domain 'contoso.com').Count | Should -Be 2
        }

        It 'Appends to a share on Linux with the Python bindings of Samba, to a file of a new name when its file is not the account''s' -Skip:$IsWindows {
            $script:Calls = [System.Collections.Generic.List[object]]::new()
            Mock Get-Command { [pscustomobject]@{ Source = '/usr/bin/python3' } } -ParameterFilter { $Name -eq 'python3' }
            Mock Invoke-PSGPONativeCommand {
                $script:Calls.Add(@($ArgumentList))
                # The first file: made by someone else.
                [pscustomobject]@{ ExitCode = $(if ($script:Calls.Count -eq 1) { 3 } else { 0 }); Output = ''; Error = '' }
            }
            $Share = Get-PSGPOAuditShare -Path '\\files\gpo-audit\logs'
            $Warnings = @(Add-PSGPOAuditLine -Folder '\\files\gpo-audit\logs' -Name 'Tier1\contoso.com-2026-10-CONTOSO_tiers1-PC1.jsonl' -Line '{"Format":"x"}', '{"Format":"y"}' 3>&1)
            $script:Calls.Count | Should -Be 2
            $First = $script:Calls[0]
            $First[0] | Should -Be '-c'
            $First[1] | Should -BeLike '*conn.create_ex(path, DesiredAccess=0x1 | 0x4 | 0x80 | 0x20000 | 0x100000*' -Because 'open to append, not to write'
            @($First[2..4]) | Should -Be @('files', 'gpo-audit', 'logs\Tier1\contoso.com-2026-10-CONTOSO_tiers1-PC1.jsonl')
            [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($First[6])) | Should -Be '{"Format":"y"}' -Because 'every line in one call'
            $script:Calls[1][4] | Should -Match '^logs\\Tier1\\contoso\.com-2026-10-CONTOSO_tiers1-PC1-[0-9a-f]{8}\.jsonl$'
            "$Warnings" | Should -BeLike '*is not the account''s (someone else made it)*'
        }

        It 'Appends to a file of the same name someone else made, a file of a new name next to it (Windows)' -Skip:(-not $IsWindows) {
            Mock Add-PSGPOAuditFileLine { if ($File -notmatch '-[0-9a-f]{8}\.jsonl$') { throw [System.UnauthorizedAccessException]::new('denied') }; $script:Target = $File }
            $Warnings = @(Add-PSGPOAuditLine -Folder $script:Log -Name 'Tier1\contoso.com-2026-10-CONTOSO_tiers1-PC1.jsonl' -Line '{"Format":"x"}' 3>&1)
            $script:Target | Should -Match 'contoso\.com-2026-10-CONTOSO_tiers1-PC1-[0-9a-f]{8}\.jsonl$'
            "$Warnings" | Should -BeLike '*is not the account''s*'
        }
    }

    Describe 'Import of the log of a console into the central log' {
        It 'Puts each change in the file of its account, computer and month, in the folder of its tier, once' {
            $Old = Join-Path $TestDrive "old-$([guid]::NewGuid())"
            $Central = Join-Path $TestDrive "central-$([guid]::NewGuid())"
            $null = New-Item -ItemType Directory -Path $Old
            $Line = {
                param($Time, $Account, $Action)
                [ordered]@{ Format = 'PSGPOTools.Audit/1'; Time = $Time; Domain = 'contoso.com'; Server = 'dc1.contoso.com'; Account = $Account; Computer = 'dc'; Action = $Action; Target = 'OU=Servers'; GpoId = $null; GpoName = $null; Details = @{ Blocked = $true } } | ConvertTo-Json -Compress
            }
            Set-Content -LiteralPath (Join-Path $Old 'contoso.com-2026-10.jsonl') -Encoding utf8 -Value @(
                (& $Line '2026-10-11T10:00:00.0000000Z' 'CONTOSO\Administrator' 'NewLink')
                (& $Line '2026-10-12T10:00:00.0000000Z' 'CONTOSO\tiers1' 'SetLink')
                (& $Line '2026-10-13T10:00:00.0000000Z' 'local-user' 'SetBlockInheritance')
            )
            Set-Content -LiteralPath (Join-Path $Old 'contoso.com-2026-09.jsonl') -Encoding utf8 -Value (& $Line '2026-09-30T10:00:00.0000000Z' 'CONTOSO\Administrator' 'NewGpo')
            $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
            Mock Use-PSGPODomainConfiguration { }
            Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
            Mock Get-PSGPOAuditAccountTier { switch ($Account) { 'CONTOSO\Administrator' { 'Tier0' } 'CONTOSO\tiers1' { 'Tier1' } default { 'Unassigned' } } }

            $Result = @(Import-PSGPOAuditLog -Path $Old -Destination $Central -Directory $Directory -Confirm:$false)
            @($Result.File | Sort-Object) | Should -Be @('Tier0\contoso.com-2026-09-CONTOSO_Administrator-dc-imported.jsonl', 'Tier0\contoso.com-2026-10-CONTOSO_Administrator-dc-imported.jsonl', 'Tier1\contoso.com-2026-10-CONTOSO_tiers1-dc-imported.jsonl', 'Unassigned\contoso.com-2026-10-local-user-dc-imported.jsonl') -Because 'the files the importer owns, apart from those the accounts write'
            $Entries = @(Get-PSGPOAuditLog -Path $Central)
            $Entries.Count | Should -Be 4
            ($Entries | Where-Object Account -EQ 'CONTOSO\tiers1').Tier | Should -Be 'Tier1'
            # In UTC, as written: ConvertFrom-Json gives a date of the local time zone.
            $Time = ($Entries | Where-Object Account -EQ 'CONTOSO\tiers1').Time
            $Time.Kind | Should -Be 'Utc'
            $Time | Should -Be ([datetime]::new(2026, 10, 12, 10, 0, 0, [System.DateTimeKind]::Utc))
            ($Entries | Where-Object Account -EQ 'CONTOSO\tiers1').Details.Blocked | Should -BeTrue
            Test-Path -LiteralPath (Join-Path $Old 'contoso.com-2026-10.jsonl') | Should -BeTrue -Because 'kept without -Remove'

            # Again: nothing twice; -Remove deletes what was read.
            @(Import-PSGPOAuditLog -Path $Old -Destination $Central -Directory $Directory -Remove -Confirm:$false) | Should -BeNullOrEmpty
            @(Get-PSGPOAuditLog -Path $Central).Count | Should -Be 4
            @(Get-ChildItem -LiteralPath $Old -File) | Should -BeNullOrEmpty
        }
    }

    Describe 'Share of the central audit log' {
        It 'Gives each tier its folder: its groups create their files and read their tier, Tier 0 and the readers read everything' {
            $Folders = @(Get-PSGPOAuditShareSddl -DomainAdminsSid 'S-1-5-21-1-2-3-512' -Tier0 'S-1-5-21-1-2-3-512', 'S-1-5-21-1-2-3-3000' -Tier1 'S-1-5-21-1-2-3-2001' -Tier2 'S-1-5-21-1-2-3-2002' -Readers 'S-1-5-21-1-2-3-4000')
            @($Folders.Folder) | Should -Be @('', 'Tier0', 'Tier1', 'Tier2', 'Unassigned', 'Archive')
            foreach ($Item in $Folders) {
                $Item.Sddl | Should -BeLike 'D:P(A;OICI;0x1f01ff;;;SY)(A;OICI;0x1f01ff;;;BA)(A;OICI;0x1f01ff;;;S-1-5-21-1-2-3-512)*' -Because 'protected, the administrators in full control'
                $Item.Sddl | Should -BeLike '*(A;OICI;0x1200a9;;;S-1-5-21-1-2-3-3000)*' -Because 'Tier 0 reads every folder'
                $Item.Sddl | Should -BeLike '*(A;OICI;0x1200a9;;;S-1-5-21-1-2-3-4000)*' -Because 'the readers too'
            }
            $Tier1 = $Folders | Where-Object Folder -EQ 'Tier1'
            $Tier1.Sddl | Should -BeLike '*(A;;0x1200ab;;;S-1-5-21-1-2-3-2001)(A;OIIO;0x1200a9;;;S-1-5-21-1-2-3-2001)*' -Because 'Tier 1 creates its files and reads those of its tier'
            $Tier1.Sddl | Should -Not -BeLike '*S-1-5-21-1-2-3-2002*' -Because 'Tier 2 has nothing in the folder of Tier 1'
            $Tier1.Sddl | Should -BeLike '*(A;OIIO;0x12019d;;;CO)(A;OIIO;0x12019d;;;S-1-3-4)' -Because 'the owner appends to its file, without writing over it, deleting it nor changing its permissions'
            ($Folders | Where-Object Folder -EQ 'Unassigned').Sddl | Should -BeLike '*(A;;0x1200ab;;;S-1-5-21-1-2-3-513)*' -Because 'the users of the domain, not the computers'
            $Root = ($Folders | Where-Object Folder -EQ '').Sddl
            $Root | Should -BeLike '*(A;;0x1200a9;;;S-1-5-21-1-2-3-2001)(A;;0x1200a9;;;S-1-5-21-1-2-3-2002)*' -Because 'the groups of the tiers list the share'
            $Root | Should -BeLike '*(A;;0x1000a0;;;AU)' -Because 'any other account only goes through it, to Unassigned'
            ($Folders | Where-Object Folder -EQ 'Archive').Sddl | Should -Not -BeLike '*0x1301bf*' -Because 'without purgers, only the administrators write the archives'

            # The purgers (Audit.Purgers): they read and delete everywhere, write the archives, and their own changes in Unassigned.
            $Purged = @(Get-PSGPOAuditShareSddl -DomainAdminsSid 'S-1-5-21-1-2-3-512' -Tier1 'S-1-5-21-1-2-3-2001' -Purgers 'S-1-5-21-1-2-3-5000')
            foreach ($Item in $Purged | Where-Object Folder -NE 'Archive') { $Item.Sddl | Should -BeLike '*(A;OICI;0x1300e9;;;S-1-5-21-1-2-3-5000)*' -Because "the purgers read and delete in '$($Item.Folder)'" }
            ($Purged | Where-Object Folder -EQ 'Archive').Sddl | Should -BeLike '*(A;OICI;0x1301bf;;;S-1-5-21-1-2-3-5000)'
            ($Purged | Where-Object Folder -EQ 'Unassigned').Sddl | Should -BeLike '*(A;;0x1200ab;;;S-1-5-21-1-2-3-5000)*' -Because 'the retention writes its own change'
            ($Purged | Where-Object Folder -EQ 'Tier1').Sddl | Should -Not -BeLike '*(A;;0x1200ab;;;S-1-5-21-1-2-3-5000)*' -Because 'they write nothing in the folders of the tiers'

            # The readers of a tier (Audit.TierReaders): its folder only, without writing, and the share listed.
            $ByTier = @(Get-PSGPOAuditShareSddl -DomainAdminsSid 'S-1-5-21-1-2-3-512' -Tier1 'S-1-5-21-1-2-3-2001' -Tier2 'S-1-5-21-1-2-3-2002' -Tier1Readers 'S-1-5-21-1-2-3-6001' -Tier2Readers 'S-1-5-21-1-2-3-6001', 'S-1-5-21-1-2-3-6002')
            ($ByTier | Where-Object Folder -EQ 'Tier1').Sddl | Should -BeLike '*(A;OICI;0x1200a9;;;S-1-5-21-1-2-3-6001)*' -Because 'a reader of Tier 1 reads its folder'
            ($ByTier | Where-Object Folder -EQ 'Tier2').Sddl | Should -BeLike '*(A;OICI;0x1200a9;;;S-1-5-21-1-2-3-6001)*(A;OICI;0x1200a9;;;S-1-5-21-1-2-3-6002)*'
            ($ByTier | Where-Object Folder -EQ 'Tier1').Sddl | Should -Not -BeLike '*S-1-5-21-1-2-3-6002*' -Because 'a reader of Tier 2 has nothing in the folder of Tier 1'
            foreach ($Folder in 'Tier0', 'Unassigned', 'Archive') { ($ByTier | Where-Object Folder -EQ $Folder).Sddl | Should -Not -BeLike '*S-1-5-21-1-2-3-600*' -Because "a reader of a tier reads nothing in '$Folder'" }
            @($ByTier.Sddl | Where-Object { $_ -like '*0x1200ab;;;S-1-5-21-1-2-3-600*' }) | Should -BeNullOrEmpty -Because 'it writes nowhere'
            ($ByTier | Where-Object Folder -EQ '').Sddl | Should -BeLike '*(A;;0x1200a9;;;S-1-5-21-1-2-3-6001)(A;;0x1200a9;;;S-1-5-21-1-2-3-6002)*' -Because 'it lists the share, not what it holds'

            # A role the configuration leaves empty (no readers, no Tier 2): no ACE without a SID.
            $Empty = @(Get-PSGPOAuditShareSddl -DomainAdminsSid 'S-1-5-21-1-2-3-512' -Tier0 @($null) -Tier2 @($null) -Readers @($null) -Tier1Readers @($null))
            @($Empty.Sddl | Where-Object { $_ -like '*;;;)*' }) | Should -BeNullOrEmpty
        }

        It 'Writes the permissions of the folders on Windows' -Skip:(-not $IsWindows) {
            $Share = Join-Path $TestDrive 'share'
            # The account of the test as Domain Admins: it keeps its rights on the folders it makes.
            $Folders = @(Get-PSGPOAuditShareSddl -DomainAdminsSid ([System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value) -Tier1 'S-1-5-21-1-2-3-2001')
            Set-PSGPOAuditShareAcl -Path $Share -Folder $Folders -Confirm:$false
            $Acl = [System.IO.FileSystemAclExtensions]::GetAccessControl([System.IO.DirectoryInfo](Get-Item (Join-Path $Share 'Tier1')))
            $Acl.AreAccessRulesProtected | Should -BeTrue
            @($Acl.GetAccessRules($true, $true, [System.Security.Principal.SecurityIdentifier]) | Where-Object { $_.IdentityReference.Value -eq 'S-1-5-21-1-2-3-2001' }).Count | Should -Be 2
        }

        It 'Adds its permissions to those of the folders already there, the share of OADUC: they stay, nothing is doubled (Windows)' -Skip:(-not $IsWindows) {
            $Share = Join-Path $TestDrive "share-$([guid]::NewGuid())"
            $Me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
            # A folder OADUC prepared: a group of its own writes in Tier1.
            $Tier1 = New-Item -ItemType Directory -Path (Join-Path $Share 'Tier1') -Force
            $Oaduc = [System.Security.AccessControl.DirectorySecurity]::new()
            $Oaduc.SetSecurityDescriptorSddlForm("D:P(A;OICI;0x1f01ff;;;$Me)(A;;0x1200ab;;;S-1-5-21-1-2-3-3001)", [System.Security.AccessControl.AccessControlSections]::Access)
            [System.IO.FileSystemAclExtensions]::SetAccessControl([System.IO.DirectoryInfo]$Tier1, $Oaduc)
            $Folders = @(Get-PSGPOAuditShareSddl -DomainAdminsSid $Me -Tier1 'S-1-5-21-1-2-3-2001')
            $Rules = {
                $Acl = [System.IO.FileSystemAclExtensions]::GetAccessControl([System.IO.DirectoryInfo](Get-Item (Join-Path $Share 'Tier1')))
                $Acl.AreAccessRulesProtected | Should -BeTrue
                @($Acl.GetAccessRules($true, $true, [System.Security.Principal.SecurityIdentifier]))
            }
            Set-PSGPOAuditShareAcl -Path $Share -Folder $Folders -Confirm:$false
            $First = & $Rules
            @($First | Where-Object { $_.IdentityReference.Value -eq 'S-1-5-21-1-2-3-3001' }).Count | Should -Be 1 -Because 'the group of OADUC keeps its right'
            @($First | Where-Object { $_.IdentityReference.Value -eq 'S-1-5-21-1-2-3-2001' }).Count | Should -Be 2 -Because 'the writers of Tier 1 of HGPM are added'
            Set-PSGPOAuditShareAcl -Path $Share -Folder $Folders -Confirm:$false
            @(& $Rules).Count | Should -Be $First.Count -Because 'written again, nothing is doubled'
        }

        It 'Adds its permissions to those of a folder of a share on Linux, with the Python bindings of Samba' -Skip:($IsWindows -or -not (Get-Command -Name 'python3' -CommandType Application -ErrorAction SilentlyContinue)) {
            # The function merge of the script that writes the permissions, run as it is.
            $Merge = [regex]::Match($script:PSGPOAuditSharePython, '(?ms)^def merge\(.*?^    return result$').Value
            $Merge | Should -Not -BeNullOrEmpty
            $Test = @"
import sys
from samba.dcerpc import security
domain = security.dom_sid('S-1-5-32')
$Merge
oaduc = security.descriptor.from_sddl('D:P(A;OICI;0x1f01ff;;;SY)(A;;0x1200ab;;;S-1-5-21-1-2-3-3001)(A;OICIID;0x1200a9;;;S-1-5-21-1-2-3-9999)', domain)
given = security.descriptor.from_sddl('D:P(A;OICI;0x1f01ff;;;SY)(A;;0x1200ab;;;S-1-5-21-1-2-3-2000)', domain)
once = merge(oaduc, given)
twice = merge(once, given)
print(once.as_sddl(domain))
print(twice.as_sddl(domain))
"@
            $Output = @(& python3 -c $Test 2>&1)
            if ($LASTEXITCODE -and "$Output" -match 'No module named .samba') { Set-ItResult -Skipped -Because 'the Samba Python bindings are not installed' ; return }
            $LASTEXITCODE | Should -Be 0 -Because "$Output"
            $Output[0] | Should -BeLike 'D:P*' -Because 'protected'
            $Output[0] | Should -BeLike '*S-1-5-21-1-2-3-3001*' -Because 'the entry of OADUC stays'
            $Output[0] | Should -BeLike '*S-1-5-21-1-2-3-2000*' -Because 'the entry of HGPM is added'
            $Output[0] | Should -Not -BeLike '*S-1-5-21-1-2-3-9999*' -Because 'an inherited entry is not kept in a protected DACL'
            ([regex]::Matches($Output[0], ';SY\)')).Count | Should -Be 1 -Because 'the same entry is not doubled'
            $Output[1] | Should -Be $Output[0] -Because 'written again, nothing changes'
        }

        It 'Reads the groups of the roles in the domain, then prepares the share' {
            $script:Before = $script:PSGPOConfigurationState.Override
            try {
                $script:PSGPOConfigurationState.Override = @{ Audit = @{ Path = '\\files\gpo-audit'; Tiers = @{ Tier1 = 'GPO-Tier1-Admins'; Tier2 = '' }; Readers = 'GPO-Auditors' } }
                $Directory = [GPOToolsLdapDirectory]::new('contoso.com', 'DC=contoso,DC=com', 'dc1.contoso.com', 'Samba AD')
                Mock Use-PSGPODomainConfiguration { }
                Mock New-PSGPODirectoryConnection { [pscustomobject]@{} | Add-Member -MemberType ScriptMethod -Name Dispose -Value { } -PassThru }
                Mock Invoke-PSGPOLdapBinarySearch { [pscustomobject]@{ Values = @{ objectSid = @(, [GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-5-21-1-2-3')) } } }
                Mock Find-PSGPODomainAccount { foreach ($Item in $Name) { [pscustomobject]@{ Name = $Item; Sid = "S-1-5-21-1-2-3-$($Item.Length)" } } }
                Mock Set-PSGPOAuditShareAcl { $script:Prepared = @{ Path = $Path; Folder = $Folder } }
                Mock Write-PSGPOAuditEntry { }
                $Result = @(Initialize-PSGPOAuditShare -Directory $Directory -Confirm:$false)
                $script:Prepared.Path | Should -Be '\\files\gpo-audit'
                ($script:Prepared.Folder | Where-Object Folder -EQ 'Tier1').Sddl | Should -BeLike '*(A;;0x1200ab;;;S-1-5-21-1-2-3-16)*' -Because 'GPO-Tier1-Admins'
                $Result.Count | Should -Be 6
                ($Result | Where-Object Path -EQ '\\files\gpo-audit\Tier1').Writers | Should -Be @('GPO-Tier1-Admins')
                ($Result | Where-Object Path -EQ '\\files\gpo-audit\Tier2').Writers | Should -BeNullOrEmpty
                Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'InitializeAuditShare' }
            } finally {
                $script:PSGPOConfigurationState.Override = $script:Before
            }
        }
    }
}
