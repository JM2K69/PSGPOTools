# Rename-GPO

Gives a GPO another display name.

_L'aide de la commande, telle que `Get-Help Rename-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Rename-GPO -Guid <guid> -TargetName <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Rename-GPO [[-Name] <string>] -TargetName <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Rename-GPO of the GroupPolicy module of Microsoft. The GUID of the GPO does not change, so neither do its folder in SYSVOL, its links and its backups.

What differs: a name another GPO of the domain has already is refused.

## Paramètres

### -Guid

GUID of the GPO, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Oui |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -TargetName

Its new name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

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
Rename-GPO -Name 'Test' -TargetName 'Workstations - Test'
```

### Exemple 2

```powershell
Get-GPO -Name 'Test' | Rename-GPO -TargetName 'Workstations - Test'
```

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Set-PSGPO](set-psgpo.md)
- [Toutes les commandes](../commands.md)
