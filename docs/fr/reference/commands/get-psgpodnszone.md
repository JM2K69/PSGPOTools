# Get-PSGPODnsZone

The DNS zones of a domain integrated in Active Directory, as the DNS console shows them.

_L'aide de la commande, telle que `Get-Help Get-PSGPODnsZone -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODnsZone [[-Name] <string[]>] [-All] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODnsZone [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-All] [<CommonParameters>]
```

## Description

The zones of the domain read over LDAP, for Windows and Samba AD domains alike: the dnsZone objects of the application partitions DomainDnsZones (replicated to every DNS server of the domain) and ForestDnsZones (of the forest), and of CN=MicrosoftDNS,CN=System of the domain (every domain controller of the domain, as Windows 2000 kept them). For each one its name, whether it is a forward or a reverse lookup zone, where it is, its type, its dynamic updates and the aging of its records (dNSProperty). The forward zones first, then the reverse ones, by name; the root hints (RootDNSServers) and the trust anchors with -All.

Get-PSGPODnsRecord reads the records of a zone.

## Paramètres

### -Name

Only these zones, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -All

The root hints and the trust anchors too, as zones of their own kind.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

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
Get-PSGPODnsZone | Format-Table Name, Kind, Partition, DynamicUpdate, AgingEnabled
```

### Exemple 2

```powershell
Get-PSGPODnsZone -Name '*.in-addr.arpa' -Server dc.hardenbox.labo
```

## Sorties

- `GPOToolsDnsZone`

## Voir aussi

- [Get-PSGPODnsRecord](get-psgpodnsrecord.md)
- [Toutes les commandes](../commands.md)
