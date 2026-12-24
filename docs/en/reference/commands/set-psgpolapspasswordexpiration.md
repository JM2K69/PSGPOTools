# Set-PSGPOLapsPasswordExpiration

Sets when the LAPS password of computers expires: now, to have a new one at once.

_The help of the command, as `Get-Help Set-PSGPOLapsPasswordExpiration -Full` gives it._

## Syntax

```powershell
Set-PSGPOLapsPasswordExpiration [-Identity] <string> [-WhenEffective <datetime>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOLapsPasswordExpiration [-Identity] <string> -Directory <GPOToolsDirectory> [-WhenEffective <datetime>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Expire now" of the LAPS tab of Active Directory Users and Computers and Set-LapsADPasswordExpirationTime: the expiration time of the LAPS password of the computer (msLAPS-PasswordExpirationTime for Windows LAPS, ms-Mcs-AdmPwdExpirationTime for legacy LAPS). Once it is past, the computer sets a new password at its next processing cycle (every hour by default), or at once with Invoke-LapsPolicyProcessing on it.

The time is written to the domain controller the domain is read from, then to the audit log (SetLapsPasswordExpiration); an add-on may refuse it. A computer without LAPS is an error.

## Parameters

### -Identity

The computers: their distinguished name, account name (PC01$) or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -WhenEffective

When the password expires; now by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `DateTime` | No | Named | `[datetime]::Now` | No |

### -PassThru

Gives the computers changed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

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
Set-PSGPOLapsPasswordExpiration -Identity PAR-WS-001
```

### Example 2

```powershell
# Every computer of an organizational unit, tonight
Get-PSGPOObject -Container 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type Computer |
    Where-Object LapsKind | Set-PSGPOLapsPasswordExpiration -WhenEffective (Get-Date).Date.AddHours(22)
```

## Outputs

- `GPOToolsComputer`

## Related

- [Get-PSGPOLapsPassword](get-psgpolapspassword.md)
- [All the commands](../commands.md)
