# New-PSGPOReplicationSiteLink

Creates a site link between sites, as Active Directory Sites and Services does.

_L'aide de la commande, telle que `Get-Help New-PSGPOReplicationSiteLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOReplicationSiteLink [-Name] <string> [-Site] <string[]> [-Transport <string>] [-Cost <int>] [-ReplicationInterval <int>] [-ChangeNotification] [-Schedule <Object>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationSiteLink [-Name] <string> [-Site] <string[]> -Directory <GPOToolsDirectory> [-Transport <string>] [-Cost <int>] [-ReplicationInterval <int>] [-ChangeNotification] [-Schedule <Object>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site link is created in its inter-site transport (IP by default): the domain controllers of its sites replicate through it, at its cost (the lowest path wins), every interval (15 to 10080 minutes, by 15), when its schedule (UTC) lets them; with -ChangeNotification as soon as a change is made, as within a site.

The change is asked first to the add-ons, then written to the audit log (NewReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -Name

The name of the site link.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Site

Its sites, two at least, by name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Oui | 2 | Aucune | Non |

### -Transport

Its inter-site transport: IP (by default) or SMTP.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `IP` | Non |

### -Cost

Its cost, 1 to 32767: 100 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `100` | Non |

### -ReplicationInterval

How often its sites replicate, in minutes: 15 to 10080, by 15; 180 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `180` | Non |

### -ChangeNotification

The changes notified at once, as within a site (option USE_NOTIFY).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Schedule

When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink, changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }. Always by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -Description

Its description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
New-PSGPOReplicationSiteLink -Name Paris-Lyon -Site Paris, Lyon -Cost 200 -ReplicationInterval 60
```

### Exemple 2

```powershell
# Not during the working hours (UTC), Monday to Friday
New-PSGPOReplicationSiteLink -Name Paris-Lyon -Site Paris, Lyon -Schedule @{ hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }
```

## Sorties

- `GPOToolsReplicationSiteLink`

## Voir aussi

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Set-PSGPOReplicationSiteLink](set-psgporeplicationsitelink.md)
- [Remove-PSGPOReplicationSiteLink](remove-psgporeplicationsitelink.md)
- [New-PSGPOReplicationSiteLinkBridge](new-psgporeplicationsitelinkbridge.md)
- [Toutes les commandes](../commands.md)
