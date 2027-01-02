# Remove-PSGPOForm

Removes the Forms.json of the domain: its forms are those of HMAD again.

_L'aide de la commande, telle que `Get-Help Remove-PSGPOForm -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPOForm [-Directory] <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes SYSVOL\<domain>\PSGPOTools\Forms.json on the domain controller of -Directory. The change is in the audit log (SaveForms). Export-PSGPOForm -Directory saves the file first.

## Paramètres

### -Directory

Directory of the domain (Get-PSGPODirectory).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | 1 | Aucune | Non |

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
Remove-PSGPOForm -Directory (Get-PSGPODirectory)
```

## Voir aussi

- [Import-PSGPOForm](import-psgpoform.md)
- [Toutes les commandes](../commands.md)
