# Set-GPRegistryValue

Sets registry values in a GPO, or makes it delete them from the clients.

_L'aide de la commande, telle que `Get-Help Set-GPRegistryValue -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-GPRegistryValue -Guid <guid> -Key <string> [-ValueName <string[]>] [-Value <psobject>] [-Type <RegistryValueKind>] [-ValuePrefix <string>] [-Additive] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPRegistryValue [[-Name] <string>] -Key <string> [-ValueName <string[]>] [-Value <psobject>] [-Type <RegistryValueKind>] [-ValuePrefix <string>] [-Additive] [-Disable] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Set-GPRegistryValue of the GroupPolicy module of Microsoft. The values are written in the Registry.pol of the GPO, its computer configuration for HKLM\... and its user configuration for HKCU\..., and its version increases: the clients apply it.

One value: -ValueName, -Type and -Value. Several ones: as many names as values, of the type String or ExpandString. A list: -Value and -Type without -ValueName, each value named by its own text, or by -ValuePrefix and its number; the values the list had are replaced, and the clients delete those of the key first unless -Additive is given. -Disable: the clients delete the values of -ValueName, or all the values of the key without it.

What differs: a value of the type Binary may be given by its hexadecimal digits, a number as 0x1F.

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

### -Key

The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... .

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -ValueName

The value, or several ones; '' or (default) for the default value of the key.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Oui |

### -Value

The data: a text, a number, bytes for Binary, an array of texts for MultiString, for a list or for several names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSObject` | Non | Nommé | Aucune | Oui |

### -Type

String, ExpandString, Binary, DWord, MultiString or QWord. Unknown and None are refused.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `RegistryValueKind` | Non | Nommé | Aucune | Oui |

### -ValuePrefix

The start of the names of the values of a list: Site gives Site1, Site2...

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Additive

The clients keep the values the key has, and add those of the list.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Disable

The clients delete the values: not the same as Remove-GPRegistryValue, after which the GPO says nothing of them.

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
Set-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' -ValueName EnableMulticast -Type DWord -Value 0
```

Turns off LLMNR.

### Exemple 2

```powershell
Set-GPRegistryValue -Name 'Browser' -Key 'HKCU\Software\Policies\Contoso\Sites' -ValuePrefix Site -Type String -Value 'https://a.contoso.com', 'https://b.contoso.com'
```

The list Site1, Site2.

### Exemple 3

```powershell
Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Contoso' | Set-GPRegistryValue -Name 'Laptops'
```

Copies the values of a key, set or deleted, to another GPO.

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [Toutes les commandes](../commands.md)
