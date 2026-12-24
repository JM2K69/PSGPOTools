# Get-PSGPOReplicationSite

The sites of the forest, as Active Directory Sites and Services shows them.

_L'aide de la commande, telle que `Get-Help Get-PSGPOReplicationSite -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOReplicationSite [[-Name] <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationSite [[-Name] <string[]>] -Directory <GPOToolsDirectory> [<CommonParameters>]
```

## Description

The sites of the forest read over LDAP from its configuration partition (CN=Sites), for Windows and Samba AD domains alike: for each one its description and location, its subnets, its servers, the site links it is in, and what its NTDS Site Settings say (the server that computes the connections between sites, the caching of the universal groups). By name.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Paramètres

### -Name

Only these sites, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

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
Get-PSGPOReplicationSite | Format-Table Name, Description, Subnets, Servers, SiteLinks
```

### Exemple 2

```powershell
Get-PSGPOReplicationSite -Name Lyon -Server dc.hardenbox.labo
```

## Sorties

- `GPOToolsReplicationSite`

## Voir aussi

- [Get-PSGPOReplicationSubnet](get-psgporeplicationsubnet.md)
- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [Toutes les commandes](../commands.md)
