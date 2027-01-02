# Test-PSGPOForm

Says whether a Forms.json can be used, form by form.

_L'aide de la commande, telle que `Get-Help Test-PSGPOForm -Full` la donne (en anglais)._

## Syntaxe

```powershell
Test-PSGPOForm [-Path] <string> [-Directory <GPOToolsDirectory>] [<CommonParameters>]
```

## Description

Reads a Forms.json as HMAD does and gives one object by form of the file: its name, whether it is valid, and its first problem. A file that cannot be read at all gives one object, without a name.

-Directory checks the attributes added to the forms with the schema of its forest too.

The commands of the file are read, never run: Start-HMAD -FormPath tries them in the windows.

## Paramètres

### -Path

The file.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Directory

Directory of the domain (Get-PSGPODirectory) whose schema has the attributes.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Test-PSGPOForm -Path ./Forms.json
```

### Exemple 2

```powershell
Test-PSGPOForm -Path ./Forms.json -Directory (Get-PSGPODirectory) | Where-Object IsValid -EQ $false
```

## Sorties

- `PSGPOTools.FormTest`

## Voir aussi

- [Import-PSGPOForm](import-psgpoform.md)
- [Toutes les commandes](../commands.md)
