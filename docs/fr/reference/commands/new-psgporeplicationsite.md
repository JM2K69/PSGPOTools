# New-PSGPOReplicationSite

Creates a site of the forest, as Active Directory Sites and Services does.

_L'aide de la commande, telle que `Get-Help New-PSGPOReplicationSite -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOReplicationSite [-Name] <string> [[-SiteLink] <string[]>] [-Description <string>] [-Location <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationSite [-Name] <string> [[-SiteLink] <string[]>] -Directory <GPOToolsDirectory> [-Description <string>] [-Location <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site is created in CN=Sites of the configuration partition with its NTDS Site Settings and its Servers container, as the domain controllers expect them, and added to the site links given (a site in no site link does not replicate with the others). Its name is a label of the DNS: the domain controllers register their records under it.

The change is asked first to the add-ons, then written to the audit log (NewReplicationSite). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -Name

The name of the site: letters, digits and hyphens, 63 at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -SiteLink

The site links the site is added to, by name (DEFAULTIPSITELINK).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 2 | Aucune | Non |

### -Description

Its description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Location

Its location (FR/Lyon).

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
New-PSGPOReplicationSite -Name Lyon -SiteLink DEFAULTIPSITELINK -Description 'Lyon - office'
```

## Sorties

- `GPOToolsReplicationSite`

## Voir aussi

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Set-PSGPOReplicationSite](set-psgporeplicationsite.md)
- [Remove-PSGPOReplicationSite](remove-psgporeplicationsite.md)
- [New-PSGPOReplicationSubnet](new-psgporeplicationsubnet.md)
- [Toutes les commandes](../commands.md)
