# Set-GPLink

Changes a link of a GPO: enabled or not, enforced or not, its link order.

_L'aide de la commande, telle que `Get-Help Set-GPLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-GPLink -Guid <guid> -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPLink [[-Name] <string>] -Target <string> [-LinkEnabled <PSGPOLinkState>] [-Enforced <PSGPOLinkState>] [-Order <int>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Set-GPLink of the GroupPolicy module of Microsoft. What is not given, or is Unspecified, does not change; the other links of the target move to make room for a new link order.

What differs: the links of the sites are read, not changed, by HGPM, and a GPO is linked in its own domain only.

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

Distinguished name of the domain or of the organizational unit the GPO is linked to.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -LinkEnabled

Yes or No: a disabled link does not apply the GPO.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSGPOLinkState` | Non | Nommé | `Unspecified` | Non |

### -Enforced

Yes or No: an enforced link applies below an organizational unit that blocks the inheritance too, and wins over the links below it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSGPOLinkState` | Non | Nommé | `Unspecified` | Non |

### -Order

New link order, from 1 (the highest precedence) to the number of links of the target; one more is the last one too, as Microsoft accepts it.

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
Set-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com' -LinkEnabled Yes
```

### Exemple 2

```powershell
(Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com').GpoLinks | Set-GPLink -Enforced No
```

No link of an organizational unit is enforced anymore.

## Sorties

- `PSGPOGpoLink`

## Voir aussi

- [Set-PSGPOLink](set-psgpolink.md)
- [Toutes les commandes](../commands.md)
