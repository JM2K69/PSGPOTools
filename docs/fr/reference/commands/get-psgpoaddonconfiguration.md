# Get-PSGPOAddOnConfiguration

Gives the settings of an add-on for the domain: AddOns.<name> of the configuration of the domain.

_L'aide de la commande, telle que `Get-Help Get-PSGPOAddOnConfiguration -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOAddOnConfiguration [-Name] <string> [[-Directory] <GPOToolsDirectory>] [<CommonParameters>]
```

## Description

An add-on of HGPM keeps its settings for the domain in the configuration of the domain, in AddOns.<Name>: every console of the domain reads them, only an administrator of the domain writes them (Save-PSGPOAddOnConfiguration). HGPM keeps them as they are: the add-on checks its own.

Without -Directory, the configuration in use: the one of the last domain read (the console, Get-PSGPODirectory, or a command given -Directory). With -Directory, the configuration of its domain.

The result is a copy of the settings, a hashtable: empty when the domain has none.

## Paramètres

### -Name

The name of the add-on in the configuration: letters and digits (Contoso for HGPM.Contoso).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Directory

Directory of the domain (Get-PSGPODirectory), whose configuration is read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Non | 2 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPOAddOnConfiguration -Name Contoso
```

### Exemple 2

```powershell
# In a hook of the add-on, given the directory of the domain:
$Settings = Get-PSGPOAddOnConfiguration -Name Contoso -Directory $Directory
if ($Settings.Required) { throw 'Type the ticket of the change first.' }
```

## Sorties

- `System.Collections.Hashtable`

## Voir aussi

- [Toutes les commandes](../commands.md)
