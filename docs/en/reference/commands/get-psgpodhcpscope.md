# Get-PSGPODhcpScope

The scopes of a DHCP server: the IPv4 networks it gives addresses in.

_The help of the command, as `Get-Help Get-PSGPODhcpScope -Full` gives it._

## Syntax

```powershell
Get-PSGPODhcpScope [[-ScopeId] <string[]>] -DhcpServer <GPOToolsDhcpServer> [<CommonParameters>]
```

## Description

The scopes read from the server, by their network: the network and its mask, the name and the description, the state (an inactive scope of Windows gives no address), the range of the addresses it gives and those it excludes, the lease duration. Kea: its subnets (the id of each one, SubnetId), the gaps between their pools as exclusions. ISC dhcpd: the subnets of dhcpd.conf and their ranges.

## Parameters

### -DhcpServer

The DHCP server (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | Named | None | Yes |

### -ScopeId

Only these scopes, by their network (192.168.250.0); an error for each one the server does not have.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 1 | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope
```

### Example 2

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope 192.168.250.0
```

### Example 3

```powershell
Get-PSGPODhcpServer | Get-PSGPODhcpScope | Format-Table Server, ScopeId, Name, StartRange, EndRange, State
```

## Outputs

- `GPOToolsDhcpScope`

## Related

- [New-PSGPODhcpScope](new-psgpodhcpscope.md)
- [Set-PSGPODhcpScope](set-psgpodhcpscope.md)
- [All the commands](../commands.md)
