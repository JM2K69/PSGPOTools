# Import-GPO

Replaces the settings of a GPO with those of a backup, of this domain or of another one.

_The help of the command, as `Get-Help Import-GPO -Full` gives it._

## Syntax

```powershell
Import-GPO -BackupId <string> -Path <string> [-TargetGuid <guid>] [-TargetName <string>] [-MigrationTable <string>] [-CreateIfNeeded] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Import-GPO -Path <string> [-BackupGpoName <string>] [-TargetGuid <guid>] [-TargetName <string>] [-MigrationTable <string>] [-CreateIfNeeded] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Import-GPO of the GroupPolicy module of Microsoft. It reads the backups of GPMC (Backup-GPO, of Microsoft or of HGPM) and those of HGPM (Backup-PSGPO).

The settings of the target are replaced, all of them. Its name, its links, its permissions, its status and its WMI filter do not change. A migration table names the accounts and the UNC paths of this domain; it is read by its byte order mark, so a table rewritten in UTF-8 that still declares utf-16 is read. As with Microsoft's command, the target is not backed up first: Import-PSGPO does it.

What differs: -BackupId also takes the name of the folder of a backup of HGPM.

## Parameters

### -BackupId

ID of the backup, the name of its folder, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -BackupGpoName

Exact name of the GPO when it was backed up; its newest backup is read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Path

Folder of the backups.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -TargetGuid

GUID of the GPO that receives the settings.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | No | Named | None | No |

### -TargetName

Exact name of the GPO that receives the settings. One of -TargetName and -TargetGuid is needed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -MigrationTable

Migration table (.migtable) for the accounts and the UNC paths the settings name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -CreateIfNeeded

Creates the target when it does not exist: with the name of -TargetName, else with the one of the backup (it gets a GUID of its own, never the one of -TargetGuid).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Domain

DNS name of the domain of the target; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -WhatIf

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Confirm

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Import-GPO -BackupGpoName 'Workstations' -Path C:\Backups -TargetName 'Workstations' -CreateIfNeeded
```

### Example 2

```powershell
Import-GPO -BackupId '{74781AA6-E994-4EF7-A5AC-EFB8AB9373CF}' -Path ./backups -TargetName 'Servers' -MigrationTable ./contoso.migtable
```

## Outputs

- `PSGPOGpo`

## Related

- [Import-PSGPO](import-psgpo.md)
- [All the commands](../commands.md)
