# Add-PSGPODnsRecord

Adds a record to a DNS zone integrated in Active Directory, as the DNS Manager does.

_L'aide de la commande, telle que `Get-Help Add-PSGPODnsRecord -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-PSGPODnsRecord [-Zone] <Object> [-Name] <string> -Type <string> -Data <string[]> [-Preference <int>] [-Priority <int>] [-Weight <int>] [-Port <int>] [-TimeToLive <int>] [-AgeRecord] [-CreatePtr] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPODnsRecord [-Zone] <Object> [-Name] <string> -Type <string> -Data <string[]> -Directory <GPOToolsDirectory> [-Preference <int>] [-Priority <int>] [-Weight <int>] [-Port <int>] [-TimeToLive <int>] [-AgeRecord] [-CreatePtr] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The record is written over LDAP, for Windows and Samba AD domains alike, as the DNS server of Windows writes it: a value of dnsRecord of the dnsNode of its name (the node created, or brought back when it was deleted). The serial of the zone (its SOA) is incremented. A record the zone has already is refused, and so is an alias (CNAME) that would share its name with another record, or a record that would share its name with an alias.

-CreatePtr adds the pointer (PTR) of a host (A, AAAA) to the reverse zone of its address, when the domain has one. -AgeRecord refreshes the record now: the scavenging of the zone deletes it once it is stale; without it, the record is static.

The DNS server of Samba AD answers the record at once; the one of Windows once it reads the directory again (every 3 minutes by default): a warning says so. The change is asked first to the add-ons, then written to the audit log (AddDnsRecord). -WhatIf says what would be added.

## Paramètres

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Non |

### -Name

The name of the record in the zone (www, _ldap._tcp), its full name, or @ (or empty) for the zone itself.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

### -Type

A (host), AAAA (IPv6 host), CNAME (alias), MX (mail exchanger), NS (name server), PTR (pointer), SRV (service location), TXT (text).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Data

The address (A, AAAA), the full name of the host (CNAME, NS, PTR, MX, SRV), or the strings of the text (TXT).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Oui | Nommé | Aucune | Non |

### -Preference

MX: its preference, 10 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `10` | Non |

### -Priority

SRV: its priority, 0 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Weight

SRV: its weight, 100 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `100` | Non |

### -Port

SRV: the port of the service.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -TimeToLive

Its TTL in seconds: 3600 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `3600` | Non |

### -AgeRecord

The record refreshed now, deleted by the scavenging once stale ("Delete this record when it becomes stale" of the DNS Manager); static without.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -CreatePtr

A, AAAA: its pointer (PTR) added to the reverse zone of its address.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the records added.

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
Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.0.30 -CreatePtr
```

### Exemple 2

```powershell
Add-PSGPODnsRecord -Zone corp.contoso.com -Name intranet -Type CNAME -Data fs01.corp.contoso.com
```

### Exemple 3

```powershell
Add-PSGPODnsRecord -Zone corp.contoso.com -Name _sip._tcp -Type SRV -Data sip.corp.contoso.com -Port 5060 -WhatIf
```

## Sorties

- `GPOToolsDnsRecord`

## Voir aussi

- [Set-PSGPODnsRecord](set-psgpodnsrecord.md)
- [Remove-PSGPODnsRecord](remove-psgpodnsrecord.md)
- [Toutes les commandes](../commands.md)
