# Set-PSGPOReplicationSite

Changes a site of the forest: its name, description, location, the caching of the universal groups.

_The help of the command, as `Get-Help Set-PSGPOReplicationSite -Full` gives it._

## Syntax

```powershell
Set-PSGPOReplicationSite [-Identity] <Object> [-NewName <string>] [-Description <string>] [-Location <string>] [-UniversalGroupCaching <bool>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationSite [-Identity] <Object> -Directory <GPOToolsDirectory> [-NewName <string>] [-Description <string>] [-Location <string>] [-UniversalGroupCaching <bool>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the description and the location of the site, the caching of the membership of the universal groups (the option of its NTDS Site Settings: the domain controllers of the site that are no global catalogs keep the universal groups of the users that log on), its name (the site links, the subnets and the servers follow it).

The change is asked first to the add-ons, then written to the audit log (SetReplicationSite). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -Identity

The site: its name, its distinguished name, or one of Get-PSGPOReplicationSite, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -NewName

Its new name: letters, digits and hyphens, 63 at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Its description; empty to clear it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Location

Its location; empty to clear it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -UniversalGroupCaching

The caching of the membership of the universal groups, on or off.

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
Set-PSGPOReplicationSite -Identity Lyon -Location FR/Lyon -UniversalGroupCaching $true
```

### Example 2

```powershell
Set-PSGPOReplicationSite -Identity Lyon -NewName Lyon-Part-Dieu
```

## Outputs

- `GPOToolsReplicationSite`

## Related

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [New-PSGPOReplicationSite](new-psgporeplicationsite.md)
- [All the commands](../commands.md)
