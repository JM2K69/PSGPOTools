# New-GPLink

Links a GPO to the domain or to an organizational unit.

_L'aide de la commande, telle que `Get-Help New-GPLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-GPLink -Guid <guid> -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
New-GPLink [[-Name] <string>] -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as New-GPLink of the GroupPolicy module of Microsoft: the link is enabled and not enforced unless said otherwise, and gets the last link order, the lowest precedence, without -Order. A GPO already linked there is an error, and its link is not changed: Set-GPLink does it.

What differs: a GPO is linked in its own domain only, and never to a site. HGPM reads the links of the sites, the console of Microsoft (GPMC) changes them.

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

### -Target

Distinguished name of the domain or of the organizational unit to link the GPO to.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -LinkEnabled

Yes (by default) or No: a disabled link does not apply the GPO.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSGPOLinkState` | Non | Nommé | `Unspecified` | Non |

### -Enforced

Yes or No (by default): an enforced link applies below an organizational unit that blocks the inheritance too, and wins over the links below it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSGPOLinkState` | Non | Nommé | `Unspecified` | Non |

### -Order

Link order, from 1 (the highest precedence) to the number of links of the target plus one.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Domain

DNS name of the domain of the GPO; the one of the computer by default.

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
New-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com'
```

### Exemple 2

```powershell
New-GPO -Name 'Servers - Audit' | New-GPLink -Target 'OU=Servers,DC=contoso,DC=com' -LinkEnabled No -Order 1
```

Creates a GPO, and links it with the highest precedence, its link disabled until it is ready.

## Sorties

- `PSGPOGpoLink`

## Voir aussi

- [New-PSGPOLink](new-psgpolink.md)
- [Toutes les commandes](../commands.md)
