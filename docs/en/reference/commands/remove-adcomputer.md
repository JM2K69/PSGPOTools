# Remove-ADComputer

Deletes a computer account, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADComputer -Full` gives it._

## Syntax

```powershell
Remove-ADComputer [-Identity] <Object> [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a computer account of the domain. A computer that holds other objects (a printer, a BitLocker recovery key) is refused, as with Microsoft's module: Remove-ADObject -Recursive deletes them with it. It asks for a confirmation; a script passes -Confirm:$false. An object protected from accidental deletion is refused: clear its protection first. The deletion is written to the audit log of HGPM.

## Parameters

### -Identity

The computer: a distinguished name, a GUID, a SID or an account name (with or without its $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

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
Remove-ADComputer -Identity PC01 -Confirm:$false
```

Deletes a computer account without asking.

### Example 2

```powershell
Get-ADComputer PC01 | Remove-ADObject -Recursive
```

Deletes a computer and the objects it holds.

## Related

- [Remove-PSGPOObject](remove-psgpoobject.md)
- [Get-ADComputer](get-adcomputer.md)
- [All the commands](../commands.md)
