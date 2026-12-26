# Move-ADObject

Moves an object to another container, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Move-ADObject -Full` gives it._

## Syntax

```powershell
Move-ADObject [-Identity] <Object> [-TargetPath] <string> [-TargetServer <string>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Moves an object, or a container with all it holds, to another container of the same domain. Another domain (-TargetServer) is not supported: an error. An object protected from accidental deletion is refused by the domain controller: clear its protection first. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The object: a distinguished name or a GUID, or an object another command returned. Not an account name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -TargetPath

Distinguished name, or GUID, of the container the object goes to.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -TargetServer

Domain controller of another domain the object goes to, which HGPM does not do: an error.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Move-ADObject -Identity 'CN=John Doe,CN=Users,DC=example,DC=com' -TargetPath 'OU=Users,OU=Paris,DC=example,DC=com'
```

Moves a user to an organizational unit.

### Example 2

```powershell
Get-ADComputer -Filter 'Name -like "PAR-*"' | Move-ADObject -TargetPath 'OU=Computers,OU=Paris,DC=example,DC=com'
```

Moves the computers of a site.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADObject`

## Related

- [Move-PSGPOObject](move-psgpoobject.md)
- [Rename-ADObject](rename-adobject.md)
- [All the commands](../commands.md)
