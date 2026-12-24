# Set-PSGPODhcpScope

Changes a scope of a DHCP server: its name, description, state, range, exclusions or lease duration.

_L'aide de la commande, telle que `Get-Help Set-PSGPODhcpScope -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPODhcpScope [-Scope] <GPOToolsDhcpScope> [-Name <string>] [-Description <string>] [-State <string>] [-StartRange <string>] [-EndRange <string>] [-Exclusion <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Only what is given changes. The scope changed is checked first, asked to the add-ons of the domain, written to the server and to the audit log (what changed). Its network and mask do not change: a new scope is created instead. Kea: the subnet keeps its id, its pools are written again from the range and the exclusions; a scope of Kea is always active.

## Paramètres

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | 1 | Aucune | Oui |

### -Name

Its new name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Its new description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -State

Active, or Inactive: it gives no address (Windows).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -StartRange

The first address it gives.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -EndRange

The last address it gives.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Exclusion

The addresses of its range it does not give, all of them ("192.168.250.150-192.168.250.159", or one address); an empty list removes them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -LeaseDuration

How long a client keeps its address.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the scope changed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -LeaseDuration 1.00:00:00 -Exclusion 192.168.250.150-192.168.250.159, 192.168.250.199
```

### Exemple 2

```powershell
$scope | Set-PSGPODhcpScope -State Inactive -WhatIf
```

## Sorties

- `GPOToolsDhcpScope`

## Voir aussi

- [Get-PSGPODhcpScope](get-psgpodhcpscope.md)
- [Toutes les commandes](../commands.md)
