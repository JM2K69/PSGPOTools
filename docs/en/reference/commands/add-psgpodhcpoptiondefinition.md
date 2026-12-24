# Add-PSGPODhcpOptionDefinition

Defines an option on a DHCP server: its code, its name, the type of its values.

_The help of the command, as `Get-Help Add-PSGPODhcpOptionDefinition -Full` gives it._

## Syntax

```powershell
Add-PSGPODhcpOptionDefinition [-DhcpServer] <GPOToolsDhcpServer> -OptionId <int> -Name <string> -Type <string> [-Multiple] [-Description <string>] [-VendorClass <string>] [-RecordType <string[]>] [-DefaultValue <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Set Predefined Options > Add" of the DHCP console of Windows: once defined, the option is given a value as the standard ones (Set-PSGPODhcpOption). The definition is checked (a code from 1 to 254 not defined yet, a name, a type of the server), asked to the add-ons of the domain, written to the server and to the audit log. Windows: a standard option or one of a vendor class. Kea: an option-def of its space dhcp4, the configuration written (config-write). ISC dhcpd: its definitions are those of dhcpd.conf, changed in the file.

## Parameters

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | 1 | None | Yes |

### -OptionId

Its code, from 1 to 254: one the server does not define yet.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | Yes | Named | `0` | No |

### -Name

Its name. Kea: letters, digits, - and _ (wpad-url).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Type

The type of its values: UInt8, UInt16, UInt32, IPv4Address, String, Binary (Windows: also UInt64, Encapsulated, IPv6Address; Kea: also Int8, Int16, Int32, Boolean, Fqdn, IPv6Address, Record).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Multiple

It takes a list of values.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Description

What it is for.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -VendorClass

Windows: the vendor class it belongs to (Get-PSGPODhcpClass -Type Vendor).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -RecordType

Kea, a Record: the types of its fields (uint8, ipv4-address, string...).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -DefaultValue

Windows: its value when it is given without one.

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
$server | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name WPAD -Type String -Description 'Web Proxy Auto-Discovery'
```

### Example 2

```powershell
$kea | Add-PSGPODhcpOptionDefinition -OptionId 224 -Name site-servers -Type IPv4Address -Multiple
```

## Outputs

- `GPOToolsDhcpOptionDefinition`

## Related

- [Get-PSGPODhcpOptionDefinition](get-psgpodhcpoptiondefinition.md)
- [All the commands](../commands.md)
