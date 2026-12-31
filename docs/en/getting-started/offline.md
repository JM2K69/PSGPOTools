# Offline installation

For an administration workstation (PAW) or a network without internet. Each release of GitHub has
the module with the Avalonia runtime of each platform, the SHA-256 of every file, and their
attestation: a proof, signed by GitHub, that they were built by the workflow of the repository from
the commit of the tag.

## What a release has

| File | What |
|---|---|
| `HMAD-<version>.zip` | the module, as on the PowerShell Gallery (without the Avalonia runtime) |
| `HMAD-<version>-win-x64.zip`, `-win-arm64`, `-linux-x64`, `-linux-arm64` | the module with the Avalonia runtime of the platform, in `Avalonia/bin/<rid>` |
| `hmad_<version>_amd64.deb`, `hmad_<version>_arm64.deb` | the Debian package, with the module and the Avalonia runtime |
| `SHA256SUMS` | the SHA-256 of each archive, of each package and of each file of the module |

The module of the archives, and of the PowerShell Gallery, is the one the tests of the CI ran: it is
built once, and the build is reproducible (the same bytes from the same sources, on Windows and on
Linux: the CI checks it at each commit).

## Check what you downloaded

The SHA-256 of an archive, against `SHA256SUMS`:

```powershell
$archive = 'HMAD-1.0.0-win-x64.zip'
$expected = (Get-Content SHA256SUMS | Where-Object { $_.EndsWith("  $archive") }).Split(' ')[0]
(Get-FileHash $archive -Algorithm SHA256).Hash.ToLower() -eq $expected
```

Its attestation, with the GitHub CLI (from a computer with internet):

```bash
gh attestation verify HMAD-1.0.0-win-x64.zip --repo JM2K69/HMAD
```

It says the file was built by the Release workflow of the repository, from the commit of the tag,
and fails for any other file. A file of a module installed from the PowerShell Gallery is checked
the same way (`HMAD.psm1`, `HMAD.psd1`...): `SHA256SUMS` has each of them.

By default `gh` accepts any workflow of the repository, from any reference. On an administration
workstation, require the release workflow and the tag you expect: another tag, or a file attested
by another workflow, then fails.

```bash
gh attestation verify HMAD-1.0.0-win-x64.zip --repo JM2K69/HMAD --signer-workflow JM2K69/HMAD/.github/workflows/release.yml --source-ref refs/tags/v1.0.0
```

## Install it

Windows: unblock the archive before extracting it. Downloaded from the internet, its files would be
marked, and the execution policy `RemoteSigned` would refuse the scripts that are not signed.

```powershell
Unblock-File .\HMAD-1.0.0-win-x64.zip
Expand-Archive .\HMAD-1.0.0-win-x64.zip -DestinationPath $env:TEMP\HMAD-1.0.0
$modules = "$env:ProgramFiles\PowerShell\Modules\HMAD"      # all the users; $HOME\Documents\PowerShell\Modules\HMAD for one
New-Item -ItemType Directory -Path $modules -Force | Out-Null
Copy-Item $env:TEMP\HMAD-1.0.0\HMAD "$modules\1.0.0" -Recurse
```

Linux:

```bash
unzip HMAD-1.0.0-linux-x64.zip -d /tmp/hmad
mkdir -p ~/.local/share/powershell/Modules/HMAD      # one user; /usr/local/share/powershell/Modules for all
cp -r /tmp/hmad/HMAD ~/.local/share/powershell/Modules/HMAD/1.0.0
```

Debian and Ubuntu, with the package instead (`apt` takes what it depends on from the repositories the
computer has: Debian's or Ubuntu's, and [the one of PowerShell](installation.md#the-module)):

```bash
sudo apt install ./hmad_1.0.0_amd64.deb
```

A newer package is installed over the old one with the same command: there is nothing to delete.

Then, so that nothing is ever looked for on the internet:

| Variable | Effect |
|---|---|
| `PSGPOTOOLS_AVALONIA_NO_DOWNLOAD=1` | the Avalonia runtime is never downloaded: the one of the archive is used |
| `PSGPOTOOLS_SKIP_UPDATE_CHECK=1` | the PowerShell Gallery is not read for a newer version |

The ADMX files come from the central store of the domain, or from `%windir%\PolicyDefinitions`;
on Linux, from the package of Microsoft copied with the module: `Install-PSGPOAdmx -MsiPath`
installs it, checked as a download is ([Installation](installation.md#the-admx-files)). The window that
[proposes the central store](installation.md#central-store-proposed) downloads its files: without
internet, create the store with `Install-PSGPOAdmx -CentralStore -MsiPath` instead.

## The runtime is checked each time

Each file of the Avalonia runtime has its SHA-256 pinned in the module
(`Resources/AvaloniaPackages.json`). The console checks them each time it loads them, and refuses
a library added next to them: an archive changed, or a file of the runtime replaced in a folder
others can write to, is never loaded. The message names what differs; delete the folder of the
runtime, and extract it again (or let the console install it, checked).

## An internal NuGet feed

Where the computers reach an internal feed but not nuget.org, `PSGPOTOOLS_NUGET_SOURCE` gives it:

- the address of its service index (`https://nuget.example.com/v3/index.json`: Artifactory,
  Nexus, ProGet, Azure Artifacts...), or the base address of its packages
  (`.../v3-flatcontainer/`);
- or a folder of `.nupkg` files (a share), flat or as a feed lays them out.

Whatever the source, a package is installed only with its pinned SHA-512, and each file with its
SHA-256. A download is tried three times, two minutes each, through the proxy of the system.

## The signature

When the release is signed with Authenticode (the certificate is a secret of the release
workflow), each script of the module is signed, and the catalog `HMAD.cat` lists every file of the
module:

```powershell
$module = "$env:ProgramFiles\PowerShell\Modules\HMAD\1.0.0"
Get-AuthenticodeSignature "$module\HMAD.psm1"
# The runtime of an offline archive is not in the catalog (the module checks it, above), nor the file Install-PSResource adds.
$skip = @(Get-ChildItem "$module\Avalonia\bin" -Recurse -File -ErrorAction SilentlyContinue).Name + 'PSGetModuleInfo.xml'
Test-FileCatalog -Path $module -CatalogFilePath "$module\HMAD.cat" -FilesToSkip $skip
```

The releases are not signed yet: under the execution policy `AllSigned`, sign the module with the
certificate of your organization (`Set-AuthenticodeSignature`) once checked as above.

## Build it again

Anyone can build the module again from the tag, and compare it with the release:

```powershell
git clone --branch v1.0.0 https://github.com/JM2K69/HMAD
cd HMAD
./CI/03_Build.ps1
(Get-FileHash HMAD/HMAD.psm1 -Algorithm SHA256).Hash.ToLower()   # the line HMAD/HMAD.psm1 of SHA256SUMS
```

For a signed release, the signature added to the scripts changes their bytes: check the signature
instead (above).
