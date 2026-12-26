# Remove-GPPrefRegistryValue

Removes the Registry preference items of a GPO for a key or for one of its values.

_The help of the command, as `Get-Help Remove-GPPrefRegistryValue -Full` gives it._

## Syntax

```powershell
Remove-GPPrefRegistryValue [[-Server] <string>] -Guid <guid> -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPPrefRegistryValue [[-Name] <string>] [[-Server] <string>] -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Remove-GPPrefRegistryValue of the GroupPolicy module of Microsoft: all the items of the value of -ValueName, or those of the key and of its values without it; those of its subkeys are kept. The GPO is given back only when an item was removed, so that the pipeline goes on with the GPOs that had one; the others are an error each, not terminating.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: an item of Get-GPPrefRegistryValue given by the pipeline is removed alone, not the others of its value; a subkey given so is refused.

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

### -Context

Computer or User: the configuration of the GPO. Each one may have keys of any hive.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Key

The registry key, of any hive: HKLM\..., HKCU\..., HKCR\..., HKU\..., HKCC\... or their long names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -ValueName

The value; '' or (default) for the default value of the key.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Order

The item of this place only, when it is given on the command line.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | Yes |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 7 | None | No |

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
Remove-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode
```

### Example 2

```powershell
Get-GPO -All | Remove-GPPrefRegistryValue -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode -ErrorAction SilentlyContinue |
    Set-GPPrefRegistryValue -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode -Action Update -Type DWord -Value 1
```

Replaces the items of a value in all the GPOs that have one.

## Outputs

- `PSGPOGpo`

## Related

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [All the commands](../commands.md)
