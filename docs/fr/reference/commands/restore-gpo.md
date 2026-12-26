# Restore-GPO

Puts a GPO of the domain back as it was in a backup.

_L'aide de la commande, telle que `Get-Help Restore-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Restore-GPO -BackupId <string> -Path <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Restore-GPO -Guid <guid> -Path <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Restore-GPO [-Name] <string> -Path <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Restore-GPO -All -Path <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Restore-GPO of the GroupPolicy module of Microsoft. It restores the settings, the name, the status, the WMI filter link and the permissions of the GPO, from a backup of GPMC (Backup-GPO, of Microsoft or of HGPM) or of HGPM (Backup-PSGPO). The links of the GPO are not in a backup: they stay as they are.

A backup is restored in its own domain only, on the GPO it was made from, found by its GUID. A GPO deleted since is an error, as Microsoft documents it: Import-GPO -CreateIfNeeded makes a new one of its settings, and Restore-PSGPO creates it again from a backup of HGPM.

What differs: -BackupId also takes the name of the folder of a backup of HGPM; the owner is not restored; with the approval workflow of HGPM, which gives the permissions, they are not restored either. A warning says what is not restored.

## Paramètres

### -BackupId

ID of the backup, the name of its folder, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -Guid

GUID of the GPO: its newest backup is restored.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Non |

### -Name

Exact name of the GPO when it was backed up: its newest backup is restored.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -All

Restores the newest backup of every GPO of the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -Path

Folder of the backups.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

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
Restore-GPO -Name 'Workstations' -Path C:\Backups
```

### Exemple 2

```powershell
Restore-GPO -BackupId '{74781AA6-E994-4EF7-A5AC-EFB8AB9373CF}' -Path /srv/gpo-backups
```

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Restore-PSGPO](restore-psgpo.md)
- [Toutes les commandes](../commands.md)
