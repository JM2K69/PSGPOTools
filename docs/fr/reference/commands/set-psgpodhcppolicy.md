# Set-PSGPODhcpPolicy

Changes a policy of a DHCP server or of a scope: its name, description, state, rank, conditions, ranges and lease duration.

_L'aide de la commande, telle que `Get-Help Set-PSGPODhcpPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPODhcpPolicy [-Policy] <GPOToolsDhcpPolicy> [-NewName <string>] [-Description <string>] [-Enabled <bool>] [-ProcessingOrder <int>] [-Condition <string>] [-VendorClass <string[]>] [-UserClass <string[]>] [-MacAddress <string[]>] [-ClientId <string[]>] [-Fqdn <string[]>] [-RelayAgent <string[]>] [-CircuitId <string[]>] [-RemoteId <string[]>] [-SubscriberId <string[]>] [-Range <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As the properties of a policy in the DHCP console of Windows. A condition given replaces the condition of its kind (-MacAddress EQ, 00-15-5d*); given without values (-Fqdn @()), it is taken out. -Range replaces its ranges. The change is checked, asked to the add-ons of the domain, written to the server and to the audit log.

## Paramètres

### -Policy

The policy (Get-PSGPODhcpPolicy).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpPolicy` | Oui | 1 | Aucune | Oui |

### -NewName

Its new name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Its new description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Enabled

Enabled ($true) or disabled ($false).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | Aucune | Non |

### -ProcessingOrder

Its new rank among the policies of its level.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Condition

How its conditions combine: AND, OR.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -VendorClass

The condition on the vendor class of the client.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -UserClass

The condition on the user class of the client.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -MacAddress

The condition on the MAC address of the client.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -ClientId

The condition on the client identifier.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Fqdn

The condition on the name of the client.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -RelayAgent

The condition on the relay agent information.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -CircuitId

The condition on its circuit identifier.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -RemoteId

The condition on its remote identifier.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -SubscriberId

The condition on its subscriber identifier.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Range

Its ranges, replaced; @() takes them out.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -LeaseDuration

How long its clients keep their address; 0 takes it out: its clients get that of the scope.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the policy written.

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
$scope | Get-PSGPODhcpPolicy -Name Phones | Set-PSGPODhcpPolicy -Enabled $false
```

### Exemple 2

```powershell
$server | Get-PSGPODhcpPolicy -Name 'Hyper-V' | Set-PSGPODhcpPolicy -MacAddress EQ, 00-15-5d*, 00-15-5e* -ProcessingOrder 1
```

## Sorties

- `GPOToolsDhcpPolicy`

## Voir aussi

- [Get-PSGPODhcpPolicy](get-psgpodhcppolicy.md)
- [Toutes les commandes](../commands.md)
