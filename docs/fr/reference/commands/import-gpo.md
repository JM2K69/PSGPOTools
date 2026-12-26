# Import-GPO

Replaces the settings of a GPO with those of a backup, of this domain or of another one.

_L'aide de la commande, telle que `Get-Help Import-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Import-GPO -BackupId <string> -Path <string> [-TargetGuid <guid>] [-TargetName <string>] [-MigrationTable <string>] [-CreateIfNeeded] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Import-GPO -Path <string> [-BackupGpoName <string>] [-TargetGuid <guid>] [-TargetName <string>] [-MigrationTable <string>] [-CreateIfNeeded] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Import-GPO of the GroupPolicy module of Microsoft. It reads the backups of GPMC (Backup-GPO, of Microsoft or of HGPM) and those of HGPM (Backup-PSGPO).

The settings of the target are replaced, all of them. Its name, its links, its permissions, its status and its WMI filter do not change. A migration table names the accounts and the UNC paths of this domain; it is read by its byte order mark, so a table rewritten in UTF-8 that still declares utf-16 is read. As with Microsoft's command, the target is not backed up first: Import-PSGPO does it.

What differs: -BackupId also takes the name of the folder of a backup of HGPM.

## Paramètres

### -BackupId

ID of the backup, the name of its folder, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -BackupGpoName

Exact name of the GPO when it was backed up; its newest backup is read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Path

Folder of the backups.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -TargetGuid

GUID of the GPO that receives the settings.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Non | Nommé | Aucune | Non |

### -TargetName

Exact name of the GPO that receives the settings. One of -TargetName and -TargetGuid is needed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -MigrationTable

Migration table (.migtable) for the accounts and the UNC paths the settings name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -CreateIfNeeded

Creates the target when it does not exist: with the name of -TargetName, else with the one of the backup (it gets a GUID of its own, never the one of -TargetGuid).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Domain

DNS name of the domain of the target; the one of the computer by default.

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
Import-GPO -BackupGpoName 'Workstations' -Path C:\Backups -TargetName 'Workstations' -CreateIfNeeded
```

### Exemple 2

```powershell
Import-GPO -BackupId '{74781AA6-E994-4EF7-A5AC-EFB8AB9373CF}' -Path ./backups -TargetName 'Servers' -MigrationTable ./contoso.migtable
```

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Import-PSGPO](import-psgpo.md)
- [Toutes les commandes](../commands.md)
