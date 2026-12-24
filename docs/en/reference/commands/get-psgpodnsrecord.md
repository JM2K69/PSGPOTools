# Get-PSGPODnsRecord

The records of a DNS zone integrated in Active Directory, as the DNS console lists them.

_The help of the command, as `Get-Help Get-PSGPODnsRecord -Full` gives it._

## Syntax

```powershell
Get-PSGPODnsRecord [-Zone] <Object> [[-Name] <string[]>] [-Type <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODnsRecord [-Zone] <Object> [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-Type <string[]>] [<CommonParameters>]
```

## Description

The records of the zone read over LDAP, for Windows and Samba AD domains alike: the values of dnsRecord of its dnsNode objects, a node deleted (tombstoned) left out. For each one its name in the zone (@ for the zone itself) and its full name, its type (A, AAAA, CNAME, MX, NS, PTR, SRV, TXT, SOA...), its data as the DNS console shows it, its TTL, and when the computer that registered it last refreshed it (its TimeStamp, for the aging; none for a static record); the fields of its type too (Address, Target, Preference, Priority, Weight, Port, Text, and those of the SOA). The zone itself first, then by name.

## Parameters

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Name

Only these records, by their name in the zone or their full name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 2 | None | No |

### -Type

Only the records of these types.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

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

## Examples

### Example 1

```powershell
Get-PSGPODnsRecord -Zone corp.contoso.com -Type A, AAAA
```

### Example 2

```powershell
Get-PSGPODnsZone -Name '_msdcs.*' | Get-PSGPODnsRecord -Type SRV | Format-Table HostName, Data
```

## Outputs

- `GPOToolsDnsRecord`

## Related

- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [All the commands](../commands.md)
