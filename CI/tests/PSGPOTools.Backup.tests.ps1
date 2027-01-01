#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Backups of GPOs (Backup-PSGPO, Get-PSGPOBackup) and what changed between two of them
# (Compare-PSGPOBackup), on a directory in memory: the timeline of the History tab.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    Describe 'Central backups of the domain, for Tier 0' {
        BeforeEach {
            $script:Before = $script:PSGPOConfigurationState.Override
        }
        AfterEach { $script:PSGPOConfigurationState.Override = $script:Before }

        It 'Finds where the share is mounted on Linux, the path itself elsewhere' {
            $Mounts = @(
                '//dc.hardenbox.labo/sysvol /mnt/sysvol cifs rw,relatime 0 0'
                '//dc/gpo-backups /mnt/GPO\040Backups cifs rw,sec=krb5,multiuser 0 0'
                '//files.contoso.com/data/hgpm /srv/hgpm cifs rw 0 0'
                '/dev/sda2 / ext4 rw 0 0'
                '# //old/gpo-backups /mnt/old cifs sec=krb5 0 0'
                '//files.contoso.com/gpo-backups  /mnt/gpo-backups  cifs  sec=krb5,multiuser,x-systemd.automount  0  0'
            )
            if ($IsWindows) {
                Resolve-PSGPOSharePath -Path '\\dc.hardenbox.labo\gpo-backups' -Mounts $Mounts | Should -Be '\\dc.hardenbox.labo\gpo-backups'
            } else {
                Resolve-PSGPOSharePath -Path '\\dc.hardenbox.labo\gpo-backups' -Mounts $Mounts | Should -Be '/mnt/GPO Backups' -Because 'the server by its short name, \040 a space'
                Resolve-PSGPOSharePath -Path '//files/data/hgpm/backups' -Mounts $Mounts | Should -Be '/srv/hgpm/backups' -Because 'a folder of the share is mounted'
                Resolve-PSGPOSharePath -Path '\\files.contoso.com\gpo-backups' -Mounts $Mounts | Should -Be '/mnt/gpo-backups' -Because 'a line of /etc/fstab: it mounts itself when it is reached'
                { Resolve-PSGPOSharePath -Path '\\files\other' -Mounts $Mounts } | Should -Throw '*is not mounted on this computer*New-PSGPOShareMount.sh //files/other --fstab*'
            }
            Resolve-PSGPOSharePath -Path '/srv/backups' -Mounts $Mounts | Should -Be '/srv/backups'
        }

        It 'Creates the folder of the backups only when it is not there: New-Item fails on the root of a share' {
            $Folder = Join-Path $TestDrive 'new-backups'
            New-PSGPOFolder -Path $Folder
            Test-Path -LiteralPath $Folder -PathType Container | Should -BeTrue
            Mock New-Item { throw "The specified path is invalid. : '\\files'" }
            { New-PSGPOFolder -Path $Folder } | Should -Not -Throw
            Should -Invoke New-Item -Times 0
        }

        It 'Uses the central backups for Tier 0 only, and the folder of the account for the audit log' {
            $Directory = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json')
            Test-PSGPOBackupAllowed -Directory $Directory | Should -BeTrue -Because 'no central backups'
            $Central = Join-Path $TestDrive 'central-backups'
            $script:PSGPOConfigurationState.Override = @{ Backup = @{ Path = $Central } }
            Get-PSGPODefaultBackupPath | Should -Be $Central
            Get-PSGPOAuditPath | Should -Not -BeLike "$Central*" -Because 'a Tier 1 account writes its log, not in the backups of Tier 0'
            Test-PSGPOBackupAllowed -Directory $Directory | Should -BeTrue -Because 'a directory whose tier is not read'
            $Directory.AuditTier = 'Tier1'
            Test-PSGPOBackupAllowed -Directory $Directory | Should -BeFalse
            $Directory.AuditTier = 'Tier0'
            Test-PSGPOBackupAllowed -Directory $Directory | Should -BeTrue

            # A Tier 1 account deletes a GPO it may delete: not backed up first, and said.
            $Directory.AuditTier = 'Tier1'
            Mock Save-PSGPOBackup { throw 'no backup for Tier 1' }
            $Gpo = $Directory.Gpos[0]
            $Removed = Remove-PSGPOWithBackup -Directory $Directory -Gpo $Gpo -Path $Central 3>&1
            "$(@($Removed | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }))" | Should -BeLike '*are for Tier 0*not backed up before it is deleted*'
            @($Removed | Where-Object { $_ -isnot [System.Management.Automation.WarningRecord] })[0].Backup | Should -BeNullOrEmpty
            Should -Invoke Save-PSGPOBackup -Times 0 -Exactly
        }

        It 'Gives the share to Tier 0 only' {
            $Sddl = Get-PSGPOBackupShareSddl -DomainAdminsSid 'S-1-5-21-1-2-3-512' -Tier0 'S-1-5-21-1-2-3-512', 'S-1-5-21-1-2-3-3000', $null
            $Sddl | Should -Be 'D:P(A;OICI;0x1f01ff;;;SY)(A;OICI;0x1f01ff;;;BA)(A;OICI;0x1f01ff;;;S-1-5-21-1-2-3-512)(A;OICI;0x1301bf;;;S-1-5-21-1-2-3-3000)'
            $Sddl | Should -Not -BeLike '*;AU)*' -Because 'the other accounts reach nothing'
        }

        It 'Refuses a relative Backup.Path, takes a share' {
            $Base = Import-PowerShellDataFile (Get-PSGPODefaultConfigurationPath)
            "$(@(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Backup = @{ Path = 'backups' } })))" | Should -BeLike '*Backup.Path must be a full path*'
            @(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Backup = @{ Path = '\\files\gpo-backups' } })) | Should -BeNullOrEmpty
        }
    }

    BeforeAll {
        $PolicyDefinitions = (Resolve-Path (Join-Path $PSScriptRoot '..' '..' 'sources' 'PolicyDefinitions')).Path
        Initialize-PSGPOAdmx -Path $PolicyDefinitions -UICulture 'en-US' 3>$null
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json'
        $Biometrics = [GPOToolsUtility]::Policies | Where-Object { $_.ID -eq 'Biometrics_EnableBio' } | Select-Object -First 1
        $MinimumLength = Get-PSGPOSecuritySetting | Where-Object Key -EQ 'MinimumPasswordLength'

        # Writes the biometrics policy and the minimum password length of a GPO.
        function Set-TestSetting {
            param($Directory, $Gpo, [string]$State, $Length)
            $Pol = [GPOToolsRegistryPol]::new()
            if ($State) { Set-PSGPOPolicyState -Policy $Biometrics -Pol $Pol -State $State }
            $Directory.WritePolicyFile($Gpo, 'Machine', $Pol.ToBytes())
            $Template = [GPOToolsSecurityTemplate]::new()
            Set-PSGPOSecurityValue -Template $Template -Setting $MinimumLength -Value $Length
            $Directory.WriteSecurityTemplate($Gpo, $Template.ToBytes())
        }
    }

    Describe 'Backup of a GPO' {
        BeforeEach {
            $Root = Join-Path $TestDrive "backups-$([guid]::NewGuid())"
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Gpo = $Directory.FindGpo('C - Servers - Security Baseline')
        }

        It 'Keeps the files of the GPO and its properties, in a folder named after it and its last change' {
            Set-TestSetting $Directory $Gpo 'Enabled' 14
            $Backup = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Backup.Result | Should -Be 'Created'
            Split-Path -Leaf (Split-Path -Parent $Backup.Path) | Should -Be 'C - Servers - Security Baseline {8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E20}'
            Split-Path -Leaf $Backup.Path | Should -Be ($Gpo.Modified.ToUniversalTime().ToString('yyyy-MM-dd_HH-mm-ss'))
            $Backup.Version | Should -Be $Gpo.Version
            $Backup.Status | Should -Be 'User configuration settings disabled'
            @($Backup.Links.Container) | Should -Be @('OU=Servers,DC=hardenbox,DC=labo')
            @($Backup.Files.Path) | Should -Be @('Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf', 'Machine\Registry.pol')

            # The files as they are, and their hash in the manifest.
            $Pol = Join-Path $Backup.Path 'Files' 'Machine' 'Registry.pol'
            [Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($Pol), [byte[]]$Directory.ReadPolicyFile($Gpo, 'Machine')) | Should -BeTrue
            ($Backup.Files | Where-Object Path -EQ 'Machine\Registry.pol').Sha256 | Should -Be (Get-FileHash -LiteralPath $Pol -Algorithm SHA256).Hash
        }

        It 'Does not back up a GPO again until it changes, unless -Force' {
            $First = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Again = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Again.Result | Should -Be 'Unchanged'
            $Again.Path | Should -Be $First.Path
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Force).Result | Should -Be 'Created'

            Start-Sleep -Milliseconds 1100
            Set-TestSetting $Directory $Gpo 'Disabled' 12
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName).Result | Should -Be 'Created'
            $Directory.SetGpoStatus($Gpo, 0)
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName).Result | Should -Be 'Created' -Because 'its status changed'
            @(Get-PSGPOBackup -Path $Root).Count | Should -Be 4
        }

        It 'Keeps the history of a renamed GPO in its folder' {
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Gpo.DisplayName = 'Servers baseline: renamed'
            $Backup = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            @(Get-ChildItem -LiteralPath $Root -Directory).Count | Should -Be 1
            @(Get-PSGPOBackup -Path $Root -Id $Gpo.Id).DisplayName | Should -Be @('Servers baseline: renamed', 'C - Servers - Security Baseline')
            $Backup.Result | Should -Be 'Created' -Because 'its name changed'
        }

        It 'Backs up every GPO, or those named, and says which are missing' {
            $All = @(Backup-PSGPO -Directory $Directory -Path $Root)
            $All.Count | Should -Be $Directory.Gpos.Count
            @(Backup-PSGPO -Directory $Directory -Path $Root -Name 'C - Servers - *').Result | Should -Not -Contain 'Created'
            Backup-PSGPO -Directory $Directory -Path $Root -Name 'Missing GPO' -ErrorVariable Problem -ErrorAction SilentlyContinue
            "$Problem" | Should -BeLike "*No GPO named 'Missing GPO'*"
        }

        It 'Lists the backups newest first, and ignores a folder it cannot read' {
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            Start-Sleep -Milliseconds 1100
            Set-TestSetting $Directory $Gpo 'Enabled' 14
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $null = New-Item -ItemType Directory -Path (Join-Path $Root 'Not a backup' 'x') -Force
            Set-Content -LiteralPath (Join-Path $Root 'Not a backup' 'x' 'manifest.json') -Value '{ broken'
            # The warnings of the module functions it calls: through the stream, not -WarningVariable.
            $Output = @(Get-PSGPOBackup -Path $Root 3>&1)
            $Backups = @($Output | Where-Object { $_ -isnot [System.Management.Automation.WarningRecord] })
            $Backups.Count | Should -Be 2
            $Backups[0].BackedUp | Should -BeGreaterThan $Backups[1].BackedUp
            "$($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })" | Should -BeLike '*cannot be read*'
            @(Get-PSGPOBackup -Path $Root -Name 'Other*').Count | Should -Be 0
        }

        It 'Names the folder of a GPO without the characters a file name cannot hold' {
            $Gpo.DisplayName = 'Proxy: http/https <v2>?'
            Get-PSGPOBackupFolderName -Gpo $Gpo | Should -Be 'Proxy_ http_https _v2__ {8F4C1B2E-3D5A-4C7B-9E61-0A2B3C4D5E20}'
        }

        It 'Reads the last change of a GPO from the directory' {
            ConvertFrom-PSGPOGeneralizedTime '20261015093012.0Z' | Should -Be ([datetime]::new(2026, 10, 15, 9, 30, 12, [DateTimeKind]::Utc))
            (ConvertFrom-PSGPOGeneralizedTime '20261015093012.0Z').Kind | Should -Be 'Utc'
            ConvertFrom-PSGPOGeneralizedTime '' | Should -BeNullOrEmpty
        }
    }

    Describe 'Restore of a GPO from a backup' {
        BeforeEach {
            $Root = Join-Path $TestDrive "restore-$([guid]::NewGuid())"
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Gpo = $Directory.FindGpo('C - Servers - Security Baseline')
            Set-TestSetting $Directory $Gpo 'Enabled' 14
            $Old = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            Start-Sleep -Milliseconds 1100
            # Then: another setting, a user policy, another status.
            Set-TestSetting $Directory $Gpo 'Disabled' 8
            $UserPol = [GPOToolsRegistryPol]::new()
            Set-PSGPOPolicyState -Policy ([GPOToolsUtility]::Policies | Where-Object { $_.ID -eq 'DisallowCpls' } | Select-Object -First 1) -Pol $UserPol -State Disabled
            $Directory.WritePolicyFile($Gpo, 'User', $UserPol.ToBytes())
            $Directory.SetGpoStatus($Gpo, 0)
        }

        It 'Puts back the files, status and extensions of the backup, increasing the version, after backing up the GPO' {
            $Before = $Gpo.Version
            $Result = Restore-PSGPO -Backup $Old -Directory $Directory -Confirm:$false
            [Linq.Enumerable]::SequenceEqual([byte[]]$Directory.ReadPolicyFile($Gpo, 'Machine'), [System.IO.File]::ReadAllBytes((Join-Path $Old.Path 'Files' 'Machine' 'Registry.pol'))) | Should -BeTrue
            $Directory.ReadPolicyFile($Gpo, 'User') | Should -BeNullOrEmpty -Because 'the backup has no user setting'
            $Gpo.GetStatus() | Should -Be 'User configuration settings disabled'
            "$($Gpo.UserExtensionNames)" | Should -Be "$($Old.UserExtensionNames)"
            $Gpo.GetComputerVersion() | Should -Be (($Before -band 0xFFFF) + 1)
            $Gpo.GetUserVersion() | Should -Be (($Before -shr 16) + 1)
            $Result.Version | Should -Be $Gpo.Version

            # The GPO before the restore is the newest backup; now it is as the restored one.
            $Result.BackupBefore | Should -Not -BeNullOrEmpty
            $Backups = @(Get-PSGPOBackup -Path $Root)
            $Backups[0].Path | Should -Be $Result.BackupBefore
            $Backups[0].Comment | Should -BeLike 'Before the restore of the version of *'
            $Now = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            Compare-PSGPOBackup -ReferenceBackup $Old -DifferenceBackup $Now | Should -BeNullOrEmpty
        }

        It 'Restores nothing with -WhatIf, from a changed backup, or from the backup of another domain' {
            $Version = $Gpo.Version
            Restore-PSGPO -Backup $Old -Directory $Directory -WhatIf
            $Gpo.Version | Should -Be $Version

            [System.IO.File]::WriteAllBytes((Join-Path $Old.Path 'Files' 'Machine' 'Registry.pol'), [byte[]](1, 2, 3))
            { Restore-PSGPO -Backup $Old -Directory $Directory -Confirm:$false } | Should -Throw -ExpectedMessage '*was changed*Registry.pol*'
            $Gpo.Version | Should -Be $Version

            $Other = [GPOToolsDirectory]::new('fabrikam.com')
            $Fresh = Backup-PSGPO -Directory $Directory -Path (Join-Path $TestDrive "other-$([guid]::NewGuid())") -Name $Gpo.DisplayName
            { Restore-PSGPO -Backup $Fresh -Directory $Other -Confirm:$false } | Should -Throw -ExpectedMessage '*of hardenbox.labo, not of fabrikam.com*template*'
            $Other.Gpos.Count | Should -Be 0
        }

        It 'Finds the extensions of the files of a backup without them' {
            $Files = [ordered]@{ 'Machine\Registry.pol' = [byte[]]@(); 'Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf' = [byte[]]@() }
            Get-PSGPOFileExtensionName -Files $Files -Scope Machine |
                Should -Be '[{35378EAC-683F-11D2-A89A-00C04FBBCFA2}{D02B1F72-3407-48AE-BA88-E8213C6761F1}][{827D319E-6EAC-11D2-A4EA-00C04F79F83A}{803E14A0-B4FB-11D0-A0D0-00A0C90F574B}]'
            Get-PSGPOFileExtensionName -Files $Files -Scope User | Should -Be ''
        }
    }

    Describe 'What changed between two backups' {
        BeforeAll {
            $Root = Join-Path $TestDrive 'timeline'
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Gpo = $Directory.FindGpo('C - Servers - Security Baseline')
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            Start-Sleep -Milliseconds 1100
            Set-TestSetting $Directory $Gpo 'Enabled' 14
            # A file no reader of the console reads: listed by its hash.
            $Directory.GpoFiles["$($Gpo.Id)\User\Documents & Settings\fdeploy1.ini"] = [System.Text.Encoding]::Unicode.GetBytes('[FolderStatus]')
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            Start-Sleep -Milliseconds 1100
            Set-TestSetting $Directory $Gpo 'Disabled' $null
            $null = $Directory.NewFilteringGroups($Gpo, $null)
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Backups = @(Get-PSGPOBackup -Path $Root)
        }

        It 'Lists the settings added at the first change, by category path' {
            $Changes = @(Compare-PSGPOBackup -ReferenceBackup $Backups[2] -DifferenceBackup $Backups[1])
            @($Changes | ForEach-Object { "$($_.Change) | $($_.Scope) | $($_.Name) | $($_.After)" }) | Should -Be @(
                'Added | Computer | Allow the use of biometrics | Enabled'
                'Added | Computer | Minimum password length | 14 characters'
                "Added | Files | User\Documents & Settings\fdeploy1.ini | 28 bytes, SHA-256 $((Get-PSGPOFileHash -Bytes $Directory.GpoFiles["$($Gpo.Id)\User\Documents & Settings\fdeploy1.ini"]).Substring(0, 12))")
            ($Changes | Where-Object Name -EQ 'Allow the use of biometrics').Path | Should -Be 'Policies > Administrative Templates > Windows Components > Biometrics'
        }

        It 'Shows a setting changed with its value before and after, a removed one, and the security filtering' {
            $Changes = @(Compare-PSGPOBackup -ReferenceBackup $Backups[1] -DifferenceBackup $Backups[0])
            $Bio = $Changes | Where-Object Name -EQ 'Allow the use of biometrics'
            $Bio.Change | Should -Be 'Changed'
            $Bio.Before | Should -Be 'Enabled'
            $Bio.After | Should -Be 'Disabled'
            ($Changes | Where-Object Name -EQ 'Minimum password length').Change | Should -Be 'Removed'
            $Filtering = $Changes | Where-Object Name -EQ 'Security filtering'
            $Filtering.Scope | Should -Be 'GPO'
            "$($Filtering.Before) -> $($Filtering.After)" | Should -Be 'Authenticated Users -> APPLY_C - Servers - Security Baseline'
            # The GPO properties first, then the computer settings.
            $Changes[0].Scope | Should -Be 'GPO'
        }

        It 'Finds nothing between a backup and itself' {
            Compare-PSGPOBackup -ReferenceBackup $Backups[0] -DifferenceBackup $Backups[0] | Should -BeNullOrEmpty
        }
    }

    Describe 'Notes of the backups and the approved version' {
        BeforeEach {
            $Root = Join-Path $TestDrive "notes-$([guid]::NewGuid())"
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.Account = 'HARDENBOX\alice'
            $Gpo = $Directory.FindGpo('C - Servers - Security Baseline')
            Set-TestSetting $Directory $Gpo 'Enabled' 14
        }

        It 'Keeps the comment and the labels beside the backup, without changing its manifest' {
            $Backup = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Comment ' CHG-1024: biometrics ' -Label 'Reviewed', ' reviewed ', 'Q4'
            $Backup.Comment | Should -Be 'CHG-1024: biometrics'
            $Backup.Labels | Should -Be @('Reviewed', 'Q4') -Because 'a label is kept once, case ignored'
            $Backup.BackedUpBy | Should -Be 'HARDENBOX\alice'
            $Backup.NotesUpdatedBy | Should -Be 'HARDENBOX\alice'
            $Manifest = Get-Content -LiteralPath (Join-Path $Backup.Path 'manifest.json') -Raw
            Test-Path -LiteralPath (Join-Path $Backup.Path 'notes.json') | Should -BeTrue

            $Read = Get-PSGPOBackup -Path $Root
            $Read.Comment | Should -Be 'CHG-1024: biometrics'
            $Read.Labels | Should -Be @('Reviewed', 'Q4')
            $Read.NotesUpdated | Should -BeOfType [datetime]

            $Changed = $Read | Set-PSGPOBackup -Comment 'Reviewed by the security team' -AddLabel 'Prod' -RemoveLabel 'q4' -Confirm:$false
            $Changed.Labels | Should -Be @('Reviewed', 'Prod')
            (Get-PSGPOBackup -Path $Root).Comment | Should -Be 'Reviewed by the security team'
            Get-Content -LiteralPath (Join-Path $Backup.Path 'manifest.json') -Raw | Should -Be $Manifest -Because 'the manifest is what was backed up'
            Restore-PSGPO -Backup (Get-PSGPOBackup -Path $Root) -Directory $Directory -NoBackup -WhatIf | Out-Null
            { Get-PSGPOVerifiedBackupFile -Backup (Get-PSGPOBackup -Path $Root) } | Should -Not -Throw

            # No comment and no label: no notes.
            $null = Get-PSGPOBackup -Path $Root | Set-PSGPOBackup -Comment '' -RemoveLabel 'Reviewed', 'Prod' -Confirm:$false
            Test-Path -LiteralPath (Join-Path $Backup.Path 'notes.json') | Should -BeFalse
            (Get-PSGPOBackup -Path $Root).Labels | Should -BeNullOrEmpty
        }

        It 'Rejects a label with a comma, and ignores notes it cannot read' {
            { Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Label 'a,b' -ErrorAction Stop } | Should -Throw '*no comma*'
            $Backup = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            Set-Content -LiteralPath (Join-Path $Backup.Path 'notes.json') -Value '{ not json'
            $Read = Get-PSGPOBackup -Path $Root 3>$null
            $Read.Comment | Should -Be ''
            $Read.Labels | Should -BeNullOrEmpty
        }

        It 'Labels the last backup of a GPO that did not change, but keeps its comment' {
            $First = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Comment 'Baseline 2026'
            $Again = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Comment 'Nothing changed' -Approve
            $Again.Result | Should -Be 'Unchanged'
            $Again.Path | Should -Be $First.Path
            $Again.Comment | Should -Be 'Baseline 2026'
            $Again.Labels | Should -Be @('Approved')
            @(Get-PSGPOBackup -Path $Root -Approved).Count | Should -Be 1
            @(Get-PSGPOBackup -Path $Root -Label 'Appr*').Count | Should -Be 1
            @(Get-PSGPOBackup -Path $Root -Label 'Other').Count | Should -Be 0
        }

        It 'Finds the GPOs changed since their approved version, here or elsewhere' {
            $Other = $Directory.FindGpo('U - Lyon - Printers')
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Approve
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Other.DisplayName
            $Drift = @(Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName, $Other.DisplayName)
            ($Drift | Where-Object Id -EQ $Gpo.Id).State | Should -Be 'InSync'
            ($Drift | Where-Object Id -EQ $Other.Id).State | Should -Be 'NotApproved'

            # Changed after its approval, then backed up without approval: still drifted.
            Start-Sleep -Milliseconds 1100
            Set-TestSetting $Directory $Gpo 'Disabled' 14
            $Changed = Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Changed.State | Should -Be 'Drifted'
            $Changed.ApprovedBy | Should -Be 'HARDENBOX\alice'
            @($Changed.Changes).Count | Should -Be 1
            $Changed.Changes[0].Change | Should -Be 'Changed'
            $Changed.Changes[0].Before | Should -Be 'Enabled'
            $Changed.Changes[0].After | Should -Be 'Disabled'
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            (Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName).State | Should -Be 'Drifted'

            # Its newest backup approved: in sync again; or the setting put back.
            $null = Get-PSGPOBackup -Path $Root -Id $Gpo.Id | Select-Object -First 1 | Set-PSGPOBackup -Approve -Confirm:$false
            (Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName).State | Should -Be 'InSync'
            (Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Label 'Other').State | Should -Be 'NotApproved'
        }

        It 'Finds who was given rights on a GPO since its approval, with -IncludePermissions' {
            $Approved = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Approve
            $Approved.HasPermissions | Should -BeTrue
            @($Approved.Permissions).Count | Should -BeGreaterThan 0
            $Approved.Owner.Sid | Should -Not -BeNullOrEmpty
            (Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName -IncludePermissions).State | Should -Be 'InSync'

            # Edit settings given to a group since: said with -IncludePermissions only.
            $Directory.SetGpoPermission($Gpo, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
            $Drift = Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName -IncludePermissions
            $Drift.State | Should -Be 'Drifted'
            $Drift.Permissions | Should -Be 'Compared'
            $Change = @($Drift.Changes | Where-Object Path -EQ 'Permissions')
            $Change.Count | Should -Be 1
            $Change[0].Change | Should -Be 'Added'
            $Change[0].Name | Should -Be 'S-1-5-21-1-2-3-1500'
            $Change[0].After | Should -Be 'Edit settings'
            $Without = Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName
            $Without.State | Should -Be 'InSync' -Because 'the permissions are compared with -IncludePermissions only'
            $Without.Permissions | Should -Be 'NotCompared'

            # Its level changed: Changed.
            $Directory.SetGpoPermission($Gpo, 'S-1-5-21-1-2-3-1500', 'GpoRead')
            $Change = @((Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName -IncludePermissions).Changes | Where-Object Path -EQ 'Permissions')
            $Change.Change | Should -Be 'Added' -Because 'the account was not there at the approval'
            $Change.After | Should -Be 'Read'

            # A backup records them: a change of the permissions makes a new one.
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName).Result | Should -Be 'Created'
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName).Result | Should -Be 'Unchanged'
            $Directory.SetGpoPermission($Gpo, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName).Result | Should -Be 'Created'
        }

        It 'Says when the approved version was backed up before the permissions were kept' {
            $Approved = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Approve
            # The manifest of an older backup: no owner, no permissions.
            $File = Join-Path $Approved.Path 'manifest.json'
            $Manifest = Get-Content -LiteralPath $File -Raw | ConvertFrom-Json -AsHashtable
            $Manifest.Gpo.Remove('Owner')
            $Manifest.Gpo.Remove('Permissions')
            $Manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $File -Encoding utf8
            (Get-PSGPOBackup -Path $Root).HasPermissions | Should -BeFalse

            $Directory.SetGpoPermission($Gpo, 'S-1-5-21-1-2-3-1500', 'GpoEdit')
            $Drift = Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName -IncludePermissions -WarningVariable Warned -WarningAction SilentlyContinue
            $Drift.Permissions | Should -Be 'NotRecorded'
            $Drift.State | Should -Be 'InSync' -Because 'nothing else changed, and its permissions cannot be compared'
            "$Warned" | Should -BeLike '*backed up before the permissions were kept*Approve it again*'
            # The next backup is not the older one: it records them.
            (Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName).Result | Should -Be 'Created'
        }

        It 'Uses the approved label of the configuration of the domain' {
            $Directory.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes("@{ Backup = @{ ApprovedLabel = 'Production' } }"))
            try {
                Use-PSGPODomainConfiguration -Directory $Directory -Force
                $Backup = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Approve
                $Backup.Labels | Should -Be @('Production')
                (Get-PSGPODrift -Directory $Directory -Path $Root -Name $Gpo.DisplayName).State | Should -Be 'InSync'
                $Directory.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes("@{ Backup = @{ ApprovedLabel = 'a,b' } }"))
                Use-PSGPODomainConfiguration -Directory $Directory -Force 3>$null
                Get-PSGPOApprovedLabel | Should -Be 'Approved' -Because 'a wrong configuration is not used'
            } finally {
                Use-PSGPODomainConfiguration -Directory $null
            }
        }
    }

    Describe 'Deletion of a GPO, the recycle bin and the templates' {
        BeforeEach {
            $Root = Join-Path $TestDrive "bin-$([guid]::NewGuid())"
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.Account = 'HARDENBOX\bob'
            $Gpo = $Directory.FindGpo('U - Lyon - Printers')
            $Users = $Directory.FindSom('OU=Users,OU=Lyon,OU=Sites,DC=hardenbox,DC=labo')
            Set-TestSetting $Directory $Gpo 'Enabled' 10
        }

        It 'Deletes a GPO and its links, and refuses a default GPO, a GPO it cannot edit, or links it cannot delete' {
            { $Directory.RemoveGpo($Directory.FindGpo('Default Domain Policy')) } | Should -Throw -ExpectedMessage '*default GPO of the domain*'
            $Gpo.CanEdit = $false
            { $Directory.RemoveGpo($Gpo) } | Should -Throw -ExpectedMessage '*cannot delete the GPO*'
            $Gpo.CanEdit = $true
            $Users.CanLink = $false
            { $Directory.RemoveGpo($Gpo) } | Should -Throw -ExpectedMessage '*cannot delete the links of the GPO*to Users*'
            $Directory.FindGpo('U - Lyon - Printers') | Should -Not -BeNullOrEmpty
            $Users.CanLink = $true

            $Count = $Users.Links.Count
            $Directory.RemoveGpo($Gpo)
            $Directory.FindGpo('U - Lyon - Printers') | Should -BeNullOrEmpty
            $Users.Links.Count | Should -Be ($Count - 1)
            @($Users.Links.Order) | Should -Be @(1..($Count - 1))
            $Directory.ReadPolicyFile($Gpo, 'Machine') | Should -BeNullOrEmpty -Because 'its files are gone'
        }

        It 'Backs up a GPO before deleting it, keeps it in the recycle bin, and creates it again with its links' {
            Remove-PSGPO -Name 'U - Lyon - Printers' -Directory $Directory -BackupPath $Root -WhatIf
            $Directory.FindGpo('U - Lyon - Printers') | Should -Not -BeNullOrEmpty -Because '-WhatIf deletes nothing'

            $Removed = Remove-PSGPO -Name 'U - Lyon - Printers' -Directory $Directory -BackupPath $Root -Confirm:$false
            $Removed.Links | Should -Be @($Users.DistinguishedName, 'CN=Lyon-Site,CN=Sites,CN=Configuration,DC=hardenbox,DC=labo') -Because 'its link to a site goes with it'
            $Directory.FindGpo('U - Lyon - Printers') | Should -BeNullOrEmpty
            $Deleted = @(Get-PSGPOBackup -Path $Root -Deleted -Directory $Directory)
            $Deleted.Count | Should -Be 1
            $Deleted[0].Id | Should -Be $Gpo.Id
            $Deleted[0].Comment | Should -BeLike 'GPO deleted on * by HARDENBOX\bob. It was linked to the sites Lyon-Site: *'
            $Deleted[0].Path | Should -Be $Removed.Backup

            $Restored = $Deleted[0] | Restore-PSGPO -Directory $Directory -RestoreLink -Confirm:$false
            $Restored.CreatedAgain | Should -BeTrue
            $Restored.Problems | Should -BeNullOrEmpty
            $Restored.Id | Should -Not -Be $Gpo.Id -Because 'the domain gives the new GPO its GUID'
            $New = $Directory.FindGpo('U - Lyon - Printers')
            $New.Id | Should -Be $Restored.Id
            $Restored.Linked | Should -Be @($Users.DistinguishedName)
            @($Users.Links | Where-Object { [object]::ReferenceEquals($_.Gpo, $New) }).Count | Should -Be 1
            [Linq.Enumerable]::SequenceEqual([byte[]]$Directory.ReadPolicyFile($New, 'Machine'), [System.IO.File]::ReadAllBytes((Join-Path $Deleted[0].Path 'Files' 'Machine' 'Registry.pol'))) | Should -BeTrue

            # Out of the recycle bin; its history starts with a backup that says where it comes from.
            @(Get-PSGPOBackup -Path $Root -Deleted -Directory $Directory).Count | Should -Be 0
            (Get-PSGPOBackup -Path $Root -Id $New.Id).Comment | Should -BeLike "Created again from the backup of * of the deleted GPO {$($Gpo.Id.ToString().ToUpperInvariant())}."
            Compare-PSGPOBackup -ReferenceBackup $Deleted[0] -DifferenceBackup (Get-PSGPOBackup -Path $Root -Id $New.Id) | Should -BeNullOrEmpty
            { (Get-PSGPOBackup -Path $Root -Id $Gpo.Id) | Restore-PSGPO -Directory $Directory -Confirm:$false } | Should -Throw -ExpectedMessage '*was created again already*'
        }

        It 'Deletes for good a GPO of the recycle bin: every backup of it, renamed or not, its templates too' {
            $null = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Label 'Template'
            $Directory.RenameGpo($Gpo, 'U - Lyon - Old printers')
            $Other = Backup-PSGPO -Directory $Directory -Path $Root -Name 'C - Servers - Windows Update'
            # Its backups are its history while it is in the domain.
            { Remove-PSGPODeletedGpoBackup -Directory $Directory -Path $Root -Id $Gpo.Id } | Should -Throw -ExpectedMessage '*is in hardenbox.labo*'
            $null = Remove-PSGPO -Name $Gpo.DisplayName -Directory $Directory -BackupPath $Root -Confirm:$false
            @(Get-PSGPOBackup -Path $Root -Id $Gpo.Id).Count | Should -Be 2 -Because 'its name changed'
            $Deleted = @(Get-PSGPOBackup -Path $Root -Deleted -Directory $Directory)
            $Deleted.Count | Should -Be 1

            $Deleted | Remove-PSGPOBackup -Directory $Directory -WhatIf
            @(Get-PSGPOBackup -Path $Root -Id $Gpo.Id).Count | Should -Be 2 -Because '-WhatIf deletes nothing'
            $Removed = $Deleted | Remove-PSGPOBackup -Directory $Directory -Confirm:$false
            $Removed.Backups | Should -Be 2
            $Removed.Templates | Should -Be 1
            $Removed.DisplayName | Should -Be 'U - Lyon - Old printers'
            @(Get-PSGPOBackup -Path $Root -Id $Gpo.Id).Count | Should -Be 0
            @(Get-PSGPOBackup -Path $Root -Deleted -Directory $Directory).Count | Should -Be 0
            @(Get-ChildItem -LiteralPath $Root -Directory | Where-Object Name -Like '*Printers*').Count | Should -Be 0 -Because 'its folder is gone'
            @(Get-PSGPOBackup -Path $Root -Id $Other.Id).Count | Should -Be 1 -Because 'the backups of the other GPOs stay'
            { Remove-PSGPODeletedGpoBackup -Directory $Directory -Path $Root -Id $Gpo.Id } | Should -Throw -ExpectedMessage '*No backup of the GPO*'
        }

        It 'Does not link again a deleted GPO whose security filtering was not Authenticated Users' {
            $Gpo.SecurityFiltering = @('HARDENBOX\APPLY_U - Lyon - Printers')
            $null = Remove-PSGPO -Name $Gpo.DisplayName -Directory $Directory -BackupPath $Root -Confirm:$false
            $Restored = Get-PSGPOBackup -Path $Root -Deleted -Directory $Directory | Restore-PSGPO -Directory $Directory -RestoreLink -Confirm:$false
            $Restored.Linked | Should -BeNullOrEmpty
            $Restored.Problems -join ' ' | Should -BeLike '*security filtering is not restored (applied by HARDENBOX\APPLY_U - Lyon - Printers)*not linked again*'
            $Directory.GetLinksOf($Directory.FindGpo($Gpo.DisplayName)).Count | Should -Be 0
        }

        It 'Creates a GPO from a template: the settings of the backup, its own status' {
            $Template = Backup-PSGPO -Directory $Directory -Path $Root -Name $Gpo.DisplayName -Label 'Template'
            @(Get-PSGPOBackup -Path $Root -Template).Count | Should -Be 1
            $New = New-PSGPO -Name 'U - Marseille - Printers' -Template $Template -Status UserOnly -Directory $Directory
            $New.GetStatus() | Should -Be 'Computer configuration settings disabled'
            [Linq.Enumerable]::SequenceEqual([byte[]]$Directory.ReadPolicyFile($New, 'Machine'), [byte[]]$Directory.ReadPolicyFile($Gpo, 'Machine')) | Should -BeTrue
            $New.MachineExtensionNames | Should -Be $Gpo.MachineExtensionNames
            $Directory.GetLinksOf($New).Count | Should -Be 0

            # A template changed since its backup: no GPO created.
            [System.IO.File]::WriteAllBytes((Join-Path $Template.Path 'Files' 'Machine' 'Registry.pol'), [byte[]](1, 2, 3))
            { New-PSGPO -Name 'U - Nantes - Printers' -Template $Template -Directory $Directory } | Should -Throw -ExpectedMessage '*was changed*'
            $Directory.FindGpo('U - Nantes - Printers') | Should -BeNullOrEmpty
        }
    }
}
