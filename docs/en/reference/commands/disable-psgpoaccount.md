# Disable-PSGPOAccount

Disables an account, as Disable Account of Active Directory Users and Computers.

_The help of the command, as `Get-Help Disable-PSGPOAccount -Full` gives it._

## Syntax

```powershell
Disable-PSGPOAccount [-Identity] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Disable-PSGPOAccount [-Identity] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Sets ACCOUNTDISABLE in the userAccountControl of a user or a computer: it can no longer log on. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). An account already disabled is left as it is.

## Parameters

### -Identity

The account: distinguished name, account name (DOMAIN\name too), user principal name or name; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -PassThru

Gives the account changed.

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
Disable-PSGPOAccount -Identity amartin
```

### Example 2

```powershell
# The accounts of a container that never logged on
Get-PSGPOObject -Directory $domain -Container "OU=Staging,$($domain.Domain.DistinguishedName)" -Type User |
    Where-Object { -not $_.LastLogon } | Disable-PSGPOAccount -Directory $domain -WhatIf
```

## Outputs

- `GPOToolsUser
GPOToolsComputer`

## Related

- [Enable-PSGPOAccount](enable-psgpoaccount.md)
- [All the commands](../commands.md)
