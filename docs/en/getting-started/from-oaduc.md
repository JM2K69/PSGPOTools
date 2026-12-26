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

HGPM does not read the configuration of OADUC (`SYSVOL\<domain>\OADUC\Configuration.psd1`): it has its
own, `SYSVOL\<domain>\PSGPOTools\Configuration.psd1`. An administrator of the domain copies the roles of
the delegation and the DHCP servers once, with the name of the domain in the first line:

```powershell
$old = Import-PowerShellDataFile '\\corp.contoso.com\SYSVOL\corp.contoso.com\OADUC\Configuration.psd1'

foreach ($role in $old.Delegation.Roles) {
    $tasks = @($role.Tasks | Where-Object { $_ })
    $permissions = @($role.Permissions | Where-Object { $_ })
    New-PSGPODelegationRole -Name $role.Name -Description "$($role.Description)" -Task $tasks -Permission $permissions
}

foreach ($server in $old.Dhcp.Servers) {
    $entry = @{ Name = $server.Name }
    $names = if ($server.Kind -eq 'Kea') { @{ Uri = 'KeaUri'; UserName = 'UserName' } }
        else { @{ Host = 'OmapiHost'; Port = 'OmapiPort'; KeyName = 'KeyName'; ConfigurationPath = 'ConfigurationPath'; LeasesPath = 'LeasesPath' } }
    foreach ($key in $names.Keys) { if ($server[$key]) { $entry[$names[$key]] = $server[$key] } }
    Register-PSGPODhcpServer @entry
}
```

A role of the same name already in HGPM is refused, and stays as it is. The roles already granted in the
domain need nothing: they are permissions of the directory, HGPM finds them as soon as it has their roles.
The passwords of Kea and the keys of ISC dhcpd are in neither configuration: they are asked again.

On Linux, SYSVOL is not a path: copy the file from the domain controller first, and give its local path.

The other settings (the audit log, the tiers, what a console hides) are set in
[the window of the configuration](../features/configuration.md).

## The audit log and the add-ons

- The audit log of OADUC (its files `-oaduc.jsonl`) is not shown by HGPM: keep the files, or OADUC, as long
  as you have to read them. HGPM [leaves them where they are](../features/audit-log.md), on a share they have
  in common too.
- An add-on of OADUC is not loaded by HGPM: it is made for one of them.
