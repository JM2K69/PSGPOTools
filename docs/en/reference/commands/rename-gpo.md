# Rename-GPO

Gives a GPO another display name.

_The help of the command, as `Get-Help Rename-GPO -Full` gives it._

## Syntax

```powershell
Rename-GPO -Guid <guid> -TargetName <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Rename-GPO [[-Name] <string>] -TargetName <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Rename-GPO of the GroupPolicy module of Microsoft. The GUID of the GPO does not change, so neither do its folder in SYSVOL, its links and its backups.

What differs: a name another GPO of the domain has already is refused.

## Parameters

### -Guid

GUID of the GPO, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -TargetName

Its new name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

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
Rename-GPO -Name 'Test' -TargetName 'Workstations - Test'
```

### Example 2

```powershell
Get-GPO -Name 'Test' | Rename-GPO -TargetName 'Workstations - Test'
```

## Outputs

- `PSGPOGpo`

## Related

- [Set-PSGPO](set-psgpo.md)
- [All the commands](../commands.md)
