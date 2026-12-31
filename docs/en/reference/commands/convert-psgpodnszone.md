# Convert-PSGPODnsZone

Takes a primary DNS zone out of Active Directory to a file of the DNS server, or puts it in Active Directory, as Store the zone in Active Directory of the DNS Manager does.

_The help of the command, as `Get-Help Convert-PSGPODnsZone -Full` gives it._

## Syntax

```powershell
Convert-PSGPODnsZone [-Zone] <Object> [-ZoneFile <string>] [-Partition <string>] [-Force] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Convert-PSGPODnsZone [-Zone] <Object> -Directory <GPOToolsDirectory> [-ZoneFile <string>] [-Partition <string>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

A primary zone of a DNS server of Windows is stored in Active Directory, and every DNS server of its partition has it, or in a file of one DNS server. The DNS server converts it with its records: HMAD asks it with ConvertTo-DnsServerPrimaryZone from Windows (the DnsServer module must be there), and with the same operation of its RPC from Linux (python3-samba).

-ZoneFile takes the zone out of Active Directory: only the domain controller asked (-Server) has it then, the others no longer answer it, and the secure dynamic updates and the permissions of its records are lost. The DNS server would let anybody change the names of a zone that had secure updates only: HMAD turns its dynamic updates off. -Partition puts the zone in Active Directory: choose its secure updates again then (Set-PSGPODnsZone -DynamicUpdate Secure).

Only the DNS server of Windows does this. The one of Samba keeps every primary zone in Active Directory: the command says so and changes nothing.

The zone of the domain and _msdcs of the forest are what the domain needs to work: they are taken out of Active Directory only with -Force. The run is asked first to the add-ons, then written to the audit log (ConvertDnsZone). -WhatIf says what would be converted; -Confirm is asked by default.

## Parameters

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone (with -FileBacked, one that is in a file), piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -ZoneFile

Takes the zone out of Active Directory, to this file: a name without a folder, such as apps.contoso.com.dns. The DNS server keeps it in %SystemRoot%\System32\dns.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Partition

Puts the zone in Active Directory, in this partition: Domain (DomainDnsZones), Forest (ForestDnsZones) or Legacy (CN=MicrosoftDNS,CN=System of the domain).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Force

The zone of the domain or _msdcs of the forest taken out of Active Directory all the same.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PassThru

Returns the zone as it is after.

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
Convert-PSGPODnsZone -Zone apps.corp.contoso.com -ZoneFile apps.corp.contoso.com.dns -Server dc1.corp.contoso.com
```

### Example 2

```powershell
Get-PSGPODnsZone -FileBacked -Server dc1.corp.contoso.com | Convert-PSGPODnsZone -Partition Domain -Server dc1.corp.contoso.com -PassThru
```

## Outputs

- `GPOToolsDnsZone, with -PassThru`

## Related

- [Move-PSGPODnsZone](move-psgpodnszone.md)
- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [All the commands](../commands.md)
