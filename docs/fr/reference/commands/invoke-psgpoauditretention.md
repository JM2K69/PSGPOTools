# Invoke-PSGPOAuditRetention

Archives the months of the audit log older than its retention, then deletes their files.

_L'aide de la commande, telle que `Get-Help Invoke-PSGPOAuditRetention -Full` la donne (en anglais)._

## Syntaxe

```powershell
Invoke-PSGPOAuditRetention [-Path <string>] [-RetentionMonths <int>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Invoke-PSGPOAuditRetention -Directory <GPOToolsDirectory> [-Path <string>] [-RetentionMonths <int>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The audit log keeps Audit.RetentionMonths months (13 by default; 0 keeps everything): this month and the ones before it. The files of an older month, in every folder of the log (the tiers of the central log), go to a .zip of the folder Archive of the log, Archive\audit-<yyyy-MM>.zip, with their folder in it; once the archive holds them, they are deleted. A month already archived gets the files written since added to its archive. The archives are kept: delete them, or copy them away, as the policy of the company says.

The files OADUC, now part of HGPM, wrote are kept as many months and archived apart, as it did: Archive\audit-oaduc-<yyyy-MM>.zip. When its log is in another folder (Oaduc.AuditPath, else Audit.Path of the configuration OADUC left in the domain, else the folder of its data on this computer), its files are archived there.

Run it as an account that deletes files of the log: a member of Audit.Purgers (the group of a gMSA, which Initialize-PSGPOAuditShare gives the deletion of the files and the archives), or an administrator of the domain; the accounts of the tiers do not delete. By hand or planned: a scheduled task of the gMSA on Windows (no password stored), a systemd timer or cron with the keytab of a dedicated account on Linux. The folder Archive is read by Tier 0 and the readers. On Linux a share is reached with smbclient (Kerberos). The retention is written to the audit log itself (PurgeAuditLog).

## Paramètres

### -Path

The folder of the log, archived alone. By default Audit.Path of the configuration of the domain, else the folder Audit of the backups of the account, then the folder of the log of OADUC when it is another one.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -RetentionMonths

Months kept; Audit.RetentionMonths of the configuration by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `-1` | Non |

### -Directory

The domain (Get-PSGPODirectory), already read: its configuration gives the log and its retention.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from. Without -Directory nor -Server, the domain of the computer when there is one.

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
Invoke-PSGPOAuditRetention -WhatIf
```

### Exemple 2

```powershell
Invoke-PSGPOAuditRetention -Path \\files\gpo-audit -RetentionMonths 24
```

## Sorties

- `PSGPOTools.AuditRetention`

## Voir aussi

- [Get-PSGPOAuditLog](get-psgpoauditlog.md)
- [Toutes les commandes](../commands.md)
