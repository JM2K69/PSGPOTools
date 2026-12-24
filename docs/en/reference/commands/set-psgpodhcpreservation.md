# Set-PSGPODhcpReservation

Changes a reservation of a scope: its address, MAC address, name, description or type.

_The help of the command, as `Get-Help Set-PSGPODhcpReservation -Full` gives it._

## Syntax

```powershell
Set-PSGPODhcpReservation [-Reservation] <GPOToolsDhcpReservation> [-IPAddress <string>] [-ClientId <string>] [-Name <string>] [-Description <string>] [-Type <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Only what is given changes. The reservation changed is checked, asked to the add-ons of the domain, written to the server and to the audit log (with what it was). Windows: a new address, MAC address or type deletes the reservation and adds it again, a new name or description changes its client. ISC dhcpd: its host is deleted and created again over OMAPI.

## Parameters

### -Reservation

The reservation (Get-PSGPODhcpReservation).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpReservation` | Yes | 1 | None | Yes |

### -IPAddress

Its new address.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ClientId

Its new MAC address.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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

### -Type

The clients it answers: Dhcp, Bootp or Both (Windows).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PassThru

Gives the reservation changed.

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
$scope | Get-PSGPODhcpReservation 192.168.250.110 | Set-PSGPODhcpReservation -ClientId 00-15-5d-00-fa-11
```

## Outputs

- `GPOToolsDhcpReservation`

## Related

- [Get-PSGPODhcpReservation](get-psgpodhcpreservation.md)
- [All the commands](../commands.md)
