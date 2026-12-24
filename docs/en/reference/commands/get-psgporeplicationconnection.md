# Get-PSGPOReplicationConnection

The replication connections of the domain controllers of the forest.

_The help of the command, as `Get-Help Get-PSGPOReplicationConnection -Full` gives it._

## Syntax

```powershell
Get-PSGPOReplicationConnection [[-Name] <string[]>] [-ReplicatingServer <string[]>] [-FromServer <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationConnection [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-ReplicatingServer <string[]>] [-FromServer <string[]>] [<CommonParameters>]
```

## Description

The connections of the domain controllers read over LDAP below their NTDS Settings: for each one the domain controller that replicates (Server) and the one it replicates from (FromServer), their sites, the transport between sites (none within a site), whether the Knowledge Consistency Checker (KCC) made it or it was made by hand, whether it is enabled, and its schedule (UTC). By site, then by server.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Parameters

### -Name

Only these connections, by their name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 1 | None | No |

### -ReplicatingServer

Only the connections of these domain controllers (those that replicate), by name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -FromServer

Only the connections from these domain controllers, by name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the forest from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the forest with, instead of the current identity (Kerberos).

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
Get-PSGPOReplicationConnection | Format-Table Server, FromServer, FromSite, Transport, IsGenerated, Enabled
```

### Example 2

```powershell
Get-PSGPOReplicationConnection -ReplicatingServer DC02
```

## Outputs

- `GPOToolsReplicationConnection`

## Related

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [All the commands](../commands.md)
