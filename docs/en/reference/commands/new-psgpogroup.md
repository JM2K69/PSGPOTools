# New-PSGPOGroup

Creates a group, as New Group of Active Directory Users and Computers.

_The help of the command, as `Get-Help New-PSGPOGroup -Full` gives it._

## Syntax

```powershell
New-PSGPOGroup [-Name] <string> -Path <string> [-SamAccountName <string>] [-GroupScope <string>] [-GroupCategory <string>] [-Description <string>] [-EmailAddress <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOGroup [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-SamAccountName <string>] [-GroupScope <string>] [-GroupCategory <string>] [-Description <string>] [-EmailAddress <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a group in a container: its name, its pre-Windows 2000 name (the name by default), its scope (Global by default, Domain local or Universal) and its type (Security by default, or Distribution). Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Parameters

### -Name

The name of the group: the name of its object (CN) in the container.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Path

The distinguished name of the container.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -SamAccountName

Group name (pre-Windows 2000), 256 characters at most; the name by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -GroupScope

Global (the default), DomainLocal or Universal.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Global` | No |

### -GroupCategory

Security (the default) or Distribution.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Security` | No |

### -Description

Description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EmailAddress

E-mail.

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
New-PSGPOGroup -Path "OU=Groups,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'GL-Paris-Print' -GroupScope DomainLocal
```

## Outputs

- `GPOToolsGroup`

## Related

- [All the commands](../commands.md)
