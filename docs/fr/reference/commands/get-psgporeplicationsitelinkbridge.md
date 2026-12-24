# Get-PSGPOReplicationSiteLinkBridge

The site link bridges of the forest, as Active Directory Sites and Services shows them.

_L'aide de la commande, telle que `Get-Help Get-PSGPOReplicationSiteLinkBridge -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOReplicationSiteLinkBridge [[-Name] <string[]>] [-Transport <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationSiteLinkBridge [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-Transport <string>] [<CommonParameters>]
```

## Description

The site link bridges of the forest read over LDAP from the inter-site transports of its configuration partition: the site links of a transport whose costs add up. They matter when the transport does not bridge all its site links (Get-PSGPOReplicationTransport).

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Paramètres

### -Name

Only these bridges, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -Transport

Only the bridges of this transport: IP or SMTP.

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
Get-PSGPOReplicationSiteLinkBridge | Format-Table Name, Transport, SiteLinks
```

## Sorties

- `GPOToolsReplicationSiteLinkBridge`

## Voir aussi

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Get-PSGPOReplicationTransport](get-psgporeplicationtransport.md)
- [Toutes les commandes](../commands.md)
