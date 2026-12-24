# Get-PSGPODhcpOptionDefinition

Gets the definitions of the options a DHCP server knows: the standard ones and those of its administrator.

_The help of the command, as `Get-Help Get-PSGPODhcpOptionDefinition -Full` gives it._

## Syntax

```powershell
Get-PSGPODhcpOptionDefinition [-DhcpServer] <GPOToolsDhcpServer> [-OptionId <int[]>] [-VendorClass <string>] [-Custom] [<CommonParameters>]
```

## Description

As "Set Predefined Options" of the DHCP console of Windows shows them: the code, name and type of each option, whether it takes a list of values, its description. Windows: the definitions of the server, those of its vendor classes too (Microsoft Windows 2000 Options). Kea: its standard options and those of its option-def. ISC dhcpd: its standard options and those of dhcpd.conf (option ... code ...).

## Parameters

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | 1 | None | Yes |

### -OptionId

Only these codes.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32[]` | No | Named | None | No |

### -VendorClass

Only the options of this vendor class (Windows); an empty string: the standard options.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Custom

Only the options its administrator defined.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpOptionDefinition -OptionId 6, 15
```

### Example 2

```powershell
$server | Get-PSGPODhcpOptionDefinition -Custom
```

## Outputs

- `GPOToolsDhcpOptionDefinition`

## Related

- [Add-PSGPODhcpOptionDefinition](add-psgpodhcpoptiondefinition.md)
- [All the commands](../commands.md)
