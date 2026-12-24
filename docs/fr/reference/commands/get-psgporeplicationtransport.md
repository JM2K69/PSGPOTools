# Get-PSGPOReplicationTransport

The inter-site transports of the forest: IP and SMTP.

_L'aide de la commande, telle que `Get-Help Get-PSGPOReplicationTransport -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOReplicationTransport [[-Name] <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationTransport [[-Name] <string[]>] -Directory <GPOToolsDirectory> [<CommonParameters>]
```

## Description

The inter-site transports of the forest read over LDAP from CN=Inter-Site Transports, CN=Sites of its configuration partition: IP (RPC over IP) and SMTP, whether their site links are all bridged (Bridge all site links) and whether the schedules of the site links are ignored.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Paramètres

### -Name

Only these transports, by their name: IP, SMTP (wildcards).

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
Get-PSGPOReplicationTransport | Format-Table Name, BridgeAllSiteLinks, IgnoreSchedules
```

## Sorties

- `GPOToolsReplicationTransport`

## Voir aussi

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Get-PSGPOReplicationSiteLinkBridge](get-psgporeplicationsitelinkbridge.md)
- [Toutes les commandes](../commands.md)
