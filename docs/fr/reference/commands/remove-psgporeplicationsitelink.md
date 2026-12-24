# Remove-PSGPOReplicationSiteLink

Deletes a site link.

_L'aide de la commande, telle que `Get-Help Remove-PSGPOReplicationSiteLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPOReplicationSiteLink [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOReplicationSiteLink [-Identity] <Object> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site link is taken out of its bridges, then deleted: its sites no longer replicate through it (a site in no site link no longer replicates with the others).

The change is asked first to the add-ons, then written to the audit log (RemoveReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition. -Confirm is asked by default.

## Paramètres

### -Identity

The site link: its name, its distinguished name, or one of Get-PSGPOReplicationSiteLink, piped.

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
Remove-PSGPOReplicationSiteLink -Identity Paris-Lyon -Confirm:$false
```

## Voir aussi

- [New-PSGPOReplicationSiteLink](new-psgporeplicationsitelink.md)
- [Toutes les commandes](../commands.md)
