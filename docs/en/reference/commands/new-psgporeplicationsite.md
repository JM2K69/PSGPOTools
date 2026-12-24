# New-PSGPOReplicationSite

Creates a site of the forest, as Active Directory Sites and Services does.

_The help of the command, as `Get-Help New-PSGPOReplicationSite -Full` gives it._

## Syntax

```powershell
New-PSGPOReplicationSite [-Name] <string> [[-SiteLink] <string[]>] [-Description <string>] [-Location <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationSite [-Name] <string> [[-SiteLink] <string[]>] -Directory <GPOToolsDirectory> [-Description <string>] [-Location <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site is created in CN=Sites of the configuration partition with its NTDS Site Settings and its Servers container, as the domain controllers expect them, and added to the site links given (a site in no site link does not replicate with the others). Its name is a label of the DNS: the domain controllers register their records under it.

The change is asked first to the add-ons, then written to the audit log (NewReplicationSite). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -Name

The name of the site: letters, digits and hyphens, 63 at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -SiteLink

The site links the site is added to, by name (DEFAULTIPSITELINK).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 2 | None | No |

### -Description

Its description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Location

Its location (FR/Lyon).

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
New-PSGPOReplicationSite -Name Lyon -SiteLink DEFAULTIPSITELINK -Description 'Lyon - office'
```

## Outputs

- `GPOToolsReplicationSite`

## Related

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Set-PSGPOReplicationSite](set-psgporeplicationsite.md)
- [Remove-PSGPOReplicationSite](remove-psgporeplicationsite.md)
- [New-PSGPOReplicationSubnet](new-psgporeplicationsubnet.md)
- [All the commands](../commands.md)
