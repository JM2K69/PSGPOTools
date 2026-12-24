# Unlock-PSGPOAccount

Unlocks a user locked out by its failed logons.

_The help of the command, as `Get-Help Unlock-PSGPOAccount -Full` gives it._

## Syntax

```powershell
Unlock-PSGPOAccount [-Identity] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Unlock-PSGPOAccount [-Identity] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Unlock account" of the Account page of Active Directory Users and Computers: the lockoutTime of the user is set to 0, it can log on again before the end of its lockout duration. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Parameters

### -Identity

The user: distinguished name, account name (DOMAIN\name too), user principal name or name; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -PassThru

Gives the user changed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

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
Unlock-PSGPOAccount -Identity amartin
```

### Example 2

```powershell
# Every user locked out of a container
Get-PSGPOObject -Directory $domain -Container "CN=Users,$($domain.Domain.DistinguishedName)" -Type User |
    Where-Object LockoutTime | Unlock-PSGPOAccount -Directory $domain
```

## Outputs

- `GPOToolsUser`

## Related

- [Set-PSGPOAccountPassword](set-psgpoaccountpassword.md)
- [All the commands](../commands.md)
