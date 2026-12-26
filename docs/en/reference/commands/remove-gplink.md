# Remove-GPLink

Deletes a link of a GPO; the GPO itself is kept.

_The help of the command, as `Get-Help Remove-GPLink -Full` gives it._

## Syntax

```powershell
Remove-GPLink -Guid <guid> -Target <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPLink [[-Name] <string>] -Target <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Remove-GPLink of the GroupPolicy module of Microsoft.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: the links of the sites are read, not deleted, by HGPM.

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
Remove-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com'
```

### Example 2

```powershell
(Get-GPInheritance -Target 'OU=Old,DC=contoso,DC=com').GpoLinks | Remove-GPLink -WhatIf
```

Says which links of an organizational unit would be deleted.

## Outputs

- `PSGPOGpo`

## Related

- [Remove-PSGPOLink](remove-psgpolink.md)
- [All the commands](../commands.md)
