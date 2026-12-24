# Remove-PSGPODhcpPolicy

Deletes a policy of a DHCP server or of a scope, with its options.

_L'aide de la commande, telle que `Get-Help Remove-PSGPODhcpPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPODhcpPolicy [-Policy] <GPOToolsDhcpPolicy> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Delete" on a policy in the DHCP console of Windows: its options go with it, its ranges are given to every client again, the ranks of the policies after it close up. The deletion is asked to the add-ons of the domain, made on the server and written to the audit log.

## Paramètres

### -Policy

The policy (Get-PSGPODhcpPolicy).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpPolicy` | Oui | 1 | Aucune | Oui |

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
$scope | Get-PSGPODhcpPolicy -Name Phones | Remove-PSGPODhcpPolicy
```

## Voir aussi

- [New-PSGPODhcpPolicy](new-psgpodhcppolicy.md)
- [Toutes les commandes](../commands.md)
