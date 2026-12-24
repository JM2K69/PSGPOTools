# Remove-PSGPODhcpOption

Deletes an option of a DHCP server, of a scope or of a reservation: the clients get it from the level above.

_L'aide de la commande, telle que `Get-Help Remove-PSGPODhcpOption -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPODhcpOption [-Option] <GPOToolsDhcpOption> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The deletion is asked to the add-ons of the domain, then made on the server and written to the audit log. ISC dhcpd: its options are those of dhcpd.conf, changed in the file.

## Paramètres

### -Option

The option (Get-PSGPODhcpOption).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpOption` | Oui | 1 | Aucune | Oui |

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
$scope | Get-PSGPODhcpOption -OptionId 15 | Remove-PSGPODhcpOption
```

## Voir aussi

- [Set-PSGPODhcpOption](set-psgpodhcpoption.md)
- [Toutes les commandes](../commands.md)
