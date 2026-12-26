# New-GPStarterGPO

Creates an empty Starter GPO.

_The help of the command, as `Get-Help New-GPStarterGPO -Full` gives it._

## Syntax

```powershell
New-GPStarterGPO [-Name] <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as New-GPStarterGPO of the GroupPolicy module of Microsoft. The folder of the Starter GPOs is created in SYSVOL when the domain has none. New-PSGPOStarterGpo -FromGpo gives a Starter GPO the Administrative Templates of a GPO, which this command cannot.

A name another Starter GPO has already, whatever its case, is an error.

## Parameters

### -Name

Name of the Starter GPO.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Comment

Comment of the Starter GPO (its Description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
New-GPStarterGPO -Name 'Base' -Comment 'What every GPO of the servers starts from'
```

### Example 2

```powershell
New-GPStarterGPO 'Kiosks' -Domain contoso.com
```

## Outputs

- `PSGPOStarterGpo`

## Related

- [New-PSGPOStarterGpo](new-psgpostartergpo.md)
- [All the commands](../commands.md)
