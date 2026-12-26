# Copy-GPO

Creates a GPO with the settings of another one, in the same domain or in another one.

_The help of the command, as `Get-Help Copy-GPO -Full` gives it._

## Syntax

```powershell
Copy-GPO -SourceGuid <guid> -TargetName <string> [-SourceDomain <string>] [-TargetDomain <string>] [-SourceDomainController <string>] [-TargetDomainController <string>] [-MigrationTable <string>] [-CopyAcl] [-WhatIf] [-Confirm] [<CommonParameters>]
Copy-GPO [[-SourceName] <string>] -TargetName <string> [-SourceDomain <string>] [-TargetDomain <string>] [-SourceDomainController <string>] [-TargetDomainController <string>] [-MigrationTable <string>] [-CopyAcl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Copy-GPO of the GroupPolicy module of Microsoft. The new GPO takes the settings and the status of the source, not its links. Its permissions are those of a new GPO, or those of the source with -CopyAcl. The target name must be free.

The WMI filter comes along in the same domain. In another domain it does not, nor do the permissions of the accounts that domain does not have, unless a migration table names them: a warning says so.

What differs: with the approval workflow of HGPM, -CopyAcl is refused to an account whose GPOs wait for an approval, which gives the permissions.

## Parameters

### -SourceGuid

GUID of the GPO to copy, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -SourceName

Exact display name of the GPO to copy, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -TargetName

Name of the new GPO.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -SourceDomain

DNS name of the domain of the GPO to copy; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -TargetDomain

DNS name of the domain of the new GPO; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -SourceDomainController

Domain controller to read the source from; the PDC emulator of its domain by default. In one domain, both GPOs are those of the domain controller of the target.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -TargetDomainController

Domain controller to create the GPO on; the PDC emulator of its domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -MigrationTable

Migration table (.migtable) for the accounts and the UNC paths the settings name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -CopyAcl

Gives the new GPO the permissions of the source.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -WhatIf

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Confirm

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Copy-GPO -SourceName 'Workstations' -TargetName 'Workstations - Test'
```

### Example 2

```powershell
Copy-GPO -SourceName 'Workstations' -SourceDomain lab.contoso.com -TargetName 'Workstations' -TargetDomain contoso.com -MigrationTable ./lab.migtable
```

## Outputs

- `PSGPOGpo`

## Related

- [Copy-PSGPO](copy-psgpo.md)
- [All the commands](../commands.md)
