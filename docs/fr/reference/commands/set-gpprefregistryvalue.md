# Set-GPPrefRegistryValue

Adds a Registry preference item to a GPO.

_L'aide de la commande, telle que `Get-Help Set-GPPrefRegistryValue -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-GPPrefRegistryValue -Guid <guid> -Context <string> -Key <string> -Action <string> [-ValueName <string>] [-Value <psobject>] [-Type <RegistryValueKind>] [-Order <int>] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPPrefRegistryValue [[-Name] <string>] -Context <string> -Key <string> -Action <string> [-ValueName <string>] [-Value <psobject>] [-Type <RegistryValueKind>] [-Order <int>] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Set-GPPrefRegistryValue of the GroupPolicy module of Microsoft. As with it, an item is always added, and the ones the GPO has are not changed: remove them first with Remove-GPPrefRegistryValue. For a value, -ValueName, -Type and -Value; for the key itself, none of them. The version of the GPO and its client-side extensions are updated.

What differs: -Type and -Value may be left out with -Action Delete.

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

### -Context

Computer or User: the configuration of the GPO. Each one may have keys of any hive.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Key

The registry key, of any hive: HKLM\..., HKCU\..., HKCR\..., HKU\..., HKCC\... or their long names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -ValueName

The value; '' or (default) for the default value of the key. Without it, the item is about the key.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Value

The data: a text, a number, an array of texts for MultiString, bytes for Binary.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSObject` | Non | Nommé | Aucune | Oui |

### -Type

String, ExpandString, Binary, DWord, MultiString or QWord. Unknown and None are refused.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `RegistryValueKind` | Non | Nommé | Aucune | Oui |

### -Action

Create, Replace, Update or Delete.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -Order

Place among the Registry items of the configuration, which apply in this order; the last one by default, or when it is beyond.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -Disable

The item is added disabled: the clients leave it out.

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
Set-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Action Update -Key 'HKLM\Software\Contoso' -ValueName Mode -Type DWord -Value 2
```

### Exemple 2

```powershell
Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' | Set-GPPrefRegistryValue -Name 'Laptops' -Context Computer -ErrorAction SilentlyContinue
```

Copies the items of a key to another GPO; its subkeys, which are not items, give an error each.

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [Toutes les commandes](../commands.md)
