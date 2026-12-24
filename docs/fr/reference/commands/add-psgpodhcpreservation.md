# Add-PSGPODhcpReservation

Adds a reservation to a scope: an address kept for a client, by its MAC address; or makes a lease a reservation.

_L'aide de la commande, telle que `Get-Help Add-PSGPODhcpReservation -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-PSGPODhcpReservation [-Scope] <GPOToolsDhcpScope> -IPAddress <string> -ClientId <string> [-Name <string>] [-Description <string>] [-Type <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPODhcpReservation -Lease <GPOToolsDhcpLease> [-Name <string>] [-Description <string>] [-Type <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The reservation is checked (its address in the network of the scope, the MAC address), asked to the add-ons of the domain, added on the server and written to the audit log. From a lease (-Lease), its address and client are kept for it ("Add to Reservation" of the DHCP console of Windows). Windows: the reservation and the name of its client. Kea: a reservation of its subnet, the configuration written (config-write). ISC dhcpd: a host created over OMAPI, kept by dhcpd in dhcpd.leases.

## Paramètres

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | 1 | Aucune | Oui |

### -IPAddress

The address kept.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -ClientId

The MAC address of the client: 00-15-5d-00-fa-10, 00:15:5d:00:fa:10 or 00155d00fa10.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Lease

A lease (Get-PSGPODhcpLease) made a reservation: its address and client.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpLease` | Oui | Nommé | Aucune | Oui |

### -Name

The name of the reservation (of the client); the host name of the lease by default. ISC dhcpd: the name of its host, a word.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Its description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Type

The clients it answers: Dhcp (by default), Bootp or Both (Windows).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Dhcp` | Non |

### -WhatIf

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Confirm

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
$scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.110 -ClientId 00-15-5d-00-fa-10 -Name printer-2nd-floor
```

### Exemple 2

```powershell
$scope | Get-PSGPODhcpLease | Where-Object HostName -EQ pc-042 | Add-PSGPODhcpReservation
```

## Sorties

- `GPOToolsDhcpReservation`

## Voir aussi

- [Set-PSGPODhcpReservation](set-psgpodhcpreservation.md)
- [Remove-PSGPODhcpReservation](remove-psgpodhcpreservation.md)
- [Toutes les commandes](../commands.md)
