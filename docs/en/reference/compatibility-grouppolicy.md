# Compatibility with the GroupPolicy module

HGPM has the 26 commands and the 2 aliases of Microsoft's `GroupPolicy` module, with their parameters. A
script written for that module runs with HGPM, on Windows and on Linux, against a Samba domain or a
Windows one. This page says, for each command, which command of HGPM does the same work, and what is
different.

## What is true of all the commands

- They read and write the directory over LDAP and SYSVOL over SMB.
- Creating and deleting a GPO needs a tool of the system, as in HGPM: the Group Policy Management tools
  of RSAT on Windows, `samba-tool` on Linux. The other commands do not need RSAT.
- The parameters have the names, the aliases, the positions and the pipeline input of Microsoft's, from
  its documentation for Windows Server 2025. A test of HGPM compares them.
- `-Name` is the exact display name of one GPO, whatever its case. It is not a search: `Find-PSGPO` is.
- A GPO that does not exist is an error that does not stop the script. With
  `-ErrorAction SilentlyContinue` the command returns nothing, so a script can test whether a GPO exists.
- No command asks for a confirmation unless `-Confirm` is given, and `-WhatIf` changes nothing.
- The objects returned have the names of the properties of Microsoft's. They are not instances of its .NET
  classes: a parameter typed `[Microsoft.GroupPolicy.Gpo]` refuses them.
- No command makes a backup first, as with Microsoft's module. `Import-PSGPO` and `Remove-PSGPO` do.
- The GPOs of the domain are kept in memory for five minutes. Each command asks the domain controller
  whether something changed, and reads again what did.
- Each change is written to the audit log of HGPM. With the approval workflow, a new GPO waits for its
  approval as one made in the console does.
- When Microsoft's module is loaded in the same session, PowerShell 7 loads it through Windows
  PowerShell, and the module imported last has the names. Write `HGPM\Get-GPO` or `GroupPolicy\Get-GPO`
  to choose.

## The GPOs

| Command | HGPM command | Differences |
| --- | --- | --- |
| `Get-GPO` | `Get-PSGPODirectory`, `Find-PSGPO` | The methods `Import`, `CopyTo` and `SetSecurityInfo` do not exist: use `Import-GPO`, `Copy-GPO` and `Set-GPPermission`. `SysvolVersion` is 65535 when the folder cannot be read. Read in the winter with `-All`, a time of the summer may be an hour off with Microsoft's module, not with HGPM. |
| `New-GPO` | `New-PSGPO` | None known. |
| `Remove-GPO` | `Remove-PSGPO` | The links to the sites are deleted too, when the account can. The Default Domain Policy and the Default Domain Controllers Policy are never deleted. |
| `Rename-GPO` | `Set-PSGPO -NewName` | A name that another GPO has is refused. |
| `Copy-GPO` | `Copy-PSGPO` | Between two domains, the WMI filter and the permissions of accounts that the target does not have are left out, with a warning. |
| `Import-GPO` | `Import-PSGPO -NoBackup` | Also reads the backups of HGPM. The comment of the GPO stays when the backup has none. A warning names the accounts kept that the domain does not have. |
| `Backup-GPO` | `Backup-PSGPO` | Writes the format of GPMC. The packages of the software installation are not saved, with a warning. |
| `Restore-GPO` | `Restore-PSGPO` | The owner is not restored. With the approval workflow, the permissions are not restored either. A warning says so. |
| `Get-GPOReport` | `Get-PSGPOReport` | See [below](#the-reports). |
| `Get-GPStarterGPO` | `Get-PSGPOStarterGpo` | The object has no method. |
| `New-GPStarterGPO` | `New-PSGPOStarterGpo` | None known. |

## The links and the permissions

| Command | HGPM command | Differences |
| --- | --- | --- |
| `New-GPLink` | `New-PSGPOLink` | A GPO is linked in its own domain, to the domain or to an organizational unit. A site is an error. |
| `Set-GPLink` | `Set-PSGPOLink` | Same as `New-GPLink`. |
| `Remove-GPLink` | `Remove-PSGPOLink` | Same as `New-GPLink`. |
| `Get-GPInheritance` | `Get-PSGPOInheritance` | A site is accepted too. `GpoInheritanceBlocked` is true or false. As with Microsoft's module, `InheritedGpoLinks` is sorted by precedence, and `Order` is the link order of each GPO where it is linked: `Get-PSGPOInheritance` gives the precedence. |
| `Set-GPInheritance` | `Set-PSGPOInheritance` | None known. |
| `Get-GPPermission` | `Get-PSGPOPermission` | An account of another domain is given by its SID. `Trustee.Sid` is a text that has a property `Value`. `Denied` is true for an account that is denied the GPO; Microsoft's module says false, and `GpoCustom` as HGPM does. |
| `Set-GPPermission` | `Set-PSGPOPermission` | An account of another domain is given by its SID. An account with custom or denied rights is changed with `-Replace` only. HGPM warns when the computers can no longer read the GPO. |

`Get-GPPermissions` and `Set-GPPermissions` are aliases of the last two, as in Microsoft's module.

## The registry values

| Command | What it reads or writes | Differences |
| --- | --- | --- |
| `Get-GPRegistryValue` | Registry.pol | The entry that empties a key first is returned too, without a value name. |
| `Set-GPRegistryValue` | Registry.pol | A `-ValueName` that is `$null` is refused, because it would mean the whole key. |
| `Remove-GPRegistryValue` | Registry.pol | A subkey that comes from the pipeline is refused. |
| `Get-GPPrefRegistryValue` | Preferences\Registry\Registry.xml | None known. |
| `Set-GPPrefRegistryValue` | Preferences\Registry\Registry.xml | `-Type` and `-Value` can be left out with `-Action Delete`. |
| `Remove-GPPrefRegistryValue` | Preferences\Registry\Registry.xml | An item that comes from the pipeline is removed alone, not the other items of its value. |

HGPM has no command for these values: it edits them in the policy editor of the console.

## The computers

| Command | HGPM command | Differences |
| --- | --- | --- |
| `Get-GPResultantSetOfPolicy` | `Get-PSGPOResult` | On Windows, the report of `gpresult`. On Linux, this computer only, as root, and only what `samba-gpupdate` says. |
| `Invoke-GPUpdate` | `Invoke-PSGPOUpdate` | The GPOs are applied at once. `-RandomDelayInMinutes`, `-Boot`, `-LogOff` and `-Sync` do nothing, with a warning. On Linux, this computer only, as root, its computer part. |

## The reports

The XML report of `Get-GPOReport` has the elements and the namespaces of GPMC. The extensions written as
GPMC writes them are the Administrative Templates, the security settings, the advanced audit policy, the
scripts and the preferences.

- The Windows Firewall, AppLocker, the certificates and the name resolution policy are in it as registry
  values.
- The software installation, the folder redirection and the wireless policies are not in it.
- The HTML report is the one of HGPM.

## Scripts that need a change

- **HGPM needs PowerShell 7.4 or later.** Under it, `Get-WmiObject` does not exist: use
  `Get-CimInstance`.
- **`Start-Job` starts a session without the module.** Import HGPM in the script block, or install it in
  a folder of `$env:PSModulePath`.
- **`ForEach-Object -Parallel` and `Start-ThreadJob`: import HGPM in the session first, then in the
  block.** A GPO read in the block reads its status, its comment and its WMI filter there: take what you
  need in the block (`Select-Object DisplayName, GpoStatus`), not from the GPO it returns.
- **On Linux, `[ADSI]` and `[System.Security.Principal.NTAccount]` do not work.** The commands named
  after those of `ActiveDirectory` do the same work: see
  [Compatibility with the ActiveDirectory module](compatibility-activedirectory.md).
- **`mofcomp.exe` does not exist on Linux.** `Import-PSGPOWmiFilter` reads the same .mof files.

## What was not tested

These commands were tested on a Samba domain, from Linux, and compared with those of Microsoft on a
Windows domain: the GPOs, the links, the permissions and the reports read by both, and a GPO made, changed,
linked, renamed and deleted by HGPM. The reports of `gpresult`, and the reading of the backups of HGPM by
GPMC, were not tested on Windows.
