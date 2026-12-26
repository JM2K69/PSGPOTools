# Remove-ADObject

Deletes an object of any class, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADObject -Full` gives it._

## Syntax

```powershell
Remove-ADObject [-Identity] <Object> [-Recursive] [-IncludeDeletedObjects] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes an object; with what it holds only when -Recursive is given. It asks for a confirmation; a script passes -Confirm:$false. An object protected from accidental deletion is refused: clear its protection first. The deletion is written to the audit log of HGPM. HGPM does not delete for good an object already deleted: -IncludeDeletedObjects is an error.

## Parameters

### -Identity

The object: a distinguished name or a GUID, or an object another command returned. Not an account name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Recursive

Deletes what the object holds too. Without it, one that is not empty is refused.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -IncludeDeletedObjects

Finds the deleted objects too, to delete them for good, which HGPM does not do: an error.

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
Remove-ADObject -Identity 'CN=Jane Partner,OU=Contacts,DC=example,DC=com'
```

Deletes a contact, after a confirmation.

### Example 2

```powershell
Get-ADObject -Filter 'ObjectClass -eq "contact"' -SearchBase 'OU=Old,DC=example,DC=com' | Remove-ADObject -Confirm:$false
```

Deletes the contacts of an organizational unit without asking.

## Related

- [Remove-PSGPOObject](remove-psgpoobject.md)
- [Get-ADObject](get-adobject.md)
- [All the commands](../commands.md)
