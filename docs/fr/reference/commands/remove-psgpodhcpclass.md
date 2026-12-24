# Remove-PSGPODhcpClass

Deletes a user or vendor class of a DHCP server of Windows.

_L'aide de la commande, telle que `Get-Help Remove-PSGPODhcpClass -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPODhcpClass [-Class] <GPOToolsDhcpClass> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Define User Classes > Remove" of the DHCP console of Windows. A class the conditions of a policy name is refused: change the policy first. The deletion is asked to the add-ons of the domain, made on the server and written to the audit log.

## Paramètres

### -Class

The class (Get-PSGPODhcpClass).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpClass` | Oui | 1 | Aucune | Oui |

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
$server | Get-PSGPODhcpClass -Name 'IP Phones' | Remove-PSGPODhcpClass
```

## Voir aussi

- [Add-PSGPODhcpClass](add-psgpodhcpclass.md)
- [Toutes les commandes](../commands.md)
