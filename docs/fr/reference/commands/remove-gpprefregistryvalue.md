# Remove-GPPrefRegistryValue

Removes the Registry preference items of a GPO for a key or for one of its values.

_L'aide de la commande, telle que `Get-Help Remove-GPPrefRegistryValue -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-GPPrefRegistryValue [[-Server] <string>] -Guid <guid> -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPPrefRegistryValue [[-Name] <string>] [[-Server] <string>] -Context <string> -Key <string> [-ValueName <string>] [-Order <int>] [-Domain <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Remove-GPPrefRegistryValue of the GroupPolicy module of Microsoft: all the items of the value of -ValueName, or those of the key and of its values without it; those of its subkeys are kept. The GPO is given back only when an item was removed, so that the pipeline goes on with the GPOs that had one; the others are an error each, not terminating.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: an item of Get-GPPrefRegistryValue given by the pipeline is removed alone, not the others of its value; a subkey given so is refused.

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
| `String` | Non | Nommé | Aucune | Oui |

### -Order

The item of this place only, when it is given on the command line.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 7 | Aucune | Non |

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
Remove-GPPrefRegistryValue -Name 'Workstations' -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode
```

### Exemple 2

```powershell
Get-GPO -All | Remove-GPPrefRegistryValue -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode -ErrorAction SilentlyContinue |
    Set-GPPrefRegistryValue -Context Computer -Key 'HKLM\Software\Contoso' -ValueName Mode -Action Update -Type DWord -Value 1
```

Replaces the items of a value in all the GPOs that have one.

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [Toutes les commandes](../commands.md)
