# Enable-ADAccount

Enables an account, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Enable-ADAccount -Full` gives it._

## Syntax

```powershell
Enable-ADAccount [-Identity] <Object> [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Enables a user, a computer or a service account. The domain controller refuses a user whose password does not meet its policy, or that has none. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of a computer ends with $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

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
Enable-ADAccount -Identity jdoe
```

Enables a user.

### Example 2

```powershell
Search-ADAccount -AccountDisabled -ComputersOnly -SearchBase 'OU=Lab,DC=example,DC=com' | Enable-ADAccount
```

Enables the disabled computers of an organizational unit.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADAccount`

## Related

- [Enable-PSGPOAccount](enable-psgpoaccount.md)
- [Disable-ADAccount](disable-adaccount.md)
- [All the commands](../commands.md)
