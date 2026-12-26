# Backup-GPO

Backs up a GPO, or every GPO of the domain, in the format of GPMC.

_L'aide de la commande, telle que `Get-Help Backup-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Backup-GPO -Guid <guid> -Path <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Backup-GPO [[-Name] <string>] -Path <string> [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Backup-GPO -Path <string> [-All] [-Comment <string>] [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Backup-GPO of the GroupPolicy module of Microsoft. The backup is a folder {ID} of -Path, listed in its manifest.xml, with the files, the permissions, the status, the WMI filter link and the XML report of the GPO: GPMC, Import-GPO and Restore-GPO of Microsoft read it, as do those of HGPM. The links of the GPO are in its report only, as in the backups of GPMC.

Backup-PSGPO writes the backups of HGPM instead, which keep the history of each GPO.

What differs: the packages of the software installation are in the directory for a part, which is not backed up (a warning says so).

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

### -All

Backs up every GPO of the domain. One that fails is an error, and the others are backed up.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Path

Folder of the backups, which exists.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Comment

Comment of the backup, 2047 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Backup-GPO -Name 'Workstations' -Path C:\Backups -Comment 'Before the change of March'
```

### Exemple 2

```powershell
Backup-GPO -All -Path /srv/gpo-backups
```

## Sorties

- `PSGPOGpoBackup`

## Voir aussi

- [Backup-PSGPO](backup-psgpo.md)
- [Toutes les commandes](../commands.md)
