# Move-PSGPODnsZone

Moves a DNS zone stored in Active Directory to another partition, as the replication scope of its properties in the DNS Manager does.

_The help of the command, as `Get-Help Move-PSGPODnsZone -Full` gives it._

## Syntax

```powershell
Move-PSGPODnsZone [-Zone] <Object> [-Partition] <string> [-Force] [-IgnoreReplicationError] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Move-PSGPODnsZone [-Zone] <Object> [-Partition] <string> -Directory <GPOToolsDirectory> [-Force] [-IgnoreReplicationError] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

A zone stored in Active Directory is in one of three partitions, which say what domain controllers have it: DomainDnsZones (-Partition Domain: every DNS server of the domain), ForestDnsZones (-Partition Forest: every one of the forest), or CN=MicrosoftDNS,CN=System of the domain (-Partition Legacy: every domain controller of the domain, as Windows 2000). The zone goes there with its records, its properties and its permissions.

With a domain controller of Windows, its DNS server moves the zone: HMAD asks it with Set-DnsServerPrimaryZone -ReplicationScope from Windows (the DnsServer module must be there), and with the same operation of its RPC from Linux (python3-samba).

With a domain controller of Samba, whose DNS server cannot do it, HMAD does it over LDAP: the last changes of the other domain controllers are taken, the zone is copied to its new partition and checked, they replicate the copy, then the zone is deleted from its old partition, and they replicate that too. When one of them does not send its changes or does not get the copy, the zone is not moved (-IgnoreReplicationError moves it). What fails, or Ctrl+C, before the zone is replaced undoes what was done. A zone that is being moved, or whose last move was killed less than 30 minutes ago, is refused. A domain controller may not answer the names of the zone for a moment, about a second for a large one, while the copy takes its place. The account must be able to replicate the partitions (Domain Admins; Enterprise Admins for ForestDnsZones).

The zone of the domain and _msdcs of the forest are what the domain needs to work: they are moved only with -Force. The run is asked first to the add-ons, then written to the audit log (MoveDnsZone). -WhatIf says what would be moved; -Confirm is asked by default.

## Parameters

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Partition

Where the zone goes: Domain, Forest or Legacy.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -Force

The zone of the domain or _msdcs of the forest moved all the same.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -IgnoreReplicationError

With Samba, the zone moved all the same when a domain controller did not send its last changes, or could not replicate the zone in its new partition: that one may not answer its names until it replicates, and what is registered on it only goes to the old copy of the zone, which is then kept under another name. Without it, nothing is changed.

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
Move-PSGPODnsZone -Zone apps.corp.contoso.com -Partition Forest
```

### Example 2

```powershell
Get-PSGPODnsZone | Where-Object Partition -eq Legacy | Move-PSGPODnsZone -Partition Domain -WhatIf
```

## Outputs

- `GPOToolsDnsZone, with -PassThru`

## Related

- [Convert-PSGPODnsZone](convert-psgpodnszone.md)
- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [Sync-PSGPOReplication](sync-psgporeplication.md)
- [All the commands](../commands.md)
