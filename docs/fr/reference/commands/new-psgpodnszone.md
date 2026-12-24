# New-PSGPODnsZone

Creates a DNS zone integrated in Active Directory, as the New Zone Wizard of the DNS Manager.

_L'aide de la commande, telle que `Get-Help New-PSGPODnsZone -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPODnsZone [[-Name] <string>] [-NetworkId <string>] [-Partition <string>] [-DynamicUpdate <string>] [-PrimaryServer <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODnsZone [[-Name] <string>] -Directory <GPOToolsDirectory> [-NetworkId <string>] [-Partition <string>] [-DynamicUpdate <string>] [-PrimaryServer <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

A primary zone integrated in Active Directory, written over LDAP for Windows and Samba AD domains alike: the dnsZone object in its partition (DomainDnsZones: every DNS server of the domain, by default; ForestDnsZones: of the forest; Legacy: every domain controller of the domain), its properties (its dynamic updates, secure only by default; the aging of its records off), and the node @ of its start of authority (SOA: the domain controller as its primary server, hostmaster.<zone> as its mailbox, the serial 1) and its name server (NS). A reverse zone is created by its network: -NetworkId 10.0.2.0/24 gives 2.0.10.in-addr.arpa.

The DNS servers of the domain controllers serve the zone once they read the directory again. The creation is asked first to the add-ons, then written to the audit log (NewDnsZone). -WhatIf says what would be created.

## Paramètres

### -Name

The name of the zone: contoso.com, 2.0.10.in-addr.arpa.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Non |

### -NetworkId

A reverse zone by its network: 10.0.2.0/24 (8, 16 or 24 bits), fd00:10::/64 (a multiple of 4).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Partition

Where it is replicated: Domain (by default), Forest, Legacy.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Domain` | Non |

### -DynamicUpdate

Secure (by default: the computers of the domain only), NonsecureAndSecure, None.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Secure` | Non |

### -PrimaryServer

The primary server of its SOA and its name server: the domain controller read by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the zone created.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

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
New-PSGPODnsZone -Name apps.corp.contoso.com
```

### Exemple 2

```powershell
New-PSGPODnsZone -NetworkId 10.0.2.0/24 -PassThru
```

## Sorties

- `GPOToolsDnsZone`

## Voir aussi

- [Set-PSGPODnsZone](set-psgpodnszone.md)
- [Remove-PSGPODnsZone](remove-psgpodnszone.md)
- [Toutes les commandes](../commands.md)
