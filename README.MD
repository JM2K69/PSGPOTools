<p align="center"><img src="docs/assets/logo/hmad.png" alt="HMAD" width="128"></p>

# HMAD - Harden Box for Samba AD - Management Tools

[![CI](https://github.com/JM2K69/HMAD/actions/workflows/ci.yml/badge.svg)](https://github.com/JM2K69/HMAD/actions/workflows/ci.yml)
[![Documentation](https://github.com/JM2K69/HMAD/actions/workflows/docs.yml/badge.svg)](https://jm2k69.github.io/HMAD/)

**HMAD** manages the Group Policies and the objects of a domain, in the spirit of GPMC and of Active
Directory Users and Computers, written in PowerShell 7 with an [Avalonia](https://avaloniaui.net/)
interface: the GPOs, the users and computers, the delegation, the password policies, the DNS, the
DHCP and the sites. It runs on **Windows and Linux**, with **Samba AD** and **Windows Active
Directory** domains alike.
It was named HGPM up to 0.5.2, and PSGPOTools before: the module is published on the PowerShell
Gallery as `HMAD`, and `Start-HGPM` still opens it.

**Documentation: <https://jm2k69.github.io/HMAD/>** ([français](https://jm2k69.github.io/HMAD/fr/))

![The Group Policy Management view on a Samba AD domain](docs/assets/screenshots/01-console-domain.png)

## What it does

- **Group Policy Management view**: the domain, its OUs and their GPO links, the Group Policy
  Objects; create, link, delete and restore GPOs, with their status and security filtering.
- **Policy editor**: the administrative templates (ADMX/ADML), the security settings
  (`GptTmpl.inf`) and the Group Policy Preferences of a GPO, read from SYSVOL and saved there,
  its version and client-side extensions updated as GPMC does.
- **History**: backups with comments and labels, the differences between two versions, restore,
  a recycle bin, templates, and the drift of each GPO from its approved version.
- **Approval workflow**: Tier 1 technicians create GPOs that apply to nobody until a Tier 0
  approver approves them, on the rights of the domain only.
- **Delegation**: each technician sees and changes only what the domain lets their account
  manage.
- **Central configuration**: one file in the SYSVOL of the domain, the same for every console.
- **Users and Computers**: the tree of the domain, its objects and their properties, the accounts
  and their passwords, the members of the groups, LAPS, the permissions and the delegation of
  control, as Active Directory Users and Computers.
- **Password policies (PSO)**: the fine-grained password policies as the Active Directory
  Administrative Center, and the one that applies to a user or a group, and why.
- **Delegation and Roles**: the roles of the domain, who holds them and where, and their drift.
- **DNS and DHCP**: the zones integrated in Active Directory and their records; the DHCP servers of
  Windows, Kea and ISC dhcpd, their scopes, leases, reservations, options and policies.
- **Sites and Services, Directory Editor**: the sites and the replication of the forest; every entry
  of the directory and its attributes, as ADSI Edit.
- **Audit log**: what the consoles and the commands changed in the domain, who, when and from where.

- **The commands of Microsoft**: those of the GroupPolicy module and 78 of the ActiveDirectory module
  (`Get-GPO`, `New-GPO`, `Get-ADUser`, `New-ADUser`...), with their names and their parameters, for Samba
  AD and Active Directory, from Windows and Linux.

`Start-HMAD` opens every tool in one window, on the same domain, in the same language and theme.

![The window of HMAD](docs/assets/screenshots/158-window.png)

Everything the console does is also a PowerShell command (`Get-PSGPODirectory`, `New-PSGPO`,
`Backup-PSGPO`, `Approve-PSGPO`, `New-PSGPOUser`, `Get-PSGPODnsRecord`...): see the
[command reference](https://jm2k69.github.io/HMAD/en/reference/commands/).

## Quick start

PowerShell **7.4 or later**, on Windows or Linux. From the PowerShell Gallery:

```powershell
Install-PSResource -Name HMAD -Scope CurrentUser
Start-HMAD                          # every tool, in one window
Show-GPOManagerAvalonia             # the domain of the computer, or -Server dc.example.com
```

On Debian and Ubuntu, `sudo apt install hmad` once
[the APT repository of HMAD](https://jm2k69.github.io/HMAD/en/getting-started/installation/#the-module)
is added: the command `hmad` opens the window.

Or from the repository:

```powershell
git clone https://github.com/JM2K69/HMAD.git
cd HMAD
pwsh -File CI/03_Build.ps1          # builds HMAD/HMAD.psm1 from Code/
Import-Module ./HMAD/HMAD.psd1
Start-HMAD                          # every tool, in one window
Show-GPOManagerAvalonia             # the domain of the computer, or -Server dc.example.com
```

The first time a window opens, the console downloads its Avalonia runtime from nuget.org, each
package checked against its pinned SHA-512; the Debian package has it already, and so do the
archives `HMAD-<version>-win-x64.zip`, `-linux-x64`... of the releases, for a computer without
internet. What each platform needs (RSAT on Windows; Kerberos,
`samba-tool`, `smbclient` and the SASL GSSAPI module on Linux) is in
[Installation](https://jm2k69.github.io/HMAD/en/getting-started/installation/).

## Development

The sources are in `Code/` (classes, private and public functions); `CI/03_Build.ps1`
concatenates them into `HMAD/HMAD.psm1`, which is not versioned. The tests need
Pester 5.5+:

```powershell
pwsh -File CI/Invoke-Tests.ps1
```

The CI runs them on Windows and Linux (the window included, on Xvfb on Linux), and the tests that
write to a domain against a Samba AD DC, Kea and ISC dhcpd. The architecture and the formats are described in the
[technical documentation](https://jm2k69.github.io/HMAD/en/technical/architecture/); see
[contributing.md](contributing.md) to contribute, and [SECURITY.md](SECURITY.md) to report a
vulnerability.

## License

[Apache License 2.0](LICENSE), with its [NOTICE](NOTICE): a redistribution of HMAD, or a work
derived from it (a fork included), keeps the NOTICE and its credit, and says what it changed.
Started by NicolasBn as a reader of ADMX and ADML files (MIT License, its notice kept in
[NOTICE](NOTICE)), the console is developed by JM2K69. OADUC, the module derived from HMAD for the
users and computers of a domain, was merged into it ([Coming from
OADUC](https://jm2k69.github.io/HMAD/en/getting-started/from-oaduc/)). The versions up to 0.1.15-alpha were
released under the MIT License.
