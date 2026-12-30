# Sync-PSGPOReplication

Forces the replication of Active Directory now, as Replicate Now of Active Directory Sites and Services and repadmin do.

_The help of the command, as `Get-Help Sync-PSGPOReplication -Full` gives it._

## Syntax

```powershell
Sync-PSGPOReplication [[-DomainController] <Object[]>] [-Source <Object[]>] [-Partition <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Sync-PSGPOReplication [[-DomainController] <Object[]>] -Directory <GPOToolsDirectory> [-Source <Object[]>] [-Partition <string[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Asks domain controllers to take the changes of their partners at once, instead of waiting for their notification or for the schedule of a connection, for Windows and Samba AD domains alike. Each request (a destination, a source, a naming context) is made of its own, and answers once its changes are there: the command returns one result by request.

By default every domain controller of the forest replicates from all its partners, every naming context they share: -DomainController, -Source and -Partition ask for less. The partners of a domain controller are those its enabled connections name; a domain controller that has no connection yet replicates from every other writable one.

The domain controllers are asked over their own RPC ([MS-DRSR] DsReplicaSync): with python3-samba from Linux, with ntdsapi.dll from Windows (nothing to install). The account needs the right Replication Synchronization on the naming contexts: the administrators of the domain have it. The ports TCP 135 and 49152-65535 of each destination must be open.

A change that crosses several sites goes one hop by replication: run the command again to take it further. The run is asked first to the add-ons, then written to the audit log (SyncReplication). -WhatIf says what would be asked.

## Parameters

### -DomainController

The domain controllers that take the changes (the destinations): their name, their DNS name, or servers of Get-PSGPOReplicationServer, piped. By default, all those of the forest.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | No | 1 | None | Yes |

### -Source

The domain controllers the changes are taken from. By default, the partners of each destination.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | No | Named | None | No |

### -Partition

The naming contexts to replicate, by their distinguished name. By default, all those the destination and the source share.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the topology of the forest from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the forest and to ask for the replication with, instead of the current identity (Kerberos).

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
Sync-PSGPOReplication | Format-Table Destination, Source, Partition, Status, Message
```

### Example 2

```powershell
Sync-PSGPOReplication -DomainController DC02 -Source DC01
```

### Example 3

```powershell
Sync-PSGPOReplication -Partition 'DC=corp,DC=contoso,DC=com' | Where-Object Status -eq Failed
```

## Outputs

- `GPOToolsReplicationResult: Destination, Source, Partition, Status (Success, Failed,
NotReplicated), ErrorCode, Message, Seconds, When`

## Related

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [All the commands](../commands.md)
