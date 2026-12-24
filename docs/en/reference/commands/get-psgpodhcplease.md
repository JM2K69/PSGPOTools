# Get-PSGPODhcpLease

The leases of a scope: the addresses a DHCP server gave, to which client, until when.

_The help of the command, as `Get-Help Get-PSGPODhcpLease -Full` gives it._

## Syntax

```powershell
Get-PSGPODhcpLease [-Scope] <GPOToolsDhcpScope> [-State <string[]>] [<CommonParameters>]
```

## Description

The leases read from the server, by their address: the MAC address and the host name of the client, the state (Active, Expired, Declined: a client found the address in use), when it ends; and the reservations no client holds yet (Reserved), as the DHCP console of Windows lists them. Kea: with its hook lease_cmds. ISC dhcpd: dhcpd.leases, the last record of an address.

## Parameters

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Yes | 1 | None | Yes |

### -State

Only the leases in these states: Active, Expired, Declined, Reserved.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope | Get-PSGPODhcpLease -State Active
```

## Outputs

- `GPOToolsDhcpLease`

## Related

- [Remove-PSGPODhcpLease](remove-psgpodhcplease.md)
- [Add-PSGPODhcpReservation](add-psgpodhcpreservation.md)
- [All the commands](../commands.md)
