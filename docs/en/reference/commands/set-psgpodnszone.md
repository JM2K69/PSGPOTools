# Set-PSGPODnsZone

Changes the properties of a DNS zone integrated in Active Directory, as its properties in the DNS Manager do.

_The help of the command, as `Get-Help Set-PSGPODnsZone -Full` gives it._

## Syntax

```powershell
Set-PSGPODnsZone [-Zone] <Object> [-DynamicUpdate <string>] [-AgingEnabled <bool>] [-NoRefreshInterval <int>] [-RefreshInterval <int>] [-PrimaryServer <string>] [-ResponsiblePerson <string>] [-Refresh <int>] [-Retry <int>] [-Expire <int>] [-MinimumTimeToLive <int>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPODnsZone [-Zone] <Object> -Directory <GPOToolsDirectory> [-DynamicUpdate <string>] [-AgingEnabled <bool>] [-NoRefreshInterval <int>] [-RefreshInterval <int>] [-PrimaryServer <string>] [-ResponsiblePerson <string>] [-Refresh <int>] [-Retry <int>] [-Expire <int>] [-MinimumTimeToLive <int>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Only what is given changes, over LDAP for Windows and Samba AD domains alike: its dynamic updates and the aging of its records (dNSProperty, the other properties of the zone kept), and its start of authority (SOA: its primary server, its mailbox, its intervals; its serial incremented). Its name servers are its NS records (Add-PSGPODnsRecord -Type NS).

The DNS server of Windows answers the change once it reads the directory again (every 3 minutes by default): a warning says so. The change is asked first to the add-ons, then written to the audit log (SetDnsZone). -WhatIf says what would be changed.

## Parameters

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -DynamicUpdate

None, NonsecureAndSecure, Secure.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -AgingEnabled

The aging of its records ("Scavenge stale resource records"): $true or $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | None | No |

### -NoRefreshInterval

The no-refresh interval of the aging, in hours (1 to 8760).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -RefreshInterval

The refresh interval of the aging, in hours (1 to 8760).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -PrimaryServer

The primary server of its SOA.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ResponsiblePerson

The mailbox of its SOA (hostmaster.contoso.com).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Refresh

SOA: the refresh interval of the secondary servers, in seconds.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Retry

SOA: the retry interval, in seconds.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Expire

SOA: when a secondary zone expires, in seconds.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -MinimumTimeToLive

SOA: the minimum (default) TTL, in seconds.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -PassThru

Gives the zone changed.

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
Set-PSGPODnsZone -Zone corp.contoso.com -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
```

### Example 2

```powershell
Set-PSGPODnsZone -Zone apps.corp.contoso.com -DynamicUpdate None -MinimumTimeToLive 600 -WhatIf
```

## Outputs

- `GPOToolsDnsZone`

## Related

- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [All the commands](../commands.md)
