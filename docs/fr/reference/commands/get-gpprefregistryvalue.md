# Get-GPPrefRegistryValue

Gets the Registry preference items of a GPO for a key or for one of its values.

_L'aide de la commande, telle que `Get-Help Get-GPPrefRegistryValue -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPPrefRegistryValue -Guid <guid> -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPPrefRegistryValue [[-Name] <string>] -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPPrefRegistryValue of the GroupPolicy module of Microsoft. With -ValueName, the items of this value: there may be several ones. Without it, the items of the key and of its values, then its subkeys that have items, or under which some have.

Order is the place of the item among all the Registry items of the configuration, those of the collections too; DisabledByAncestor says that its collection is disabled.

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

The value; '' or (default) for the default value of the key.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Order

The item of this place only.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to read; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode
```

### Exemple 2

```powershell
Get-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software'
```

The items of the key, and the subkeys to look into.

## Sorties

- `PSGPOPreferenceRegistrySetting`

## Voir aussi

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [Toutes les commandes](../commands.md)
