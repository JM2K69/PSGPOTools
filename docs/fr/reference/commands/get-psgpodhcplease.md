# Get-PSGPODhcpLease

The leases of a scope: the addresses a DHCP server gave, to which client, until when.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpLease -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpLease [-Scope] <GPOToolsDhcpScope> [-State <string[]>] [<CommonParameters>]
```

## Description

The leases read from the server, by their address: the MAC address and the host name of the client, the state (Active, Expired, Declined: a client found the address in use), when it ends; and the reservations no client holds yet (Reserved), as the DHCP console of Windows lists them. Kea: with its hook lease_cmds. ISC dhcpd: dhcpd.leases, the last record of an address.

## Paramètres

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | 1 | Aucune | Oui |

### -State

Only the leases in these states: Active, Expired, Declined, Reserved.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope | Get-PSGPODhcpLease -State Active
```

## Sorties

- `GPOToolsDhcpLease`

## Voir aussi

- [Remove-PSGPODhcpLease](remove-psgpodhcplease.md)
- [Add-PSGPODhcpReservation](add-psgpodhcpreservation.md)
- [Toutes les commandes](../commands.md)
