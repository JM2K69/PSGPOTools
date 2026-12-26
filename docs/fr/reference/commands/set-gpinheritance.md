# Set-GPInheritance

Blocks the inheritance of the GPOs on an organizational unit or on the domain, or no longer.

_L'aide de la commande, telle que `Get-Help Set-GPInheritance -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-GPInheritance [-Target] <string> -IsBlocked <PSGPOBlockInheritance> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Set-GPInheritance of the GroupPolicy module of Microsoft: the GPOs linked above do not apply below a target that blocks the inheritance, but for the enforced links.

The target is given back, as Get-GPInheritance shows it.

## Paramètres

### -Target

Distinguished name of the organizational unit or of the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -IsBlocked

Yes blocks the inheritance, No does not anymore.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSGPOBlockInheritance` | Oui | Nommé | Aucune | Non |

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
Set-GPInheritance -Target 'OU=Kiosks,DC=contoso,DC=com' -IsBlocked Yes
```

### Exemple 2

```powershell
Get-GPInheritance -Target 'OU=Kiosks,DC=contoso,DC=com' | Set-GPInheritance -IsBlocked No
```

## Sorties

- `PSGPOSom`

## Voir aussi

- [Set-PSGPOInheritance](set-psgpoinheritance.md)
- [Toutes les commandes](../commands.md)
