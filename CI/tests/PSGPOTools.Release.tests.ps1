#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The supply chain of a release: the build reproducible (the same bytes from the same sources,
# whatever the computer and its culture), the package of a release (CI/05_Package.ps1): its files,
# its archive and SHA256SUMS, its Authenticode signature and catalog (Windows), its Debian package and
# their APT repository (Linux, with dpkg-deb, apt-ftparchive and gpg), and the workflows that test and
# publish it. CI/Test-DebianPackage.sh installs the package with apt (the job test-debian of the CI).
BeforeDiscovery {
    $Commands = { param([string[]]$Name) $IsLinux -and @(Get-Command -Name $Name -CommandType Application -ErrorAction Ignore | Select-Object -ExpandProperty Name -Unique).Count -eq $Name.Count }
    $NoDebian = -not (& $Commands 'dpkg-deb')
    $NoApt = -not (& $Commands 'dpkg-deb', 'apt-ftparchive', 'gpg', 'gpgconf')
}

BeforeAll {
    $Root = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
    $Sha256 = { param([byte[]]$Bytes) [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($Bytes)).ToLowerInvariant() }
}

Describe 'Build of the module' {
    BeforeAll {
        # A copy of what the build reads: the sources, the build scripts, the manifest.
        $Copy = Join-Path $TestDrive 'repository'
        $null = New-Item -ItemType Directory -Path (Join-Path $Copy 'CI'), (Join-Path $Copy 'HMAD') -Force
        Copy-Item -LiteralPath (Join-Path $Root 'CI' '03_Build.ps1'), (Join-Path $Root 'CI' '03_postContent.ps1') -Destination (Join-Path $Copy 'CI')
        Copy-Item -LiteralPath (Join-Path $Root 'Code') -Destination $Copy -Recurse
        Copy-Item -LiteralPath (Join-Path $Root 'HMAD' 'HMAD.psd1') -Destination (Join-Path $Copy 'HMAD')
        $Build = {
            param([string]$Culture)
            $null = & pwsh -NoProfile -Command "[cultureinfo]::CurrentCulture = '$Culture'; & '$(Join-Path $Copy 'CI' '03_Build.ps1')'" 2>&1
            , [System.IO.File]::ReadAllBytes((Join-Path $Copy 'HMAD' 'HMAD.psm1'))
        }
        $First = & $Build 'en-US'
        $Text = [System.Text.Encoding]::UTF8.GetString($First)
    }

    It 'Gives the same bytes from the same sources, whatever the culture of the computer' {
        & $Sha256 (& $Build 'tr-TR') | Should -Be (& $Sha256 $First)
    }

    It 'Gives the module of the repository, built from them' {
        & $Sha256 ([System.IO.File]::ReadAllBytes((Join-Path $Root 'HMAD' 'HMAD.psm1'))) | Should -Be (& $Sha256 $First)
    }

    It 'Writes no date, LF line endings and no BOM, the sources in the order of their names' {
        ($Text -split "`n")[0] | Should -Be '# Generated from Code/ by CI/03_Build.ps1 (build of Nicolas BAUDIN): edit Code/, not this file.'
        $Text.Contains("`r") | Should -BeFalse
        $First[0] | Should -Not -Be 0xEF
        # Classes, then the private functions, then the public ones, each by name.
        $Text.IndexOf('class GPOToolsDirectory') | Should -BeLessThan $Text.IndexOf('function Get-PSGPOHealthData')
        $Text.IndexOf('function Get-PSGPOHealthData') | Should -BeLessThan $Text.IndexOf('function Get-PSGPOSysvolLocation')
        $Text.IndexOf('function Get-PSGPOSysvolLocation') | Should -BeLessThan $Text.IndexOf('function Approve-PSGPO')
        $Text.IndexOf('function Approve-PSGPO') | Should -BeLessThan $Text.IndexOf('function Test-PSGPOHealth')
    }
}

Describe 'Package of a release' {
    BeforeAll {
        $Data = Import-PowerShellDataFile -Path (Join-Path $Root 'HMAD' 'HMAD.psd1')
        $Version = "$($Data.ModuleVersion)$(if ($Data.PrivateData.PSData.Prerelease) { "-$($Data.PrivateData.PSData.Prerelease)" })"
        $Release = Join-Path $TestDrive 'release'
        $Result = & (Join-Path $Root 'CI' '05_Package.ps1') -OutputPath $Release -Rid @() 6>$null
        $Sums = @(Get-Content -LiteralPath (Join-Path $Release 'SHA256SUMS'))
    }

    It 'Makes the package of the PowerShell Gallery: the module without the Avalonia runtime, with its license' {
        $Result.Package | Should -Be (Join-Path $Release 'HMAD')
        foreach ($Name in 'HMAD.psm1', 'HMAD.psd1', 'LICENSE', 'NOTICE', 'Avalonia/Get-AvaloniaBinaries.ps1', 'Resources/AvaloniaPackages.json') {
            Test-Path -LiteralPath (Join-Path $Result.Package $Name) | Should -BeTrue -Because "$Name is part of the package"
        }
        Test-Path -LiteralPath (Join-Path $Result.Package 'Avalonia' 'bin') | Should -BeFalse
        (Get-FileHash -LiteralPath (Join-Path $Result.Package 'HMAD.psm1')).Hash | Should -Be (Get-FileHash -LiteralPath (Join-Path $Root 'HMAD' 'HMAD.psm1')).Hash
    }

    It 'Archives the package in a folder of its name' {
        $Result.Archives | Should -Be @(Join-Path $Release "HMAD-$Version.zip")
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $Zip = [System.IO.Compression.ZipFile]::OpenRead($Result.Archives[0])
        try { $Entries = @($Zip.Entries | Where-Object { $_.Name } | ForEach-Object FullName) } finally { $Zip.Dispose() }
        $Files = @(Get-ChildItem -LiteralPath $Result.Package -Recurse -File | ForEach-Object { 'HMAD/' + ($_.FullName.Substring($Result.Package.Length + 1) -replace '\\', '/') })
        @($Entries | Sort-Object) | Should -Be @($Files | Sort-Object)
    }

    It 'Writes the SHA-256 of each file of the package and of the archive, as sha256sum does' {
        $Sums | Should -Contain "$(& $Sha256 ([System.IO.File]::ReadAllBytes((Join-Path $Result.Package 'HMAD.psm1'))))  HMAD/HMAD.psm1"
        $Sums[-1] | Should -Be "$(& $Sha256 ([System.IO.File]::ReadAllBytes($Result.Archives[0])))  HMAD-$Version.zip"
        foreach ($Line in $Sums) {
            $Line | Should -Match '^[0-9a-f]{64}  [^ ].*$'
            $Hash, $Name = $Line -split '  ', 2
            & $Sha256 ([System.IO.File]::ReadAllBytes((Join-Path $Release $Name))) | Should -Be $Hash -Because $Name
        }
        $Sums.Count | Should -Be (@(Get-ChildItem -LiteralPath $Result.Package -Recurse -File).Count + 1)
    }

    It 'Refuses a folder that is not empty' {
        { & (Join-Path $Root 'CI' '05_Package.ps1') -OutputPath $Release -Rid @() } | Should -Throw "$Release is not empty*"
    }

    It 'Signs the scripts of the package, and the catalog of all its files, with the certificate given' -Skip:(-not $IsWindows) {
        # A self-signed code signing certificate, for the test only: not trusted, but signing.
        $Key = [System.Security.Cryptography.RSA]::Create(3072)
        $Request = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=HMAD test signing', $Key, [System.Security.Cryptography.HashAlgorithmName]::SHA256, [System.Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $Usages = [System.Security.Cryptography.OidCollection]::new()
        $null = $Usages.Add([System.Security.Cryptography.Oid]::new('1.3.6.1.5.5.7.3.3'))
        $Request.CertificateExtensions.Add([System.Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension]::new($Usages, $false))
        $Certificate = $Request.CreateSelfSigned([datetimeoffset]::Now.AddDays(-1), [datetimeoffset]::Now.AddDays(1))
        $Pfx = Join-Path $TestDrive 'signing.pfx'
        [System.IO.File]::WriteAllBytes($Pfx, $Certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx, 'test'))
        $Signed = Join-Path $TestDrive 'signed'
        $Package = (& (Join-Path $Root 'CI' '05_Package.ps1') -OutputPath $Signed -Rid @() -CertificatePath $Pfx -CertificatePassword (ConvertTo-SecureString 'test' -AsPlainText -Force) -TimestampServer '' 6>$null).Package
        foreach ($Name in 'HMAD.psm1', 'HMAD.psd1', 'Avalonia/Get-AvaloniaBinaries.ps1') {
            (Get-AuthenticodeSignature -LiteralPath (Join-Path $Package $Name)).SignerCertificate.Thumbprint | Should -Be $Certificate.Thumbprint -Because "$Name is signed"
        }
        $Catalog = Join-Path $Package 'HMAD.cat'
        (Get-AuthenticodeSignature -LiteralPath $Catalog).SignerCertificate.Thumbprint | Should -Be $Certificate.Thumbprint
        Test-FileCatalog -Path $Package -CatalogFilePath $Catalog | Should -Be 'Valid'
        @(Get-Content -LiteralPath (Join-Path $Signed 'SHA256SUMS')) | Should -Contain "$(& $Sha256 ([System.IO.File]::ReadAllBytes($Catalog)))  HMAD/HMAD.cat"
        # A file of the package changed: the catalog says it.
        Add-Content -LiteralPath (Join-Path $Package 'Resources' 'WmiFilters.json') -Value ' '
        Test-FileCatalog -Path $Package -CatalogFilePath $Catalog | Should -Be 'ValidationFailed'
    }

    It 'Signs only on Windows' -Skip:$IsWindows {
        { & (Join-Path $Root 'CI' '05_Package.ps1') -OutputPath (Join-Path $TestDrive 'linux') -Rid @() -CertificatePath (Join-Path $TestDrive 'none.pfx') } |
            Should -Throw 'Authenticode signatures and catalogs are made on Windows.'
    }
}

Describe 'Version of a release' {
    It 'Takes a label and one digit for a preview, which every tool sorts the same: <Prerelease>' -ForEach @(
        @{ Prerelease = 'preview9'; Taken = $true }, @{ Prerelease = 'rc1'; Taken = $true }, @{ Prerelease = 'beta'; Taken = $true }
        @{ Prerelease = 'preview10'; Taken = $false }, @{ Prerelease = 'Preview2'; Taken = $false }) {
        $Copy = Join-Path $TestDrive "version-$Prerelease"
        $null = New-Item -ItemType Directory -Path (Join-Path $Copy 'CI'), (Join-Path $Copy 'HMAD')
        Copy-Item -LiteralPath (Join-Path $Root 'CI' '04_Publish.ps1') -Destination (Join-Path $Copy 'CI')
        Set-Content -LiteralPath (Join-Path $Copy 'HMAD' 'HMAD.psd1') -Value "@{ ModuleVersion = '1.0.0'; PrivateData = @{ PSData = @{ Prerelease = '$Prerelease' } } }"
        Set-Content -LiteralPath (Join-Path $Copy 'CHANGELOG.md') -Value '# HMAD Release History'
        # The check after the one of the version: the section of the changelog.
        { & (Join-Path $Copy 'CI' '04_Publish.ps1') -Tag "v1.0.0-$Prerelease" 6>$null } | Should -Throw $(if ($Taken) { '*has no section*' } else { '*one digit at most*' })
    }

    It 'Is the version the documentation installs' {
        $Data = Import-PowerShellDataFile -LiteralPath (Join-Path $Root 'HMAD' 'HMAD.psd1')
        $Version = "$($Data.ModuleVersion)$(if ($Data.PrivateData.PSData.Prerelease) { "-$($Data.PrivateData.PSData.Prerelease)" })"
        foreach ($Page in Get-ChildItem -Path (Join-Path $Root 'docs' '*' 'getting-started' '*.md')) {
            # The files of a release and its tag, not those written <version>; -win-x64 is a platform.
            foreach ($Name in [regex]::Matches((Get-Content -LiteralPath $Page.FullName -Raw), '(?:HMAD-|hmad_|--branch v|refs/tags/v)(\d+\.\d+\.\d+(?:-(?!(?:win|linux|osx)-)[a-z]+\d?)?)')) {
                $Name.Groups[1].Value | Should -BeExactly $Version -Because "$($Page.FullName) has $($Name.Value)"
            }
        }
    }
}

Describe 'Debian package of a release' -Skip:$NoDebian {
    BeforeAll {
        $Release = Join-Path $TestDrive 'debian'
        $null = & (Join-Path $Root 'CI' '05_Package.ps1') -OutputPath $Release -Rid @() 6>$null
        $Data = Import-PowerShellDataFile -Path (Join-Path $Release 'HMAD' 'HMAD.psd1')
        $Prerelease = "$($Data.PrivateData.PSData.Prerelease)"
        $Version = "$($Data.ModuleVersion)$(if ($Prerelease) { "-$Prerelease" })"
        # The archives of the platforms, without downloading their runtime: the module only.
        foreach ($Rid in 'linux-x64', 'linux-arm64') { Copy-Item -LiteralPath (Join-Path $Release "HMAD-$Version.zip") -Destination (Join-Path $Release "HMAD-$Version-$Rid.zip") }
        $env:SOURCE_DATE_EPOCH = '1767225600'
        $Result = & (Join-Path $Root 'CI' '06_Debian.ps1') -ReleasePath $Release 6>$null
        $Package = Join-Path $Release "hmad_${Version}_amd64.deb"
        $Listed = @(dpkg-deb --contents $Package)
        $Tree = Join-Path $TestDrive 'tree'
        dpkg-deb --raw-extract $Package $Tree
    }
    AfterAll { $env:SOURCE_DATE_EPOCH = $null }

    It 'Is made for each architecture, a preview before its version' {
        @($Result.Packages | Split-Path -Leaf) | Should -Be @("hmad_${Version}_amd64.deb", "hmad_${Version}_arm64.deb")
        foreach ($Name in 'amd64', 'arm64') {
            $File = Join-Path $Release "hmad_${Version}_$Name.deb"
            dpkg-deb --field $File Package | Should -Be 'hmad'
            dpkg-deb --field $File Architecture | Should -Be $Name
            dpkg-deb --field $File Version | Should -Be ($Version -replace '-', '~')
        }
        # The same order for apt as for HMAD and the PowerShell Gallery (semantic versions).
        $Order = '1.0.0-preview1', '1.0.0-preview2', '1.0.0-preview9', '1.0.0-rc1', '1.0.0', '1.0.1-preview1'
        for ($Index = 1; $Index -lt $Order.Count; $Index++) {
            dpkg --compare-versions $Order[$Index - 1].Replace('-', '~') lt $Order[$Index].Replace('-', '~'); $LASTEXITCODE | Should -Be 0 -Because $Order[$Index]
            [semver]$Order[$Index - 1] -lt [semver]$Order[$Index] | Should -BeTrue -Because $Order[$Index]
        }
    }

    It 'Has the module of the release, file for file, and belongs to root' {
        $Module = Join-Path $Release 'HMAD'
        $Installed = Join-Path $Tree 'usr' 'lib' 'hmad' 'Modules' 'HMAD'
        $Files = @(Get-ChildItem -LiteralPath $Module -Recurse -File | ForEach-Object { $_.FullName.Substring($Module.Length + 1) } | Sort-Object)
        @(Get-ChildItem -LiteralPath $Installed -Recurse -File | ForEach-Object { $_.FullName.Substring($Installed.Length + 1) } | Sort-Object) | Should -Be $Files
        foreach ($Name in $Files) { (Get-FileHash -LiteralPath (Join-Path $Installed $Name)).Hash | Should -Be (Get-FileHash -LiteralPath (Join-Path $Module $Name)).Hash -Because $Name }
        @($Listed | Where-Object { $_ -notmatch '^\S+ root/root ' }) | Should -BeNullOrEmpty
        @($Listed | Where-Object { $_ -notmatch '^(drwxr-xr-x|-rw-r--r--) ' -and $_ -notmatch '^-rwxr-xr-x .* \./usr/bin/hmad$' }) | Should -BeNullOrEmpty
        @($Listed | Where-Object { $_ -match ' \./usr/local' }) | Should -BeNullOrEmpty
    }

    It 'Has its scripts, its menu entry, its icon, its manual page and its license' {
        foreach ($Script in 'usr/bin/hmad', 'DEBIAN/postinst', 'DEBIAN/postrm') {
            sh -n (Join-Path $Tree $Script); $LASTEXITCODE | Should -Be 0 -Because $Script
        }
        $Menu = Get-Content -LiteralPath (Join-Path $Tree 'usr/share/applications/hmad.desktop')
        $Menu | Should -Contain 'Exec=hmad'
        $Menu | Should -Contain 'Icon=hmad'
        foreach ($Name in 'usr/share/icons/hicolor/256x256/apps/hmad.png', 'usr/share/man/man1/hmad.1.gz', 'usr/share/doc/hmad/copyright', 'usr/share/doc/hmad/changelog.gz', 'usr/lib/hmad/hmad.ps1') {
            Test-Path -LiteralPath (Join-Path $Tree $Name) | Should -BeTrue -Because $Name
        }
        Get-Content -LiteralPath (Join-Path $Tree 'DEBIAN/control') -Raw | Should -Not -Match '@[A-Z]+@'
        Push-Location -LiteralPath $Tree
        try { md5sum --check --quiet DEBIAN/md5sums; $LASTEXITCODE | Should -Be 0 } finally { Pop-Location }
    }

    It 'Is in SHA256SUMS once, and has the same bytes when it is made again' {
        $First = (Get-FileHash -LiteralPath $Package).Hash
        $null = & (Join-Path $Root 'CI' '06_Debian.ps1') -ReleasePath $Release -Architecture amd64 6>$null
        (Get-FileHash -LiteralPath $Package).Hash | Should -Be $First
        $Sums = @(Get-Content -LiteralPath (Join-Path $Release 'SHA256SUMS'))
        @($Sums | Where-Object { $_ -like '*.deb' }).Count | Should -Be 2
        $Sums | Should -Contain "$($First.ToLowerInvariant())  hmad_${Version}_amd64.deb"
    }

    It 'Is not made without the archive of its platform' {
        $Empty = Join-Path $TestDrive 'no-archive'
        $null = New-Item -ItemType Directory -Path $Empty
        Copy-Item -LiteralPath (Join-Path $Release 'HMAD') -Destination $Empty -Recurse
        Copy-Item -LiteralPath (Join-Path $Release 'SHA256SUMS') -Destination $Empty
        { & (Join-Path $Root 'CI' '06_Debian.ps1') -ReleasePath $Empty -Architecture amd64 6>$null } | Should -Throw '*linux-x64.zip is not there*'
    }
}

Describe 'APT repository of the packages' -Skip:$NoApt {
    BeforeAll {
        # Two packages with nothing in them: a version and a preview; a key for the test only.
        $Packages = Join-Path $TestDrive 'packages'
        foreach ($Version in '1.0.0', '1.1.0-preview1') {
            $Tree = Join-Path $TestDrive "tree-$Version" 'DEBIAN'
            $null = New-Item -ItemType Directory -Path $Tree, (Join-Path $Packages "v$Version") -Force
            Set-Content -LiteralPath (Join-Path $Tree 'control') -Value 'Package: hmad', "Version: $($Version -replace '-', '~')", 'Architecture: amd64', 'Maintainer: Test <test@example.com>', 'Description: Test'
            $null = dpkg-deb --root-owner-group --build (Split-Path -Parent $Tree) (Join-Path $Packages "v$Version" "hmad_${Version}_amd64.deb")
        }
        $KeyFolder = Join-Path ([System.IO.Path]::GetTempPath()) "hmad-gpg-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
        $FormerHome = $env:GNUPGHOME
        $NewKey = {
            param([string]$Name)
            $env:GNUPGHOME = Join-Path $KeyFolder $Name
            $null = New-Item -ItemType Directory -Path $env:GNUPGHOME -Force
            chmod 700 $env:GNUPGHOME
            gpg --batch --quiet --passphrase '' --quick-generate-key "HMAD test $Name" rsa3072 sign 1d 2>$null
            $Path = Join-Path $TestDrive "$Name.asc"
            Set-Content -LiteralPath $Path -Value (gpg --batch --armor --export "HMAD test $Name" 2>$null)
            $Path
        }
        $OtherKey = & $NewKey 'other'
        $Key = & $NewKey 'repository'
        $Repository = Join-Path $TestDrive 'apt'
        $Result = & (Join-Path $Root 'CI' '07_AptRepository.ps1') -PackagePath $Packages -OutputPath $Repository -PublicKeyPath $Key 6>$null
        $Listed = { param([string]$Suite) @(Get-Content -LiteralPath (Join-Path $Repository 'dists' $Suite 'main' 'binary-amd64' 'Packages') | Where-Object { $_ -like 'Version: *' } | Sort-Object) }
    }
    AfterAll {
        foreach ($Name in 'other', 'repository') { $env:GNUPGHOME = Join-Path $KeyFolder $Name; gpgconf --kill all }
        $env:GNUPGHOME = $FormerHome
        Remove-Item -LiteralPath $KeyFolder -Recurse -Force -ErrorAction SilentlyContinue
    }

    It 'Has the versions in the suite stable, and the previews too in the suite preview' {
        & $Listed 'stable' | Should -Be @('Version: 1.0.0')
        & $Listed 'preview' | Should -Be @('Version: 1.0.0', 'Version: 1.1.0~preview1')
        $Result.Versions | Should -Be @('1.0.0', '1.1.0~preview1')
        foreach ($Line in Get-Content -LiteralPath (Join-Path $Repository 'dists' 'preview' 'main' 'binary-amd64' 'Packages') | Where-Object { $_ -like 'Filename: *' }) {
            Test-Path -LiteralPath (Join-Path $Repository $Line.Substring(10)) | Should -BeTrue -Because $Line
        }
        Test-Path -LiteralPath (Join-Path $Repository 'dists' 'preview' 'main' 'binary-arm64' 'Packages') | Should -BeTrue -Because 'apt asks for the index of each architecture named'
    }

    It 'Has each index by its hash, for a cache that still has the former one' {
        foreach ($Suite in 'stable', 'preview') {
            $Release = Get-Content -LiteralPath (Join-Path $Repository 'dists' $Suite 'Release')
            $Release | Should -Contain 'Acquire-By-Hash: yes'
            foreach ($Architecture in 'amd64', 'arm64') {
                foreach ($Name in 'Packages', 'Packages.gz') {
                    $File = Join-Path $Repository 'dists' $Suite 'main' "binary-$Architecture" $Name
                    foreach ($Algorithm in 'SHA256', 'SHA512') {
                        $Hash = (Get-FileHash -LiteralPath $File -Algorithm $Algorithm).Hash.ToLowerInvariant()
                        @($Release | Where-Object { $_ -match "^ $Hash +\d+ main/binary-$Architecture/$([regex]::Escape($Name))$" }).Count | Should -Be 1 -Because "$Suite $Architecture $Name"
                        (Get-FileHash -LiteralPath (Join-Path (Split-Path -Parent $File) 'by-hash' $Algorithm $Hash) -Algorithm $Algorithm).Hash | Should -Be $Hash
                    }
                }
            }
            # apt takes the strongest hash of Release: each one listed has its folder.
            @($Release | Where-Object { $_ -match '^(MD5Sum|SHA\d+):' }) | Should -Be @('SHA256:', 'SHA512:')
            @($Release | Where-Object { $_ -like '*/by-hash/*' }) | Should -BeNullOrEmpty
        }
    }

    It 'Is signed with the key of the repository, which the public key checks' {
        $Keyring = Join-Path $Repository 'hmad-archive-keyring.gpg'
        foreach ($Suite in 'stable', 'preview') {
            $Signed = Join-Path $Repository 'dists' $Suite 'InRelease'
            gpg --batch --quiet --no-default-keyring --keyring $Keyring --trust-model always --verify $Signed 2>$null; $LASTEXITCODE | Should -Be 0
            $Changed = Join-Path $TestDrive "changed-$Suite"
            Set-Content -LiteralPath $Changed -Value ((Get-Content -LiteralPath $Signed -Raw) -replace 'Origin: JM2K69', 'Origin: Somebody')
            gpg --batch --quiet --no-default-keyring --keyring $Keyring --trust-model always --verify $Changed 2>$null; $LASTEXITCODE | Should -Not -Be 0
        }
    }

    It 'Is not made with another key, twice in a folder, nor with the package of something else' {
        $Script = Join-Path $Root 'CI' '07_AptRepository.ps1'
        { & $Script -PackagePath $Packages -OutputPath (Join-Path $TestDrive 'wrong-key') -PublicKeyPath $OtherKey 2>$null 6>$null } | Should -Throw
        { & $Script -PackagePath $Packages -OutputPath $Repository -PublicKeyPath $Key 6>$null } | Should -Throw '*is not empty*'
        $Tree = Join-Path $TestDrive 'tree-other' 'DEBIAN'
        $null = New-Item -ItemType Directory -Path $Tree, (Join-Path $TestDrive 'others') -Force
        Set-Content -LiteralPath (Join-Path $Tree 'control') -Value 'Package: other', 'Version: 1', 'Architecture: all', 'Maintainer: Test <test@example.com>', 'Description: Test'
        $null = dpkg-deb --root-owner-group --build (Split-Path -Parent $Tree) (Join-Path $TestDrive 'others' 'other.deb')
        { & $Script -PackagePath (Join-Path $TestDrive 'others') -OutputPath (Join-Path $TestDrive 'other-apt') -PublicKeyPath $Key 6>$null } | Should -Throw '*is not a package of HMAD*'
    }

    It 'Has the fingerprint of its key in the documentation, once the key is made' {
        $Public = Join-Path $Root 'CI' 'debian' 'hmad-archive-keyring.asc'
        $Pages = foreach ($Language in 'en', 'fr') { Get-Content -LiteralPath (Join-Path $Root 'docs' $Language 'getting-started' 'installation.md') -Raw }
        if (-not (Test-Path -LiteralPath $Public)) {
            # CI/New-AptSigningKey.ps1 writes it in place of the marker.
            foreach ($Page in $Pages) { $Page | Should -BeLike '*APT-KEY-FINGERPRINT*' }
            Set-ItResult -Skipped -Because 'the key is not made yet (CI/New-AptSigningKey.ps1)'
            return
        }
        $Fingerprint = @(gpg --batch --with-colons --show-keys $Public 2>$null | Where-Object { $_ -like 'fpr:*' } | ForEach-Object { ($_ -split ':')[9] })[0]
        foreach ($Page in $Pages) {
            $Page | Should -BeLike "*$Fingerprint*"
            $Page | Should -Not -BeLike '*APT-KEY-FINGERPRINT*'
        }
    }
}

Describe 'Workflows of the CI and of the release' {
    BeforeAll {
        $Workflows = @{}
        foreach ($File in Get-ChildItem -LiteralPath (Join-Path $Root '.github' 'workflows') -Filter '*.yml') { $Workflows[$File.Name] = Get-Content -LiteralPath $File.FullName -Raw }
    }

    It 'Pins each action to a commit' {
        foreach ($Name in $Workflows.Keys) {
            foreach ($Use in [regex]::Matches($Workflows[$Name], '(?m)^\s*-?\s*uses:\s*(\S+)')) {
                $Action = $Use.Groups[1].Value
                if ($Action.StartsWith('./')) { continue }
                $Action | Should -Match '^[\w.-]+/[\w./-]+@[0-9a-f]{40}$' -Because "$Name uses $Action"
            }
        }
        Test-Path -LiteralPath (Join-Path $Root '.github' 'dependabot.yml') | Should -BeTrue -Because 'Dependabot proposes their new versions'
    }

    It 'Pins the modules of the tests to a version' {
        foreach ($Install in [regex]::Matches($Workflows['ci.yml'], 'Install-CIModule\.ps1[^\r\n]*')) {
            $Install.Value | Should -Match '-RequiredVersion \d+\.\d+\.\d+' -Because $Install.Value
        }
    }

    It 'Gives the tests read rights only, and each job of the release its own' {
        $Workflows['ci.yml'] | Should -Match '(?m)^permissions:\r?\n  contents: read\r?$'
        $Workflows['release.yml'] | Should -Match '(?m)^permissions: \{\}\r?$'
    }

    It 'Publishes the module the tests ran, never a build of its own' {
        $Workflows['ci.yml'] | Should -Match 'name: module'
        $Workflows['release.yml'] | Should -Match 'name: module'
        $Workflows['release.yml'] | Should -Not -Match '03_Build'
        $Workflows['release.yml'] | Should -Match '05_Package\.ps1'
        $Workflows['release.yml'] | Should -Match 'subject-checksums: .*SHA256SUMS'
        $Workflows['release.yml'] | Should -Match '04_Publish\.ps1 [^\r\n]*-PackagePath'
        $Workflows['release.yml'] | Should -Match '06_Debian\.ps1 -ReleasePath release'
        $Workflows['release.yml'] | Should -Match 'subject-path: release/\*\.deb'
    }

    It 'Gives a secret to its own job only, from an environment' {
        foreach ($Name in $Workflows.Keys) {
            foreach ($Job in [regex]::Matches($Workflows[$Name], '(?ms)^  [\w-]+:\r?\n(?:    .*?|\r?\n)*?(?=^  [\w-]+:|\z)')) {
                if ($Job.Value -match '\$\{\{ secrets\.') { $Job.Value | Should -Match '(?m)^    environment:' -Because "a secret of $Name is protected by the rules of an environment" }
            }
        }
        # The key that signs the APT repository is not given to the job that runs the site generator.
        $Apt, $Build = ($Workflows['docs.yml'] -split '(?m)^  build:')[0, 1]
        $Apt | Should -Match 'secrets\.APT_SIGNING_KEY'
        $Build | Should -Not -Match 'secrets\.'
        $Apt | Should -Not -Match 'pip install'
    }

    It 'Takes a package in the APT repository only when the Release workflow built it from its tag' {
        $Workflows['docs.yml'] | Should -Match 'gh attestation verify "\$package"[^#]*--signer-workflow "\$GITHUB_REPOSITORY/\.github/workflows/release\.yml" --source-ref "refs/tags/\$tag"'
    }
}
