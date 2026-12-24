# Get-PSGPOReplicationServer

The servers of the sites of the forest: the domain controllers and their NTDS Settings.

_L'aide de la commande, telle que `Get-Help Get-PSGPOReplicationServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOReplicationServer [[-Name] <string[]>] [-Site <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationServer [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-Site <string[]>] [<CommonParameters>]
```

## Description

The servers of the sites of the forest read over LDAP from the CN=Servers container of each site: their DNS name, their computer object, whether they are domain controllers (their NTDS Settings), global catalogs or read-only, and the transports they are preferred bridgehead servers for. By site, then by name.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Paramètres

### -Name

Only these servers, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -Site

Only the servers of these sites, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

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
Get-PSGPOReplicationServer | Format-Table Name, Site, DnsHostName, IsGlobalCatalog, IsReadOnly
```

## Sorties

- `GPOToolsReplicationServer`

## Voir aussi

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [Toutes les commandes](../commands.md)
