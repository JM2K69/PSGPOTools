# Set-ADAccountExpiration

Sets when an account expires, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADAccountExpiration -Full` gives it._

## Syntax

```powershell
Set-ADAccountExpiration [-Identity] <Object> [[-DateTime] <datetime>] [-TimeSpan <timespan>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Sets when an account expires: at a time (-DateTime), or in a time from now (-TimeSpan). Clear-ADAccountExpiration removes it. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of a computer ends with $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -DateTime

When the account expires, in local time; a date alone is its midnight, so that its last day is the day before.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | 2 | None | No |

### -TimeSpan

Time from now to the expiration of the account: 90.00:00:00 for 90 days.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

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
Set-ADAccountExpiration -Identity jdoe -DateTime '12/31/2027'
```

The account expires at the beginning of December 31, 2027.

### Example 2

```powershell
Set-ADAccountExpiration -Identity trainee1 -TimeSpan 90.00:00:00
```

The account expires in 90 days.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADAccount`

## Related

- [Set-PSGPOObject](set-psgpoobject.md)
- [Clear-ADAccountExpiration](clear-adaccountexpiration.md)
- [All the commands](../commands.md)
