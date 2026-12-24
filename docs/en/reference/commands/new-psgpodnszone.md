# New-PSGPODnsZone

Creates a DNS zone integrated in Active Directory, as the New Zone Wizard of the DNS Manager.

_The help of the command, as `Get-Help New-PSGPODnsZone -Full` gives it._

## Syntax

```powershell
New-PSGPODnsZone [[-Name] <string>] [-NetworkId <string>] [-Partition <string>] [-DynamicUpdate <string>] [-PrimaryServer <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODnsZone [[-Name] <string>] -Directory <GPOToolsDirectory> [-NetworkId <string>] [-Partition <string>] [-DynamicUpdate <string>] [-PrimaryServer <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

A primary zone integrated in Active Directory, written over LDAP for Windows and Samba AD domains alike: the dnsZone object in its partition (DomainDnsZones: every DNS server of the domain, by default; ForestDnsZones: of the forest; Legacy: every domain controller of the domain), its properties (its dynamic updates, secure only by default; the aging of its records off), and the node @ of its start of authority (SOA: the domain controller as its primary server, hostmaster.<zone> as its mailbox, the serial 1) and its name server (NS). A reverse zone is created by its network: -NetworkId 10.0.2.0/24 gives 2.0.10.in-addr.arpa.

The DNS servers of the domain controllers serve the zone once they read the directory again. The creation is asked first to the add-ons, then written to the audit log (NewDnsZone). -WhatIf says what would be created.

## Parameters

### -Name

The name of the zone: contoso.com, 2.0.10.in-addr.arpa.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | No |

### -NetworkId

A reverse zone by its network: 10.0.2.0/24 (8, 16 or 24 bits), fd00:10::/64 (a multiple of 4).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Partition

Where it is replicated: Domain (by default), Forest, Legacy.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Domain` | No |

### -DynamicUpdate

Secure (by default: the computers of the domain only), NonsecureAndSecure, None.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Secure` | No |

### -PrimaryServer

The primary server of its SOA and its name server: the domain controller read by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PassThru

Gives the zone created.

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
New-PSGPODnsZone -Name apps.corp.contoso.com
```

### Example 2

```powershell
New-PSGPODnsZone -NetworkId 10.0.2.0/24 -PassThru
```

## Outputs

- `GPOToolsDnsZone`

## Related

- [Set-PSGPODnsZone](set-psgpodnszone.md)
- [Remove-PSGPODnsZone](remove-psgpodnszone.md)
- [All the commands](../commands.md)
