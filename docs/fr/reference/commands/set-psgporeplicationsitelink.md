# Set-PSGPOReplicationSiteLink

Changes a site link: its sites, cost, interval, schedule, change notification, name.

_L'aide de la commande, telle que `Get-Help Set-PSGPOReplicationSiteLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPOReplicationSiteLink [-Identity] <Object> [-NewName <string>] [-Site <string[]>] [-Cost <int>] [-ReplicationInterval <int>] [-ChangeNotification <bool>] [-Schedule <Object>] [-Description <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationSiteLink [-Identity] <Object> -Directory <GPOToolsDirectory> [-NewName <string>] [-Site <string[]>] [-Cost <int>] [-ReplicationInterval <int>] [-ChangeNotification <bool>] [-Schedule <Object>] [-Description <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the sites of the site link (two at least), its cost, its interval of replication, its schedule (UTC; $null: always), the notification of the changes, its description, its name (its bridges follow it).

The change is asked first to the add-ons, then written to the audit log (SetReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -Identity

The site link: its name, its distinguished name, or one of Get-PSGPOReplicationSiteLink, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -NewName

Its new name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Site

Its sites, two at least: those it has replaced.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Cost

Its cost, 1 to 32767.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -ReplicationInterval

How often its sites replicate, in minutes: 15 to 10080, by 15.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -ChangeNotification

The changes notified at once, on or off.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | Aucune | Non |

### -Schedule

When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink, changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }. $null: always.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -Description

Its description; empty to clear it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Set-PSGPOReplicationSiteLink -Identity DEFAULTIPSITELINK -Cost 50 -ReplicationInterval 15 -ChangeNotification $true
```

### Exemple 2

```powershell
$schedule = (Get-PSGPOReplicationSiteLink -Name Datacenter-Lyon).Schedule
$schedule.SetHour(0, 3, 0)   # Sunday 3:00 UTC: no replication
Set-PSGPOReplicationSiteLink -Identity Datacenter-Lyon -Schedule $schedule
```

## Sorties

- `GPOToolsReplicationSiteLink`

## Voir aussi

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [New-PSGPOReplicationSiteLink](new-psgporeplicationsitelink.md)
- [Toutes les commandes](../commands.md)
