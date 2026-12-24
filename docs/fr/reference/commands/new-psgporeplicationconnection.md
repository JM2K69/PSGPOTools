# New-PSGPOReplicationConnection

Creates a connection by hand: a domain controller replicates from another one.

_L'aide de la commande, telle que `Get-Help New-PSGPOReplicationConnection -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOReplicationConnection [-ReplicatingServer] <string> [-FromServer] <string> [-Name <string>] [-Enabled <bool>] [-Schedule <Object>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationConnection [-ReplicatingServer] <string> [-FromServer] <string> -Directory <GPOToolsDirectory> [-Name <string>] [-Enabled <bool>] [-Schedule <Object>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The connection is created in the NTDS Settings of the domain controller that replicates, from the NTDS Settings of the other one; by the transport IP when they are in different sites. The KCC leaves it as it is (made by hand). Enabled, replicating once per hour by default (UTC), named as the server it replicates from.

The change is asked first to the add-ons, then written to the audit log (NewReplicationConnection). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -ReplicatingServer

The domain controller that replicates.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -FromServer

The domain controller it replicates from.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

### -Name

The name of the connection; that of -FromServer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Enabled

Enabled (by default), or not.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | `True` | Non |

### -Schedule

When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink, changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }. Once per hour by default.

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
New-PSGPOReplicationConnection -ReplicatingServer DC02 -FromServer DC01 -Schedule 15
```

## Sorties

- `GPOToolsReplicationConnection`

## Voir aussi

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [Set-PSGPOReplicationConnection](set-psgporeplicationconnection.md)
- [Remove-PSGPOReplicationConnection](remove-psgporeplicationconnection.md)
- [Toutes les commandes](../commands.md)
