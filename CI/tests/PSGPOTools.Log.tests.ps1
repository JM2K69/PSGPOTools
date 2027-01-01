#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The technical log of the console, the log of the system (event log, syslog), and the retention of
# the audit log.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $LogBefore = $env:PSGPOTOOLS_LOG_PATH
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json'
    }
    AfterAll { $env:PSGPOTOOLS_LOG_PATH = $LogBefore }

    Describe 'Technical log of the console' {
        BeforeEach {
            $env:PSGPOTOOLS_LOG_PATH = Join-Path $TestDrive "log-$([guid]::NewGuid())"
            $script:PSGPOLogState.Purged = $false
            $script:Before = $script:PSGPOConfigurationState.Override
            Mock Write-PSGPOSystemLog { }
        }
        AfterEach { $script:PSGPOConfigurationState.Override = $script:Before }

        It 'Keeps what Log.Level says, an entry per line and its details below it, in a file per day' {
            Write-PSGPOLogEntry -Level Information -Source 'smbclient' -Message 'Exit code 1.'
            Test-Path -LiteralPath $env:PSGPOTOOLS_LOG_PATH | Should -BeFalse -Because 'Warning by default: no Information'
            try { throw 'Cannot contact dc1' } catch { $Record = $_ }
            Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message 'The domain cannot be read.' -Detail ([ordered]@{ Server = 'dc1.contoso.com'; Output = "line 1`nline 2" }) -ErrorRecord $Record
            $File = Join-Path $env:PSGPOTOOLS_LOG_PATH "hmad-$([datetime]::UtcNow.ToString('yyyy-MM-dd')).log"
            $Lines = @(Get-Content -LiteralPath $File)
            $Lines[0] | Should -Match '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z ERROR\s+LDAP\s+The domain cannot be read\.$'
            $Lines | Should -Contain '    Server: dc1.contoso.com'
            $Lines | Should -Contain '    Output: line 2'
            $Lines | Should -Contain '    Exception: System.Management.Automation.RuntimeException: Cannot contact dc1'
            Should -Invoke Write-PSGPOSystemLog -Times 1 -Exactly -ParameterFilter { $Level -eq 'Error' -and $EventId -eq 3000 -and $Message -like 'HMAD error (LDAP): The domain cannot be read. - Cannot contact dc1' }

            $script:PSGPOConfigurationState.Override = @{ Log = @{ Level = 'Information' } }
            Write-PSGPOLogEntry -Level Information -Source 'smbclient' -Message 'Exit code 1.'
            @(Get-Content -LiteralPath $File)[-1] | Should -BeLike '*INFORMATION smbclient*Exit code 1.'
            Should -Invoke Write-PSGPOSystemLog -Times 1 -Exactly -Because 'only the errors and the warnings go to the log of the system'
        }

        It 'Deletes the files older than Log.RetentionDays, the first time it writes' {
            $null = New-Item -ItemType Directory -Path $env:PSGPOTOOLS_LOG_PATH
            # hgpm-: a file of the module up to 0.5.2, named HGPM. other-: not one of the module.
            $Old = Join-Path $env:PSGPOTOOLS_LOG_PATH 'hmad-2026-01-01.log'
            $Former = Join-Path $env:PSGPOTOOLS_LOG_PATH 'hgpm-2026-01-02.log'
            $Other = Join-Path $env:PSGPOTOOLS_LOG_PATH 'other-2026-01-01.log'
            $Recent = Join-Path $env:PSGPOTOOLS_LOG_PATH 'hmad-2026-10-01.log'
            foreach ($Item in $Old, $Former, $Other, $Recent) { Set-Content -LiteralPath $Item -Value 'x' }
            foreach ($Item in $Old, $Former, $Other) { (Get-Item $Item).LastWriteTimeUtc = [datetime]::UtcNow.AddDays(-31) }
            (Get-Item $Recent).LastWriteTimeUtc = [datetime]::UtcNow.AddDays(-29)
            Write-PSGPOLogEntry -Level Warning -Source 'SYSVOL' -Message 'Slow.'
            @($Old, $Former, $Other, $Recent | ForEach-Object { Test-Path -LiteralPath $_ }) | Should -Be @($false, $false, $true, $true)
        }

        It 'Keeps a command that fails, with its exit code, its error output and the command' {
            $script:PSGPOConfigurationState.Override = @{ Log = @{ Level = 'Information' } }
            $Pwsh = (Get-Process -Id $PID).Path
            $Result = Invoke-PSGPONativeCommand -FilePath $Pwsh -ArgumentList '-NoProfile', '-Command', '[Console]::Error.WriteLine(''no ticket''); exit 3'
            $Result.ExitCode | Should -Be 3
            $Text = Get-Content -LiteralPath (Join-Path $env:PSGPOTOOLS_LOG_PATH "hmad-$([datetime]::UtcNow.ToString('yyyy-MM-dd')).log") -Raw
            $Text | Should -BeLike "*INFORMATION*Exit code 3.*Command: $([System.IO.Path]::GetFileName($Pwsh)) -NoProfile -Command '*exit 3'*Error: no ticket*"
        }

        It 'Refuses a Log.Level it does not know, and a retention that is not a number' {
            $Base = Import-PowerShellDataFile (Get-PSGPODefaultConfigurationPath)
            "$(@(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Log = @{ Level = 'Debug' } })))" | Should -BeLike '*Log.Level must be Error, Warning, Information or Verbose*'
            "$(@(Test-PSGPOConfiguration -Configuration (Merge-PSGPOConfiguration -Base $Base -Override @{ Audit = @{ RetentionMonths = 'many' } })))" | Should -BeLike '*Audit.RetentionMonths must be a number*'
        }
    }

    Describe 'Log of the system, for a SIEM' {
        It 'Sends each change of the audit log with the event ID of its action, and the entry as JSON' {
            Mock Write-PSGPOSystemLog { }
            Write-PSGPOAuditSystemLog -Entry ([ordered]@{ Action = 'ApproveGpo'; Account = 'CONTOSO\admin'; Computer = 'PC1'; Domain = 'contoso.com'; GpoName = 'T1 - Proxy'; Target = 'CN={1}' })
            Should -Invoke Write-PSGPOSystemLog -Times 1 -Exactly -ParameterFilter {
                $EventId -eq 1011 -and $Level -eq 'Information' -and $Message -like 'HMAD audit: ApproveGpo by CONTOSO\admin from PC1 on contoso.com: T1 - Proxy - CN={1}*"Action":"ApproveGpo"*'
            }
            # Every action has an event ID of its own.
            @($script:PSGPOAuditActionText.Keys | Where-Object { -not $script:PSGPOAuditEventId.ContainsKey($_) }) | Should -BeNullOrEmpty
            @($script:PSGPOAuditEventId.Values | Group-Object | Where-Object Count -GT 1) | Should -BeNullOrEmpty
        }

        It 'Uses logger on Linux, with the priority of the level and the tag hmad' -Skip:$IsWindows {
            $SkipBefore = $env:PSGPOTOOLS_SKIP_SYSTEM_LOG
            try {
                $env:PSGPOTOOLS_SKIP_SYSTEM_LOG = $null
                Mock Get-Command { [pscustomobject]@{ Source = '/usr/bin/logger' } } -ParameterFilter { $Name -eq 'logger' }
                Mock Invoke-PSGPONativeCommand { [pscustomobject]@{ ExitCode = 0; Output = @(); Error = '' } }
                Write-PSGPOSystemLog -Level Warning -EventId 2000 -Message 'HMAD warning (SYSVOL): slow.'
                Should -Invoke Invoke-PSGPONativeCommand -Times 1 -Exactly -ParameterFilter { $FilePath -eq '/usr/bin/logger' -and ($ArgumentList -join ' ') -eq '-t hmad -p user.warning -- [2000] HMAD warning (SYSVOL): slow.' }
                { Register-PSGPOEventSource } | Should -Throw '*syslog/journald*nothing to register*'
            } finally {
                $env:PSGPOTOOLS_SKIP_SYSTEM_LOG = $SkipBefore
            }
        }

        It 'Sends nothing when Log.SystemLog is off' {
            $SkipBefore = $env:PSGPOTOOLS_SKIP_SYSTEM_LOG
            $Before = $script:PSGPOConfigurationState.Override
            try {
                $env:PSGPOTOOLS_SKIP_SYSTEM_LOG = $null
                $script:PSGPOConfigurationState.Override = @{ Log = @{ SystemLog = $false } }
                Mock Invoke-PSGPONativeCommand { }
                Write-PSGPOSystemLog -Level Error -EventId 3000 -Message 'x'
                Should -Invoke Invoke-PSGPONativeCommand -Times 0 -Exactly
            } finally {
                $env:PSGPOTOOLS_SKIP_SYSTEM_LOG = $SkipBefore
                $script:PSGPOConfigurationState.Override = $Before
            }
        }
    }

    Describe 'Retention of the audit log' {
        It 'Archives the months older than the retention in Archive, their folders in it, then deletes their files' {
            $Log = Join-Path $TestDrive "audit-$([guid]::NewGuid())"
            $Now = [datetime]::UtcNow
            $Month = { param([int]$Ago) $Now.AddMonths(-$Ago).ToString('yyyy-MM') }
            $Files = [ordered]@{
                "Tier1\contoso.com-$(& $Month 0)-CONTOSO_tiers1-PC1.jsonl" = 'kept: this month'
                "Tier1\contoso.com-$(& $Month 12)-CONTOSO_tiers1-PC1.jsonl" = 'kept: the 13th month'
                "Tier1\contoso.com-$(& $Month 13)-CONTOSO_tiers1-PC1.jsonl" = 'archived'
                "Tier0\contoso.com-$(& $Month 13)-CONTOSO_admin-PC2-imported.jsonl" = 'archived'
                "contoso.com-$(& $Month 20).jsonl" = 'archived: the log of an account'
            }
            foreach ($Name in $Files.Keys) {
                $Full = [System.IO.Path]::Combine([string[]](@($Log) + @($Name -split '\\')))
                $null = New-Item -ItemType Directory -Path ([System.IO.Path]::GetDirectoryName($Full)) -Force
                Set-Content -LiteralPath $Full -Value $Files[$Name]
            }
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }

            $Result = @(Invoke-PSGPOAuditRetention -Path $Log -RetentionMonths 13 -Directory $Directory -Confirm:$false)
            @($Result.Month) | Should -Be @((& $Month 20), (& $Month 13))
            ($Result | Where-Object Month -EQ (& $Month 13)).Files | Should -Be 2
            $Zip = Join-Path $Log 'Archive' "audit-$(& $Month 13).zip"
            $Archive = [System.IO.Compression.ZipFile]::OpenRead($Zip)
            try { @($Archive.Entries.FullName | Sort-Object) | Should -Be @("Tier0/contoso.com-$(& $Month 13)-CONTOSO_admin-PC2-imported.jsonl", "Tier1/contoso.com-$(& $Month 13)-CONTOSO_tiers1-PC1.jsonl") } finally { $Archive.Dispose() }
            @(Get-ChildItem -LiteralPath $Log -Recurse -File -Filter '*.jsonl' | ForEach-Object Name | Sort-Object) |
                Should -Be @("contoso.com-$(& $Month 12)-CONTOSO_tiers1-PC1.jsonl", "contoso.com-$(& $Month 0)-CONTOSO_tiers1-PC1.jsonl")
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'PurgeAuditLog' -and $Details.Files -eq 3 }

            # Written since in a month archived: added to its archive.
            Set-Content -LiteralPath (Join-Path $Log 'Tier1' "contoso.com-$(& $Month 13)-CONTOSO_tiers2-PC3.jsonl") -Value 'late'
            $Again = @(Invoke-PSGPOAuditRetention -Path $Log -RetentionMonths 13 -Directory $Directory -Confirm:$false)
            $Again.Files | Should -Be 1
            $Archive = [System.IO.Compression.ZipFile]::OpenRead($Zip)
            try { @($Archive.Entries).Count | Should -Be 3 } finally { $Archive.Dispose() }
        }

        It 'Archives the files of OADUC apart, in its own archives, on a log both share' {
            $Log = Join-Path $TestDrive "audit-$([guid]::NewGuid())"
            $Old = [datetime]::UtcNow.AddMonths(-14).ToString('yyyy-MM')
            $Files = [ordered]@{
                "Tier1\contoso.com-$Old-CONTOSO_tiers1-PC1.jsonl" = '{"Seq":1,"PrevHash":"","Format":"PSGPOTools.Audit/1"}'
                "Tier1\contoso.com-$Old-CONTOSO_tiers1-PC1-oaduc.jsonl" = '{"Seq":1,"PrevHash":"","Format":"OADUC.Audit/1"}'
                "Tier0\contoso.com-$Old-CONTOSO_admin-PC2-oaduc-imported.jsonl" = ''
                "Tier1\contoso.com-$([datetime]::UtcNow.ToString('yyyy-MM'))-CONTOSO_tiers1-PC1-oaduc.jsonl" = '{"Seq":1,"PrevHash":"","Format":"OADUC.Audit/1"}'
                "Tier1\contoso.com-$Old-CONTOSO_tiers1-PC1-other.jsonl" = '{"Format":"Other.Audit/1"}'
            }
            foreach ($Name in $Files.Keys) {
                $Full = [System.IO.Path]::Combine([string[]](@($Log) + @($Name -split '\\')))
                $null = New-Item -ItemType Directory -Path ([System.IO.Path]::GetDirectoryName($Full)) -Force
                Set-Content -LiteralPath $Full -Value $Files[$Name]
            }
            # The archive OADUC made of this month: what it holds stays in it.
            $null = New-Item -ItemType Directory -Path (Join-Path $Log 'Archive') -Force
            $OaducZip = Join-Path $Log 'Archive' "audit-oaduc-$Old.zip"
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.ZipFile
            $Archive = [System.IO.Compression.ZipFile]::Open($OaducZip, [System.IO.Compression.ZipArchiveMode]::Create)
            try { $null = $Archive.CreateEntry('Tier2/archived-by-oaduc.jsonl') } finally { $Archive.Dispose() }
            Mock Write-PSGPOAuditEntry { }
            $Directory = Import-PSGPODirectory -Path $SamplePath
            @(Invoke-PSGPOAuditRetention -Path $Log -RetentionMonths 13 -Directory $Directory -WhatIf) | Should -BeNullOrEmpty
            @(Get-ChildItem -LiteralPath $Log -Recurse -File -Filter '*.jsonl').Count | Should -Be 5

            $Result = @(Invoke-PSGPOAuditRetention -Path $Log -RetentionMonths 13 -Directory $Directory -Confirm:$false)
            @($Result | ForEach-Object { "$($_.Module) $($_.Month) $($_.Files) $(Split-Path -Leaf $_.Archive)" }) | Should -Be @("HGPM $Old 1 audit-$Old.zip", "OADUC $Old 2 audit-oaduc-$Old.zip")
            @(Get-ChildItem -LiteralPath $Log -Recurse -File -Filter '*.jsonl' | ForEach-Object Name | Sort-Object) |
                Should -Be @("contoso.com-$Old-CONTOSO_tiers1-PC1-other.jsonl", "contoso.com-$([datetime]::UtcNow.ToString('yyyy-MM'))-CONTOSO_tiers1-PC1-oaduc.jsonl") -Because 'a file of neither is left, and the months kept'
            $Archive = [System.IO.Compression.ZipFile]::OpenRead($OaducZip)
            try { @($Archive.Entries.FullName | Sort-Object) | Should -Be @("Tier0/contoso.com-$Old-CONTOSO_admin-PC2-oaduc-imported.jsonl", "Tier1/contoso.com-$Old-CONTOSO_tiers1-PC1-oaduc.jsonl", 'Tier2/archived-by-oaduc.jsonl') } finally { $Archive.Dispose() }
            Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'PurgeAuditLog' -and $Details.Files -eq 3 -and @($Details.Months).Count -eq 1 }
        }

        It 'Archives the files of OADUC in its own folder when its log is another one, and says when it cannot' {
            $Old = [datetime]::UtcNow.AddMonths(-14).ToString('yyyy-MM')
            $Root = Join-Path $TestDrive "both-$([guid]::NewGuid())"
            $Own = Join-Path $Root 'oaduc'
            foreach ($Name in 'hgpm', 'oaduc') { $null = New-Item -ItemType Directory -Path (Join-Path $Root $Name) }
            $Entry = '{"Seq":1,"PrevHash":"","Format":"%.Audit/1"}'
            Set-Content -LiteralPath (Join-Path $Root 'hgpm' "contoso.com-$Old.jsonl") -Value $Entry.Replace('%', 'PSGPOTools')
            Set-Content -LiteralPath (Join-Path $Own "contoso.com-$Old.jsonl") -Value $Entry.Replace('%', 'OADUC')
            Set-Content -LiteralPath (Join-Path $Own "contoso.com-$Old-CONTOSO_x-PC1.jsonl") -Value $Entry.Replace('%', 'PSGPOTools')
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes("@{ Audit = @{ Path = '$(Join-Path $Root 'hgpm')' }; Oaduc = @{ AuditPath = '$Own' } }"))
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            try {
                Mock Write-PSGPOAuditEntry { }
                $Result = @(Invoke-PSGPOAuditRetention -Directory $Directory -Confirm:$false)
                @($Result.Archive) | Should -Be @((Join-Path $Root 'hgpm' 'Archive' "audit-$Old.zip"), (Join-Path $Own 'Archive' "audit-oaduc-$Old.zip"))
                @(Get-ChildItem -LiteralPath $Own -File -Filter '*.jsonl').Name | Should -Be @("contoso.com-$Old-CONTOSO_x-PC1.jsonl") -Because 'only the files of OADUC, in its folder'
                Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'PurgeAuditLog' -and $Target -eq $Own }

                # An archive that is damaged: nothing deleted, an error, and the log of HMAD archived.
                Set-Content -LiteralPath (Join-Path $Root 'hgpm' "contoso.com-$Old.jsonl") -Value $Entry.Replace('%', 'PSGPOTools')
                Set-Content -LiteralPath (Join-Path $Own "contoso.com-$Old.jsonl") -Value $Entry.Replace('%', 'OADUC')
                Set-Content -LiteralPath (Join-Path $Own 'Archive' "audit-oaduc-$Old.zip") -Value 'not an archive'
                $Result = @(Invoke-PSGPOAuditRetention -Directory $Directory -Confirm:$false -ErrorVariable Failure -ErrorAction SilentlyContinue)
                $Result.Module | Should -Be @('HGPM')
                "$($Failure[-1])" | Should -BeLike "The audit log of OADUC in $Own is not archived:*"
                Test-Path -LiteralPath (Join-Path $Own "contoso.com-$Old.jsonl") | Should -BeTrue
            } finally {
                Use-PSGPODomainConfiguration -Directory $null
            }
        }

        It 'Archives the files of a share read with smbclient, those of HMAD and those of OADUC (Linux)' -Skip:$IsWindows {
            $Old = [datetime]::UtcNow.AddMonths(-14).ToString('yyyy-MM')
            # The share: a folder that a stand-in for smbclient reads and writes.
            $Remote = Join-Path $TestDrive "share-$([guid]::NewGuid())"
            $null = New-Item -ItemType Directory -Path (Join-Path $Remote 'Tier1')
            Set-Content -LiteralPath (Join-Path $Remote 'Tier1' "contoso.com-$Old-CONTOSO_tiers1-PC1.jsonl") -Value '{"Seq":1,"PrevHash":"","Format":"PSGPOTools.Audit/1"}'
            Set-Content -LiteralPath (Join-Path $Remote 'Tier1' "contoso.com-$Old-CONTOSO_tiers1-PC1-oaduc.jsonl") -Value '{"Seq":1,"PrevHash":"","Format":"OADUC.Audit/1"}'
            Mock Write-PSGPOAuditEntry { }
            Mock Invoke-PSGPOSmbClient {
                $Local = { param($Name) Join-Path $Remote ($Name -replace '\\', '/') }
                switch -Regex ($Command) {
                    'lcd "([^"]+)"; mget' { Copy-Item -Path (Join-Path $Remote '*') -Destination $Matches[1] -Recurse; break }
                    '^get "([^"]+)" "([^"]+)"' { if (Test-Path -LiteralPath (& $Local $Matches[1])) { Copy-Item -LiteralPath (& $Local $Matches[1]) -Destination $Matches[2] }; break }
                    '^mkdir "([^"]+)"' { $null = New-Item -ItemType Directory -Path (& $Local $Matches[1]) -Force; break }
                    '^put "([^"]+)" "([^"]+)"' { Copy-Item -LiteralPath $Matches[1] -Destination (& $Local $Matches[2]); break }
                    '^del "([^"]+)"' { Remove-Item -LiteralPath (& $Local $Matches[1]); break }
                    default { throw "not expected: $Command" }
                }
            }
            $Directory = Import-PSGPODirectory -Path $SamplePath
            foreach ($Path in '\\files.contoso.com\gpo-audit', '//files.contoso.com/gpo-audit') {
                @(Invoke-PSGPOAuditRetention -Path $Path -RetentionMonths 13 -Directory $Directory -WhatIf) | Should -BeNullOrEmpty
            }
            @(Get-ChildItem -LiteralPath $Remote -Recurse -File).Count | Should -Be 2 -Because '-WhatIf writes nothing'

            $Result = @(Invoke-PSGPOAuditRetention -Path '\\files.contoso.com\gpo-audit' -RetentionMonths 13 -Directory $Directory -Confirm:$false)
            @($Result | ForEach-Object { "$($_.Module) $($_.Files) $($_.Archive)" }) | Should -Be @("HGPM 1 \\files.contoso.com\gpo-audit\Archive\audit-$Old.zip", "OADUC 1 \\files.contoso.com\gpo-audit\Archive\audit-oaduc-$Old.zip")
            @(Get-ChildItem -LiteralPath $Remote -Recurse -File).Name | Should -Be @("audit-$Old.zip", "audit-oaduc-$Old.zip")
        }

        It 'Knows what wrote a file by its first line, else by its name' {
            $Folder = Join-Path $TestDrive "own-$([guid]::NewGuid())"
            $null = New-Item -ItemType Directory -Path $Folder
            $Case = {
                param([string]$Name, [string]$Content)
                $Path = Join-Path $Folder $Name
                [System.IO.File]::WriteAllText($Path, $Content)
                Get-PSGPOAuditFileModule -File (Get-Item -LiteralPath $Path)
            }
            & $Case 'a.jsonl' "`n{`"Seq`":1,`"Format`":`"PSGPOTools.Audit/1`"}`n" | Should -Be 'HGPM' -Because 'its first line is an entry of HMAD'
            & $Case 'b.jsonl' '{"Seq":1,"Format":"OADUC.Audit/1"}' | Should -Be 'OADUC' -Because 'the first line wins over the name'
            & $Case 'e-oaduc.jsonl' '{"Seq":1,"Format":"Other.Audit/1"}' | Should -Be '' -Because 'a format of neither'
            & $Case 'c-2026-10-CONTOSO_x-PC1.jsonl' 'not an entry' | Should -Be 'HGPM' -Because 'without a format, the name says it'
            & $Case 'd-2026-10-CONTOSO_x-PC1-oaduc-imported.jsonl' '' | Should -Be 'OADUC'
        }

        It 'Keeps everything with a retention of 0' {
            $Log = Join-Path $TestDrive "audit-$([guid]::NewGuid())"
            $null = New-Item -ItemType Directory -Path $Log
            Set-Content -LiteralPath (Join-Path $Log 'contoso.com-2001-01.jsonl') -Value 'old'
            @(Invoke-PSGPOAuditRetention -Path $Log -RetentionMonths 0 -Directory (Import-PSGPODirectory -Path $SamplePath) -Confirm:$false) | Should -BeNullOrEmpty
            Test-Path -LiteralPath (Join-Path $Log 'contoso.com-2001-01.jsonl') | Should -BeTrue
        }
    }
}
