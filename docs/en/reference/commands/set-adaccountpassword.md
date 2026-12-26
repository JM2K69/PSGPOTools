# Set-ADAccountPassword

Sets the password of an account, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADAccountPassword -Full` gives it._

## Syntax

```powershell
Set-ADAccountPassword [-Identity] <Object> [-NewPassword <securestring>] [-OldPassword <securestring>] [-Reset] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Resets the password of an account (-Reset -NewPassword, the right of an administrator), or changes it from the old one (-OldPassword -NewPassword, what the user itself may do). The domain controller checks the new one against the policy of the account.

Nothing is asked: without -Reset nor -OldPassword, or without -NewPassword, Microsoft's module asks for the passwords, this command is an error. -Reset does not make the user change it at its next logon: Set-ADUser -ChangePasswordAtLogon $true does. The password is never written to the audit log, only that it was set.

## Parameters

### -Identity

The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of a computer ends with $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -NewPassword

The new password.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SecureString` | No | Named | None | No |

### -OldPassword

The present password, to change it without the right to reset it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SecureString` | No | Named | None | No |

### -Reset

Resets the password: the old one is not needed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
Set-ADAccountPassword -Identity jdoe -Reset -NewPassword (Read-Host -AsSecureString)
```

Resets the password of a user.

### Example 2

```powershell
Set-ADAccountPassword jdoe -OldPassword (Read-Host -AsSecureString) -NewPassword (Read-Host -AsSecureString)
```

Changes a password from the old one.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADAccount`

## Related

- [Set-PSGPOAccountPassword](set-psgpoaccountpassword.md)
- [Unlock-ADAccount](unlock-adaccount.md)
- [All the commands](../commands.md)
