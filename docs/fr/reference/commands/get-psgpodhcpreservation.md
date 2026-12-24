# Get-PSGPODhcpReservation

The reservations of a scope: the addresses a DHCP server keeps for a client, by its MAC address.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpReservation -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpReservation [[-IPAddress] <string[]>] -Scope <GPOToolsDhcpScope> [<CommonParameters>]
```

## Description

The reservations read from the server, by their address: the MAC address of the client, the name and the description, the clients answered (Windows: DHCP, BOOTP or both). Kea: the reservations of its subnet (hw-address). ISC dhcpd: the hosts with a fixed address in the network of the scope, those of dhcpd.conf and those OMAPI added (dhcpd.leases).

## Paramètres

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | Nommé | Aucune | Oui |

### -IPAddress

Only these reservations, by their address; an error for each one the scope does not have.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope | Get-PSGPODhcpReservation
```

### Exemple 2

```powershell
$scope | Get-PSGPODhcpReservation 192.168.250.110
```

## Sorties

- `GPOToolsDhcpReservation`

## Voir aussi

- [Add-PSGPODhcpReservation](add-psgpodhcpreservation.md)
- [Toutes les commandes](../commands.md)
