# Remove-GPRegistryValue

Removes registry values from a GPO, which then says nothing of them.

_L'aide de la commande, telle que `Get-Help Remove-GPRegistryValue -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-GPRegistryValue [-Guid] <guid> [-Key] <string> [[-ValueName] <string>] [[-Domain] <string>] [[-Server] <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPRegistryValue [[-Name] <string>] [-Key] <string> [[-ValueName] <string>] [[-Domain] <string>] [[-Server] <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Remove-GPRegistryValue of the GroupPolicy module of Microsoft: the value of -ValueName, set or deleted by the GPO, or all the values of the key without it. A key under which subkeys are configured is an error, and nothing is removed, as with Microsoft's command.

The clients put back what they had before; Set-GPRegistryValue -Disable makes them delete the value instead.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: a subkey given by the pipeline of Get-GPRegistryValue is refused: it is only a way to go down.

## Paramètres

### -Guid

GUID of the GPO, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | 1 | Aucune | Oui |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -Key

The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... .

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Oui |

### -ValueName

The value; '' or (default) for the default value of the key. All the values of the key without it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 3 | Aucune | Oui |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 4 | Aucune | Oui |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 5 | Aucune | Non |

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
Remove-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Contoso' -ValueName Mode
```

### Exemple 2

```powershell
Get-GPO -All | Remove-GPRegistryValue -Key 'HKCU\Software\Policies\Contoso' -ErrorAction SilentlyContinue -WhatIf
```

Says from which GPOs the values of a key would be removed.

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [Toutes les commandes](../commands.md)
