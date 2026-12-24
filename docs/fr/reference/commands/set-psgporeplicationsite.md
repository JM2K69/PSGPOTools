# Set-PSGPOReplicationSite

Changes a site of the forest: its name, description, location, the caching of the universal groups.

_L'aide de la commande, telle que `Get-Help Set-PSGPOReplicationSite -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPOReplicationSite [-Identity] <Object> [-NewName <string>] [-Description <string>] [-Location <string>] [-UniversalGroupCaching <bool>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationSite [-Identity] <Object> -Directory <GPOToolsDirectory> [-NewName <string>] [-Description <string>] [-Location <string>] [-UniversalGroupCaching <bool>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the description and the location of the site, the caching of the membership of the universal groups (the option of its NTDS Site Settings: the domain controllers of the site that are no global catalogs keep the universal groups of the users that log on), its name (the site links, the subnets and the servers follow it).

The change is asked first to the add-ons, then written to the audit log (SetReplicationSite). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -Identity

The site: its name, its distinguished name, or one of Get-PSGPOReplicationSite, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -NewName

Its new name: letters, digits and hyphens, 63 at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Its description; empty to clear it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Location

Its location; empty to clear it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -UniversalGroupCaching

The caching of the membership of the universal groups, on or off.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the object changed, read again.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the forest from and write to: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to write with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
Set-PSGPOReplicationSite -Identity Lyon -Location FR/Lyon -UniversalGroupCaching $true
```

### Exemple 2

```powershell
Set-PSGPOReplicationSite -Identity Lyon -NewName Lyon-Part-Dieu
```

## Sorties

- `GPOToolsReplicationSite`

## Voir aussi

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [New-PSGPOReplicationSite](new-psgporeplicationsite.md)
- [Toutes les commandes](../commands.md)
