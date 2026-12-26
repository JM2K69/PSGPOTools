# New-GPO

Creates a GPO, empty or from a Starter GPO.

_L'aide de la commande, telle que `Get-Help New-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-GPO [-Name] <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
New-GPO [-Name] <string> -StarterGpoGuid <guid> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
New-GPO [-Name] <string> -StarterGpoName <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as New-GPO of the GroupPolicy module of Microsoft. The GPO is not linked: New-GPLink does it.

A name another GPO of the domain has already, whatever its case, is an error and nothing is created. From a Starter GPO, the GPO takes its Administrative Templates; its comment is the one of -Comment.

What differs: with the approval workflow of HGPM, the GPO of an account that is not an approver waits for its approval, and applies to nobody until then.

## Paramètres

### -Name

Name of the GPO.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Comment

Comment of the GPO (its Description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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

### -StarterGpoGuid

GUID of the Starter GPO it starts from.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Oui |

### -StarterGpoName

Exact name of the Starter GPO it starts from.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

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
New-GPO -Name 'Workstations - Firewall' -Comment 'Firewall of the workstations'
```

### Exemple 2

```powershell
New-GPO -Name 'Kiosks' | New-GPLink -Target 'OU=Kiosks,DC=contoso,DC=com'
```

Creates a GPO and links it.

### Exemple 3

```powershell
New-GPO -Name 'Servers - Base' -StarterGpoName 'Base'
```

## Sorties

- `PSGPOGpo`

## Voir aussi

- [New-PSGPO](new-psgpo.md)
- [Toutes les commandes](../commands.md)
