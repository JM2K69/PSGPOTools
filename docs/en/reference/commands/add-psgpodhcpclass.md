# Add-PSGPODhcpClass

Adds a user or a vendor class to a DHCP server of Windows.

_The help of the command, as `Get-Help Add-PSGPODhcpClass -Full` gives it._

## Syntax

```powershell
Add-PSGPODhcpClass [-DhcpServer] <GPOToolsDhcpServer> -Name <string> -Type <string> -Data <string> [-Description <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPODhcpClass [-DhcpServer] <GPOToolsDhcpServer> -Name <string> -Type <string> -DataHex <string> [-Description <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Define User Classes > Add" of the DHCP console of Windows: its name, and what the clients of the class send (their option 77, or 60 for a vendor class), as text or in hexadecimal. The class is checked, asked to the add-ons of the domain, written to the server and to the audit log. Kea and ISC dhcpd have no classes of their own: their policies test what the clients send.

## Parameters

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | 1 | None | Yes |

### -Name

Its name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Type

User or Vendor.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Data

What the clients send, as text (ASCII): MSFT 5.0.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -DataHex

What the clients send, in hexadecimal: 4d-53-46-54.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Description

What it is for.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PassThru

Gives the class written.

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
$server | Add-PSGPODhcpClass -Name 'IP Phones' -Type Vendor -Data 'Cisco Systems, Inc. IP Phone'
```

## Outputs

- `GPOToolsDhcpClass`

## Related

- [Get-PSGPODhcpClass](get-psgpodhcpclass.md)
- [All the commands](../commands.md)
