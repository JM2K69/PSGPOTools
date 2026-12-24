# Get-PSGPOReplicationConnection

The replication connections of the domain controllers of the forest.

_L'aide de la commande, telle que `Get-Help Get-PSGPOReplicationConnection -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOReplicationConnection [[-Name] <string[]>] [-ReplicatingServer <string[]>] [-FromServer <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationConnection [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-ReplicatingServer <string[]>] [-FromServer <string[]>] [<CommonParameters>]
```

## Description

The connections of the domain controllers read over LDAP below their NTDS Settings: for each one the domain controller that replicates (Server) and the one it replicates from (FromServer), their sites, the transport between sites (none within a site), whether the Knowledge Consistency Checker (KCC) made it or it was made by hand, whether it is enabled, and its schedule (UTC). By site, then by server.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Paramètres

### -Name

Only these connections, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -ReplicatingServer

Only the connections of these domain controllers (those that replicate), by name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -FromServer

Only the connections from these domain controllers, by name (wildcards).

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
Get-PSGPOReplicationConnection | Format-Table Server, FromServer, FromSite, Transport, IsGenerated, Enabled
```

### Exemple 2

```powershell
Get-PSGPOReplicationConnection -ReplicatingServer DC02
```

## Sorties

- `GPOToolsReplicationConnection`

## Voir aussi

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [Toutes les commandes](../commands.md)
