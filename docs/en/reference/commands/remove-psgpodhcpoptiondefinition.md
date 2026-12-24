# Remove-PSGPODhcpOptionDefinition

Deletes the definition of an option its administrator made, and its values.

_The help of the command, as `Get-Help Remove-PSGPODhcpOptionDefinition -Full` gives it._

## Syntax

```powershell
Remove-PSGPODhcpOptionDefinition [-Definition] <GPOToolsDhcpOptionDefinition> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Set Predefined Options > Delete" of the DHCP console of Windows: the values given to the option go with it, at every level. A standard option is not deleted. The deletion is asked to the add-ons of the domain, made on the server and written to the audit log.

## Parameters

### -Definition

The definition (Get-PSGPODhcpOptionDefinition -Custom).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpOptionDefinition` | Yes | 1 | None | Yes |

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
$server | Get-PSGPODhcpOptionDefinition -OptionId 252 | Remove-PSGPODhcpOptionDefinition
```

## Related

- [Add-PSGPODhcpOptionDefinition](add-psgpodhcpoptiondefinition.md)
- [All the commands](../commands.md)
