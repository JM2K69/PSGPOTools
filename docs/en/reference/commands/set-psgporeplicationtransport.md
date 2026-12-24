# Set-PSGPOReplicationTransport

Changes an inter-site transport: whether it bridges all its site links, whether it ignores the schedules.

_The help of the command, as `Get-Help Set-PSGPOReplicationTransport -Full` gives it._

## Syntax

```powershell
Set-PSGPOReplicationTransport [-Identity] <Object> [-BridgeAllSiteLinks <bool>] [-IgnoreSchedules <bool>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationTransport [-Identity] <Object> -Directory <GPOToolsDirectory> [-BridgeAllSiteLinks <bool>] [-IgnoreSchedules <bool>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept, in the options of the transport (IP or SMTP): -BridgeAllSiteLinks $false lets the site link bridges say which site links are bridged (for a network that is not fully routed); -IgnoreSchedules $true makes its site links replicate at any time, whatever their schedule.

The change is asked first to the add-ons, then written to the audit log (SetReplicationTransport). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -Identity

The inter-site transport (IP or SMTP): its name, its distinguished name, or one of Get-PSGPOReplicationTransport, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -BridgeAllSiteLinks

All its site links bridged, on or off.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | None | No |

### -IgnoreSchedules

The schedules of its site links ignored, on or off.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | None | No |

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
Set-PSGPOReplicationTransport -Identity IP -BridgeAllSiteLinks $false
```

## Outputs

- `GPOToolsReplicationTransport`

## Related

- [Get-PSGPOReplicationTransport](get-psgporeplicationtransport.md)
- [New-PSGPOReplicationSiteLinkBridge](new-psgporeplicationsitelinkbridge.md)
- [All the commands](../commands.md)
