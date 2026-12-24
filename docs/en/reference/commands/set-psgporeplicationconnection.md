# Set-PSGPOReplicationConnection

Changes a connection: the server it replicates from, enabled, its schedule, its name.

_The help of the command, as `Get-Help Set-PSGPOReplicationConnection -Full` gives it._

## Syntax

```powershell
Set-PSGPOReplicationConnection [-Identity] <Object> [-ReplicatingServer <string>] [-NewName <string>] [-FromServer <string>] [-Enabled <bool>] [-Schedule <Object>] [-Description <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationConnection [-Identity] <Object> -Directory <GPOToolsDirectory> [-ReplicatingServer <string>] [-NewName <string>] [-FromServer <string>] [-Enabled <bool>] [-Schedule <Object>] [-Description <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the domain controller it replicates from, whether it is enabled, its schedule (UTC), its description, its name. A connection the KCC made becomes one made by hand, which the KCC leaves as it is.

The change is asked first to the add-ons, then written to the audit log (SetReplicationConnection). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -Identity

The connection: its name, its distinguished name, or one of Get-PSGPOReplicationConnection, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -ReplicatingServer

The domain controller of the connection, when its name is that of connections of other ones.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -NewName

Its new name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -FromServer

The domain controller it replicates from.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Enabled

Enabled, or not.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | None | No |

### -Schedule

When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink, changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -Description

Its description; empty to clear it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PassThru

Gives the object changed, read again.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
Set-PSGPOReplicationConnection -Identity 'From DC01 (by hand)' -Enabled $false
```

### Example 2

```powershell
Get-PSGPOReplicationConnection -ReplicatingServer DC02 | Set-PSGPOReplicationConnection -Schedule 15
```

## Outputs

- `GPOToolsReplicationConnection`

## Related

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [New-PSGPOReplicationConnection](new-psgporeplicationconnection.md)
- [All the commands](../commands.md)
