# Get-ADDomainController

Gets the domain controllers, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADDomainController -Full` gives it._

## Syntax

```powershell
Get-ADDomainController [[-Identity] <Object>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADDomainController -Filter <string> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADDomainController -Discover [-AvoidSelf] [-DomainName <string>] [-ForceDiscover] [-MinimumDirectoryServiceVersion <string>] [-NextClosestSite] [-Service <string[]>] [-SiteName <string>] [-Writable] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the domain controllers of the domain as the configuration of the forest names them: all those -Filter describes, the one -Identity names, one that has what -Discover asks for, or without any of them the one HGPM works with. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

-Discover chooses among the domain controllers of the directory, the one HGPM works with first; it does not ask them whether they answer. -Service ADWS is not checked: HGPM does not use it, and a Samba domain controller does not have it. The addresses come from the DNS of this computer.

## Parameters

### -Filter

Which ones, by their properties: 'Site -eq "Paris" -and IsReadOnly -eq $false'. * gives all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Identity

The domain controller: its name, its DNS name, its address, a GUID, or a distinguished name (of its server object, of its NTDS Settings or of its computer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | 1 | None | Yes |

### -Discover

Finds one domain controller that has what the other parameters ask for.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -AvoidSelf

Not this computer, when it is a domain controller.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -DomainName

DNS name of the domain to find a domain controller of.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ForceDiscover

Reads the domain again instead of what this session knows of it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -MinimumDirectoryServiceVersion

The oldest system of the domain controller: the functional level the domain controllers have is not read one by one, it is an error when the one HGPM works with is older.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -NextClosestSite

Another site when -SiteName has none.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Service

What it must be: PrimaryDC, GlobalCatalog, KDC, TimeService, ReliableTimeService, ADWS (or 1 to 6). PrimaryDC and GlobalCatalog choose; every domain controller is taken to have the others.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -SiteName

Site it must be in.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Writable

Not a read-only one.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-ADDomainController -Filter * | Select-Object HostName, Site, IsGlobalCatalog, OperationMasterRoles
```

The domain controllers of the domain.

### Example 2

```powershell
Get-ADDomainController -Discover -Service PrimaryDC
```

The PDC emulator.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADDomainController`

## Related

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Get-ADDomain](get-addomain.md)
- [All the commands](../commands.md)
