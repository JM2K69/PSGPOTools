# Rename-ADObject

Renames an object, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Rename-ADObject -Full` gives it._

## Syntax

```powershell
Rename-ADObject [-Identity] <Object> [-NewName] <string> [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the name of an object (its cn, its ou): its distinguished name changes, and those of what it holds. The account name of a user, of a group or of a computer stays: Set-ADUser and the others change it. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The object: a distinguished name or a GUID, or an object another command returned. Not an account name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -NewName

New name of the object, 64 characters at most, without CN= or OU=.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Rename-ADObject -Identity 'OU=Paris,OU=Sites,DC=example,DC=com' -NewName 'Paris-Nord'
```

Renames an organizational unit.

### Example 2

```powershell
Get-ADUser jdoe | Rename-ADObject -NewName 'John Doe (external)' -PassThru
```

Renames a user and returns it.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADObject`

## Related

- [Rename-PSGPOObject](rename-psgpoobject.md)
- [Move-ADObject](move-adobject.md)
- [All the commands](../commands.md)
