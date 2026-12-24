# Get-PSGPOReplicationSiteLink

The site links of the forest, as Active Directory Sites and Services shows them.

_L'aide de la commande, telle que `Get-Help Get-PSGPOReplicationSiteLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOReplicationSiteLink [[-Name] <string[]>] [-Site <string[]>] [-Transport <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationSiteLink [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-Site <string[]>] [-Transport <string>] [<CommonParameters>]
```

## Description

The site links of the forest read over LDAP from the inter-site transports of its configuration partition: the sites each one joins, its cost, how often it replicates (minutes), when (its schedule, in UTC; none: always) and whether the change notification is on. By transport, then by name.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Paramètres

### -Name

Only these site links, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -Site

Only the site links of these sites, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Transport

Only the site links of this transport: IP or SMTP.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the forest from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the forest with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPOReplicationSiteLink | Format-Table Name, Sites, Cost, ReplicationInterval, Schedule
```

### Exemple 2

```powershell
Get-PSGPOReplicationSiteLink -Site Lyon
```

## Sorties

- `GPOToolsReplicationSiteLink`

## Voir aussi

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Get-PSGPOReplicationSiteLinkBridge](get-psgporeplicationsitelinkbridge.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [Toutes les commandes](../commands.md)
