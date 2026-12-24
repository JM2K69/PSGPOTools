# Set-PSGPODhcpOptionDefinition

Changes the definition of an option: its name, its description, its default value.

_The help of the command, as `Get-Help Set-PSGPODhcpOptionDefinition -Full` gives it._

## Syntax

```powershell
Set-PSGPODhcpOptionDefinition [-Definition] <GPOToolsDhcpOptionDefinition> [-Name <string>] [-Description <string>] [-DefaultValue <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Set Predefined Options > Edit" of the DHCP console of Windows. The code, the type and the vendor class stay: to change them, delete the definition and define it again. A standard option keeps its name; on Kea and ISC dhcpd it does not change at all. The change is asked to the add-ons of the domain, written to the server and to the audit log.

## Parameters

### -Definition

The definition (Get-PSGPODhcpOptionDefinition).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpOptionDefinition` | Yes | 1 | None | Yes |

### -Name

Its new name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Its new description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DefaultValue

Windows: its new default value.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -PassThru

Gives the definition written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
$server | Get-PSGPODhcpOptionDefinition -OptionId 252 | Set-PSGPODhcpOptionDefinition -Description 'Proxy of the sites'
```

## Outputs

- `GPOToolsDhcpOptionDefinition`

## Related

- [Get-PSGPODhcpOptionDefinition](get-psgpodhcpoptiondefinition.md)
- [All the commands](../commands.md)
