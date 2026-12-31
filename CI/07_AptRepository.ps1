#Requires -Version 7.4
<#
.SYNOPSIS
    Makes the signed APT repository of HMAD from the Debian packages of its releases.
.DESCRIPTION
    Run by the Documentation workflow, which publishes it beside the documentation (<site>/apt), and
    by the CI, which installs HMAD from it. In -OutputPath:
    - pool/main/h/hmad/: the packages;
    - dists/stable/: the index of the versions, without the previews;
    - dists/preview/: the index of every version, the previews too;
    - hmad-archive-keyring.gpg: the public key, for the computers that install HMAD;
    - index.html: where to read how to use it.

    The two suites follow what HMAD does with its updates: a computer with a version is never
    proposed a preview.

    The indexes are signed with the private key of -PublicKeyPath, which must be in the keyring of
    gpg (GNUPGHOME): the signature of another key is refused, and what was signed is checked with the
    public key alone.
.PARAMETER PackagePath
    A folder with the packages (hmad_<version>_<architecture>.deb), in it or below it.
.PARAMETER OutputPath
    The folder of the repository, empty or not there.
.PARAMETER PublicKeyPath
    The public key of the repository (ASCII armor); CI/debian/hmad-archive-keyring.asc by default.
.EXAMPLE
    ./CI/07_AptRepository.ps1 -PackagePath ./release -OutputPath ./site/apt
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$PackagePath,

    [Parameter(Mandatory)] [string]$OutputPath,

    [string]$PublicKeyPath = (Join-Path $PSScriptRoot 'debian' 'hmad-archive-keyring.asc')
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
foreach ($command in 'apt-ftparchive', 'dpkg-deb', 'gpg') {
    if (-not (Get-Command -Name $command -CommandType Application -ErrorAction Ignore)) { throw "$command is missing: run this on Debian or Ubuntu, with apt-utils and gpg." }
}
if ((Test-Path -LiteralPath $OutputPath) -and @(Get-ChildItem -LiteralPath $OutputPath -Force).Count) { throw "$OutputPath is not empty: give an empty folder, the repository is made there." }
$OutputPath = (New-Item -ItemType Directory -Path $OutputPath -Force).FullName
$PublicKeyPath = (Resolve-Path -LiteralPath $PublicKeyPath).Path
$fingerprint = @(gpg --batch --with-colons --show-keys $PublicKeyPath | Where-Object { $_ -like 'fpr:*' } | ForEach-Object { ($_ -split ':')[9] })[0]
if (-not $fingerprint) { throw "$PublicKeyPath has no public key." }

$suites = [ordered]@{ stable = 'The versions of HMAD'; preview = 'The versions of HMAD and their previews' }
$architectures = 'amd64', 'arm64'

# The packages, each once: a version is published with the same bytes, or apt refuses it.
$pool = Join-Path $OutputPath 'pool' 'main' 'h' 'hmad'
$null = New-Item -ItemType Directory -Path $pool
$found = @(Get-ChildItem -LiteralPath $PackagePath -Recurse -File -Filter '*.deb')
if (-not $found.Count) { throw "$PackagePath has no Debian package." }
foreach ($file in $found) {
    if ((dpkg-deb --field $file.FullName Package) -ne 'hmad') { throw "$($file.Name) is not a package of HMAD." }
    $target = Join-Path $pool $file.Name
    if (Test-Path -LiteralPath $target) { throw "$($file.Name) is there twice in $PackagePath." }
    Copy-Item -LiteralPath $file.FullName -Destination $target
}

$utf8 = [System.Text.UTF8Encoding]::new($false)
Push-Location -LiteralPath $OutputPath
try {
    # One paragraph for each package, as apt-ftparchive writes them: its control file, its path in
    # the repository, its size and its hashes.
    $paragraphs = foreach ($text in ((apt-ftparchive packages pool/main) -join "`n") -split '\n\n+') {
        if (-not $text.Trim()) { continue }
        [pscustomobject]@{
            Version      = [regex]::Match($text, '(?m)^Version: (.+)$').Groups[1].Value
            Architecture = [regex]::Match($text, '(?m)^Architecture: (.+)$').Groups[1].Value
            Text         = $text.Trim("`n")
        }
    }
    foreach ($suite in $suites.Keys) {
        $folder = Join-Path 'dists' $suite
        # A tilde in the version of a package: a preview.
        $listed = @($paragraphs | Where-Object { $suite -eq 'preview' -or -not $_.Version.Contains('~') })
        foreach ($architecture in $architectures) {
            $index = New-Item -ItemType Directory -Path (Join-Path $OutputPath $folder 'main' "binary-$architecture")
            $bytes = $utf8.GetBytes((-join @($listed | Where-Object Architecture -EQ $architecture | ForEach-Object { "$($_.Text)`n`n" })))
            [System.IO.File]::WriteAllBytes((Join-Path $index 'Packages'), $bytes)
            $stream = [System.IO.Compression.GZipStream]::new([System.IO.File]::Create((Join-Path $index 'Packages.gz')), [System.IO.Compression.CompressionLevel]::SmallestSize)
            try { $stream.Write($bytes) } finally { $stream.Dispose() }
            # Each index by its hashes too (Acquire-By-Hash; apt asks for the strongest one of Release): GitHub
            # Pages keeps a file for ten minutes, and an index of before beside the new InRelease would
            # fail apt update.
            foreach ($algorithm in 'SHA256', 'SHA512') {
                $byHash = New-Item -ItemType Directory -Path (Join-Path $index 'by-hash' $algorithm)
                foreach ($name in 'Packages', 'Packages.gz') {
                    $file = Join-Path $index $name
                    Copy-Item -LiteralPath $file -Destination (Join-Path $byHash (Get-FileHash -LiteralPath $file -Algorithm $algorithm).Hash.ToLowerInvariant())
                }
            }
        }
        # Read before it is written: apt-ftparchive would list the file itself.
        $release = apt-ftparchive -o APT::FTPArchive::Release::Origin=JM2K69 -o APT::FTPArchive::Release::Label=HMAD `
            -o "APT::FTPArchive::Release::Suite=$suite" -o "APT::FTPArchive::Release::Codename=$suite" `
            -o "APT::FTPArchive::Release::Architectures=$architectures" -o APT::FTPArchive::Release::Components=main `
            -o APT::FTPArchive::Release::Acquire-By-Hash=true -o APT::FTPArchive::Release::MD5=false -o APT::FTPArchive::Release::SHA1=false `
            -o "APT::FTPArchive::Release::Description=$($suites[$suite])" release $folder
        $file = Join-Path $OutputPath $folder 'Release'
        [System.IO.File]::WriteAllText($file, (($release -join "`n") + "`n"), $utf8)
        gpg --batch --yes --quiet --local-user "$fingerprint!" --digest-algo SHA512 --clearsign --output (Join-Path $OutputPath $folder 'InRelease') $file
        gpg --batch --yes --quiet --local-user "$fingerprint!" --digest-algo SHA512 --armor --detach-sign --output "$file.gpg" $file
        Write-Host "[APT] ${suite}: $(@($listed.Version | Sort-Object -Unique).Count) versions, $($listed.Count) packages"
    }

    # The public key alone checks what was signed, as apt does.
    $keyring = Join-Path $OutputPath 'hmad-archive-keyring.gpg'
    gpg --batch --yes --quiet --dearmor --output $keyring $PublicKeyPath
    $check = '--batch', '--quiet', '--no-default-keyring', '--keyring', $keyring, '--trust-model', 'always', '--verify'
    foreach ($suite in $suites.Keys) {
        $folder = Join-Path $OutputPath 'dists' $suite
        gpg @check (Join-Path $folder 'InRelease') 2>$null
        gpg @check (Join-Path $folder 'Release.gpg') (Join-Path $folder 'Release') 2>$null
    }
} finally {
    Pop-Location
}

[System.IO.File]::WriteAllText((Join-Path $OutputPath 'index.html'), @"
<!doctype html>
<html lang="en">
<head><meta charset="utf-8"><title>HMAD - APT repository</title></head>
<body>
<h1>APT repository of HMAD</h1>
<p>How to install HMAD from it, on Debian and Ubuntu:
<a href="../en/getting-started/installation/">installation</a>,
<a href="../fr/getting-started/installation/">installation (français)</a>.</p>
<p>Its public key: <a href="hmad-archive-keyring.gpg">hmad-archive-keyring.gpg</a>, fingerprint <code>$fingerprint</code>.</p>
</body>
</html>
"@.Replace("`r`n", "`n"), $utf8)
[pscustomobject]@{ Path = $OutputPath; Fingerprint = $fingerprint; Versions = @($paragraphs.Version | Sort-Object -Unique) }
