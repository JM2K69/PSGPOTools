# New-GPO

Creates a GPO, empty or from a Starter GPO.

_The help of the command, as `Get-Help New-GPO -Full` gives it._

## Syntax

```powershell
New-GPO [-Name] <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
New-GPO [-Name] <string> -StarterGpoGuid <guid> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
New-GPO [-Name] <string> -StarterGpoName <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as New-GPO of the GroupPolicy module of Microsoft. The GPO is not linked: New-GPLink does it.

A name another GPO of the domain has already, whatever its case, is an error and nothing is created. From a Starter GPO, the GPO takes its Administrative Templates; its comment is the one of -Comment.

What differs: with the approval workflow of HGPM, the GPO of an account that is not an approver waits for its approval, and applies to nobody until then.

## Parameters

### -Name

Name of the GPO.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Comment

Comment of the GPO (its Description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -StarterGpoGuid

GUID of the Starter GPO it starts from.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -StarterGpoName

Exact name of the Starter GPO it starts from.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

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
New-GPO -Name 'Workstations - Firewall' -Comment 'Firewall of the workstations'
```

### Example 2

```powershell
New-GPO -Name 'Kiosks' | New-GPLink -Target 'OU=Kiosks,DC=contoso,DC=com'
```

Creates a GPO and links it.

### Example 3

```powershell
New-GPO -Name 'Servers - Base' -StarterGpoName 'Base'
```

## Outputs

- `PSGPOGpo`

## Related

- [New-PSGPO](new-psgpo.md)
- [All the commands](../commands.md)
