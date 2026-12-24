# Set-PSGPOAccountPassword

Resets the password of a user, as Reset Password of Active Directory Users and Computers.

_The help of the command, as `Get-Help Set-PSGPOAccountPassword -Full` gives it._

## Syntax

```powershell
Set-PSGPOAccountPassword [-Identity] <string> -NewPassword <securestring> [-ChangePasswordAtLogon] [-Unlock] [-PassThru] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOAccountPassword [-Identity] <string> -Generate [-Kind <string>] [-ChangePasswordAtLogon] [-Unlock] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Gives a user a new password: the one of -NewPassword, or one generated (-Generate, as New-PSGPOPassword -Identity: at least as long as the policy of the user asks, its PSO else the policy of the domain). With -ChangePasswordAtLogon, the user must change it at its next logon; with -Unlock, its account is unlocked too. The domain controller checks the password against the policy of the user, and refuses it as a whole.

Written to the domain controller the domain is read from, over an encrypted connection (Kerberos signed and sealed, or -UseSsl), then to the audit log, which says that the password was reset, never the password; an add-on may refuse it (BeforeChange).

With -Generate, the password generated is given in the output (Password), once: give it to the user through a channel of your own.

## Parameters

### -Identity

The user: distinguished name, account name (DOMAIN\name too), user principal name or name; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -NewPassword

The new password.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SecureString` | Yes | Named | None | No |

### -Generate

A password generated, as New-PSGPOPassword -Identity; -Kind Passphrase for a passphrase.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -Kind

With -Generate: Password or Passphrase (Password.Kind of the configuration by default).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ChangePasswordAtLogon

The user must change the password at its next logon.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Unlock

Unlocks the account too.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PassThru

Gives the user changed (with -NewPassword).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | No | Named | None | No |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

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
Set-PSGPOAccountPassword -Identity amartin -NewPassword (Read-Host -AsSecureString 'New password') -ChangePasswordAtLogon
```

### Example 2

```powershell
# A passphrase generated, the account unlocked: the output says it once
Set-PSGPOAccountPassword -Identity amartin -Generate -Kind Passphrase -ChangePasswordAtLogon -Unlock
```

## Outputs

- `PSGPOTools.GeneratedPassword
GPOToolsUser`

## Related

- [New-PSGPOPassword](new-psgpopassword.md)
- [Unlock-PSGPOAccount](unlock-psgpoaccount.md)
- [All the commands](../commands.md)
