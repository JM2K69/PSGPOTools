# Remove-PSGPODhcpLease

Deletes a lease of a scope: the server may give its address to another client.

_L'aide de la commande, telle que `Get-Help Remove-PSGPODhcpLease -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPODhcpLease [-Lease] <GPOToolsDhcpLease> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The deletion is asked to the add-ons of the domain, then made on the server and written to the audit log. The client still uses the address until it asks the server again; a reservation stays (delete it with Remove-PSGPODhcpReservation). Kea: lease4-del (hook lease_cmds). ISC dhcpd: the lease freed over OMAPI.

## Paramètres

### -Lease

The lease (Get-PSGPODhcpLease).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpLease` | Oui | 1 | Aucune | Oui |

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
$scope | Get-PSGPODhcpLease -State Declined | Remove-PSGPODhcpLease
```

## Voir aussi

- [Get-PSGPODhcpLease](get-psgpodhcplease.md)
- [Toutes les commandes](../commands.md)
