#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Where the ADMX files come from: the languages of a PolicyDefinitions folder (the names of its
# folders of .adml files), the language to load, the folders found on this computer and the
# settings remembered between sessions.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    BeforeAll {
        # A PolicyDefinitions folder with the given language folders (and a folder that is not one).
        function New-PolicyDefinitions {
            param([string]$Name, [string[]]$Culture)
            $Path = Join-Path $TestDrive $Name
            $null = New-Item -ItemType Directory -Path $Path -Force
            Set-Content -LiteralPath (Join-Path $Path 'test.admx') -Value '<policyDefinitions/>'
            foreach ($Folder in $Culture) {
                $null = New-Item -ItemType Directory -Path (Join-Path $Path $Folder) -Force
                Set-Content -LiteralPath (Join-Path $Path $Folder 'test.adml') -Value '<policyDefinitionResources/>'
            }
            # Not a language: no .adml file, or not a culture name.
            $null = New-Item -ItemType Directory -Path (Join-Path $Path 'de-DE') -Force
            $null = New-Item -ItemType Directory -Path (Join-Path $Path 'Templates and more') -Force
            Set-Content -LiteralPath (Join-Path $Path 'Templates and more' 'x.adml') -Value ''
            $Path
        }
        $SettingsBefore = $env:PSGPOTOOLS_SETTINGS_PATH
    }
    AfterAll { $env:PSGPOTOOLS_SETTINGS_PATH = $SettingsBefore }

    Describe 'ADMX files of the console at start' {
        BeforeEach {
            $env:PSGPOTOOLS_SETTINGS_PATH = Join-Path $TestDrive "settings-$([guid]::NewGuid()).json"
            Mock Get-PSGPOAdmxCentralStore { }
        }

        It 'Takes the folder chosen last in its language when there is no central store' {
            $Path = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'Chosen' 'en-US', 'fr-FR'))
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Path; UICulture = 'fr-FR' }
            $Source = Get-PSGPOAdmxStartSource
            $Source.Path | Should -Be $Path
            $Source.UICulture | Should -Be 'fr-FR'
        }

        It 'Takes the central store of the domain before the folder chosen last, as GPMC' {
            $Path = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'ChosenBeforeStore' 'en-US', 'fr-FR'))
            $Store = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'StoreFirst' 'en-US', 'fr-FR'))
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Path; UICulture = 'fr-FR' }
            Mock Get-PSGPOAdmxCentralStore { $Store } -ParameterFilter { $DomainName -eq 'hardenbox.labo' -and $Server -eq 'dc.hardenbox.labo' }
            $Source = Get-PSGPOAdmxStartSource -DomainName 'hardenbox.labo' -Server 'dc.hardenbox.labo'
            $Source.Path | Should -Be $Store
            $Source.UICulture | Should -Be 'fr-FR' -Because 'the language chosen last, which the store has'
        }

        It 'Takes en-US when the language found by its folder has no .adml' {
            $Path = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'EmptyLanguage' 'en-US'))
            $null = New-Item -ItemType Directory -Path (Join-Path $Path 'fr-FR') -Force
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Path; UICulture = 'fr-FR' }
            (Get-PSGPOAdmxStartSource).UICulture | Should -Be 'en-US'
        }

        It 'Takes the folder chosen while no store was reached after the central store, as a fallback' {
            $Fallback = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'Fallback' 'en-US'))
            Set-PSGPOUserSetting -Values @{ AdmxFallback = $Fallback; UICulture = 'en-US' }
            (Get-PSGPOAdmxStartSource).Path | Should -Be $Fallback
            # The store reached again: the store.
            $Store = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'StoreBack' 'en-US'))
            Mock Get-PSGPOAdmxCentralStore { $Store }
            (Get-PSGPOAdmxStartSource).Path | Should -Be $Store
        }

        It 'Gives why the central store could not be read through SMB' {
            $Problem = @{ DomainName = 'hbox.lab'; Server = 'dc01.hbox.lab'; Reason = 'There is no valid Kerberos ticket in this session.' }
            Mock Get-PSGPOAdmxCentralStore { $script:PSGPOAdmxStoreProblem = $Problem }
            (Get-PSGPOAdmxStartSource -DomainName 'hbox.lab' -Server 'dc01.hbox.lab').StoreProblem.Server | Should -Be 'dc01.hbox.lab'
            Mock Get-PSGPOAdmxCentralStore { }
            (Get-PSGPOAdmxStartSource -DomainName 'hbox.lab' -Server 'dc01.hbox.lab').StoreProblem | Should -BeNullOrEmpty -Because 'the problem of a former search is not kept'
        }

        It 'Gives no folder, and the central stores found, when the last load failed' {
            $Store = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'FailedStore' 'en-US'))
            Mock Get-PSGPOAdmxCentralStore { $Store } -ParameterFilter { $DomainName -eq 'hardenbox.labo' }
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Store; UICulture = 'en-US'; AdmxFailed = $true }
            $Source = Get-PSGPOAdmxStartSource -DomainName 'hardenbox.labo'
            $Source.Path | Should -BeNullOrEmpty
            @($Source.CentralStore) | Should -Be @($Store)
        }
    }

    Describe 'Central store of the domain shown' {
        It 'Is looked for through the domain controller read, then the domain' -Skip:(-not $IsWindows) {
            Mock Select-PSGPOAdmxFolder { $Path }
            @(Get-PSGPOAdmxCentralStore -DomainName 'hardenbox.labo' -Server 'dc.hardenbox.labo') |
                Should -Be @('\\dc.hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions', '\\hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions')
        }

        It 'Is found in the SYSVOL share mounted (Linux), the domain controller read first, then the SYSVOL of the disk' -Skip:$IsWindows {
            Mock Select-PSGPOAdmxFolder { $Path }
            $Mounts = @(
                '//dc2.hardenbox.labo/SYSVOL /mnt/dc2-sysvol cifs rw,sec=krb5,multiuser 0 0'
                '//dc.hardenbox.labo/sysvol /mnt/sysvol cifs rw,sec=krb5,multiuser 0 0'
                '//dc.hardenbox.labo/gpo-backups /mnt/gpo-backups cifs rw,sec=krb5 0 0'
                '/dev/sda1 / ext4 rw 0 0'
            )
            @(Get-PSGPOAdmxCentralStore -DomainName 'hardenbox.labo' -Server 'dc.hardenbox.labo' -Mounts $Mounts -SambaSysvol (Join-Path $TestDrive 'no-sysvol')) |
                Should -Be @('/mnt/sysvol/hardenbox.labo/Policies/PolicyDefinitions', '/mnt/dc2-sysvol/hardenbox.labo/Policies/PolicyDefinitions')
        }

        It 'Takes the path below a part of SYSVOL mounted, a space, and a share mounted by /etc/fstab' {
            @(Get-PSGPOSysvolMountStore -DomainName 'hardenbox.labo' -Mounts '//dc/sysvol/hardenbox.labo /mnt/hardenbox\040sysvol cifs rw 0 0') |
                Should -Be @([System.IO.Path]::Combine('/mnt/hardenbox sysvol', 'Policies', 'PolicyDefinitions'))
            @(Get-PSGPOSysvolMountStore -DomainName 'hardenbox.labo' -Mounts '//dc/sysvol/hardenbox.labo/Policies/PolicyDefinitions /mnt/store cifs rw 0 0') | Should -Be @('/mnt/store')
            @(Get-PSGPOSysvolMountStore -DomainName 'hardenbox.labo' -Mounts '//dc/sysvol/other.labo /mnt/other cifs rw 0 0') | Should -BeNullOrEmpty -Because 'the SYSVOL of another domain'
            @(Get-PSGPOSysvolMountStore -DomainName 'hardenbox.labo' -Mounts '//dc.hardenbox.labo/sysvol /mnt/sysvol cifs sec=krb5,multiuser,x-systemd.automount 0 0') |
                Should -Be @([System.IO.Path]::Combine('/mnt/sysvol', 'hardenbox.labo', 'Policies', 'PolicyDefinitions'))
        }

        It 'Lists the domains of a SYSVOL mounted at its root when no domain is given' {
            $Root = Join-Path $TestDrive 'mounted-sysvol'
            $null = New-Item -ItemType Directory -Path (Join-Path $Root 'hardenbox.labo'), (Join-Path $Root 'child.hardenbox.labo') -Force
            @(Get-PSGPOSysvolMountStore -Mounts "//dc/sysvol $Root cifs rw 0 0" | Sort-Object) |
                Should -Be @([System.IO.Path]::Combine($Root, 'child.hardenbox.labo', 'Policies', 'PolicyDefinitions'), [System.IO.Path]::Combine($Root, 'hardenbox.labo', 'Policies', 'PolicyDefinitions'))
        }

        It 'Tells a central store from a copy of the ADMX files' {
            Test-PSGPOAdmxCentralStorePath -Path '\\dc.hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions' | Should -BeTrue
            Test-PSGPOAdmxCentralStorePath -Path '/mnt/sysvol/hardenbox.labo/Policies/PolicyDefinitions/' | Should -BeTrue
            Test-PSGPOAdmxCentralStorePath -Path '/var/lib/samba/sysvol/hardenbox.labo/Policies/PolicyDefinitions' | Should -BeTrue
            Test-PSGPOAdmxCentralStorePath -Path 'C:\Windows\PolicyDefinitions' | Should -BeFalse
            Test-PSGPOAdmxCentralStorePath -Path '/home/admin/.local/share/PSGPOTools/PolicyDefinitions' | Should -BeFalse
        }
    }

    Describe 'Central store read through SMB' {
        BeforeAll {
            $CacheBefore = $env:PSGPOTOOLS_CACHE_PATH
            $StoreFolder = 'hbox.lab\Policies\PolicyDefinitions'
            # An item as smbclient lists it: name, attributes, size, date (asctime).
            function Get-SmbLine {
                param([string]$Name, [string]$Attributes, [long]$Size, [datetime]$Date)
                $text = $Date.ToString('ddd MMM ', [cultureinfo]::InvariantCulture) + "$($Date.Day)".PadLeft(2) + $Date.ToString(' HH:mm:ss yyyy', [cultureinfo]::InvariantCulture)
                '  {0,-30}{1,7} {2,8}  {3}' -f $Name, $Attributes, $Size, $text
            }
            # What "recurse ON; ls <folder>\*" writes for a folder of the test drive.
            function Get-SmbListing {
                param([string]$Path)
                $lines = [System.Collections.Generic.List[string]]::new()
                $queue = [System.Collections.Generic.Queue[string]]::new()
                $queue.Enqueue('')
                while ($queue.Count) {
                    $relative = $queue.Dequeue()
                    $local = if ($relative) { Join-Path $Path $relative.Replace('\', [System.IO.Path]::DirectorySeparatorChar) } else { $Path }
                    if ($relative) { $lines.Add(''); $lines.Add("\$StoreFolder\$relative") }
                    $lines.Add((Get-SmbLine '.' 'D' 0 ([datetime]::Now)))
                    $lines.Add((Get-SmbLine '..' 'D' 0 ([datetime]::Now)))
                    foreach ($item in @(Get-ChildItem -LiteralPath $local | Sort-Object Name)) {
                        if ($item.PSIsContainer) {
                            $lines.Add((Get-SmbLine $item.Name 'D' 0 $item.LastWriteTime))
                            $queue.Enqueue($(if ($relative) { "$relative\$($item.Name)" } else { $item.Name }))
                        } else {
                            $lines.Add((Get-SmbLine $item.Name 'A' $item.Length $item.LastWriteTime))
                        }
                    }
                }
                $lines.Add('')
                $lines.Add("`t`t48450092 blocks of size 1024. 31212088 blocks available")
                , $lines.ToArray()
            }
        }
        AfterAll { $env:PSGPOTOOLS_CACHE_PATH = $CacheBefore }
        BeforeEach {
            $env:PSGPOTOOLS_CACHE_PATH = Join-Path $TestDrive "cache-$([guid]::NewGuid())"
            # The store on the domain controller: a PolicyDefinitions folder of the test drive.
            $Smb = @{ Store = (New-PolicyDefinitions "smb-$([guid]::NewGuid())" 'en-US', 'fr-FR'); Commands = [System.Collections.Generic.List[string]]::new(); Fail = $false }
            $CopyRoot = Join-Path $env:PSGPOTOOLS_CACHE_PATH 'CentralStore' 'hbox.lab'
            Mock Assert-PSGPOKerberosTicket { }
            Mock Write-PSGPOLogEntry { }
            # smbclient: the listing of the store ($null when it is not there, as -AllowMissing),
            # and the files it gets.
            Mock Invoke-PSGPOSmbClient {
                $Smb.Commands.Add($Command)
                if ($Command -like 'recurse ON; ls *') {
                    if (-not (Test-Path -LiteralPath $Smb.Store)) { return $null }
                    return , (Get-SmbListing -Path $Smb.Store)
                }
                if ($Smb.Fail) { throw 'smbclient //dc01.hbox.lab/SYSVOL failed: NT_STATUS_ACCESS_DENIED' }
                foreach ($get in [regex]::Matches($Command, 'get "([^"]+)" "([^"]+)"')) {
                    $relative = $get.Groups[1].Value.Substring($StoreFolder.Length + 1)
                    Copy-Item -LiteralPath (Join-Path $Smb.Store $relative.Replace('\', [System.IO.Path]::DirectorySeparatorChar)) -Destination $get.Groups[2].Value
                }
                , @()
            }
        }

        It 'Reads the files and folders of a recursive listing of smbclient' {
            $Lines = @(
                '  .                                   D        0  Mon Nov  2 10:00:00 2026'
                '  ..                                  D        0  Mon Nov  2 10:00:00 2026'
                '  windows.admx                        A    12345  Mon Nov  2 10:00:00 2026'
                '  en-US                               D        0  Mon Nov  2 10:00:00 2026'
                ''
                '\hbox.lab\Policies\PolicyDefinitions\en-US'
                '  .                                   D        0  Mon Nov  2 10:00:00 2026'
                '  windows.adml                        A      678  Tue Nov 10 09:05:01 2026'
                ''
                '\HBOX.LAB\Policies\PolicyDefinitions\Templates and more\'
                '  a name with spaces.adml             N        5  Tue Nov 10 09:05:01 2026'
                '  a.very.long.name.of.an.administrative.template.admx      A   999999  Tue Nov 10 09:05:01 2026'
                ''
                "`t`t48450092 blocks of size 1024. 31212088 blocks available"
            )
            $Items = @(ConvertFrom-PSGPOSmbListing -Line $Lines -Folder 'hbox.lab\Policies\PolicyDefinitions')
            $Items.Path | Should -Be @('windows.admx', 'en-US', 'en-US\windows.adml', 'Templates and more\a name with spaces.adml', 'Templates and more\a.very.long.name.of.an.administrative.template.admx')
            @($Items | Where-Object IsDirectory).Path | Should -Be @('en-US')
            $Items[2].Size | Should -Be 678
            $Items[2].Date | Should -Be 'Tue Nov 10 09:05:01 2026'
            $Items[4].Size | Should -Be 999999
            @(ConvertFrom-PSGPOSmbListing -Line $null -Folder 'hbox.lab\Policies\PolicyDefinitions') | Should -BeNullOrEmpty
        }

        It 'Copies the central store into the cache, then only the files changed, and deletes the files gone' {
            $Copy = Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab'
            $Copy | Should -Be (Join-Path $CopyRoot 'Policies' 'PolicyDefinitions')
            Test-PSGPOAdmxCentralStorePath -Path $Copy | Should -BeTrue -Because 'the console shows the copy as the central store'
            Get-Content -LiteralPath (Join-Path $Copy 'en-US' 'test.adml') -Raw | Should -Be (Get-Content -LiteralPath (Join-Path $Smb.Store 'en-US' 'test.adml') -Raw)
            Join-Path $Copy 'Templates and more' 'x.adml' | Should -Exist
            Join-Path $Copy 'fr-FR' 'test.adml' | Should -Exist
            @($Smb.Commands | Where-Object { $_ -like '*get "*' }).Count | Should -Be 1 -Because 'one smbclient copies the files'
            (Get-PSGPOAdmxStoreCopyPath -DomainName 'HBOX.LAB').Root | Should -Be $CopyRoot -Because 'the folder of a domain is its name in lower case'

            # Nothing changed: listed, nothing copied.
            $Smb.Commands.Clear()
            Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab' | Should -Be $Copy
            @($Smb.Commands) | Should -HaveCount 1

            # A file changed, one added, one gone.
            Set-Content -LiteralPath (Join-Path $Smb.Store 'en-US' 'test.adml') -Value '<policyDefinitionResources revision="2.0"/>'
            Set-Content -LiteralPath (Join-Path $Smb.Store 'new.admx') -Value '<policyDefinitions/>'
            Remove-Item -LiteralPath (Join-Path $Smb.Store 'fr-FR') -Recurse
            $Smb.Commands.Clear()
            $null = Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab'
            @([regex]::Matches(($Smb.Commands -join "`n"), 'get "([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object) |
                Should -Be @("$StoreFolder\en-US\test.adml", "$StoreFolder\new.admx")
            Get-Content -LiteralPath (Join-Path $Copy 'en-US' 'test.adml') -Raw | Should -BeLike '*revision="2.0"*'
            Join-Path $Copy 'new.admx' | Should -Exist
            Join-Path $Copy 'fr-FR' | Should -Not -Exist -Because 'a folder left empty goes too'
            @(Get-ChildItem -LiteralPath $CopyRoot -Directory -Force -Filter '.copy-*') | Should -BeNullOrEmpty
        }

        It 'Deletes the copy when the domain has no central store any more' {
            $null = Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab'
            Remove-Item -LiteralPath $Smb.Store -Recurse
            Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab' | Should -BeNullOrEmpty
            $CopyRoot | Should -Not -Exist
        }

        It 'Leaves the copy as it was when the store cannot be copied, and copies it the next time' {
            $Copy = Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab'
            Set-Content -LiteralPath (Join-Path $Smb.Store 'en-US' 'test.adml') -Value 'changed, and longer than before'
            $Smb.Fail = $true
            { Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab' } | Should -Throw '*NT_STATUS_ACCESS_DENIED*'
            Get-Content -LiteralPath (Join-Path $Copy 'en-US' 'test.adml') -Raw | Should -BeLike '<policyDefinitionResources/>*'
            @(Get-ChildItem -LiteralPath $CopyRoot -Directory -Force -Filter '.copy-*') | Should -BeNullOrEmpty
            $Smb.Fail = $false
            $null = Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab'
            Get-Content -LiteralPath (Join-Path $Copy 'en-US' 'test.adml') -Raw | Should -BeLike 'changed*'
        }

        It 'Reads nothing without a Kerberos ticket, and says what to do' {
            Mock Assert-PSGPOKerberosTicket { throw 'expired' }
            { Sync-PSGPOAdmxStoreCopy -DomainName 'hbox.lab' -Server 'dc01.hbox.lab' } | Should -Throw 'There is no valid Kerberos ticket in this session.'
            Should -Invoke Invoke-PSGPOSmbClient -Times 0 -Exactly
            $Problem = @{ DomainName = 'hbox.lab'; Server = 'dc01.hbox.lab'; Reason = 'There is no valid Kerberos ticket in this session.' }
            Format-PSGPOAdmxStoreProblem -Problem $Problem -English |
                Should -Be 'The central store of hbox.lab cannot be read through SMB from dc01.hbox.lab: There is no valid Kerberos ticket in this session. Linux reads it with smbclient and the Kerberos ticket of the session (kinit), or in SYSVOL mounted (New-PSGPOShareMount.sh //dc01.hbox.lab/sysvol --fstab, as root).'
            { Get-PSGPOAdmxStoreCopyPath -DomainName '../etc' } | Should -Throw '*not the DNS name of a domain*'
        }

        It 'Is how Linux reads the central store when SYSVOL is neither mounted nor readable, and says why it cannot' -Skip:$IsWindows {
            $NoSysvol = Join-Path $TestDrive 'no-sysvol'
            $Read = @{ DomainName = 'hbox.lab'; Mounts = @(); SambaSysvol = $NoSysvol }
            $Found = @(Get-PSGPOAdmxCentralStore @Read -Server 'dc01.hbox.lab')
            $Found | Should -Be @([System.IO.Path]::GetFullPath((Join-Path $CopyRoot 'Policies' 'PolicyDefinitions')))
            $script:PSGPOAdmxStoreProblem | Should -BeNullOrEmpty

            # The store out of reach: the copy made last, and why.
            Mock Invoke-PSGPOSmbClient { throw 'smbclient //dc01.hbox.lab/SYSVOL failed: NT_STATUS_ACCESS_DENIED' }
            @(Get-PSGPOAdmxCentralStore @Read -Server 'dc01.hbox.lab') | Should -Be $Found
            $script:PSGPOAdmxStoreProblem.Server | Should -Be 'dc01.hbox.lab'
            $script:PSGPOAdmxStoreProblem.Reason | Should -BeLike '*NT_STATUS_ACCESS_DENIED*'
            Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Level -eq 'Warning' -and $Message -like '*cannot be read through SMB from dc01.hbox.lab*' }

            # Without the domain controller (Initialize-PSGPOAdmx): the copy made last, nothing read.
            Mock Sync-PSGPOAdmxStoreCopy { }
            @(Get-PSGPOAdmxCentralStore @Read) | Should -Be $Found
            Should -Invoke Sync-PSGPOAdmxStoreCopy -Times 0 -Exactly
            $script:PSGPOAdmxStoreProblem | Should -BeNullOrEmpty

            # A domain without central store: nothing.
            Remove-Item -LiteralPath $CopyRoot -Recurse
            @(Get-PSGPOAdmxCentralStore @Read -Server 'dc01.hbox.lab') | Should -BeNullOrEmpty
        }
    }

    Describe 'Languages of a PolicyDefinitions folder' {
        It 'Are the names of the folders holding .adml files' {
            $Path = New-PolicyDefinitions 'Languages' 'en-US', 'fr-FR'
            @(Get-PSGPOAdmxCulture -Path $Path) | Should -Be @('en-US', 'fr-FR')
            @(Get-PSGPOAdmxCulture -Path (Join-Path $TestDrive 'Missing')) | Should -BeNullOrEmpty
        }

        It 'Detects <Expected> for a session in "<Current>" with <Available>' -ForEach @(
            @{ Current = 'fr-FR'; Available = @('en-US', 'fr-FR'); Expected = 'fr-FR' }
            @{ Current = 'fr-CA'; Available = @('en-US', 'fr-FR'); Expected = 'fr-FR' }
            @{ Current = 'de-AT'; Available = @('en-US', 'fr-FR'); Expected = 'en-US' }
            @{ Current = ''; Available = @('en-US', 'fr-FR'); Expected = 'en-US' }
            @{ Current = ''; Available = @('fr-FR'); Expected = 'fr-FR' }
            @{ Current = 'ja-JP'; Available = @('es-ES', 'fr-FR'); Expected = $null }
        ) {
            $Path = New-PolicyDefinitions "Detect $Current $($Available -join ' ')" $Available
            $Language = Resolve-PSGPOAdmxCulture -Path $Path -Current ([cultureinfo]::GetCultureInfo($Current))
            $Language.Culture | Should -Be $Expected
            @($Language.Available) | Should -Be $Available
        }

        It 'Takes the language asked for, whatever its case, and refuses a missing one' {
            $Path = New-PolicyDefinitions 'Requested' 'en-US', 'fr-FR'
            (Resolve-PSGPOAdmxCulture -Path $Path -Requested 'FR-fr').Culture | Should -Be 'fr-FR'
            { Resolve-PSGPOAdmxCulture -Path $Path -Requested 'it-IT' } | Should -Throw -ExpectedMessage "*No 'it-IT' language folder*en-US, fr-FR*"
        }

        It 'Refuses a folder without language folders' {
            $Path = New-PolicyDefinitions 'NoLanguage' @()
            { Resolve-PSGPOAdmxCulture -Path $Path } | Should -Throw -ExpectedMessage '*No language folder with .adml files*'
        }

        It 'Asks Initialize-PSGPOAdmx for -UICulture when several languages fit' {
            $Path = New-PolicyDefinitions 'Ambiguous' 'es-ES', 'fr-FR'
            $Before = [cultureinfo]::CurrentUICulture
            try {
                [cultureinfo]::CurrentUICulture = [cultureinfo]::GetCultureInfo('ja-JP')
                { Initialize-PSGPOAdmx -Path $Path } | Should -Throw -ExpectedMessage '*Several languages*es-ES, fr-FR*give -UICulture*'
            } finally {
                [cultureinfo]::CurrentUICulture = $Before
            }
        }
    }

    Describe 'PolicyDefinitions folders and settings of the user' {
        BeforeEach {
            $env:PSGPOTOOLS_SETTINGS_PATH = Join-Path $TestDrive "settings-$([guid]::NewGuid()).json"
        }

        It 'Remembers the settings between sessions, and ignores unreadable ones' {
            (Get-PSGPOUserSetting).Count | Should -Be 0
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = '/srv/PolicyDefinitions'; UICulture = 'fr-FR' }
            Set-PSGPOUserSetting -Values @{ UICulture = 'en-US' }
            $Settings = Get-PSGPOUserSetting
            $Settings.PolicyDefinitions | Should -Be '/srv/PolicyDefinitions'
            $Settings.UICulture | Should -Be 'en-US'

            Set-Content -LiteralPath $env:PSGPOTOOLS_SETTINGS_PATH -Value '{ not json'
            (Get-PSGPOUserSetting).Count | Should -Be 0
        }

        It 'Finds the folder chosen last and the copy next to the module, once each' {
            $Path = New-PolicyDefinitions 'Chosen' 'en-US'
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Path }
            $Found = @(Get-PSGPOAdmxCandidate)
            $Found | Should -Contain ([System.IO.Path]::GetFullPath($Path))
            $Found | Should -Contain ([System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..' '..' 'sources' 'PolicyDefinitions')))
            ($Found | Select-Object -Unique).Count | Should -Be $Found.Count
        }

        It 'Puts the central store of the domain first, then the folder chosen last' {
            $Store = New-PolicyDefinitions 'CentralStore' 'en-US'
            $Path = New-PolicyDefinitions 'ChosenLast' 'en-US'
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Path }
            Mock Get-PSGPOAdmxCentralStore { [System.IO.Path]::GetFullPath($Store) }
            $Found = @(Get-PSGPOAdmxCandidate)
            $Found[0] | Should -Be ([System.IO.Path]::GetFullPath($Store))
            $Found[1] | Should -Be ([System.IO.Path]::GetFullPath($Path))
        }

        It 'Finds the central store in the SYSVOL of a Samba domain controller' -Skip:$IsWindows {
            $Sysvol = Join-Path $TestDrive 'sysvol'
            $null = New-PolicyDefinitions (Join-Path 'sysvol' 'hardenbox.labo' 'Policies' 'PolicyDefinitions') 'en-US'
            $null = New-Item -ItemType Directory -Path (Join-Path $Sysvol 'other.labo' 'Policies') -Force
            @(Get-PSGPOAdmxCentralStore -SambaSysvol $Sysvol -Mounts @()) | Should -Be @([System.IO.Path]::GetFullPath((Join-Path $Sysvol 'hardenbox.labo' 'Policies' 'PolicyDefinitions')))
        }

        It 'Loads the central store when Initialize-PSGPOAdmx has no -Path' {
            $Store = [System.IO.Path]::GetFullPath((New-PolicyDefinitions 'CentralStoreDefault' 'en-US'))
            Mock Get-PSGPOAdmxCentralStore { $Store }
            # Stops before the files are read: the folder chosen is what is checked.
            Mock Resolve-PSGPOAdmxCulture { throw 'stop' }
            { Initialize-PSGPOAdmx } | Should -Throw 'stop'
            Should -Invoke Resolve-PSGPOAdmxCulture -Times 1 -Exactly -ParameterFilter { $Path -eq $Store }
        }

        It 'Leaves out a folder without .admx file' {
            $Empty = Join-Path $TestDrive 'Empty'
            $null = New-Item -ItemType Directory -Path $Empty -Force
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $Empty }
            Get-PSGPOAdmxCandidate | Should -Not -Contain ([System.IO.Path]::GetFullPath($Empty))
        }
    }
}
