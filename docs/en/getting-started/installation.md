# Installation

HMAD is a PowerShell module. It needs **PowerShell 7.4 or later** on every platform; what
else it needs depends on what you do with it and where.

## The module

Install it from the PowerShell Gallery, with `apt` on Debian and Ubuntu, or build it from the repository
(the branch `master`):

=== "PowerShell Gallery"

    With PSResourceGet, the module of PowerShell 7.4 and later that replaces PowerShellGet
    (`Install-Module`):

    ```powershell
    Install-PSResource -Name HMAD -Scope CurrentUser
    Import-Module HMAD
    ```

    Since 0.2.0, HMAD has releases: no `-Prerelease`. An alpha version installed before (0.1.x-alpha,
    with `-Prerelease`) goes to the release with `Update-PSResource -Name HMAD`, which also installs
    the newer versions later ([updates](#updates)).

=== "Debian and Ubuntu"

    HMAD has its APT repository, for Debian 12 and 13 (amd64, arm64) and Ubuntu 24.04 and 26.04
    (amd64): the module of the release, with the Avalonia runtime. PowerShell comes from the
    repository of Microsoft: skip the first commands when PowerShell is installed already.

    ```bash
    # PowerShell: the repository of Microsoft
    sudo apt update && sudo apt install ca-certificates curl
    . /etc/os-release
    folder=$(mktemp -d)
    curl -fsSLo "$folder/microsoft.deb" "https://packages.microsoft.com/config/$ID/$VERSION_ID/packages-microsoft-prod.deb" \
      && sudo dpkg -i "$folder/microsoft.deb"
    ```

    ```bash
    # HMAD: its key, its repository, its package
    sudo curl -fsSLo /usr/share/keyrings/hmad-archive-keyring.gpg https://jm2k69.github.io/HMAD/apt/hmad-archive-keyring.gpg
    sudo chmod 0644 /usr/share/keyrings/hmad-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hmad-archive-keyring.gpg] https://jm2k69.github.io/HMAD/apt stable main" \
      | sudo tee /etc/apt/sources.list.d/hmad.list
    sudo apt update
    sudo apt install hmad
    ```

    ```bash
    kinit administrator@HARDENBOX.LABO
    hmad                                # or HMAD, in the menu of the applications
    ```

    - The key must have this fingerprint, which `gpg --show-keys /usr/share/keyrings/hmad-archive-keyring.gpg`
      shows: `6C0C454D1B4F8E194525C44F3141B5651C5EE81D`.
    - The package installs what HMAD needs on Linux ([below](#linux)) and has the Avalonia runtime:
      nothing is downloaded at the first window.
    - `hmad` takes the parameters of `Start-HMAD` (`hmad -Server dc.example.com -View Users`). Every
      user has the module in PowerShell too: `Import-Module HMAD`.
    - The suite `stable` has the versions; the suite `preview` has their prereleases too.
    - Delete a copy installed otherwise before (`Uninstall-PSResource -Name HMAD`, or the folders
      `~/.local/share/powershell/Modules/HMAD` and `/usr/local/share/powershell/Modules/HMAD`):
      PowerShell would load that one.

    To remove it: `sudo apt purge hmad`. Without the APT repository, a release has the package:
    [offline installation](offline.md).

=== "From the repository"

    ```powershell
    git clone https://github.com/JM2K69/HMAD.git
    cd HMAD
    pwsh -File CI/03_Build.ps1          # builds HMAD/HMAD.psm1 from Code/
    Import-Module ./HMAD/HMAD.psd1
    ```

## The Avalonia runtime

The window runs on Avalonia 11. Its assemblies are not shipped with the module: the first time a
window opens, the console downloads the 21 NuGet packages of `Resources/AvaloniaPackages.json`
for the runtime of the computer (`win-x64`, `win-arm64`, `linux-x64`, `linux-arm64`, `osx`),
checks each one against its pinned SHA-512 (the hash of the nuget.org catalog) before extracting
anything, then each file of the runtime against its pinned SHA-256, and puts them in place at
once. The console checks these files again each time it loads them, and refuses a library added
next to them.

- They go into the module folder when it can be written to, else into the data folder of the user.
- `PSGPOTOOLS_AVALONIA_NO_DOWNLOAD=1` forbids the download (offline computers: the
  [offline archives](offline.md) of each release have the runtime).
- `PSGPOTOOLS_NUGET_SOURCE` takes them from an internal NuGet feed, or a folder of `.nupkg` files,
  instead of nuget.org; the pinned hashes apply all the same ([offline installation](offline.md#an-internal-nuget-feed)).
  A download is tried three times, two minutes each.
- `Avalonia/Get-AvaloniaBinaries.ps1` installs them beforehand, or for another computer. It loads
  the module: from the repository, build it first (`CI/03_Build.ps1`).

```powershell
./HMAD/Avalonia/Get-AvaloniaBinaries.ps1 -Rid linux-x64
```

The commands that do not open a window (backups, drift, approval...) never need Avalonia.

## The ADMX files

The module does not ship ADMX files: the console reads those of the central store of the domain
(`\\domain\SYSVOL\domain\Policies\PolicyDefinitions`), of Windows (`%windir%\PolicyDefinitions`)
or of the SYSVOL of a Samba domain controller, else asks for a folder. When the domain has no central
store, it [proposes to create it](#central-store-proposed) to an administrator of the domain. As GPMC,
it takes the central store of the domain it shows whenever it holds ADMX files (on Linux, through the
SYSVOL share mounted, else copied through SMB: [the central store on Linux](#central-store-linux)); a
folder chosen in its window is read when there is no central store. **Administrative Templates** in the
tree of the editor says where they come from: its folder is blue when they come from the central store,
and its tooltip and its details give the folder. `Initialize-PSGPOAdmx` without `-Path` takes the central
store too. The files of a folder are parsed once, then read from a cache of the user while they keep their names, sizes and dates (`%LOCALAPPDATA%\PSGPOTools\Admx`
on Windows; `$XDG_CACHE_HOME/PSGPOTools/Admx`, else `~/.cache/PSGPOTools/Admx` elsewhere;
`-NoCache` parses them). Where there are none (a
Linux computer, a domain without a central store), `Install-PSGPOAdmx` installs those of Windows
from the package of Microsoft, *Administrative Templates (.admx) for Windows 11* (an `.msi` of
download.microsoft.com: 236 `.admx` files, their `.adml` files in 22 languages). HMAD neither ships
nor redistributes them: they are the files of Microsoft, under its terms. The command extracts the
package without installing it (`msiexec /a` on Windows; on Linux and macOS `msiextract`, of the
package `msitools`: `sudo apt install msitools`, `sudo dnf install msitools`,
`brew install msitools`). The module pins the package (its size and SHA-256) and each set of its
files (the `.admx` files, each language): a package or files that differ are refused before
anything is written.

```powershell
Install-PSGPOAdmx                                    # en-US and the language of the session, next to the module
Install-PSGPOAdmx -UICulture en-US, fr-FR            # the languages chosen
Install-PSGPOAdmx -AllLanguages -Path ~/PolicyDefinitions
Install-PSGPOAdmx -CentralStore -Server dc.hardenbox.labo -UICulture en-US, fr-FR   # the central store of the domain
Install-PSGPOAdmx -MsiPath './Administrative Templates (.admx) for Windows 11 Sep 2026 Update.msi'   # without internet
```

Without `-Path`, the files go next to the module when it can be written to, else into the data
folder of the user (`PSGPOTools/PolicyDefinitions`): the console finds them there. With
`-CentralStore`, they go into `SYSVOL\<domain>\Policies\PolicyDefinitions` of the domain
controller (an account allowed to write SYSVOL: a domain administrator), as for GPMC: every
console of the domain then reads them. The ADMX files already there are kept, those of the same
name replaced; with files already there, give `-Force`. A computer without internet: download the
package on another one (the page of Microsoft is in the error of a failed download) and give it
with `-MsiPath`; it is checked as a download is.

### The central store proposed by the console { #central-store-proposed }

When Group Policy Management opens on a domain that has no central store, and your account administers
the domain, a window proposes to create it, even when a folder of ADMX files was chosen before on this
computer: HMAD and GPMC then edit the GPOs with the same templates, on every computer of the domain.

![The window that proposes the central store](../assets/screenshots/161-central-store-proposed.png){ width="640" }

- **ADMX files to download**: those of Windows, always, and those of the products you check (Office,
  Firefox, Adobe, Edge, Chrome, Google Update), with the size of each package. They come from their
  publishers, and are checked against the SHA-256 HMAD has for them.
- **Languages**: English, always; those of the interface and of the session are checked at first.
- **Create the Central Store** downloads the files and writes them in SYSVOL, one line for each
  product. The console can be used meanwhile, and reads the store as soon as it is ready. A new store
  is written aside, then takes its name once it is whole: a copy that fails leaves no part of a store.
  A product that fails says why, and **Try again** does what is left. **Cancel** stops a download;
  files being written in SYSVOL are finished first, and HMAD stays open until then.
- **Use the ADMX files of a folder...** takes a `PolicyDefinitions` folder instead, for this computer
  only.
- **Later** closes the window: it comes back at the next PowerShell session, unless
  **Do not propose it again for this domain** is checked. The console uses the folder chosen the last
  time, else on Windows, as GPMC, the one of the computer (`%windir%\PolicyDefinitions`). Without any
  ADMX file, it opens all the same: the settings the templates describe show as registry values and
  cannot be edited, and a banner says so, with a button to the store or to a folder.

**Central Store (ADMX)...**, in the menu of the domain (right click), opens the same window at any
time: it creates the store, or adds to it the files of other products and languages. The files of the
same name are replaced, the others are kept. The commands do the same, from a script or without
internet: `Install-PSGPOAdmx -CentralStore`, above, and `Install-PSGPOProductAdmx -CentralStore`,
below. On Linux, the packages need `msitools` (Windows) and `cabextract` (Office, Edge), and the write
`smbclient` ([Linux](#linux)).

### The ADMX files of other products { #product-admx }

The policies of other products than Windows come with their own ADMX files, which an
administrator adds to the central store for GPMC: the console reads them from there as well, in
the same folder as those of Windows. `Install-PSGPOProductAdmx` installs those of seven products
from their publishers, as `Install-PSGPOAdmx` those of Windows, into a folder or the central store:

| Product (`-Name`) | Publisher | Package | ADMX files |
|---|---|---|---|
| `Office`: Microsoft 365 Apps, Office LTSC, Office 2016 to 2024 | Microsoft | `admintemplates_x64_<version>_en-us.exe` | `office16.admx`, `word16.admx`, `excel16.admx`, `outlk16.admx`... (12 files, 12 languages) |
| `Firefox` | Mozilla | `policy_templates_v<version>.zip` (GitHub) | `firefox.admx`, `mozilla.admx` |
| `AdobeAcrobat`, `AdobeReader` | Adobe | `AcrobatADMTemplate.zip`, `ReaderADMTemplate.zip` | `AcrobatDC.admx`, `AcrobatReaderDC.admx` (en-US only) |
| `Edge` | Microsoft | `MicrosoftEdgePolicyTemplates.cab` | `msedge.admx`, `msedgeupdate.admx`, `msedgewebview2.admx` |
| `Chrome`, `GoogleUpdate` | Google | `policy_templates.zip`, `googleupdateadmx.zip` | `chrome.admx`, `GoogleUpdate.admx`, and `google.admx` they share |

```powershell
Get-PSGPOProductAdmx | Format-Table Name, Publisher, Version, Languages   # the products and the version pinned
Install-PSGPOProductAdmx -Name Office, Firefox -CentralStore -Server dc.hardenbox.labo -UICulture en-US, fr-FR
Install-PSGPOProductAdmx -Name Edge, Chrome, GoogleUpdate     # next to those of Windows (Install-PSGPOAdmx)
Install-PSGPOProductAdmx -Name Office -PackagePath ./admintemplates_x64_5568_1000_en-us.exe   # without internet
Install-PSGPOProductAdmx -SourcePath ~/Downloads/Zoom/PolicyDefinitions -CentralStore -Server dc.hardenbox.labo
```

As for Windows, the module pins the package of each product (`HMAD/Resources/AdmxProducts.json`:
its address, size and SHA-256) and the SHA-256 of each of its `.admx` and `.adml` files: a package
or a file that differs is refused before anything is written. The packages are their publishers',
under their terms; HMAD neither ships nor redistributes them. Nothing of a package is run: a zip
archive is read, a cabinet extracted (`expand` on Windows, `cabextract` or 7-Zip on Linux and
macOS: `sudo apt install cabextract`), and the program of Office is read for the cabinet it holds.
The files are found in the package by their content, wherever it puts them: the package of Office
holds the `.adml` files of its 12 languages side by side (`word16.adml`, `word16.adml0`...), each
pinned at its place in the folder of its language.

- The languages: `-UICulture`, `-AllLanguages`, by default en-US and the language of the session.
  A language a product does not have is left with a warning: GPMC and HMAD show its policies in
  en-US.
- The `.admx` files of a product already there are replaced with `-Force` only; `google.admx`,
  which Chrome and Google Update share, does not stop the second one.
- A file that declares the namespace of a file of another name already there is refused: GPMC
  refuses a store where two files declare one namespace. A product whose files use those of
  Windows (`windows.admx`) is installed with a warning when they are not there.
- `-CentralStore` writes the install in the audit log (`InstallAdmx`, with the product, its version
  and the SHA-256 of its package).

A newer version of a product than the one pinned, or another product (Zoom, 7-Zip, FSLogix...):
extract its files and give their folder with `-SourcePath`. The folder (its `.admx` files, and one
folder per language with the `.adml` files) is checked as GPMC reads it: every `.admx` file has its
`.adml` file in each language installed, with the strings and presentations it names. The folders
of the languages are named after their culture (`fr-FR`, not `fr-fr`): the SYSVOL of a Samba domain
controller tells them apart, a copy made on its disk would leave a language folder that the
console does not read. For maintainers, `CI/Update-AdmxProductCatalog.ps1` pins a new package of a
product.

### The central store on Linux { #central-store-linux }

On Windows, the console and `Initialize-PSGPOAdmx` read the central store of the domain through its
share, `\\<domain>\SYSVOL\<domain>\Policies\PolicyDefinitions`, as GPMC does. Linux has no path to a
share. HMAD reads the central store, in this order:

- through the SYSVOL share **mounted** (mount.cifs), which it finds by itself in `/proc/mounts` and
  `/etc/fstab`, the SYSVOL of the domain controller read first;
- in the SYSVOL of a Samba domain controller, on its disk
  (`/var/lib/samba/sysvol/<domain>/Policies/PolicyDefinitions`), which Samba gives to root and
  `BUILTIN\Administrators` only;
- else **through SMB**, as it reads the GPOs: `smbclient` and the Kerberos ticket of the session
  copy the store into the cache of the user
  (`$XDG_CACHE_HOME/PSGPOTools/CentralStore/<domain>/Policies/PolicyDefinitions`, else
  `~/.cache/PSGPOTools/CentralStore/...`). Each start of the console lists the store and copies
  again only the files changed, deleting the files gone; a store emptied takes its copy with it.

Nothing to mount and no root: a central store created from Linux is read at once by every console,
on Windows and on Linux. When it cannot be read through SMB (no ticket, no `smbclient`, the rights
of the account), the ADMX window says why and what to do, and so does the warning of the console;
meanwhile the console reads the copy made last, if there is one. `Initialize-PSGPOAdmx` without
`-Path` takes the mount, the disk, or the copy the console made last.

**1. Create the central store**, from Linux, with the Kerberos ticket of an account that writes
SYSVOL (a domain administrator). The files go over SMB (`smbclient`); the package of Windows needs
`msitools`, those of Office and Edge `cabextract`:

```bash
sudo apt install smbclient msitools cabextract        # Debian and Ubuntu
kinit administrator@HARDENBOX.LABO
```

```powershell
$domain = Get-PSGPODirectory -Server dc.hardenbox.labo
Install-PSGPOAdmx -CentralStore -Directory $domain -UICulture en-US, fr-FR                     # Windows
Install-PSGPOProductAdmx -Name Office, Firefox, Edge -CentralStore -Directory $domain -UICulture en-US, fr-FR
```

```bash
smbclient //dc.hardenbox.labo/sysvol --use-kerberos=required -c 'ls hardenbox.labo\Policies\PolicyDefinitions\*.admx'
```

Write the files over SMB, as these commands do, not by a copy on the disk of the domain controller:
there, a language folder `fr-fr` beside `fr-FR` would be another folder, which the consoles do not
read.

**2. Optional: mount the SYSVOL share on each Linux console**, to read the store in place rather
than a copy, as root, with the script of the
[central backups](../features/backup-history.md): Kerberos, multiuser (each account reaches the
share with its own ticket, the server checks its rights), `--fstab` to mount it by itself at each
start. It needs `cifs-utils` and `keyutils`:

```bash
sudo ./New-PSGPOShareMount.sh //dc.hardenbox.labo/sysvol --fstab          # /mnt/sysvol
ls /mnt/sysvol/hardenbox.labo/Policies/PolicyDefinitions
```

[Download linux/New-PSGPOShareMount.sh](../assets/scripts/linux/New-PSGPOShareMount.sh){ download }

**3. Nothing to choose**: the console finds the store (in the mount, else its copy through SMB),
before any folder chosen before, and reads it at each start, from [the cache](#admx-cache) while
its files do not change; its **Administrative Templates** are blue, the folder of the store in
their tooltip. `Initialize-PSGPOAdmx` without `-Path` takes it too:

```powershell
Initialize-PSGPOAdmx -UICulture fr-FR            # /mnt/sysvol/hardenbox.labo/Policies/PolicyDefinitions
```

On the Samba lab, the store of Windows and of seven products (258 `.admx` files, 11,699 policies)
is parsed in about 7 seconds through the mount, then read in about 4 seconds from the cache. Through
SMB, on a domain controller of HardenBox, the first copy of a store of 708 files (Windows in en-US and
fr-FR) takes about 3 seconds, each start after it half a second.

![Administrative Templates read from the central store, mounted on Linux: a blue folder, the store in its details](../assets/screenshots/95-central-store.png){ width="560" }

### The cache of the ADMX files { #admx-cache }

Parsing a `PolicyDefinitions` folder takes a few seconds, in each PowerShell
session that needs the policies: what a load reads is kept in a cache of the user, one file for each folder
and language (`%LOCALAPPDATA%\PSGPOTools\Admx` on Windows; `$XDG_CACHE_HOME/PSGPOTools/Admx`, else
`~/.cache/PSGPOTools/Admx` elsewhere).

- **When it is written**: the first time a folder is loaded in a language, by whatever loads it:
  the GPO console the first time it needs the policies (the editor, the **Settings** and
  **History** tabs, a report; never for the links, the delegation or the approval), or before it
  opens with `-PolicyDefinitions`; the editor alone (`-NoDirectory`) and Policy Analyzer when they
  start; **Load** in the ADMX window; `Initialize-PSGPOAdmx`. It is written aside, then renamed: a
  console opening meanwhile reads the former file or the new one, never half of one.
- **When it is read**: while the `.admx` files, and the `.adml` files of the language and of en-US,
  keep their names, sizes and dates, with the same version of HMAD. A file added, changed or
  removed (a new template in the central store), or an update of HMAD, and the next load parses the
  files again and writes the cache again: a few seconds once more.
- **When it is not written**: with `-NoCache`, after an error, or when a file was left out for a
  reason that may pass (the network, the rights): the next load parses the files again rather than
  keep a load that misses some of them. A cache that cannot be written only makes the next load
  slower.
- **Clearing it**: delete its folder, nothing else is lost; the next load writes it again.

```powershell
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\PSGPOTools\Admx"   # Windows
Remove-Item -Recurse -Force ~/.cache/PSGPOTools/Admx              # Linux, without XDG_CACHE_HOME
```

## Windows

| Need | Why | How |
|---|---|---|
| A domain account | the console reads the domain with the identity of the session (Kerberos) | log on with it, or `-Credential` with `-UseSsl` |
| RSAT Group Policy Management tools | create and delete GPOs (`New-GPO`, `Remove-GPO`) | `Add-WindowsCapability -Online -Name 'Rsat.GroupPolicy.Management.Tools~~~~0.0.1.0'` (Windows 10/11), `Install-WindowsFeature GPMC` (Server) |
| The module `DnsServer` of RSAT | [move or convert a DNS zone](../features/dns.md#where-a-zone-is-stored), show the zones in files, on a domain controller of Windows; nothing else of the DNS needs it | `Add-WindowsCapability -Online -Name 'Rsat.Dns.Tools~~~~0.0.1.0'` (Windows 10/11), `Install-WindowsFeature RSAT-DNS-Server` (Server) |
| RSAT Active Directory tools | optional: only the test scripts use them | `Add-WindowsCapability -Online -Name 'Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0'` |

The GroupPolicy module is a Windows PowerShell module: PowerShell 7 hides it from
`Get-Module -ListAvailable` and loads it through its Windows PowerShell compatibility. The
console finds it with `-SkipEditionCheck`.

SYSVOL is read and written through its UNC path (`\\dc\SYSVOL\domain\Policies\{GUID}`), with the
identity of the session.

!!! warning "A session opened by SSH with a key"
    An OpenSSH session opened with a key has no network credentials (S4U logon): LDAP binds
    fail and SYSVOL cannot be reached. Run the console in an interactive session, or over SSH
    with a password.

## Linux

The [Debian package](#the-module) installs all of this, except `cifs-utils` and `keyutils`.

| Need | Why | Debian / Ubuntu | RHEL / Fedora |
|---|---|---|---|
| OpenLDAP client library | LDAP from .NET | `apt install libldap2` | `dnf install openldap` |
| SASL GSSAPI module | Kerberos over LDAP | `apt install libsasl2-modules-gssapi-mit` | `dnf install cyrus-sasl-gssapi` |
| Kerberos client | the ticket the console uses | `apt install krb5-user` | `dnf install krb5-workstation` |
| `smbclient` | read and write SYSVOL | `apt install smbclient` | `dnf install samba-client` |
| `samba-tool`, Samba Python bindings | create and delete GPOs, SYSVOL permissions; write the audit log on a share; reach the DHCP and DNS servers of Windows; force the replication (**Replicate Now**), move a DNS zone | `apt install python3-samba samba-common-bin` | `dnf install samba-tools python3-samba` |
| `msitools`, `cabextract` | install the ADMX files: of Windows (`Install-PSGPOAdmx`), of Office and Edge (`Install-PSGPOProductAdmx`) | `apt install msitools cabextract` | `dnf install msitools cabextract` |
| `cifs-utils`, `keyutils` | optional: read the central store in place, the SYSVOL share mounted; without it, `smbclient` copies it ([the central store on Linux](#central-store-linux)) | `apt install cifs-utils keyutils` | `dnf install cifs-utils keyutils` |
| A graphical session | the window (X11 or Wayland with XWayland) | | |

The console authenticates with **Kerberos**: get a ticket first, and give the domain controller
by its DNS name (Kerberos needs the name, not the IP address).

```bash
kinit administrator@HARDENBOX.LABO
klist
```

A password is never given to `samba-tool` or `smbclient`, and never sent over plain LDAP: with
`-Credential`, use `-UseSsl` (LDAPS), and the changes still need a Kerberos ticket.

!!! note "-Credential on Windows"
    On Windows, a domain read with `-Credential` (and `-UseSsl`) is changed with that account in
    the directory **and in SYSVOL**: the console opens an SMB connection to `\\<dc>\SYSVOL` with
    it, as `net use \\<dc>\SYSVOL /user:...` does. Windows has one account per server in a
    session: if the session already reaches that server with another account, the console says so
    (`net use \\<dc>\* /delete` closes those connections). Creating and deleting a GPO use RSAT,
    which only knows the identity of the session: they are refused with `-Credential`.

## The ports of the domain controllers

HMAD reads and writes the domain over LDAP (TCP 389, or 636 with `-UseSsl`), with Kerberos (88), and
SYSVOL over SMB (445). A domain controller does what follows only when its RPC asks for it:

| What you do | What it needs more |
|---|---|
| [Moving a DNS zone](../features/dns.md#where-a-zone-is-stored), its conversion, the zones in files | the TCP ports 135 and 49152-65535 of the domain controller (of every one, with Samba) open; on Windows, the module `DnsServer` for a domain controller of Windows; on Linux, `python3-samba` |
| [Replicate Now](../features/sites-and-services.md#replicate-now) | the TCP ports 135 and 49152-65535 of each domain controller open; on Linux, `python3-samba` |

The zones integrated in Active Directory and their records are read and written over LDAP.

## Check the installation

```powershell
Import-Module HMAD
Get-Command -Module HMAD        # the public commands
Get-PSGPODirectory -Server dc.hardenbox.labo | Select-Object DomainName, Account, Source
```

The status bar of the window also says what the console found: this computer, its domain, the
domain controller and its directory service.

## Updates

The import of the module says its version, and the command that installs a newer one when the
PowerShell Gallery has it:

```text
PS> Import-Module HMAD
HMAD 1.0.0
HMAD 1.0.1 is available on the PowerShell Gallery: Update-PSResource -Name HMAD, then open a new PowerShell session.
```

The import reads the Gallery at most once a day (`UpdateCheck.json` in the local data folder of
the user, `PSGPOTools`), and waits 8 seconds at most: without network, it gives the version only, and does not try again for an hour.
It does not read it in a CI, in a session started with `-NonInteractive`, nor with
`PSGPOTOOLS_SKIP_UPDATE_CHECK=1`. The new version is used by a new PowerShell session: the one
running keeps the module it imported.

The command is the one of what installed HMAD:

| HMAD comes from | The command |
|---|---|
| the PowerShell Gallery, with `Install-PSResource` | `Update-PSResource -Name HMAD`, with `-Scope AllUsers` when it is there for all the users |
| the PowerShell Gallery, with `Install-Module` | `Update-Module -Name HMAD` |
| the APT repository | `sudo apt update && sudo apt install hmad` |
| the Debian package of a release, without the APT repository | the page of the release, opened in the browser |
| an archive, or the repository | `Install-PSResource -Name HMAD` |

`Test-PSGPOUpdate` tells whether a newer version of HMAD is published on the PowerShell Gallery,
and gives the command that installs it. It compares the version loaded with the latest of the
Gallery as semantic versions: `0.1.4-alpha` comes before `0.1.4-beta`, itself before `0.1.4`. The
prereleases count when the version loaded is one (or with `-Prerelease`).

```powershell
Test-PSGPOUpdate
# Name             : HMAD
# InstalledVersion : 1.0.0
# LatestVersion    : 1.0.1
# UpdateAvailable  : True
# UpdateCommand    : Update-PSResource -Name HMAD

if (Test-PSGPOUpdate -Quiet) { Update-PSResource -Name HMAD }
```

The [add-ons](../technical/add-ons.md#versions) installed from the Gallery are updated with HMAD:
the command names them (`Update-PSResource -Name HMAD, HMAD.Contoso`), and `Test-PSGPOUpdate`
gives their versions in `AddOns`. With an add-on whose package brings HMAD, HMAD is updated with
that package: neither the import nor the consoles offer the Gallery, and `Test-PSGPOUpdate` names
the add-on in `Package`.

### Update HMAD

1. **Close** the consoles (`Show-GPOManagerAvalonia`, `Show-PSOManagerAvalonia`) and the PowerShell
   sessions that imported HMAD: a session keeps the module it imported.
2. **Install** the new version, as the module was installed:

    === "PowerShell Gallery"

        ```powershell
        Update-PSResource -Name HMAD
        ```

        The new version goes beside the old one (a folder per version in `Modules/HMAD`). A module
        installed for all users (`-Scope AllUsers`) is updated as an administrator, with
        `-Scope AllUsers` (`sudo pwsh` on Linux). Installed with PowerShellGet (`Install-Module`):
        `Update-Module -Name HMAD`.

    === "Debian and Ubuntu"

        ```bash
        sudo apt update && sudo apt install hmad
        ```

        Without the APT repository, install the package of the new release over the old one:
        [offline installation](offline.md#install-it).

    === "From the repository"

        ```bash
        cd HMAD
        git pull
        pwsh -File CI/03_Build.ps1
        ```

        The import of a checkout then suggests `Install-PSResource`: it installs the version of the
        Gallery beside the checkout, which keeps its own.

3. **Check** in a new PowerShell session: the import gives the new version, without the line
   `is available`, and the dot of the status bar of the consoles is green.

    ```powershell
    Import-Module HMAD
    Get-PSResource -Name HMAD          # the versions installed
    ```

4. Optionally, **remove** an old version: `Uninstall-PSResource -Name HMAD -Version <version>`.

The changes of each version are in the [changelog](../changelog.md).
