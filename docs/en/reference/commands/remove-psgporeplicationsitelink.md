# Remove-PSGPOReplicationSiteLink

Deletes a site link.

_The help of the command, as `Get-Help Remove-PSGPOReplicationSiteLink -Full` gives it._

## Syntax

```powershell
Remove-PSGPOReplicationSiteLink [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOReplicationSiteLink [-Identity] <Object> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site link is taken out of its bridges, then deleted: its sites no longer replicate through it (a site in no site link no longer replicates with the others).

The change is asked first to the add-ons, then written to the audit log (RemoveReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition. -Confirm is asked by default.

## Parameters

### -Identity

The site link: its name, its distinguished name, or one of Get-PSGPOReplicationSiteLink, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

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
Remove-PSGPOReplicationSiteLink -Identity Paris-Lyon -Confirm:$false
```

## Related

- [New-PSGPOReplicationSiteLink](new-psgporeplicationsitelink.md)
- [All the commands](../commands.md)
