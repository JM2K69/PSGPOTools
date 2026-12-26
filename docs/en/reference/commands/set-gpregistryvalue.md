# Set-GPRegistryValue

Sets registry values in a GPO, or makes it delete them from the clients.

_The help of the command, as `Get-Help Set-GPRegistryValue -Full` gives it._

## Syntax

```powershell
Set-GPRegistryValue -Guid <guid> -Key <string> [-ValueName <string[]>] [-Value <psobject>] [-Type <RegistryValueKind>] [-ValuePrefix <string>] [-Additive] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPRegistryValue [[-Name] <string>] -Key <string> [-ValueName <string[]>] [-Value <psobject>] [-Type <RegistryValueKind>] [-ValuePrefix <string>] [-Additive] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Set-GPRegistryValue of the GroupPolicy module of Microsoft. The values are written in the Registry.pol of the GPO, its computer configuration for HKLM\... and its user configuration for HKCU\..., and its version increases: the clients apply it.

One value: -ValueName, -Type and -Value. Several ones: as many names as values, of the type String or ExpandString. A list: -Value and -Type without -ValueName, each value named by its own text, or by -ValuePrefix and its number; the values the list had are replaced, and the clients delete those of the key first unless -Additive is given. -Disable: the clients delete the values of -ValueName, or all the values of the key without it.

What differs: a value of the type Binary may be given by its hexadecimal digits, a number as 0x1F.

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

### -Key

The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... .

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -ValueName

The value, or several ones; '' or (default) for the default value of the key.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | Yes |

### -Value

The data: a text, a number, bytes for Binary, an array of texts for MultiString, for a list or for several names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSObject` | No | Named | None | Yes |

### -Type

String, ExpandString, Binary, DWord, MultiString or QWord. Unknown and None are refused.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `RegistryValueKind` | No | Named | None | Yes |

### -ValuePrefix

The start of the names of the values of a list: Site gives Site1, Site2...

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Additive

The clients keep the values the key has, and add those of the list.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Disable

The clients delete the values: not the same as Remove-GPRegistryValue, after which the GPO says nothing of them.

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
Set-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' -ValueName EnableMulticast -Type DWord -Value 0
```

Turns off LLMNR.

### Example 2

```powershell
Set-GPRegistryValue -Name 'Browser' -Key 'HKCU\Software\Policies\Contoso\Sites' -ValuePrefix Site -Type String -Value 'https://a.contoso.com', 'https://b.contoso.com'
```

The list Site1, Site2.

### Example 3

```powershell
Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Contoso' | Set-GPRegistryValue -Name 'Laptops'
```

Copies the values of a key, set or deleted, to another GPO.

## Outputs

- `PSGPOGpo`

## Related

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [All the commands](../commands.md)
