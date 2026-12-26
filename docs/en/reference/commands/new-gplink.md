# New-GPLink

Links a GPO to the domain or to an organizational unit.

_The help of the command, as `Get-Help New-GPLink -Full` gives it._

## Syntax

```powershell
New-GPLink -Guid <guid> -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
New-GPLink [[-Name] <string>] -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as New-GPLink of the GroupPolicy module of Microsoft: the link is enabled and not enforced unless said otherwise, and gets the last link order, the lowest precedence, without -Order. A GPO already linked there is an error, and its link is not changed: Set-GPLink does it.

What differs: a GPO is linked in its own domain only, and never to a site. HGPM reads the links of the sites, the console of Microsoft (GPMC) changes them.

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

### -Target

Distinguished name of the domain or of the organizational unit to link the GPO to.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -LinkEnabled

Yes (by default) or No: a disabled link does not apply the GPO.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSGPOLinkState` | No | Named | `Unspecified` | No |

### -Enforced

Yes or No (by default): an enforced link applies below an organizational unit that blocks the inheritance too, and wins over the links below it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSGPOLinkState` | No | Named | `Unspecified` | No |

### -Order

Link order, from 1 (the highest precedence) to the number of links of the target plus one.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Domain

DNS name of the domain of the GPO; the one of the computer by default.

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
New-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com'
```

### Example 2

```powershell
New-GPO -Name 'Servers - Audit' | New-GPLink -Target 'OU=Servers,DC=contoso,DC=com' -LinkEnabled No -Order 1
```

Creates a GPO, and links it with the highest precedence, its link disabled until it is ready.

## Outputs

- `PSGPOGpoLink`

## Related

- [New-PSGPOLink](new-psgpolink.md)
- [All the commands](../commands.md)
