# New-PSGPOComputer

Creates a computer account, as New Computer of Active Directory Users and Computers.

_The help of the command, as `Get-Help New-PSGPOComputer -Full` gives it._

## Syntax

```powershell
New-PSGPOComputer [-Name] <string> -Path <string> [-SamAccountName <string>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOComputer [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-SamAccountName <string>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes the account of a computer in a container before it joins the domain: its name and its pre-Windows 2000 name (the name in capitals, 15 characters at most, and $). The computer sets its password when it joins. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Parameters

### -Name

The name of the computer: the name of its object (CN) in the container.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Path

The distinguished name of the container: an organizational unit, CN=Computers...

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -SamAccountName

Computer name (pre-Windows 2000), with or without its $; by default, the name in capitals, 15 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
New-PSGPOComputer -Path "OU=Workstations,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'PAR-WS-003'
```

## Outputs

- `GPOToolsComputer`

## Related

- [All the commands](../commands.md)
