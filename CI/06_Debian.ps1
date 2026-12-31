#Requires -Version 7.4
<#
.SYNOPSIS
    Makes the Debian packages of a release: hmad_<version>_amd64.deb and hmad_<version>_arm64.deb.
.DESCRIPTION
    Run by the Release workflow, on Linux, once the release of GitHub has the archives that
    CI/05_Package.ps1 made, and by the CI and locally to check a release. Each package is made from the
    archive of its platform (HMAD-<version>-linux-x64.zip, HMAD-<version>-linux-arm64.zip) in
    -ReleasePath: the module of the release, with its Avalonia runtime, never another build. dpkg-deb
    makes it, without root.

    A package has the module (/usr/lib/hmad/Modules/HMAD, linked by postinst where every pwsh looks for
    modules), the command hmad, its manual page, its menu entry and its icon. Its files are in
    CI/debian.

    The version of the package is the one of the module, its prerelease after a tilde
    (1.0.0~preview1 for 1.0.0-preview1), which Debian sorts before 1.0.0. The name of the file keeps the
    hyphen: GitHub changes a tilde in the name of a file of a release.

    The packages are added to SHA256SUMS: the Release workflow attests them, and puts them and the new
    SHA256SUMS in the release.
.PARAMETER ReleasePath
    The folder CI/05_Package.ps1 made.
.PARAMETER Architecture
    The architectures of Debian; amd64 and arm64 by default.
.EXAMPLE
    ./CI/03_Build.ps1
    ./CI/05_Package.ps1 -OutputPath ./release -Rid linux-x64
    ./CI/06_Debian.ps1 -ReleasePath ./release -Architecture amd64
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$ReleasePath,

    [ValidateSet('amd64', 'arm64')]
    [string[]]$Architecture = @('amd64', 'arm64')
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
if (-not (Get-Command -Name dpkg-deb -CommandType Application -ErrorAction Ignore)) { throw 'dpkg-deb makes the packages: run this on Debian or Ubuntu.' }
$root = Split-Path -Path $PSScriptRoot -Parent
$files = Join-Path $PSScriptRoot 'debian'
$rids = @{ amd64 = 'linux-x64'; arm64 = 'linux-arm64' }
$ReleasePath = (Resolve-Path -LiteralPath $ReleasePath).Path
$sums = Join-Path $ReleasePath 'SHA256SUMS'

$data = Import-PowerShellDataFile -Path (Join-Path $ReleasePath 'HMAD' 'HMAD.psd1')
$prerelease = "$($data.PrivateData.PSData.Prerelease)".Trim()
if ($prerelease -and $prerelease -notmatch '^[0-9A-Za-z]+$') { throw "The prerelease '$prerelease' cannot be in the version of a Debian package." }
$version = if ($prerelease) { "$($data.ModuleVersion)-$prerelease" } else { "$($data.ModuleVersion)" }
$debianVersion = $version.Replace('-', '~')

# The same date in every file: the one of the commit, else the one of the archives.
$date = if ($env:SOURCE_DATE_EPOCH) { [DateTimeOffset]::FromUnixTimeSeconds($env:SOURCE_DATE_EPOCH) } else { [DateTimeOffset](Get-Item -LiteralPath $sums).LastWriteTimeUtc }

function Write-UnixText {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text.Replace("`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))
}

# Without the name of the file nor a date, as gzip -n does.
function Write-GzipText {
    param([string]$Path, [string]$Text)
    $stream = [System.IO.Compression.GZipStream]::new([System.IO.File]::Create($Path), [System.IO.Compression.CompressionLevel]::SmallestSize)
    try { $stream.Write([System.Text.UTF8Encoding]::new($false).GetBytes($Text.Replace("`r`n", "`n"))) } finally { $stream.Dispose() }
}

$work = Join-Path ([System.IO.Path]::GetTempPath()) "hmad-debian-$([guid]::NewGuid().ToString('N'))"
$packages = [System.Collections.Generic.List[string]]::new()
try {
    foreach ($name in $Architecture) {
        $archive = Join-Path $ReleasePath "HMAD-$version-$($rids[$name]).zip"
        if (-not (Test-Path -LiteralPath $archive)) { throw "$archive is not there: CI/05_Package.ps1 -Rid $($rids[$name]) makes it." }
        $tree = Join-Path $work $name
        $control = Join-Path $tree 'DEBIAN'
        $document = Join-Path $tree 'usr' 'share' 'doc' 'hmad'
        $manual = Join-Path $tree 'usr' 'share' 'man' 'man1'
        $menu = Join-Path $tree 'usr' 'share' 'applications'
        $icon = Join-Path $tree 'usr' 'share' 'icons' 'hicolor' '256x256' 'apps'
        $bin = Join-Path $tree 'usr' 'bin'
        $lib = Join-Path $tree 'usr' 'lib' 'hmad'
        $null = New-Item -ItemType Directory -Path $control, $document, $manual, $menu, $icon, $bin, (Join-Path $lib 'Modules')

        [System.IO.Compression.ZipFile]::ExtractToDirectory($archive, (Join-Path $lib 'Modules'))
        Copy-Item -LiteralPath (Join-Path $files 'hmad') -Destination $bin
        Copy-Item -LiteralPath (Join-Path $files 'hmad.ps1') -Destination $lib
        Copy-Item -LiteralPath (Join-Path $files 'hmad.desktop') -Destination $menu
        Copy-Item -LiteralPath (Join-Path $files 'copyright') -Destination $document
        Copy-Item -LiteralPath (Join-Path $root 'docs' 'assets' 'logo' 'hmad.png') -Destination (Join-Path $icon 'hmad.png')
        $day = $date.UtcDateTime.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture)
        Write-GzipText (Join-Path $manual 'hmad.1.gz') ([System.IO.File]::ReadAllText((Join-Path $files 'hmad.1')).Replace('@VERSION@', $version).Replace('@DATE@', $day))
        $entry = "hmad ($debianVersion) $(if ($prerelease) { 'preview' } else { 'stable' }); urgency=medium`n`n" +
            "  * HMAD $version`: https://github.com/JM2K69/HMAD/releases/tag/v$version`n`n" +
            " -- JM2K69 <JM2K69@users.noreply.github.com>  $($date.UtcDateTime.ToString('ddd, dd MMM yyyy HH:mm:ss', [cultureinfo]::InvariantCulture)) +0000`n"
        Write-GzipText (Join-Path $document 'changelog.gz') $entry

        # DEBIAN: the control file, the scripts of the installation, the MD5 of each file (debsums).
        $installed = @(Get-ChildItem -LiteralPath (Join-Path $tree 'usr') -Recurse -File -Force)
        $size = [int][math]::Ceiling(($installed | Measure-Object -Property Length -Sum).Sum / 1KB)
        $text = [System.IO.File]::ReadAllText((Join-Path $files 'control'))
        Write-UnixText (Join-Path $control 'control') $text.Replace('@VERSION@', $debianVersion).Replace('@ARCHITECTURE@', $name).Replace('@SIZE@', "$size")
        foreach ($script in 'postinst', 'postrm') { Copy-Item -LiteralPath (Join-Path $files $script) -Destination $control }
        $paths = [string[]]@($installed | ForEach-Object { $_.FullName.Substring($tree.Length + 1) })
        [Array]::Sort($paths, [System.StringComparer]::Ordinal)
        $hashes = foreach ($path in $paths) { "$((Get-FileHash -LiteralPath (Join-Path $tree $path) -Algorithm MD5).Hash.ToLowerInvariant())  $path`n" }
        Write-UnixText (Join-Path $control 'md5sums') (-join $hashes)

        # The archives were made on Windows: the rights are given here. Then one date everywhere.
        chmod -R 'u=rwX,go=rX' $tree
        find $tree -type f -exec chmod 0644 '{}' '+'
        chmod 0755 (Join-Path $bin 'hmad') (Join-Path $control 'postinst') (Join-Path $control 'postrm')
        find $tree -exec touch --no-dereference --date="@$($date.ToUnixTimeSeconds())" '{}' '+'

        $package = Join-Path $ReleasePath "hmad_${version}_$name.deb"
        $epoch = $env:SOURCE_DATE_EPOCH
        try {
            $env:SOURCE_DATE_EPOCH = "$($date.ToUnixTimeSeconds())"
            # xz: read by every release of Debian and Ubuntu that has PowerShell 7.4.
            $null = dpkg-deb --root-owner-group -Zxz --build $tree $package
        } finally {
            $env:SOURCE_DATE_EPOCH = $epoch
        }
        $packages.Add($package)
        Write-Host "[DEBIAN] $(Split-Path -Leaf $package): $([math]::Round((Get-Item -LiteralPath $package).Length / 1MB, 1)) MB"
    }
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

# SHA256SUMS: a line for each package, instead of the one of a former run.
$names = @($packages | ForEach-Object { Split-Path -Leaf $_ })
$lines = @(Get-Content -LiteralPath $sums | Where-Object { ($_ -split '  ', 2)[1] -notin $names })
$lines += @($packages | ForEach-Object { "$((Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToLowerInvariant())  $(Split-Path -Leaf $_)" })
Write-UnixText $sums (($lines -join "`n") + "`n")
[pscustomobject]@{ Version = $debianVersion; Packages = $packages.ToArray() }
