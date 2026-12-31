#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The add-ons of HMAD (PSGPOAddOn.ps1, Register-PSGPOAddOn): modules HMAD.<name> tagged
# HMADAddOn, found and loaded once in a process, refused for another contract, left out when they
# fail; their hooks (the image of the windows, the HTML reports), each called in a try, and their
# version beside that of HMAD. The add-ons of the tests are modules written in TestDrive, first in
# PSModulePath.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
    BeforeAll {
        $script:Core = "$((Get-PSGPOModuleVersion).Version)"
        $script:Logo = Join-Path (Get-Module HMAD).ModuleBase 'Resources' 'hmad.png'
        $script:SamplePath = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'Directory.sample.json'
        # An add-on: a module HMAD.<Name> in $Root, its manifest tagged HMADAddOn (or not), its code.
        # It requires the HMAD loaded, and it only (its package brings it), or as -Requires says.
        function New-TestAddOn {
            param([string]$Root, [string]$Name, [string]$Version, [string]$Code, [switch]$Untagged, [string]$Requires)
            $folder = Join-Path $Root $Name $Version
            $null = New-Item -ItemType Directory -Path $folder -Force
            $tags = if ($Untagged) { "'Other'" } else { "'HMADAddOn'" }
            if (-not $Requires) { $Requires = "@{ ModuleName = 'HMAD'; RequiredVersion = '$((Import-PowerShellDataFile (Join-Path (Get-Module HMAD).ModuleBase 'HMAD.psd1')).ModuleVersion)' }" }
            Set-Content -LiteralPath (Join-Path $folder "$Name.psd1") -Value @"
@{
    RootModule = '$Name.psm1'
    ModuleVersion = '$Version'
    GUID = '$([guid]::NewGuid())'
    RequiredModules = @($Requires)
    FunctionsToExport = '*'
    PrivateData = @{ PSData = @{ Tags = @($tags) } }
}
"@
            Set-Content -LiteralPath (Join-Path $folder "$Name.psm1") -Value $Code
            $folder
        }

        $script:Modules = Join-Path $TestDrive 'Modules'
        # Its version from its manifest: the module being imported has none yet.
        $script:AddOnFolder = New-TestAddOn -Root $script:Modules -Name 'HMAD.TestHooks' -Version '1.2.3.4' -Code @'
function Get-TestHooksValue { 'hooks' }
Register-PSGPOAddOn -Name 'HMAD.TestHooks' -Contract 1 -Edition 'Test Edition' -WindowLogo {
    param($Kind)
    Join-Path $PSScriptRoot "$Kind.png"
} -ReportHtml {
    param($Html)
    $Html.Replace('<!-- hgpm:head -->', '<style>h2 { color: #123abc; }</style>').Replace('<!-- hgpm:body-start -->', '<p class="test-start">Contoso</p>').Replace('<!-- hgpm:body-end -->', '<p class="test-end">Confidential</p>')
} -ReportFormat @{
    Name = 'Test'; Extension = '.TST'; TypeName = @{ 'en-US' = 'Test file'; 'fr-FR' = 'Fichier de test' }
    Save = { param($Html, $Path) [System.IO.File]::WriteAllText($Path, "TEST`n$Html") }
}
'@
        Copy-Item -LiteralPath $script:Logo -Destination (Join-Path $script:AddOnFolder 'Icon.png')
        Copy-Item -LiteralPath $script:Logo -Destination (Join-Path $script:AddOnFolder 'Header.png')
        $null = New-TestAddOn -Root $script:Modules -Name 'HMAD.TestOld' -Version '0.1.0' -Code @'
function Get-TestOldValue { 'old' }
Register-PSGPOAddOn -Name 'HMAD.TestOld' -Contract 99 -Edition 'Old'
'@
        $null = New-TestAddOn -Root $script:Modules -Name 'HMAD.TestBroken' -Version '1.0.0' -Code @'
function Get-TestBrokenValue { 'broken' }
throw 'The broken add-on of the tests.'
'@
        $null = New-TestAddOn -Root $script:Modules -Name 'HMAD.TestSilent' -Version '1.0.0' -Code 'function Get-TestSilentValue { ''silent'' }'
        $null = New-TestAddOn -Root $script:Modules -Name 'HMAD.TestUntagged' -Version '1.0.0' -Untagged -Code 'function Get-TestUntaggedValue { ''untagged'' }'

        $script:PathBefore = $env:PSModulePath
        $script:NoAddOnBefore = $env:PSGPOTOOLS_NO_ADDON
        # The add-ons of this process, as at the import of the module.
        function Reset-TestAddOn {
            Get-Module 'HMAD.Test*' | Remove-Module -Force
            $script:PSGPOAddOn = @{ Searched = $false; Found = @(); Loaded = $false; Items = [System.Collections.Generic.List[object]]::new(); Logo = @{} }
        }
        # A report of the sample directory, in HTML.
        function Get-TestReportHtml {
            $directory = Import-PSGPODirectory -Path $script:SamplePath
            ConvertTo-PSGPOReportHtml -Report (Get-PSGPOReportData -Directory $directory -Gpo @($directory.Gpos)[0])
        }
    }
    AfterAll {
        $env:PSModulePath = $script:PathBefore
        $env:PSGPOTOOLS_NO_ADDON = $script:NoAddOnBefore
        Reset-TestAddOn
    }

    Describe 'Add-ons found and loaded' {
        BeforeEach {
            Reset-TestAddOn
            $env:PSModulePath = $script:Modules + [System.IO.Path]::PathSeparator + $script:PathBefore
            $env:PSGPOTOOLS_NO_ADDON = $null
        }

        It 'Finds the modules HMAD.* tagged HMADAddOn, the newest of each, and none with PSGPOTOOLS_NO_ADDON=1' {
            @(Find-PSGPOAddOn | ForEach-Object { $_.Name } | Sort-Object) | Should -Be @('HMAD.TestBroken', 'HMAD.TestHooks', 'HMAD.TestOld', 'HMAD.TestSilent')
            Reset-TestAddOn
            $env:PSGPOTOOLS_NO_ADDON = '1'
            @(Find-PSGPOAddOn) | Should -BeNullOrEmpty
            @(Get-PSGPOAddOnState) | Should -BeNullOrEmpty
        }

        It 'Loads an add-on once, its version from its manifest; refuses another contract, says why one fails' {
            $AddOns = @(Get-PSGPOAddOnState)
            $Hooks = $AddOns | Where-Object Name -EQ 'HMAD.TestHooks'
            $Hooks.State | Should -Be 'Loaded'
            $Hooks.Edition | Should -Be 'Test Edition'
            $Hooks.Version | Should -Be ([version]'1.2.3.4') -Because 'read in its manifest, as the module being imported has no version yet'
            $Hooks.Contract | Should -Be 1
            $Hooks.Path | Should -Be $script:AddOnFolder
            Get-TestHooksValue | Should -Be 'hooks' -Because 'the add-on is imported in the session'
            $Old = $AddOns | Where-Object Name -EQ 'HMAD.TestOld'
            $Old.State | Should -Be 'Refused'
            $Old.Version | Should -Be ([version]'0.1.0')
            $Old.Reason | Should -BeLike "*built for the contract 99*HMAD $script:Core gives the contract 1*"
            ($AddOns | Where-Object Name -EQ 'HMAD.TestBroken').State | Should -Be 'Failed'
            ($AddOns | Where-Object Name -EQ 'HMAD.TestBroken').Reason | Should -BeLike '*broken add-on of the tests*'
            ($AddOns | Where-Object Name -EQ 'HMAD.TestSilent').Reason | Should -BeLike '*did not register itself*'
            @($AddOns | Where-Object Name -EQ 'HMAD.TestUntagged') | Should -BeNullOrEmpty
            # Once: the second call imports nothing.
            Mock Import-Module { }
            $null = Get-PSGPOAddOnState
            Should -Invoke Import-Module -Times 0 -Exactly
            @(Get-PSGPOLoadedAddOn).Name | Should -Be @('HMAD.TestHooks')
        }

        It 'Shows the version of HMAD with those of the add-ons loaded, never the Gallery' {
            Get-PSGPOEditionVersion | Should -Be "$script:Core + Test Edition 1.2.3.4"
            Mock Get-PSGPOLatestGalleryVersion { [semver]'99.0.0' }
            $Item = Get-PSGPOVersionStatusItem
            $Item.Text | Should -Be "HMAD $script:Core + Test Edition 1.2.3.4"
            $Item.ToolTip | Should -BeLike '*updated with the package of Test Edition*'
            Should -Invoke Get-PSGPOLatestGalleryVersion -Times 0 -Exactly
        }

        It 'Says the add-ons installed at the import, without the Gallery when their package brings HMAD' {
            Mock Get-PSGPOLatestGalleryVersion { [semver]'99.0.0' }
            Mock Test-PSGPOUpdateCheckSkipped { $false }
            $Banner = Write-PSGPOImportBanner 6>&1 | Out-String
            # Installed, before they are loaded: each one found.
            $Banner | Should -BeLike "*HMAD $script:Core + TestBroken 1.0.0 + TestHooks 1.2.3.4 + TestOld 0.1.0 + TestSilent 1.0.0*"
            $Banner | Should -Not -BeLike '*available on the PowerShell Gallery*'
            Should -Invoke Get-PSGPOLatestGalleryVersion -Times 0 -Exactly
        }

        It 'Gives no update of the Gallery when the package of an add-on brings HMAD' {
            Mock Find-PSResource { [pscustomobject]@{ Version = [version]'99.0.0'; Prerelease = $null; PublishedDate = [datetime]'2026-11-14'; ReleaseNotes = '' } }
            $Result = Test-PSGPOUpdate
            $Result.LatestVersion | Should -Be '99.0.0'
            $Result.UpdateAvailable | Should -BeFalse -Because 'HMAD is updated with the package of the add-on'
            $Result.UpdateCommand | Should -BeNullOrEmpty
            $Result.Package | Should -BeLike '*HMAD.TestHooks*'
            $Result.AddOns | Should -BeNullOrEmpty -Because 'no add-on follows the Gallery'
            Test-PSGPOUpdate -Quiet | Should -BeFalse
        }

        It 'Refuses Register-PSGPOAddOn for another contract, or another name than HMAD.<name>' {
            { Register-PSGPOAddOn -Name 'HMAD.Direct' -Version '1.0' -Contract 2 } | Should -Throw '*built for the contract 2 of the add-on points*'
            ($script:PSGPOAddOn.Items | Where-Object Name -EQ 'HMAD.Direct').State | Should -Be 'Refused'
            { Register-PSGPOAddOn -Name 'Other.Module' -Version '1.0' -Contract 1 } | Should -Throw
        }
    }

    # How an add-on requires HMAD says how both are updated: a minimum version follows the Gallery,
    # with HMAD; an add-on that does not take the HMAD loaded is never imported.
    Describe 'Add-ons and the updates of HMAD' {
        BeforeAll {
            $script:GalleryModules = Join-Path $TestDrive 'GalleryModules'
            $null = New-TestAddOn -Root $script:GalleryModules -Name 'HMAD.TestFollows' -Version '1.0.0' -Requires "@{ ModuleName = 'HMAD'; ModuleVersion = '0.1.0' }" -Code @'
function Get-TestFollowsValue { 'follows' }
Register-PSGPOAddOn -Name 'HMAD.TestFollows' -Contract 1 -Edition 'Follows'
'@
            $null = New-TestAddOn -Root $script:GalleryModules -Name 'HMAD.TestPinned' -Version '0.0.1.1' -Requires "@{ ModuleName = 'HMAD'; RequiredVersion = '0.0.1' }" -Code 'function Get-TestPinnedValue { ''pinned'' }'
            $null = New-TestAddOn -Root $script:GalleryModules -Name 'HMAD.TestAhead' -Version '1.0.0' -Requires "@{ ModuleName = 'HMAD'; ModuleVersion = '99.0.0' }" -Code 'function Get-TestAheadValue { ''ahead'' }'
            $null = New-TestAddOn -Root $script:GalleryModules -Name 'HMAD.TestBehind' -Version '1.0.0' -Requires "@{ ModuleName = 'HMAD'; ModuleVersion = '0.0.1'; MaximumVersion = '0.0.*' }" -Code 'function Get-TestBehindValue { ''behind'' }'
            $script:CoreBase = (Get-Module HMAD).ModuleBase
            $script:CoreLabel = (Get-PSGPOModuleVersion).Version.PreReleaseLabel
        }
        BeforeEach {
            Reset-TestAddOn
            $env:PSModulePath = $script:GalleryModules + [System.IO.Path]::PathSeparator + $script:PathBefore
            $env:PSGPOTOOLS_NO_ADDON = $null
            # HMAD and the add-on that follows the Gallery, both installed from it.
            Mock Get-InstalledPSResource {
                [pscustomobject]@{ Name = 'HMAD'; InstalledLocation = (Split-Path -Path $script:CoreBase -Parent) }
                [pscustomobject]@{ Name = 'HMAD.TestFollows'; InstalledLocation = $script:GalleryModules }
            }
            Mock Test-PSGPOUpdateCheckSkipped { $false }
        }

        It 'Refuses before its import an add-on that does not take the HMAD loaded: PowerShell would load another HMAD for it' {
            $AddOns = @(Get-PSGPOAddOnState)
            ($AddOns | Where-Object Name -EQ 'HMAD.TestFollows').State | Should -Be 'Loaded'
            $Pinned = $AddOns | Where-Object Name -EQ 'HMAD.TestPinned'
            $Pinned.State | Should -Be 'Refused'
            $Pinned.Reason | Should -BeLike "HMAD.TestPinned 0.0.1.1 is made for HMAD 0.0.1 only (RequiredVersion), HMAD $script:Core is loaded: install the package of HMAD.TestPinned made for HMAD $script:Core.*"
            $Ahead = $AddOns | Where-Object Name -EQ 'HMAD.TestAhead'
            $Ahead.State | Should -Be 'Refused'
            $Ahead.Reason | Should -BeLike "*needs HMAD 99.0.0 or later (ModuleVersion), HMAD $script:Core is loaded: update HMAD."
            $Behind = $AddOns | Where-Object Name -EQ 'HMAD.TestBehind'
            $Behind.State | Should -Be 'Refused'
            $Behind.Reason | Should -BeLike '*takes HMAD 0.0.`* at most (MaximumVersion)*update HMAD.TestBehind.'
            @(Get-Module -Name 'HMAD.TestPinned', 'HMAD.TestAhead', 'HMAD.TestBehind') | Should -BeNullOrEmpty -Because 'they are never imported'
            @(Get-Module -Name 'HMAD').Count | Should -Be 1 -Because 'no second HMAD is loaded'
        }

        It 'Offers the update of the Gallery with an add-on that follows it, and updates the add-on with HMAD' {
            Mock Get-PSGPOLatestGalleryVersion { [semver]'99.0.0' }
            $Banner = Write-PSGPOImportBanner 6>&1 | Out-String
            $Banner | Should -BeLike '*+ TestFollows 1.0.0*'
            $Banner | Should -BeLike '*HMAD 99.0.0 is available on the PowerShell Gallery: Update-PSResource -Name HMAD, HMAD.TestFollows, then open a new PowerShell session.*'

            $Item = Get-PSGPOVersionStatusItem
            $Item.Text | Should -Be ('HMAD {0}: 99.0.0 available' -f $script:Core)
            $Item.ToolTip | Should -BeLike '*Update-PSResource -Name HMAD, HMAD.TestFollows,*'
            $Item.BadgeBrush | Should -Be '#CA5010'
            Mock Get-PSGPOLatestGalleryVersion { (Get-PSGPOModuleVersion).Version }
            $Item = Get-PSGPOVersionStatusItem
            $Item.Text | Should -Be "HMAD $script:Core + Follows 1.0.0" -Because 'the version shows the add-ons loaded'
            $Item.BadgeBrush | Should -Be '#107C10'
        }

        It 'Tells the updates of the add-ons that follow the Gallery, and the command that updates them with HMAD' {
            Mock Find-PSResource {
                $core = (Get-PSGPOModuleVersion).Version
                switch ($Name) {
                    'HMAD' { [pscustomobject]@{ Version = [version]"$($core.Major).$($core.Minor).$($core.Patch)"; Prerelease = $core.PreReleaseLabel; PublishedDate = [datetime]'2026-11-14'; ReleaseNotes = '' } }
                    'HMAD.TestFollows' { [pscustomobject]@{ Version = [version]'1.0.0'; Prerelease = $null }; [pscustomobject]@{ Version = [version]'1.1.0'; Prerelease = $null } }
                    default { throw "No match was found for package '$Name'." }
                }
            }
            $Result = Test-PSGPOUpdate
            @($Result.AddOns.Name | Sort-Object) | Should -Be 'HMAD.TestAhead', 'HMAD.TestBehind', 'HMAD.TestFollows' -Because 'the add-on pinned to another HMAD does not follow the Gallery'
            $Follows = $Result.AddOns | Where-Object Name -EQ 'HMAD.TestFollows'
            $Follows.InstalledVersion | Should -Be '1.0.0'
            $Follows.LatestVersion | Should -Be '1.1.0'
            $Follows.UpdateAvailable | Should -BeTrue
            ($Result.AddOns | Where-Object Name -EQ 'HMAD.TestAhead').LatestVersion | Should -BeNullOrEmpty -Because 'it is not published'
            ($Result.AddOns | Where-Object Name -EQ 'HMAD.TestAhead').UpdateAvailable | Should -BeFalse
            $Result.LatestVersion | Should -Be $Result.InstalledVersion
            $Result.UpdateAvailable | Should -BeTrue -Because 'HMAD is the latest, its add-on is not'
            $Result.UpdateCommand | Should -Be ('Update-PSResource -Name HMAD, HMAD.TestFollows' + $(if ($script:CoreLabel) { ' -Prerelease' }))
            $Result.Package | Should -BeNullOrEmpty
            Test-PSGPOUpdate -Quiet | Should -BeTrue
        }
    }

    Describe 'Hooks' {
        BeforeEach {
            Reset-TestAddOn
            $env:PSModulePath = $script:Modules + [System.IO.Path]::PathSeparator + $script:PathBefore
            $env:PSGPOTOOLS_NO_ADDON = $null
        }

        It 'Gives the windows the image of HMAD without an add-on, the one of the add-on with it' {
            $env:PSGPOTOOLS_NO_ADDON = '1'
            Get-PSGPOLogoPath | Should -Be $script:Logo
            Get-PSGPOLogoPath -Kind Header | Should -Be $script:Logo
            Reset-TestAddOn
            $env:PSGPOTOOLS_NO_ADDON = $null
            Get-PSGPOLogoPath | Should -Be (Join-Path $script:AddOnFolder 'Icon.png')
            Get-PSGPOLogoPath -Kind Header | Should -Be (Join-Path $script:AddOnFolder 'Header.png')
        }

        It 'Keeps the image of HMAD when the add-on gives no file, or fails' {
            Add-PSGPOAddOnItem -Name 'HMAD.Missing' -Version '1.0' -Contract 1 -State Loaded -WindowLogo { param($Kind) Join-Path $TestDrive "missing-$Kind.png" }
            $script:PSGPOAddOn.Loaded = $true
            Get-PSGPOLogoPath | Should -Be $script:Logo
            Reset-TestAddOn
            Add-PSGPOAddOnItem -Name 'HMAD.Throws' -Version '1.0' -Contract 1 -State Loaded -WindowLogo { throw 'no image here' }
            $script:PSGPOAddOn.Loaded = $true
            Get-PSGPOLogoPath -Kind Header | Should -Be $script:Logo
        }

        It 'Marks in a report where an add-on adds, and changes nothing without one' {
            $env:PSGPOTOOLS_NO_ADDON = '1'
            $Html = Get-TestReportHtml
            $Html | Should -BeLike "*<!-- hgpm:head -->`n</head>`n<body>`n<!-- hgpm:body-start -->*"
            $Html | Should -BeLike "*<!-- hgpm:body-end -->`n</body>`n</html>*"
            $Html | Should -Not -BeLike '*class="test-start"*'
        }

        It 'Lets an add-on change a report through its markers, with its version beside that of HMAD' {
            $Html = Get-TestReportHtml
            $Html | Should -BeLike '*<style>h2 { color: #123abc; }</style>*</head>*'
            $Html | Should -BeLike '*<body>*<p class="test-start">Contoso</p>*'
            $Html | Should -BeLike '*<p class="test-end">Confidential</p>*</body>*'
            $Html | Should -Not -BeLike '*<!-- hgpm:*'
            $Html | Should -BeLike "*with HMAD $script:Core + Test Edition 1.2.3.4*"
        }

        It 'Keeps a report as HMAD makes it when the add-on fails or returns nothing' {
            Add-PSGPOAddOnItem -Name 'HMAD.Throws' -Version '1.0' -Contract 1 -State Loaded -ReportHtml { throw 'no report here' }
            Add-PSGPOAddOnItem -Name 'HMAD.Nothing' -Version '1.0' -Contract 1 -State Loaded -ReportHtml { }
            $script:PSGPOAddOn.Loaded = $true
            Invoke-PSGPOAddOnReportHtml -Html '<html><!-- hgpm:head --></html>' | Should -BeExactly '<html><!-- hgpm:head --></html>'
        }

        It 'Saves a report in the format an add-on gives for the extension of the file, its type in the language of the interface' {
            $Format = @(Get-PSGPOAddOnReportFormat)
            $Format.Count | Should -Be 1
            $Format[0].Name | Should -Be 'Test'
            $Format[0].Extension | Should -Be 'tst' -Because 'the extension is kept without its dot, in lower case'
            $Format[0].TypeName | Should -Be 'Test file'
            $Format[0].Edition | Should -Be 'Test Edition'
            $Before = $script:PSGPOLanguage
            try {
                $script:PSGPOLanguage = 'fr-FR'
                @(Get-PSGPOAddOnReportFormat)[0].TypeName | Should -Be 'Fichier de test'
                $script:PSGPOLanguage = 'de-DE'
                @(Get-PSGPOAddOnReportFormat)[0].TypeName | Should -Be 'Test file' -Because 'English when the language has no text'
            } finally { $script:PSGPOLanguage = $Before }

            $Test = Join-Path $TestDrive 'report.TST'
            (Write-PSGPOReportHtmlFile -Html '<html>x</html>' -Path $Test).FullName | Should -Be $Test
            [System.IO.File]::ReadAllText($Test) | Should -BeExactly "TEST`n<html>x</html>"
            $Page = Join-Path $TestDrive 'report.html'
            $null = Write-PSGPOReportHtmlFile -Html '<html>x</html>' -Path $Page
            [System.IO.File]::ReadAllText($Page) | Should -BeExactly '<html>x</html>'

            # Get-PSGPOReport: the HTML report, branded by the add-on, in its format.
            $Directory = Import-PSGPODirectory -Path $script:SamplePath
            $Gpo = @($Directory.Gpos)[0]
            $File = Get-PSGPOReport -Name $Gpo.DisplayName -Directory $Directory -ReportType Html -Path (Join-Path $TestDrive 'gpo.tst')
            $Text = [System.IO.File]::ReadAllText($File.FullName)
            $Text | Should -BeLike "TEST`n<!DOCTYPE html>*"
            $Text | Should -BeLike '*<p class="test-start">Contoso</p>*'
        }

        It 'Says the error of a format, and a format that wrote no file; keeps HTML without an add-on' {
            $Fails = ConvertTo-PSGPOAddOnReportFormat -Format @{ Name = 'Fails'; Extension = 'bad'; TypeName = 'Bad'; Save = { throw 'no printer here' } }
            $Silent = ConvertTo-PSGPOAddOnReportFormat -Format @{ Name = 'Silent'; Extension = 'nil'; TypeName = 'Nil'; Save = { } }
            Add-PSGPOAddOnItem -Name 'HMAD.Formats' -Version '1.0' -Contract 1 -State Loaded -ReportFormat $Fails, $Silent
            $script:PSGPOAddOn.Loaded = $true
            { Write-PSGPOReportHtmlFile -Html '<html/>' -Path (Join-Path $TestDrive 'r.bad') } | Should -Throw '*no printer here*'
            # A file of before is not taken for the one asked.
            $Old = Join-Path $TestDrive 'r.nil'
            Set-Content -LiteralPath $Old -Value 'old'
            { Write-PSGPOReportHtmlFile -Html '<html/>' -Path $Old } | Should -Throw '*wrote no file*'
            Test-Path -LiteralPath $Old | Should -BeFalse

            Reset-TestAddOn
            $env:PSGPOTOOLS_NO_ADDON = '1'
            @(Get-PSGPOAddOnReportFormat) | Should -BeNullOrEmpty
            $null = Write-PSGPOReportHtmlFile -Html '<html/>' -Path (Join-Path $TestDrive 'r.tst')
            [System.IO.File]::ReadAllText((Join-Path $TestDrive 'r.tst')) | Should -BeExactly '<html/>' -Because 'without the add-on, the HTML page'
        }

        It 'Lets an add-on refuse a change before it is made, and complete the line of the audit log' {
            $Before = $env:PSGPOTOOLS_TEST_TICKET
            try {
                $env:PSGPOTOOLS_TEST_TICKET = $null
                Add-PSGPOAddOnItem -Name 'HMAD.Gate' -Version '1.0' -Contract 1 -State Loaded -BeforeChange {
                    param($Directory)
                    if (-not $env:PSGPOTOOLS_TEST_TICKET) { throw "Type the ticket of the change of $($Directory.DomainName) first." }
                } -AuditEntry {
                    param($Entry)
                    $Entry.Details['Ticket'] = $env:PSGPOTOOLS_TEST_TICKET
                }
                Add-PSGPOAddOnItem -Name 'HMAD.Broken' -Version '1.0' -Contract 1 -State Loaded -AuditEntry { throw 'no audit here' }
                $script:PSGPOAddOn.Loaded = $true
                # A directory in memory (a sample, a file read) is not the domain: no add-on asked.
                $Directory = Import-PSGPODirectory -Path $script:SamplePath
                $Directory.IsReadOnly = $false
                $Gpo = @($Directory.Gpos)[0]
                $Name = $Gpo.DisplayName
                $Directory.RenameGpo($Gpo, 'Renamed by the test')
                $Gpo.DisplayName | Should -Be 'Renamed by the test'
                # The domain: each change asks the add-ons first.
                $Domain = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
                { $Domain.AssertWritable() } | Should -Throw '*Type the ticket of the change of corp.contoso.com first.*'
                $env:PSGPOTOOLS_TEST_TICKET = 'CHG0001'
                { $Domain.AssertWritable() } | Should -Not -Throw
                $Details = @{ From = $Name }
                Write-PSGPOAuditEntry -Directory $Directory -Action 'RenameGpo' -Target $Gpo.DisplayName -Gpo $Gpo -Details $Details
                $Line = @(Get-PSGPOAuditLog -Path (Get-PSGPOAuditPath) -Action 'RenameGpo' | Where-Object Target -EQ 'Renamed by the test')[0]
                $Line.Details.Ticket | Should -Be 'CHG0001' -Because 'the add-on completes the line, the one that fails leaves it'
                $Line.Details.From | Should -Be $Name
                $Details.ContainsKey('Ticket') | Should -BeFalse -Because 'the table of the caller is not changed'
            } finally { $env:PSGPOTOOLS_TEST_TICKET = $Before }
        }

        It 'Gives the console the fields of the add-ons, checked, in the language of the interface' {
            $Field = @{ Name = 'Ticket'; Label = @{ 'en-US' = 'Ticket'; 'fr-FR' = 'Billet' }; Placeholder = 'CHG0000000'; ToolTip = 'The ticket of the change'; Width = 140; Get = { 'CHG1' }; Set = { param($Value) } }
            $null = Register-PSGPOAddOn -Name 'HMAD.Field' -Version '1.0' -Contract 1 -ConsoleField $Field
            $script:PSGPOAddOn.Loaded = $true
            $Fields = @(Get-PSGPOAddOnConsoleField)
            $Fields.Count | Should -Be 1
            $Fields[0].Label | Should -Be 'Ticket'
            $Fields[0].Placeholder | Should -Be 'CHG0000000'
            $Fields[0].Width | Should -Be 140
            & $Fields[0].Get | Should -Be 'CHG1'
            $Before = $script:PSGPOLanguage
            try { $script:PSGPOLanguage = 'fr-FR'; @(Get-PSGPOAddOnConsoleField)[0].Label | Should -Be 'Billet' } finally { $script:PSGPOLanguage = $Before }

            $Set = { param($Value) }
            { Register-PSGPOAddOn -Name 'HMAD.Field1' -Version '1.0' -Contract 1 -ConsoleField @{ Name = 'a b'; Label = 'x'; Get = $Set; Set = $Set } } | Should -Throw '*is not letters and digits*'
            { Register-PSGPOAddOn -Name 'HMAD.Field2' -Version '1.0' -Contract 1 -ConsoleField @{ Name = 'T'; Get = $Set; Set = $Set } } | Should -Throw '*has no Label*'
            { Register-PSGPOAddOn -Name 'HMAD.Field3' -Version '1.0' -Contract 1 -ConsoleField @{ Name = 'T'; Label = 'x'; Set = $Set } } | Should -Throw '*its Get is not a scriptblock*'
            { Register-PSGPOAddOn -Name 'HMAD.Field4' -Version '1.0' -Contract 1 -ConsoleField @{ Name = 'T'; Label = 'x'; Get = $Set; Set = $Set; Width = 20 } } | Should -Throw '*Width*is not 80 to 400 pixels*'
            { Register-PSGPOAddOn -Name 'HMAD.Field5' -Version '1.0' -Contract 1 -ConsoleField @{ Name = 'T'; Label = 'x'; Get = $Set; Set = $Set }, @{ Name = 'T'; Label = 'y'; Get = $Set; Set = $Set } } | Should -Throw '*gives the field T twice*'
        }

        It 'Gives the audit log window the columns of the add-ons, checked, three at most, in the language of the interface' {
            $Get = { param($Entry) $Entry.Details.Ticket }
            $null = Register-PSGPOAddOn -Name 'HMAD.Columns' -Version '1.0' -Contract 1 -AuditColumn @(
                @{ Name = 'Ticket'; Header = @{ 'en-US' = 'Ticket'; 'fr-FR' = 'Billet' }; Width = 110; Filter = $true; All = @{ 'en-US' = 'All the tickets'; 'fr-FR' = 'Tous les billets' }; Get = $Get }
                @{ Name = 'Site'; Header = 'Site'; Get = $Get }
            )
            $null = Register-PSGPOAddOn -Name 'HMAD.Columns2' -Version '1.0' -Contract 1 -AuditColumn @{ Name = 'Team'; Header = 'Team'; Filter = $true; Get = $Get }, @{ Name = 'Extra'; Header = 'Extra'; Get = $Get }
            $script:PSGPOAddOn.Loaded = $true
            $Columns = @(Get-PSGPOAddOnAuditColumn)
            $Columns.Count | Should -Be 3 -Because 'the window has three places for the columns of the add-ons'
            $Columns.Name | Should -Be 'Ticket', 'Site', 'Team'
            $Columns[0].Header | Should -Be 'Ticket'
            $Columns[0].Width | Should -Be 110
            $Columns[0].Filter | Should -BeTrue
            $Columns[0].All | Should -Be 'All the tickets'
            $Columns[1].Width | Should -Be 130
            $Columns[1].Filter | Should -BeFalse
            $Columns[2].All | Should -Be 'Team: all'
            & $Columns[0].Get ([pscustomobject]@{ Details = @{ Ticket = 'CHG1' } }) | Should -Be 'CHG1'
            $Before = $script:PSGPOLanguage
            try {
                $null = Set-PSGPOLanguage -Language 'fr-FR'
                $French = @(Get-PSGPOAddOnAuditColumn)
                $French[0].Header | Should -Be 'Billet'
                $French[0].All | Should -Be 'Tous les billets'
                $French[2].All | Should -Be 'Team : toutes les valeurs'
            } finally { $null = Set-PSGPOLanguage -Language $(if ($Before) { $Before } else { 'en-US' }) }

            { Register-PSGPOAddOn -Name 'HMAD.Column1' -Version '1.0' -Contract 1 -AuditColumn 'Ticket' } | Should -Throw '*each column is a hashtable*'
            { Register-PSGPOAddOn -Name 'HMAD.Column2' -Version '1.0' -Contract 1 -AuditColumn @{ Name = 'a b'; Header = 'x'; Get = $Get } } | Should -Throw '*is not letters and digits*'
            { Register-PSGPOAddOn -Name 'HMAD.Column3' -Version '1.0' -Contract 1 -AuditColumn @{ Name = 'T'; Get = $Get } } | Should -Throw '*has no Header*'
            { Register-PSGPOAddOn -Name 'HMAD.Column4' -Version '1.0' -Contract 1 -AuditColumn @{ Name = 'T'; Header = 'x'; Get = 'Ticket' } } | Should -Throw '*its Get is not a scriptblock*'
            { Register-PSGPOAddOn -Name 'HMAD.Column5' -Version '1.0' -Contract 1 -AuditColumn @{ Name = 'T'; Header = 'x'; Get = $Get; Width = 1000 } } | Should -Throw '*Width*is not 60 to 400 pixels*'
            { Register-PSGPOAddOn -Name 'HMAD.Column6' -Version '1.0' -Contract 1 -AuditColumn @{ Name = 'T'; Header = 'x'; Get = $Get }, @{ Name = 'T'; Header = 'y'; Get = $Get } } | Should -Throw '*gives the column T twice*'
            @($script:PSGPOAddOn.Items | Where-Object Name -Match '^HMAD\.Column\d$') | Should -BeNullOrEmpty
        }

        It 'Tells the approver what the add-ons say, and lets an add-on refuse an approval before anything is written' {
            $Before = $env:PSGPOTOOLS_TEST_TICKET
            try {
                $env:PSGPOTOOLS_TEST_TICKET = $null
                Add-PSGPOAddOnItem -Name 'HMAD.Approval' -Version '1.0' -Contract 1 -State Loaded -ApprovalNote {
                    param($Directory, $Gpo)
                    "Request of $($Gpo.DisplayName): CHG0001"
                    ''
                    'Created by bob'
                } -BeforeApproval {
                    param($Directory, $Gpo)
                    if ($env:PSGPOTOOLS_TEST_TICKET -ne 'CHG0001') { throw "The approval of the GPO '$($Gpo.DisplayName)' needs the ticket CHG0001." }
                }
                Add-PSGPOAddOnItem -Name 'HMAD.Mute' -Version '1.0' -Contract 1 -State Loaded -ApprovalNote { throw 'no note here' }
                $script:PSGPOAddOn.Loaded = $true
                $Directory = Import-PSGPODirectory -Path $script:SamplePath
                $Directory.IsReadOnly = $false
                $Gpo = @($Directory.Gpos)[0]
                @(Get-PSGPOAddOnApprovalNote -Directory $Directory -Gpo $Gpo) | Should -Be "Request of $($Gpo.DisplayName): CHG0001", 'Created by bob' -Because 'the empty lines are left out, and the add-on that fails tells nothing'

                $Backups = Join-Path $TestDrive 'approval-backups'
                $Approval = @{ Directory = $Directory; Gpo = $Gpo; CreatorRights = 'ReadOnly'; ApplyTo = [pscustomobject]@{ Name = 'Authenticated Users'; Sid = 'S-1-5-11' }; BackupPath = $Backups }
                { Invoke-PSGPOApproval @Approval } | Should -Throw "*The approval of the GPO '$($Gpo.DisplayName)' needs the ticket CHG0001.*"
                Test-Path -LiteralPath $Backups | Should -BeFalse -Because 'nothing is done once the add-on refuses'
            } finally { $env:PSGPOTOOLS_TEST_TICKET = $Before }
        }

        It 'Gives an add-on the language of the interface, and the languages HMAD has' {
            $Before = $script:PSGPOLanguage
            try {
                $null = Set-PSGPOLanguage -Language 'en-US'
                Get-PSGPOInterfaceLanguage | Should -Be 'en-US'
                $null = Set-PSGPOLanguage -Language 'fr-CA'
                Get-PSGPOInterfaceLanguage | Should -Be 'fr-FR' -Because 'the translation of the same language'
                @(Get-PSGPOInterfaceLanguage -ListAvailable) | Should -Contain 'en-US'
                @(Get-PSGPOInterfaceLanguage -ListAvailable) | Should -Contain 'fr-FR'
            } finally { $null = Set-PSGPOLanguage -Language $(if ($Before) { $Before } else { 'en-US' }) }
        }

        It 'Refuses a format of report that does not fit: the add-on is not loaded' {
            $Save = { param($Html, $Path) }
            { Register-PSGPOAddOn -Name 'HMAD.Format1' -Version '1.0' -Contract 1 -ReportFormat 'pdf' } | Should -Throw '*each format is a hashtable*'
            { Register-PSGPOAddOn -Name 'HMAD.Format2' -Version '1.0' -Contract 1 -ReportFormat @{ Name = 'Page'; Extension = 'htm'; TypeName = 'x'; Save = $Save } } | Should -Throw '*.htm is a format of HMAD*'
            { Register-PSGPOAddOn -Name 'HMAD.Format3' -Version '1.0' -Contract 1 -ReportFormat @{ Name = 'P'; Extension = 'p d f'; TypeName = 'x'; Save = $Save } } | Should -Throw '*is not letters and digits*'
            { Register-PSGPOAddOn -Name 'HMAD.Format4' -Version '1.0' -Contract 1 -ReportFormat @{ Name = 'P'; Extension = 'pdf'; Save = $Save } } | Should -Throw '*has no TypeName*'
            { Register-PSGPOAddOn -Name 'HMAD.Format5' -Version '1.0' -Contract 1 -ReportFormat @{ Name = 'P'; Extension = 'pdf'; TypeName = 'x'; Save = 'print' } } | Should -Throw '*Save is not a scriptblock*'
            { Register-PSGPOAddOn -Name 'HMAD.Format6' -Version '1.0' -Contract 1 -ReportFormat @{ Name = 'A'; Extension = 'pdf'; TypeName = 'x'; Save = $Save }, @{ Name = 'B'; Extension = 'PDF'; TypeName = 'y'; Save = $Save } } | Should -Throw '*extension .pdf twice*'
            @($script:PSGPOAddOn.Items | Where-Object Name -Like 'HMAD.Format*') | Should -BeNullOrEmpty
        }
    }
}
