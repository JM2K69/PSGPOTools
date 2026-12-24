# Set-PSGPOReplicationSiteLinkBridge

Changes a site link bridge: its site links, description, name.

_The help of the command, as `Get-Help Set-PSGPOReplicationSiteLinkBridge -Full` gives it._

## Syntax

```powershell
Set-PSGPOReplicationSiteLinkBridge [-Identity] <Object> [-NewName <string>] [-SiteLink <string[]>] [-Description <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationSiteLinkBridge [-Identity] <Object> -Directory <GPOToolsDirectory> [-NewName <string>] [-SiteLink <string[]>] [-Description <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the site links of the bridge (two at least, of its transport), its description, its name.

The change is asked first to the add-ons, then written to the audit log (SetReplicationSiteLinkBridge). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -Identity

The site link bridge: its name, its distinguished name, or one of Get-PSGPOReplicationSiteLinkBridge, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -NewName

Its new name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -SiteLink

Its site links, two at least: those it has replaced.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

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
Set-PSGPOReplicationSiteLinkBridge -Identity Paris-Lyon -SiteLink DEFAULTIPSITELINK, Datacenter-Lyon, Paris-Marseille
```

## Outputs

- `GPOToolsReplicationSiteLinkBridge`

## Related

- [Get-PSGPOReplicationSiteLinkBridge](get-psgporeplicationsitelinkbridge.md)
- [New-PSGPOReplicationSiteLinkBridge](new-psgporeplicationsitelinkbridge.md)
- [All the commands](../commands.md)
