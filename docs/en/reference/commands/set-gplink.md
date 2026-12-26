# Set-GPLink

Changes a link of a GPO: enabled or not, enforced or not, its link order.

_The help of the command, as `Get-Help Set-GPLink -Full` gives it._

## Syntax

```powershell
Set-GPLink -Guid <guid> -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPLink [[-Name] <string>] -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Set-GPLink of the GroupPolicy module of Microsoft. What is not given, or is Unspecified, does not change; the other links of the target move to make room for a new link order.

What differs: the links of the sites are read, not changed, by HGPM, and a GPO is linked in its own domain only.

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

Distinguished name of the domain or of the organizational unit the GPO is linked to.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -LinkEnabled

Yes or No: a disabled link does not apply the GPO.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSGPOLinkState` | No | Named | `Unspecified` | No |

### -Enforced

Yes or No: an enforced link applies below an organizational unit that blocks the inheritance too, and wins over the links below it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSGPOLinkState` | No | Named | `Unspecified` | No |

### -Order

New link order, from 1 (the highest precedence) to the number of links of the target; one more is the last one too, as Microsoft accepts it.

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
Set-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com' -LinkEnabled Yes
```

### Example 2

```powershell
(Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com').GpoLinks | Set-GPLink -Enforced No
```

No link of an organizational unit is enforced anymore.

## Outputs

- `PSGPOGpoLink`

## Related

- [Set-PSGPOLink](set-psgpolink.md)
- [All the commands](../commands.md)
