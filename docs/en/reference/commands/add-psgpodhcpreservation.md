# Add-PSGPODhcpReservation

Adds a reservation to a scope: an address kept for a client, by its MAC address; or makes a lease a reservation.

_The help of the command, as `Get-Help Add-PSGPODhcpReservation -Full` gives it._

## Syntax

```powershell
Add-PSGPODhcpReservation [-Scope] <GPOToolsDhcpScope> -IPAddress <string> -ClientId <string> [-Name <string>] [-Description <string>] [-Type <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPODhcpReservation -Lease <GPOToolsDhcpLease> [-Name <string>] [-Description <string>] [-Type <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The reservation is checked (its address in the network of the scope, the MAC address), asked to the add-ons of the domain, added on the server and written to the audit log. From a lease (-Lease), its address and client are kept for it ("Add to Reservation" of the DHCP console of Windows). Windows: the reservation and the name of its client. Kea: a reservation of its subnet, the configuration written (config-write). ISC dhcpd: a host created over OMAPI, kept by dhcpd in dhcpd.leases.

## Parameters

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Yes | 1 | None | Yes |

### -IPAddress

The address kept.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -ClientId

The MAC address of the client: 00-15-5d-00-fa-10, 00:15:5d:00:fa:10 or 00155d00fa10.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Lease

A lease (Get-PSGPODhcpLease) made a reservation: its address and client.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpLease` | Yes | Named | None | Yes |

### -Name

The name of the reservation (of the client); the host name of the lease by default. ISC dhcpd: the name of its host, a word.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Its description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Type

The clients it answers: Dhcp (by default), Bootp or Both (Windows).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Dhcp` | No |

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
$scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.110 -ClientId 00-15-5d-00-fa-10 -Name printer-2nd-floor
```

### Example 2

```powershell
$scope | Get-PSGPODhcpLease | Where-Object HostName -EQ pc-042 | Add-PSGPODhcpReservation
```

## Outputs

- `GPOToolsDhcpReservation`

## Related

- [Set-PSGPODhcpReservation](set-psgpodhcpreservation.md)
- [Remove-PSGPODhcpReservation](remove-psgpodhcpreservation.md)
- [All the commands](../commands.md)
