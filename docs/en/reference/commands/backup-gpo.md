# Backup-GPO

Backs up a GPO, or every GPO of the domain, in the format of GPMC.

_The help of the command, as `Get-Help Backup-GPO -Full` gives it._

## Syntax

```powershell
Backup-GPO -Guid <guid> -Path <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Backup-GPO [[-Name] <string>] -Path <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Backup-GPO -Path <string> [-All] [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Backup-GPO of the GroupPolicy module of Microsoft. The backup is a folder {ID} of -Path, listed in its manifest.xml, with the files, the permissions, the status, the WMI filter link and the XML report of the GPO: GPMC, Import-GPO and Restore-GPO of Microsoft read it, as do those of HGPM. The links of the GPO are in its report only, as in the backups of GPMC.

Backup-PSGPO writes the backups of HGPM instead, which keep the history of each GPO.

What differs: the packages of the software installation are in the directory for a part, which is not backed up (a warning says so).

## Parameters

### -Guid

GUID of the GPO, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -All

Backs up every GPO of the domain. One that fails is an error, and the others are backed up.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Path

Folder of the backups, which exists.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Comment

Comment of the backup, 2047 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Domain

DNS name of the domain; the one of the computer by default.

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
Backup-GPO -Name 'Workstations' -Path C:\Backups -Comment 'Before the change of March'
```

### Example 2

```powershell
Backup-GPO -All -Path /srv/gpo-backups
```

## Outputs

- `PSGPOGpoBackup`

## Related

- [Backup-PSGPO](backup-psgpo.md)
- [All the commands](../commands.md)
