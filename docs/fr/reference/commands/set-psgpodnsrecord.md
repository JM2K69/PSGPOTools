# Set-PSGPODnsRecord

Changes a record of a DNS zone integrated in Active Directory, as its properties in the DNS Manager do.

_L'aide de la commande, telle que `Get-Help Set-PSGPODnsRecord -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPODnsRecord [-Record] <GPOToolsDnsRecord> [-Data <string[]>] [-Preference <int>] [-Priority <int>] [-Weight <int>] [-Port <int>] [-TimeToLive <int>] [-AgeRecord] [-UpdatePtr] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPODnsRecord [-Record] <GPOToolsDnsRecord> -Directory <GPOToolsDirectory> [-Data <string[]>] [-Preference <int>] [-Priority <int>] [-Weight <int>] [-Port <int>] [-TimeToLive <int>] [-AgeRecord] [-UpdatePtr] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The record (of Get-PSGPODnsRecord, piped) is replaced in its node over LDAP by the record changed, at once: only what is given changes (its data, its TTL, its aging...). The serial of the zone is incremented. A change that would give a record the zone has already, or an alias that would share its name, is refused; a record changed meanwhile too (Refresh).

The DNS server of Windows answers the change once it reads the directory again (every 3 minutes by default): a warning says so. The change is asked first to the add-ons, then written to the audit log (SetDnsRecord). -WhatIf says what would be changed.

## Paramètres

### -Record

The record, of Get-PSGPODnsRecord, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDnsRecord` | Oui | 1 | Aucune | Oui |

### -Data

Its new data: the address (A, AAAA), the host (CNAME, NS, PTR, MX, SRV), the strings (TXT).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Preference

MX: its preference.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Priority

SRV: its priority.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Weight

SRV: its weight.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Port

SRV: its port.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -TimeToLive

Its TTL in seconds.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -AgeRecord

Refreshed now and deleted by the scavenging once stale; -AgeRecord:$false: static.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -UpdatePtr

A, AAAA whose address changes: the pointer (PTR) of the old address that gives this host removed, one of the new address added to its reverse zone ("Update associated pointer (PTR) record" of the DNS Manager).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the record changed.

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
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A | Set-PSGPODnsRecord -Data 10.0.0.31
```

### Exemple 2

```powershell
Get-PSGPODnsRecord -Zone corp.contoso.com -Name intranet | Set-PSGPODnsRecord -TimeToLive 300 -WhatIf
```

## Sorties

- `GPOToolsDnsRecord`

## Voir aussi

- [Get-PSGPODnsRecord](get-psgpodnsrecord.md)
- [Add-PSGPODnsRecord](add-psgpodnsrecord.md)
- [Toutes les commandes](../commands.md)
