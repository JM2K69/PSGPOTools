# Set-GPInheritance

Blocks the inheritance of the GPOs on an organizational unit or on the domain, or no longer.

_The help of the command, as `Get-Help Set-GPInheritance -Full` gives it._

## Syntax

```powershell
Set-GPInheritance [-Target] <string> -IsBlocked <PSGPOBlockInheritance> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Set-GPInheritance of the GroupPolicy module of Microsoft: the GPOs linked above do not apply below a target that blocks the inheritance, but for the enforced links.

The target is given back, as Get-GPInheritance shows it.

## Parameters

### -Target

Distinguished name of the organizational unit or of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -IsBlocked

Yes blocks the inheritance, No does not anymore.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSGPOBlockInheritance` | Yes | Named | None | No |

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
Set-GPInheritance -Target 'OU=Kiosks,DC=contoso,DC=com' -IsBlocked Yes
```

### Example 2

```powershell
Get-GPInheritance -Target 'OU=Kiosks,DC=contoso,DC=com' | Set-GPInheritance -IsBlocked No
```

## Outputs

- `PSGPOSom`

## Related

- [Set-PSGPOInheritance](set-psgpoinheritance.md)
- [All the commands](../commands.md)
