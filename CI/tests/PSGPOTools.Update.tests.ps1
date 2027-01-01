#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# Test-PSGPOUpdate: the version loaded compared with those of the PowerShell Gallery, as semantic
# versions; the Gallery (Find-PSResource, Get-InstalledPSResource) is mocked.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    Describe 'Semantic versions' {
        It 'Puts a prerelease before its release, and sorts the prereleases by their label' {
            $alpha = ConvertTo-PSGPOSemanticVersion -Version '0.1.4' -Prerelease 'alpha'
            $alpha.ToString() | Should -Be '0.1.4-alpha'
            $alpha -lt (ConvertTo-PSGPOSemanticVersion -Version '0.1.4' -Prerelease 'beta') | Should -BeTrue
            (ConvertTo-PSGPOSemanticVersion -Version '0.1.4' -Prerelease 'beta') -lt (ConvertTo-PSGPOSemanticVersion -Version '0.1.4') | Should -BeTrue
            (ConvertTo-PSGPOSemanticVersion -Version '0.1.3') -lt $alpha | Should -BeTrue
            (ConvertTo-PSGPOSemanticVersion -Version '1.2' -Prerelease '').ToString() | Should -Be '1.2.0'
        }

        It 'Compares the versions of the add-ons, four numbers then the prerelease label' {
            ConvertTo-PSGPOCoreVersion '0.4' | Should -Be ([version]'0.4.0.0')
            ConvertTo-PSGPOCoreVersion '0.4.0' | Should -Be (ConvertTo-PSGPOCoreVersion '0.4.0.0') -Because 'what a manifest requires is compared as four numbers'
            Test-PSGPONewerVersion -Version '1.0.0.1' -Than '1.0.0' | Should -BeTrue
            Test-PSGPONewerVersion -Version '1.0' -Prerelease 'beta' -Than '1.0.0' | Should -BeFalse
            Test-PSGPONewerVersion -Version '1.0.0' -Than '1.0' -ThanPrerelease 'rc' | Should -BeTrue
            Test-PSGPONewerVersion -Version '1.0.0' -Prerelease 'beta' -Than '1.0.0' -ThanPrerelease 'alpha' | Should -BeTrue
            Test-PSGPONewerVersion -Version '0.9.9' -Than '1.0.0' -ThanPrerelease 'alpha' | Should -BeFalse
        }

        It 'Reads the version of the module loaded, with its prerelease label' {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1')
            $Expected = $Manifest.ModuleVersion + $(if ($Manifest.PrivateData.PSData.Prerelease) { "-$($Manifest.PrivateData.PSData.Prerelease)" })
            (Get-PSGPOModuleVersion).Version.ToString() | Should -Be $Expected
        }
    }

    Describe 'Test-PSGPOUpdate' {
        BeforeEach {
            # The version loaded, and what the Gallery publishes.
            $script:Installed = '0.1.4-alpha'
            $script:Published = @([pscustomobject]@{ Version = [version]'0.1.4'; Prerelease = 'beta'; PublishedDate = [datetime]'2026-11-02'; ReleaseNotes = 'https://jm2k69.github.io/HMAD/en/changelog/' })
            Mock Get-PSGPOModuleVersion { [pscustomobject]@{ Version = [semver]$script:Installed; Path = 'C:\Users\me\Documents\PowerShell\Modules\HMAD\0.1.4' } }
            Mock Find-PSResource { $script:Published | Where-Object { $Prerelease -or -not $_.Prerelease } }
            Mock Get-InstalledPSResource { [pscustomobject]@{ Name = 'HMAD'; InstalledLocation = 'C:\Users\me\Documents\PowerShell\Modules' } }
        }

        It 'Finds a newer prerelease, and gives the command that updates the module' {
            $Result = Test-PSGPOUpdate
            $Result.PSObject.TypeNames[0] | Should -Be 'PSGPOTools.Update'
            $Result.InstalledVersion | Should -Be '0.1.4-alpha'
            $Result.LatestVersion | Should -Be '0.1.4-beta'
            $Result.UpdateAvailable | Should -BeTrue
            $Result.UpdateCommand | Should -Be 'Update-PSResource -Name HMAD -Prerelease'
            $Result.Published | Should -Be ([datetime]'2026-11-02')
            Should -Invoke Find-PSResource -Times 1 -Exactly -ParameterFilter { $Name -eq 'HMAD' -and $Repository -eq 'PSGallery' -and $Prerelease }
            Test-PSGPOUpdate -Quiet | Should -BeTrue
        }

        It 'Says when the version loaded is the latest, or newer than the Gallery' {
            $script:Installed = '0.1.4-beta'
            $Result = Test-PSGPOUpdate
            $Result.UpdateAvailable | Should -BeFalse
            $Result.UpdateCommand | Should -BeNullOrEmpty
            $script:Installed = '0.2.0-alpha'
            Test-PSGPOUpdate -Quiet | Should -BeFalse
        }

        It 'Compares a stable version with the stable ones only, unless -Prerelease' {
            $script:Installed = '0.1.3'
            $script:Published += [pscustomobject]@{ Version = [version]'0.1.3'; Prerelease = $null; PublishedDate = [datetime]'2026-10-01'; ReleaseNotes = '' }
            (Test-PSGPOUpdate).LatestVersion | Should -Be '0.1.3'
            Test-PSGPOUpdate -Quiet | Should -BeFalse
            $Result = Test-PSGPOUpdate -Prerelease
            $Result.LatestVersion | Should -Be '0.1.4-beta'
            $Result.UpdateAvailable | Should -BeTrue
        }

        It 'Installs from the Gallery a module that was not installed from it' {
            Mock Get-InstalledPSResource { }
            (Test-PSGPOUpdate).UpdateCommand | Should -Be 'Install-PSResource -Name HMAD -Prerelease'
            Mock Get-InstalledPSResource { throw 'no store' }
            (Test-PSGPOUpdate -Repository Internal).UpdateCommand | Should -Be 'Install-PSResource -Name HMAD -Prerelease -Repository Internal'
        }

        It 'Says why the Gallery cannot be read' {
            Mock Find-PSResource { throw 'No such host is known.' }
            { Test-PSGPOUpdate } | Should -Throw -ExpectedMessage 'The repository PSGallery cannot be read*No such host is known.'
            Mock Find-PSResource { }
            { Test-PSGPOUpdate } | Should -Throw -ExpectedMessage 'HMAD is not published in the repository PSGallery.'
        }
    }

    Describe 'The command that updates HMAD' {
        BeforeEach {
            $Modules = Join-Path $TestDrive "module-$([guid]::NewGuid().ToString('N'))"
            $Folder = Join-Path $Modules 'HMAD' '1.0.0'
            $null = New-Item -ItemType Directory -Path $Folder -Force
            # What PSResourceGet finds: in the folders of the user, or in those of all the users.
            $script:Found = @{ CurrentUser = @(); AllUsers = @() }
            Mock Get-InstalledPSResource { $script:Found[$Scope ? "$Scope" : 'CurrentUser'] }
            $FromGallery = { param([string]$Name) [pscustomobject]@{ Name = $Name; InstalledLocation = $Modules; Repository = 'PSGallery' } }
            # The file PowerShellGet and PSResourceGet write in the folder of the module.
            $Write = { param([string]$Repository, [string]$Location) [pscustomobject]@{ Name = 'HMAD'; Repository = $Repository; InstalledLocation = $Location } | Export-Clixml -LiteralPath (Join-Path $Folder 'PSGetModuleInfo.xml') }
            $script:AddOns = @()
            Mock Get-PSGPOGalleryAddOn { $script:AddOns }
            $Contoso = [pscustomobject]@{ Name = 'HMAD.Contoso'; ModuleBase = Join-Path $Modules 'HMAD.Contoso' '1.0.0' }
            $Update = { param([string]$Latest = '1.0.0-preview2', [string]$Repository = 'PSGallery', [string]$Path = $Folder) Get-PSGPOUpdateCommand -InstalledPath $Path -Latest $Latest -Repository $Repository }
        }

        It 'Is the one of PSResourceGet, installed by it from the PowerShell Gallery, with its add-ons' {
            & $Write 'PSGallery' $Modules
            $script:Found.CurrentUser = @((& $FromGallery 'HMAD'), (& $FromGallery 'HMAD.Contoso'))
            & $Update | Should -Be 'Update-PSResource -Name HMAD -Prerelease'
            & $Update '1.0.0' | Should -Be 'Update-PSResource -Name HMAD'
            $script:AddOns = @($Contoso)
            & $Update '1.0.0' | Should -Be 'Update-PSResource -Name HMAD, HMAD.Contoso'
        }

        It 'Names the scope of a module installed for all the users, which PSResourceGet does not update without it' {
            & $Write 'PSGallery' $Modules
            $script:Found.AllUsers = @(& $FromGallery 'HMAD')
            & $Update | Should -Be 'Update-PSResource -Name HMAD -Prerelease -Scope AllUsers'
            & $Update '1.0.0' -Repository 'Internal' | Should -Be 'Update-PSResource -Name HMAD -Repository Internal -Scope AllUsers'
            # An add-on of the user beside it: a command of its own.
            $script:Found.CurrentUser = @(& $FromGallery 'HMAD.Contoso')
            $script:AddOns = @($Contoso)
            & $Update '1.0.0' | Should -Be 'Update-PSResource -Name HMAD -Scope AllUsers; Update-PSResource -Name HMAD.Contoso'
        }

        It 'Is Update-Module, installed by Install-Module, which PSResourceGet does not find' {
            & $Write 'PSGallery' $Folder
            & $Update | Should -Be 'Update-Module -Name HMAD -AllowPrerelease'
            & $Update '1.0.0' | Should -Be 'Update-Module -Name HMAD'
            # Written by PSResourceGet, or for a module copied from there: Update-Module does not know it.
            & $Write 'PSGallery' $Modules
            & $Update '1.0.0' | Should -Be 'Install-PSResource -Name HMAD'
            # From another repository: the one of PSResourceGet.
            & $Write 'PSGallery' $Folder
            & $Update '1.0.0' -Repository 'Internal' | Should -Be 'Install-PSResource -Name HMAD -Repository Internal'
        }

        It 'Installs from the repository a module that was not installed from it, or whose file cannot be read' {
            & $Update '1.0.0' | Should -Be 'Install-PSResource -Name HMAD'
            & $Write 'Internal' $Folder
            & $Update '1.0.0' | Should -Be 'Install-PSResource -Name HMAD'
            Set-Content -LiteralPath (Join-Path $Folder 'PSGetModuleInfo.xml') -Value 'not XML'
            & $Update '1.0.0' | Should -Be 'Install-PSResource -Name HMAD'
            # The add-ons of the user installed by PSResourceGet go with it.
            $script:Found.CurrentUser = @(& $FromGallery 'HMAD.Contoso')
            $script:AddOns = @($Contoso)
            & $Update '1.0.0' | Should -Be 'Install-PSResource -Name HMAD, HMAD.Contoso'
        }

        It 'Is apt for the Debian package, given by its folder or by the link to it, when apt has it' -Skip:(-not $IsLinux) {
            Test-PSGPODebianPackage -Path '/usr/lib/hmad/Modules/HMAD' | Should -BeTrue
            $Link = Join-Path $Modules 'link'
            $null = New-Item -ItemType SymbolicLink -Path $Link -Target '/usr/lib/hmad/Modules/HMAD'
            Test-PSGPODebianPackage -Path $Link | Should -BeTrue
            Test-PSGPODebianPackage -Path $Folder | Should -BeFalse
            Mock Test-PSGPOAptSource { $script:Preview = [bool]$Prerelease; $true }
            & $Update '1.0.0' -Path $Link | Should -Be 'sudo apt update && sudo apt install hmad'
            $script:Preview | Should -BeFalse
            & $Update -Path $Link | Should -Be 'sudo apt update && sudo apt install hmad'
            $script:Preview | Should -BeTrue -Because 'a preview is only in the suite preview'
            # An add-on installed by PSResourceGet: updated by it, after.
            $script:Found.CurrentUser = @(& $FromGallery 'HMAD.Contoso')
            $script:AddOns = @($Contoso)
            & $Update '1.0.0' -Path $Link | Should -Be 'sudo apt update && sudo apt install hmad; Update-PSResource -Name HMAD.Contoso'
            # Installed from the file of a release: apt would answer that HMAD is up to date.
            $script:AddOns = @()
            Mock Test-PSGPOAptSource { $false }
            & $Update '1.0.0' -Path $Link | Should -Be "Start-Process 'https://github.com/JM2K69/HMAD/releases/tag/v1.0.0'"
            # Another repository: the one of PSResourceGet, beside the package.
            & $Update '1.0.0' -Path $Link -Repository 'Internal' | Should -Be 'Install-PSResource -Name HMAD -Repository Internal'
        }

        It 'Knows whether apt has HMAD, and its previews: <Name>' -ForEach @(
            @{ Name = 'no source'; File = 'debian.list'; Text = 'deb http://deb.debian.org/debian trixie main'; Version = $false; Preview = $false }
            @{ Name = 'the suite preview'; File = 'hmad.list'; Text = "# HMAD`ndeb [signed-by=/usr/share/keyrings/hmad-archive-keyring.gpg] https://example.com/apt preview main"; Version = $true; Preview = $true }
            @{ Name = 'the suite stable'; File = 'hmad.list'; Text = 'deb [arch=amd64 signed-by=/usr/share/keyrings/hmad-archive-keyring.gpg] https://example.com/apt stable main'; Version = $true; Preview = $false }
            @{ Name = 'a source in a comment'; File = 'hmad.list'; Text = '# deb [signed-by=/usr/share/keyrings/hmad-archive-keyring.gpg] https://example.com/apt preview main'; Version = $false; Preview = $false }
            @{ Name = 'a file apt does not read'; File = 'hmad.list.save'; Text = 'deb [signed-by=/usr/share/keyrings/hmad-archive-keyring.gpg] https://example.com/apt preview main'; Version = $false; Preview = $false }
            @{ Name = 'a paragraph'; File = 'hmad.sources'; Text = "Types: deb`nURIs: https://deb.debian.org/debian`nSuites: trixie`n`nTypes: deb`nURIs: https://jm2k69.github.io/HMAD/apt`nSuites: preview`nComponents: main"; Version = $true; Preview = $true }
            @{ Name = 'a paragraph turned off'; File = 'hmad.sources'; Text = "Enabled: no`nTypes: deb`nURIs: https://example.com/apt`nSuites: preview`nComponents: main`nSigned-By: /usr/share/keyrings/hmad-archive-keyring.gpg"; Version = $false; Preview = $false }
        ) {
            $Apt = Join-Path $TestDrive "apt-$([guid]::NewGuid().ToString('N'))"
            Test-PSGPOAptSource -Path $Apt | Should -BeFalse -Because 'the folder is not there'
            $null = New-Item -ItemType Directory -Path (Join-Path $Apt 'sources.list.d')
            Set-Content -LiteralPath (Join-Path $Apt 'sources.list.d' $File) -Value $Text
            Test-PSGPOAptSource -Path $Apt | Should -Be $Version
            Test-PSGPOAptSource -Path $Apt -Prerelease | Should -Be $Preview
        }

        It 'Takes a file it cannot read for a source of HMAD by its name only: <File>' -Skip:($IsWindows -or [Environment]::UserName -eq 'root') -ForEach @(
            @{ File = 'hmad.list'; Expected = $true }
            @{ File = 'hmad.sources'; Expected = $true }
            @{ File = 'samba.list'; Expected = $false }
        ) {
            $Apt = Join-Path $TestDrive "apt-$([guid]::NewGuid().ToString('N'))"
            $null = New-Item -ItemType Directory -Path (Join-Path $Apt 'sources.list.d')
            $Source = Join-Path $Apt 'sources.list.d' $File
            Set-Content -LiteralPath $Source -Value 'deb https://example.com/apt stable main'
            [System.IO.File]::SetUnixFileMode($Source, 'None')
            { [System.IO.File]::ReadAllLines($Source) } | Should -Throw -Because 'the file is not readable'
            Test-PSGPOAptSource -Path $Apt | Should -Be $Expected
        }
    }

    Describe 'At the import of the module' {
        BeforeEach {
            $script:Cache = Join-Path $TestDrive 'UpdateCheck.json'
            Remove-Item -LiteralPath $script:Cache -ErrorAction SilentlyContinue
            $script:Skip = $env:PSGPOTOOLS_SKIP_UPDATE_CHECK
            $env:PSGPOTOOLS_SKIP_UPDATE_CHECK = $null
            $script:Installed = '0.1.5-alpha'
            $script:Gallery = @([semver]'0.1.4-alpha', [semver]'0.1.6-alpha', [semver]'0.1.3')
            Mock Get-PSGPOUpdateCheckPath { $script:Cache }
            Mock Get-PSGPOModuleVersion { [pscustomobject]@{ Version = [semver]$script:Installed; Path = 'C:\Users\me\Documents\PowerShell\Modules\HMAD\0.1.5' } }
            Mock Get-PSGPOGalleryVersion { $script:Gallery }
            Mock Get-InstalledPSResource { [pscustomobject]@{ Name = 'HMAD'; InstalledLocation = 'C:\Users\me\Documents\PowerShell\Modules' } }
            Mock Test-PSGPOUpdateCheckSkipped { $false }
        }
        AfterEach { $env:PSGPOTOOLS_SKIP_UPDATE_CHECK = $script:Skip }

        It 'Gives the version, and the command that installs a newer one' {
            $Message = @(Write-PSGPOImportBanner 6>&1).MessageData -join "`n"
            $Message | Should -BeLike "HMAD 0.1.5-alpha`nHMAD 0.1.6-alpha is available on the PowerShell Gallery: Update-PSResource -Name HMAD -Prerelease, then open a new PowerShell session.*"
        }

        It 'Reads the Gallery once a day, and keeps its answer' {
            $null = Write-PSGPOImportBanner 6>&1
            $null = Write-PSGPOImportBanner 6>&1
            Should -Invoke Get-PSGPOGalleryVersion -Times 1 -Exactly
            $Kept = Get-Content -LiteralPath $script:Cache -Raw | ConvertFrom-Json
            $Kept.Latest | Should -Be '0.1.6-alpha'
            $Kept.LatestStable | Should -Be '0.1.3'
            # A day later, the Gallery is read again.
            $Kept.Checked = [datetime]::UtcNow.AddDays(-2).ToString('o')
            Set-Content -LiteralPath $script:Cache -Value ($Kept | ConvertTo-Json)
            $null = Write-PSGPOImportBanner 6>&1
            Should -Invoke Get-PSGPOGalleryVersion -Times 2 -Exactly
        }

        It 'Compares a stable version with the stable ones only' {
            $script:Installed = '0.1.3'
            @(Write-PSGPOImportBanner 6>&1).MessageData | Should -Be 'HMAD 0.1.3'
        }

        It 'Gives the version only when the Gallery cannot be read, or the check is skipped' {
            Mock Get-PSGPOGalleryVersion { throw 'No such host is known.' }
            @(Write-PSGPOImportBanner 6>&1).MessageData | Should -Be 'HMAD 0.1.5-alpha'
            Mock Get-PSGPOGalleryVersion { $script:Gallery }
            Mock Test-PSGPOUpdateCheckSkipped { $true }
            @(Write-PSGPOImportBanner 6>&1).MessageData | Should -Be 'HMAD 0.1.5-alpha'
            Should -Invoke Get-PSGPOGalleryVersion -Times 1 -Exactly -Because 'only the read that failed, none once skipped'
        }

        It 'Keeps for an hour that the Gallery cannot be read: no wait at each import without network' {
            Mock Get-PSGPOGalleryVersion { throw 'The request was canceled due to the configured HttpClient.Timeout of 3 seconds elapsing.' }
            @(Write-PSGPOImportBanner 6>&1).MessageData | Should -Be 'HMAD 0.1.5-alpha'
            @(Write-PSGPOImportBanner 6>&1).MessageData | Should -Be 'HMAD 0.1.5-alpha'
            Should -Invoke Get-PSGPOGalleryVersion -Times 1 -Exactly
            (Get-Content -LiteralPath $script:Cache -Raw | ConvertFrom-Json).Failed | Should -BeTrue
            # An hour later, the Gallery is read again.
            $Kept = Get-Content -LiteralPath $script:Cache -Raw | ConvertFrom-Json
            $Kept.Checked = [datetime]::UtcNow.AddHours(-2).ToString('o')
            Set-Content -LiteralPath $script:Cache -Value ($Kept | ConvertTo-Json)
            Mock Get-PSGPOGalleryVersion { $script:Gallery }
            @(Write-PSGPOImportBanner 6>&1).MessageData -join "`n" | Should -BeLike '*0.1.6-alpha is available*'
        }

        It 'Never fails the import' {
            Mock Get-PSGPOModuleVersion { throw 'unreadable manifest' }
            { Write-PSGPOImportBanner 6>$null } | Should -Not -Throw
        }
    }

    Describe 'The version in the status bar of the consoles' {
        BeforeEach {
            $script:Latest = [semver]'0.1.6-alpha'
            Mock Get-PSGPOModuleVersion { [pscustomobject]@{ Version = [semver]'0.1.5-alpha'; Path = 'C:\Users\me\Documents\PowerShell\Modules\HMAD\0.1.5' } }
            Mock Get-PSGPOLatestGalleryVersion { $script:Latest }
            Mock Get-InstalledPSResource { [pscustomobject]@{ Name = 'HMAD'; InstalledLocation = 'C:\Users\me\Documents\PowerShell\Modules' } }
            Mock Test-PSGPOUpdateCheckSkipped { $false }
        }

        It 'Shows a newer version with an orange dot, its command in the tooltip' {
            $Item = Get-PSGPOVersionStatusItem
            $Item | Should -BeOfType [AvaloniaStatusItem]
            $Item.Text | Should -Be 'HMAD 0.1.5-alpha: 0.1.6-alpha available'
            $Item.ToolTip | Should -BeLike '*Update-PSResource -Name HMAD -Prerelease*'
            $Item.HasBadge | Should -BeTrue
            $Item.BadgeBrush | Should -Be '#CA5010'
        }

        It 'Shows the latest version with a green dot, and grey when the Gallery is not read' {
            $script:Latest = [semver]'0.1.5-alpha'
            $Item = Get-PSGPOVersionStatusItem
            $Item.Text | Should -Be 'HMAD 0.1.5-alpha'
            $Item.BadgeBrush | Should -Be '#107C10'
            $script:Latest = $null
            (Get-PSGPOVersionStatusItem).BadgeBrush | Should -Be '#8A8886'
            Mock Test-PSGPOUpdateCheckSkipped { $true }
            $script:Latest = [semver]'0.1.6-alpha'
            (Get-PSGPOVersionStatusItem).BadgeBrush | Should -Be '#8A8886'
            Should -Invoke Get-PSGPOLatestGalleryVersion -Times 2 -Exactly -Because 'the Gallery is not read when the check is off'
        }
    }

    Describe 'When the import reads the Gallery' {
        BeforeEach { $script:Skip = $env:PSGPOTOOLS_SKIP_UPDATE_CHECK }
        AfterEach { $env:PSGPOTOOLS_SKIP_UPDATE_CHECK = $script:Skip }

        It 'Skips the check with PSGPOTOOLS_SKIP_UPDATE_CHECK=1, and in a CI' {
            $env:PSGPOTOOLS_SKIP_UPDATE_CHECK = '1'
            Test-PSGPOUpdateCheckSkipped | Should -BeTrue
            $env:PSGPOTOOLS_SKIP_UPDATE_CHECK = $null
            $ci = $env:CI
            try { $env:CI = 'true'; Test-PSGPOUpdateCheckSkipped | Should -BeTrue } finally { $env:CI = $ci }
        }

        It 'Skips it in the worker of a window, whose import is not the one of the user' {
            $env:PSGPOTOOLS_SKIP_UPDATE_CHECK = $null
            # What says that this is a CI, each of them: this test runs in one too.
            $ci = @{}
            foreach ($name in 'CI', 'GITHUB_ACTIONS', 'TF_BUILD') { $ci[$name] = [Environment]::GetEnvironmentVariable($name) }
            try {
                foreach ($name in $ci.Keys) { [Environment]::SetEnvironmentVariable($name, [NullString]::Value) }
                Test-PSGPOUpdateCheckSkipped | Should -BeFalse
                $global:PSGPOWorker = $true
                Test-PSGPOUpdateCheckSkipped | Should -BeTrue
                $env:PSGPOTOOLS_SKIP_UPDATE_CHECK | Should -BeNullOrEmpty -Because 'the environment is the one of the console'
            } finally {
                foreach ($name in $ci.Keys) { [Environment]::SetEnvironmentVariable($name, ($ci[$name] ?? [NullString]::Value)) }
                Remove-Variable -Name PSGPOWorker -Scope Global -ErrorAction Ignore
            }
        }
    }
}
