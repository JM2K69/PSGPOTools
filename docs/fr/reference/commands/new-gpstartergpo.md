# New-GPStarterGPO

Creates an empty Starter GPO.

_L'aide de la commande, telle que `Get-Help New-GPStarterGPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-GPStarterGPO [-Name] <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as New-GPStarterGPO of the GroupPolicy module of Microsoft. The folder of the Starter GPOs is created in SYSVOL when the domain has none. New-PSGPOStarterGpo -FromGpo gives a Starter GPO the Administrative Templates of a GPO, which this command cannot.

A name another Starter GPO has already, whatever its case, is an error.

## Paramètres

### -Name

Name of the Starter GPO.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Comment

Comment of the Starter GPO (its Description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
New-GPStarterGPO -Name 'Base' -Comment 'What every GPO of the servers starts from'
```

### Exemple 2

```powershell
New-GPStarterGPO 'Kiosks' -Domain contoso.com
```

## Sorties

- `PSGPOStarterGpo`

## Voir aussi

- [New-PSGPOStarterGpo](new-psgpostartergpo.md)
- [Toutes les commandes](../commands.md)
