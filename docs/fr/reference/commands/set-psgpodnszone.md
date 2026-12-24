# Set-PSGPODnsZone

Changes the properties of a DNS zone integrated in Active Directory, as its properties in the DNS Manager do.

_L'aide de la commande, telle que `Get-Help Set-PSGPODnsZone -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPODnsZone [-Zone] <Object> [-DynamicUpdate <string>] [-AgingEnabled <bool>] [-NoRefreshInterval <int>] [-RefreshInterval <int>] [-PrimaryServer <string>] [-ResponsiblePerson <string>] [-Refresh <int>] [-Retry <int>] [-Expire <int>] [-MinimumTimeToLive <int>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPODnsZone [-Zone] <Object> -Directory <GPOToolsDirectory> [-DynamicUpdate <string>] [-AgingEnabled <bool>] [-NoRefreshInterval <int>] [-RefreshInterval <int>] [-PrimaryServer <string>] [-ResponsiblePerson <string>] [-Refresh <int>] [-Retry <int>] [-Expire <int>] [-MinimumTimeToLive <int>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Only what is given changes, over LDAP for Windows and Samba AD domains alike: its dynamic updates and the aging of its records (dNSProperty, the other properties of the zone kept), and its start of authority (SOA: its primary server, its mailbox, its intervals; its serial incremented). Its name servers are its NS records (Add-PSGPODnsRecord -Type NS).

The DNS server of Windows answers the change once it reads the directory again (every 3 minutes by default): a warning says so. The change is asked first to the add-ons, then written to the audit log (SetDnsZone). -WhatIf says what would be changed.

## Paramètres

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -DynamicUpdate

None, NonsecureAndSecure, Secure.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -AgingEnabled

The aging of its records ("Scavenge stale resource records"): $true or $false.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | Aucune | Non |

### -NoRefreshInterval

The no-refresh interval of the aging, in hours (1 to 8760).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -RefreshInterval

The refresh interval of the aging, in hours (1 to 8760).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -PrimaryServer

The primary server of its SOA.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -ResponsiblePerson

The mailbox of its SOA (hostmaster.contoso.com).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Refresh

SOA: the refresh interval of the secondary servers, in seconds.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Retry

SOA: the retry interval, in seconds.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Expire

SOA: when a secondary zone expires, in seconds.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -MinimumTimeToLive

SOA: the minimum (default) TTL, in seconds.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -PassThru

Gives the zone changed.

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
Set-PSGPODnsZone -Zone corp.contoso.com -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
```

### Exemple 2

```powershell
Set-PSGPODnsZone -Zone apps.corp.contoso.com -DynamicUpdate None -MinimumTimeToLive 600 -WhatIf
```

## Sorties

- `GPOToolsDnsZone`

## Voir aussi

- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [Toutes les commandes](../commands.md)
