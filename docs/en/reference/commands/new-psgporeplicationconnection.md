# New-PSGPOReplicationConnection

Creates a connection by hand: a domain controller replicates from another one.

_The help of the command, as `Get-Help New-PSGPOReplicationConnection -Full` gives it._

## Syntax

```powershell
New-PSGPOReplicationConnection [-ReplicatingServer] <string> [-FromServer] <string> [-Name <string>] [-Enabled <bool>] [-Schedule <Object>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationConnection [-ReplicatingServer] <string> [-FromServer] <string> -Directory <GPOToolsDirectory> [-Name <string>] [-Enabled <bool>] [-Schedule <Object>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The connection is created in the NTDS Settings of the domain controller that replicates, from the NTDS Settings of the other one; by the transport IP when they are in different sites. The KCC leaves it as it is (made by hand). Enabled, replicating once per hour by default (UTC), named as the server it replicates from.

The change is asked first to the add-ons, then written to the audit log (NewReplicationConnection). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -ReplicatingServer

The domain controller that replicates.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -FromServer

The domain controller it replicates from.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -Name

The name of the connection; that of -FromServer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Enabled

Enabled (by default), or not.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | `True` | No |

### -Schedule

When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink, changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }. Once per hour by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -Description

Its description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the forest from and write to: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to write with, instead of the current identity (Kerberos).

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
New-PSGPOReplicationConnection -ReplicatingServer DC02 -FromServer DC01 -Schedule 15
```

## Outputs

- `GPOToolsReplicationConnection`

## Related

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [Set-PSGPOReplicationConnection](set-psgporeplicationconnection.md)
- [Remove-PSGPOReplicationConnection](remove-psgporeplicationconnection.md)
- [All the commands](../commands.md)
