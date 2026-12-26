# Coming from OADUC

OADUC (Open Active Directory Users and Computers) was a module of its own, derived from HGPM for the
objects of a domain. It is now part of HGPM: its consoles are in [the window of HGPM](../features/start-hgpm.md),
its commands beside those of the GPOs. OADUC is not developed on its own any more.

## Install HGPM

```powershell
Install-PSResource -Name HGPM
Import-Module HGPM
Start-HGPM
```

The two modules can be installed together, their commands have different names. Once you have what you
need in HGPM: `Uninstall-PSResource -Name OADUC`.

## The commands

A command keeps its verb and its parameters: `OADUC` is `PSGPO` in its name. `Get-OADUCObject` is
[`Get-PSGPOObject`](../reference/commands/get-psgpoobject.md), `New-OADUCUser` is
[`New-PSGPOUser`](../reference/commands/new-psgpouser.md). The consoles have names of their own:

| OADUC | HGPM |
|---|---|
| `Start-OADUC` | [`Start-HGPM`](../reference/commands/start-hgpm.md) |
| `Show-OADUCUsersAndComputers` | [`Show-UsersAndComputersAvalonia`](../reference/commands/show-usersandcomputersavalonia.md) |
| `Show-OADUCPasswordSettings` | [`Show-PSOManagerAvalonia`](../reference/commands/show-psomanageravalonia.md) |
| `Show-OADUCDelegation` | [`Show-DelegationAvalonia`](../reference/commands/show-delegationavalonia.md) |
| `Show-OADUCDnsManager` | [`Show-DnsManagerAvalonia`](../reference/commands/show-dnsmanageravalonia.md) |
| `Show-OADUCDhcpManager` | [`Show-DhcpManagerAvalonia`](../reference/commands/show-dhcpmanageravalonia.md) |
| `Show-OADUCSitesAndServices` | [`Show-SitesAndServicesAvalonia`](../reference/commands/show-sitesandservicesavalonia.md) |
| `Show-OADUCDirectoryEditor` | [`Show-DirectoryEditorAvalonia`](../reference/commands/show-directoryeditoravalonia.md) |
| `Show-OADUCAuditLog` | [`Show-AuditLogAvalonia`](../reference/commands/show-auditlogavalonia.md) |
| `Show-OADUCConfiguration` | [`Show-ConfigurationAvalonia`](../reference/commands/show-configurationavalonia.md) |

## The configuration of the domain

HGPM finds the roles of the delegation and the DHCP servers OADUC wrote in the domain, in
`SYSVOL\<domain>\OADUC\Configuration.psd1`, and uses them with those of its own configuration,
`SYSVOL\<domain>\PSGPOTools\Configuration.psd1`: there is nothing to copy.

- **The same name in both**: the role, or the server, of HGPM is the one used (`-Verbose` names the
  one of OADUC left out).
- **The first change of a role or of a DHCP server** in HGPM, by an administrator of the domain, copies
  all the roles and all the servers of OADUC to the configuration of HGPM, which reads those of OADUC no
  more (`Oaduc.Read` is then `$false`): a role deleted does not come back. `-WhatIf` says it before.
- **HGPM never writes the configuration of OADUC**: OADUC still finds it, if it is still used somewhere.
- **A configuration of OADUC that cannot be read**, or that holds a wrong value, is left out whole: a
  warning, and the consoles, say why; those of HGPM are used as before.

```powershell
(Get-PSGPOConfiguration).Oaduc                             # what HGPM found, or why not
Get-PSGPODelegationRole | Format-Table Name, Source        # Source: HGPM or OADUC
```

The roles already granted in the domain need nothing: they are permissions of the directory, HGPM finds
who holds them. The passwords of Kea and the keys of ISC dhcpd are in neither configuration: they are
asked again.

The other settings of OADUC (its audit log, its tiers, what a console hides) are not read: they are set in
[the window of the configuration](../features/configuration.md).

## The audit log and the add-ons

- The changes OADUC wrote are shown with those of HGPM, by [the window of the audit
  log](../features/audit-log.md#the-changes-of-oaduc) and by
  [`Get-PSGPOAuditLog`](../reference/commands/get-psgpoauditlog.md): **Module** says which of the two
  wrote a change. HGPM reads them on a share both have in common, and in the folder of OADUC when it has
  its own.
- [The retention](../features/audit-log.md#retention-and-archives) of HGPM archives the old months of
  OADUC too, in archives of their own.
- An add-on of OADUC is not loaded by HGPM: it is made for one of them.
