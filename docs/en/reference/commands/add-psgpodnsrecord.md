# Add-PSGPODnsRecord

Adds a record to a DNS zone integrated in Active Directory, as the DNS Manager does.

_The help of the command, as `Get-Help Add-PSGPODnsRecord -Full` gives it._

## Syntax

```powershell
Add-PSGPODnsRecord [-Zone] <Object> [-Name] <string> -Type <string> -Data <string[]> [-Preference <int>] [-Priority <int>] [-Weight <int>] [-Port <int>] [-TimeToLive <int>] [-AgeRecord] [-CreatePtr] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPODnsRecord [-Zone] <Object> [-Name] <string> -Type <string> -Data <string[]> -Directory <GPOToolsDirectory> [-Preference <int>] [-Priority <int>] [-Weight <int>] [-Port <int>] [-TimeToLive <int>] [-AgeRecord] [-CreatePtr] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The record is written over LDAP, for Windows and Samba AD domains alike, as the DNS server of Windows writes it: a value of dnsRecord of the dnsNode of its name (the node created, or brought back when it was deleted). The serial of the zone (its SOA) is incremented. A record the zone has already is refused, and so is an alias (CNAME) that would share its name with another record, or a record that would share its name with an alias.

-CreatePtr adds the pointer (PTR) of a host (A, AAAA) to the reverse zone of its address, when the domain has one. -AgeRecord refreshes the record now: the scavenging of the zone deletes it once it is stale; without it, the record is static.

The DNS server of Samba AD answers the record at once; the one of Windows once it reads the directory again (every 3 minutes by default): a warning says so. The change is asked first to the add-ons, then written to the audit log (AddDnsRecord). -WhatIf says what would be added.

## Parameters

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | No |

### -Name

The name of the record in the zone (www, _ldap._tcp), its full name, or @ (or empty) for the zone itself.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -Type

A (host), AAAA (IPv6 host), CNAME (alias), MX (mail exchanger), NS (name server), PTR (pointer), SRV (service location), TXT (text).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Data

The address (A, AAAA), the full name of the host (CNAME, NS, PTR, MX, SRV), or the strings of the text (TXT).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | Yes | Named | None | No |

### -Preference

MX: its preference, 10 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `10` | No |

### -Priority

SRV: its priority, 0 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Weight

SRV: its weight, 100 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `100` | No |

### -Port

SRV: the port of the service.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -TimeToLive

Its TTL in seconds: 3600 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `3600` | No |

### -AgeRecord

The record refreshed now, deleted by the scavenging once stale ("Delete this record when it becomes stale" of the DNS Manager); static without.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -CreatePtr

A, AAAA: its pointer (PTR) added to the reverse zone of its address.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PassThru

Gives the records added.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -WhatIf

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Confirm

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.0.30 -CreatePtr
```

### Example 2

```powershell
Add-PSGPODnsRecord -Zone corp.contoso.com -Name intranet -Type CNAME -Data fs01.corp.contoso.com
```

### Example 3

```powershell
Add-PSGPODnsRecord -Zone corp.contoso.com -Name _sip._tcp -Type SRV -Data sip.corp.contoso.com -Port 5060 -WhatIf
```

## Outputs

- `GPOToolsDnsRecord`

## Related

- [Set-PSGPODnsRecord](set-psgpodnsrecord.md)
- [Remove-PSGPODnsRecord](remove-psgpodnsrecord.md)
- [All the commands](../commands.md)
