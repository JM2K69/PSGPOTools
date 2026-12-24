# Get-PSGPODhcpPolicy

Gets the policies of a DHCP server or of a scope.

_The help of the command, as `Get-Help Get-PSGPODhcpPolicy -Full` gives it._

## Syntax

```powershell
Get-PSGPODhcpPolicy [-DhcpServer] <GPOToolsDhcpServer> [-Name <string[]>] [<CommonParameters>]
Get-PSGPODhcpPolicy [-Scope] <GPOToolsDhcpScope> [-Name <string[]>] [<CommonParameters>]
```

## Description

As the Policies of the DHCP console of Windows show them: the clients the conditions of a policy choose (their vendor or user class, MAC address, client identifier, name, relay agent) get its options, and in a scope the addresses of its ranges. By their processing order. Kea: its client classes, as policies; ISC dhcpd: its classes of dhcpd.conf, read only.

## Parameters

### -DhcpServer

The policies of the server, for every scope (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | 1 | None | Yes |

### -Scope

The policies of a scope (Get-PSGPODhcpScope).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Yes | 1 | None | Yes |

### -Name

Only the policies of these names (wildcards accepted).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpPolicy
```

### Example 2

```powershell
$scope | Get-PSGPODhcpPolicy -Name Phones | Get-PSGPODhcpOption
```

## Outputs

- `GPOToolsDhcpPolicy`

## Related

- [New-PSGPODhcpPolicy](new-psgpodhcppolicy.md)
- [All the commands](../commands.md)
