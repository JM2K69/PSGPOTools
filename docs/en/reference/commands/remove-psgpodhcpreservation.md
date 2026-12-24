# Remove-PSGPODhcpReservation

Deletes a reservation of a scope: its address is given to any client again.

_The help of the command, as `Get-Help Remove-PSGPODhcpReservation -Full` gives it._

## Syntax

```powershell
Remove-PSGPODhcpReservation [-Reservation] <GPOToolsDhcpReservation> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The deletion is asked to the add-ons of the domain, then made on the server and written to the audit log. The client keeps its lease until it ends. ISC dhcpd: its host is deleted over OMAPI, a host of dhcpd.conf too until dhcpd starts again (the file is not written).

## Parameters

### -Reservation

The reservation (Get-PSGPODhcpReservation).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpReservation` | Yes | 1 | None | Yes |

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
$scope | Get-PSGPODhcpReservation 192.168.250.110 | Remove-PSGPODhcpReservation
```

## Related

- [Add-PSGPODhcpReservation](add-psgpodhcpreservation.md)
- [All the commands](../commands.md)
