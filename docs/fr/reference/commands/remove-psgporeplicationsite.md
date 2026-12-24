# Remove-PSGPOReplicationSite

Deletes a site of the forest, as Active Directory Sites and Services does.

_L'aide de la commande, telle que `Get-Help Remove-PSGPOReplicationSite -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPOReplicationSite [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOReplicationSite [-Identity] <Object> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site is deleted with its NTDS Site Settings and its Servers container; it is taken out of its site links first, and its subnets are left in no site. A site with domain controllers is not deleted: move them to another site first (Move-PSGPOReplicationServer); nor the last site of the forest.

The change is asked first to the add-ons, then written to the audit log (RemoveReplicationSite). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition. -Confirm is asked by default.

## Paramètres

### -Identity

The site: its name, its distinguished name, or one of Get-PSGPOReplicationSite, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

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
Remove-PSGPOReplicationSite -Identity Lyon -Confirm:$false
```

## Voir aussi

- [New-PSGPOReplicationSite](new-psgporeplicationsite.md)
- [Move-PSGPOReplicationServer](move-psgporeplicationserver.md)
- [Toutes les commandes](../commands.md)
