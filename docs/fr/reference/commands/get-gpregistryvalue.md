# Get-GPRegistryValue

Gets the registry values a GPO sets or deletes (its administrative templates).

_L'aide de la commande, telle que `Get-Help Get-GPRegistryValue -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPRegistryValue -Guid <guid> -Key <string> [-ValueName <string>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPRegistryValue [[-Name] <string>] -Key <string> [-ValueName <string>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPRegistryValue of the GroupPolicy module of Microsoft, from the Registry.pol of the GPO: HKLM\... is its computer configuration, HKCU\... its user configuration. With -ValueName, this value. Without it, all the values of the key, then its subkeys that have something, or under which something has: they have no value, and one can go down with them. PolicyState is Set, or Delete for a value the GPO deletes from the clients.

What differs: the entry that deletes all the values of the key first, which a list writes, is given too, without a value name and with the state Delete.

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

The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... . HKLM or HKCU alone gives the first subkeys.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -ValueName

The value; '' or (default) for the default value of the key.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' -ValueName EnableMulticast
```

### Exemple 2

```powershell
Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies' | Get-GPRegistryValue -Name 'Workstations'
```

What the GPO has two levels under a key: the subkeys go through the pipeline.

## Sorties

- `PSGPOPolicyRegistrySetting`

## Voir aussi

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [Toutes les commandes](../commands.md)
