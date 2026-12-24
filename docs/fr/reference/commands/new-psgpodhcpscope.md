# New-PSGPODhcpScope

Creates a scope on a DHCP server: a network it gives addresses in.

_L'aide de la commande, telle que `Get-Help New-PSGPODhcpScope -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPODhcpScope [-ScopeId] <string> -DhcpServer <GPOToolsDhcpServer> -SubnetMask <string> -StartRange <string> -EndRange <string> [-Name <string>] [-Description <string>] [-Exclusion <string[]>] [-LeaseDuration <timespan>] [-Inactive] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODhcpScope [-ScopeId] <string> -DhcpServer <GPOToolsDhcpServer> -PrefixLength <int> -StartRange <string> -EndRange <string> [-Name <string>] [-Description <string>] [-Exclusion <string[]>] [-LeaseDuration <timespan>] [-Inactive] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The scope is checked first (its network and mask, its range within the network, its exclusions within its range), then asked to the add-ons of the domain, written to the server and to the audit log of the domain. Windows: the scope, its range, its exclusions and its lease duration (option 51), the scope deleted again when a part fails. Kea: a subnet (the next id), its pools (the range without the exclusions) and its valid-lifetime, the configuration tested, set and written (config-write). ISC dhcpd: its scopes are those of dhcpd.conf, changed in the file.

## Paramètres

### -DhcpServer

The DHCP server (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | Nommé | Aucune | Oui |

### -ScopeId

The network of the scope: 192.168.250.0.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -SubnetMask

Its mask: 255.255.255.0.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -PrefixLength

Its mask as a length (24), instead of -SubnetMask.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Oui | Nommé | `0` | Non |

### -StartRange

The first address it gives.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -EndRange

The last address it gives.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Name

Its name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Its description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Exclusion

The addresses of its range it does not give: "192.168.250.150-192.168.250.159", or one address.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -LeaseDuration

How long a client keeps its address: 8 days by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | `[timespan]::FromDays(8)` | Non |

### -Inactive

The scope created inactive, giving no address yet (Windows).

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
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | New-PSGPODhcpScope -ScopeId 192.168.250.0 -PrefixLength 24 -StartRange 192.168.250.100 -EndRange 192.168.250.200 -Name 'HGPM Tests' -Exclusion 192.168.250.150-192.168.250.159
```

## Sorties

- `GPOToolsDhcpScope`

## Voir aussi

- [Set-PSGPODhcpScope](set-psgpodhcpscope.md)
- [Remove-PSGPODhcpScope](remove-psgpodhcpscope.md)
- [Toutes les commandes](../commands.md)
