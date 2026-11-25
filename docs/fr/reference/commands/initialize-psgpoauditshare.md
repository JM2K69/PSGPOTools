# Initialize-PSGPOAuditShare

Prepares the share of the central audit log: a folder per tier, the permissions of the roles.

_L'aide de la commande, telle que `Get-Help Initialize-PSGPOAuditShare -Full` la donne (en anglais)._

## Syntaxe

```powershell
Initialize-PSGPOAuditShare [-Path <string>] [-Server <string>] [-Credential <pscredential>] [-WhatIf] [-Confirm] [<CommonParameters>]
Initialize-PSGPOAuditShare -Directory <GPOToolsLdapDirectory> [-Path <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The audit log of a domain is central on a share of a file server (Audit.Path of the configuration of the domain), not in SYSVOL, which is copied to every domain controller. Initialize-PSGPOAuditShare makes its folders and adds their permissions to those already there (protected: nothing inherited from the share; the same entry is not doubled), from the roles of the configuration of the domain:

- Tier0: the approvers of the workflow (Workflow.Approvers) and Domain Admins;
- Tier1, Tier2: the groups of Audit.Tiers.Tier1 and Audit.Tiers.Tier2;
- Unassigned: a user of the domain in no tier (Domain Users);
- Archive: the archives of the old months (Invoke-PSGPOAuditRetention);
- the readers (Audit.Readers, the auditors) and Tier 0 read every folder;
- the readers of a tier (Audit.TierReaders.Tier1, Audit.TierReaders.Tier2: an auditor of a
tier, the account of a service that must not read Tier 0) read the folder of their tier
only, without writing;
- the accounts of a tier create their own file in the folder of their tier, append to it,
and read the files of their tier, not those of the other tiers; the files already there
are made append-only too;
- the purgers (Audit.Purgers, the group of a gMSA) read every folder, delete the files of
the old months and write the archives, without being administrators of the domain;
nobody else but the administrators deletes a file or changes its permissions;
- SYSTEM, Administrators and Domain Admins have full control.

Run it once by an account that can change the permissions of the share (an administrator of the file server), and again when the groups of the tiers change: the permissions of the new groups are added, the files kept; those of a group taken out of the configuration stay, to remove by hand. The share itself is made first (the scripts New-PSGPOShare.ps1 on Windows and New-PSGPOShare.sh on Samba of the documentation), with share permissions that let the accounts of the domain change files: the NTFS or NT permissions written here decide. The share can be the one of the audit log of OADUC: its permissions stay (Initialize-OADUCAuditShare adds its own the same way), and each retention archives its own files only. On Linux: smbclient's Python bindings (python3-samba) and a Kerberos ticket.

## Paramètres

### -Path

The share: \\server\share (//server/share on Linux too), or a folder in it. Audit.Path of the configuration of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory), already read: its configuration gives the groups.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsLdapDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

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
Initialize-PSGPOAuditShare -Path \\files\gpo-audit -WhatIf
```

### Exemple 2

```powershell
# Linux, Samba AD
kinit administrator@HARDENBOX.LABO
Initialize-PSGPOAuditShare -Path //dc.hardenbox.labo/gpo-audit -Server dc.hardenbox.labo
```

## Sorties

- `PSGPOTools.AuditShareFolder`

## Voir aussi

- [Show-AuditLogAvalonia](show-auditlogavalonia.md)
- [Get-PSGPOAuditLog](get-psgpoauditlog.md)
- [Toutes les commandes](../commands.md)
