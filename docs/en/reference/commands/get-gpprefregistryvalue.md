# Get-GPPrefRegistryValue

Gets the Registry preference items of a GPO for a key or for one of its values.

_The help of the command, as `Get-Help Get-GPPrefRegistryValue -Full` gives it._

## Syntax

```powershell
Get-GPPrefRegistryValue -Guid <guid> -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPPrefRegistryValue [[-Name] <string>] -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPPrefRegistryValue of the GroupPolicy module of Microsoft. With -ValueName, the items of this value: there may be several ones. Without it, the items of the key and of its values, then its subkeys that have items, or under which some have.

Order is the place of the item among all the Registry items of the configuration, those of the collections too; DisabledByAncestor says that its collection is disabled.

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
| `String` | No | Named | None | No |

### -Order

The item of this place only.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | Yes |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to read; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode
```

### Example 2

```powershell
Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software'
```

The items of the key, and the subkeys to look into.

## Outputs

- `PSGPOPreferenceRegistrySetting`

## Related

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [All the commands](../commands.md)
