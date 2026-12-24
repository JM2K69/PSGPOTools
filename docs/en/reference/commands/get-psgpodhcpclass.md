# Get-PSGPODhcpClass

Gets the user and vendor classes of a DHCP server of Windows.

_The help of the command, as `Get-Help Get-PSGPODhcpClass -Full` gives it._

## Syntax

```powershell
Get-PSGPODhcpClass [-DhcpServer] <GPOToolsDhcpServer> [-Name <string[]>] [-Type <string>] [<CommonParameters>]
```

## Description

As "Define User Classes" and "Define Vendor Classes" of the DHCP console of Windows: a class names what a client sends as its user class (option 77) or its vendor class (option 60); the conditions of the policies and the options of a vendor class name them. Its data as text when it is text, and in hexadecimal. Kea and ISC dhcpd have none: their policies test what the clients send.

## Parameters

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | 1 | None | Yes |

### -Name

Only the classes of these names (wildcards accepted).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Type

Only the User or the Vendor classes.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpClass -Type Vendor
```

## Outputs

- `GPOToolsDhcpClass`

## Related

- [Add-PSGPODhcpClass](add-psgpodhcpclass.md)
- [All the commands](../commands.md)
