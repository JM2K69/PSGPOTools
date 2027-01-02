# Export-PSGPOForm

Writes a Forms.json to change: the forms of HMAD as they are, or those of the domain.

_L'aide de la commande, telle que `Get-Help Export-PSGPOForm -Full` la donne (en anglais)._

## Syntaxe

```powershell
Export-PSGPOForm [-Path] <string> -Name <string[]> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]
Export-PSGPOForm [-Path] <string> -Directory <GPOToolsDirectory> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

With -Name, a file to start from: each form with every field it has, its label in each language of the interface, visible, not read only and not required. Change what you want and remove the rest: a field that is not in the file stays as HMAD makes it.

With -Directory, the Forms.json the domain has now, as it is.

Test-PSGPOForm checks the file, Start-HMAD -FormPath tries it, Import-PSGPOForm gives it to the domain.

## Paramètres

### -Path

The file to write.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Name

The names of the forms; * and ? make a pattern (Get-PSGPOForm gives them).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Oui | Nommé | Aucune | Non |

### -Directory

Directory of the domain (Get-PSGPODirectory) whose Forms.json is saved.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Force

Replaces a file that exists.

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
Export-PSGPOForm -Name NewUser, UserProperties -Path ./Forms.json
```

### Exemple 2

```powershell
Export-PSGPOForm -Directory (Get-PSGPODirectory) -Path ./Forms.json -Force
```

Saves the forms of the domain, before another file replaces them.

## Sorties

- `System.IO.FileInfo`

## Voir aussi

- [Import-PSGPOForm](import-psgpoform.md)
- [Toutes les commandes](../commands.md)
