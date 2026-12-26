# Set-GPPrefRegistryValue

Adds a Registry preference item to a GPO.

_The help of the command, as `Get-Help Set-GPPrefRegistryValue -Full` gives it._

## Syntax

```powershell
Set-GPPrefRegistryValue -Guid <guid> -Context <string> -Key <string> -Action <string> [-ValueName <string>] [-Value <psobject>] [-Type <RegistryValueKind>] [-Order <int>] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPPrefRegistryValue [[-Name] <string>] -Context <string> -Key <string> -Action <string> [-ValueName <string>] [-Value <psobject>] [-Type <RegistryValueKind>] [-Order <int>] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Set-GPPrefRegistryValue of the GroupPolicy module of Microsoft. As with it, an item is always added, and the ones the GPO has are not changed: remove them first with Remove-GPPrefRegistryValue. For a value, -ValueName, -Type and -Value; for the key itself, none of them. The version of the GPO and its client-side extensions are updated.

What differs: -Type and -Value may be left out with -Action Delete.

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

The value; '' or (default) for the default value of the key. Without it, the item is about the key.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Value

The data: a text, a number, an array of texts for MultiString, bytes for Binary.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSObject` | No | Named | None | Yes |

### -Type

String, ExpandString, Binary, DWord, MultiString or QWord. Unknown and None are refused.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `RegistryValueKind` | No | Named | None | Yes |

### -Action

Create, Replace, Update or Delete.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -Order

Place among the Registry items of the configuration, which apply in this order; the last one by default, or when it is beyond.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | Yes |

### -Disable

The item is added disabled: the clients leave it out.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
Set-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Action Update -Key 'HKLM\Software\Contoso' -ValueName Mode -Type DWord -Value 2
```

### Example 2

```powershell
Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' | Set-GPPrefRegistryValue -Name 'Laptops' -Context Computer -ErrorAction SilentlyContinue
```

Copies the items of a key to another GPO; its subkeys, which are not items, give an error each.

## Outputs

- `PSGPOGpo`

## Related

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [All the commands](../commands.md)
