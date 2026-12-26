# Get-GPStarterGPO

Gets a Starter GPO of the domain by its name or its GUID, or every Starter GPO.

_L'aide de la commande, telle que `Get-Help Get-GPStarterGPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPStarterGPO -Guid <guid> [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPStarterGPO [[-Name] <string>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPStarterGPO [-All] [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPStarterGPO of the GroupPolicy module of Microsoft: DisplayName, Id, Owner, CreationTime, ModificationTime, UserVersion, ComputerVersion, StarterGpoVersion, StarterGpoType, Author, Description. Give one to New-GPO through the pipeline to start a GPO from it.

A Starter GPO is a folder of SYSVOL with no object in the directory: its owner and its dates are those of this folder. A domain without Starter GPOs returns nothing with -All.

What differs: the object has no method.

## Paramètres

### -Guid

GUID of the Starter GPO, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Oui |

### -Name

Exact name of the Starter GPO, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -All

Every Starter GPO of the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-GPStarterGPO -All
```

### Exemple 2

```powershell
Get-GPStarterGPO -Name 'Base' | New-GPO -Name 'Servers - Base'
```

## Sorties

- `PSGPOStarterGpo`

## Voir aussi

- [Get-PSGPOStarterGpo](get-psgpostartergpo.md)
- [Toutes les commandes](../commands.md)
