# New-PSGPOReplicationSiteLink

Creates a site link between sites, as Active Directory Sites and Services does.

_The help of the command, as `Get-Help New-PSGPOReplicationSiteLink -Full` gives it._

## Syntax

```powershell
New-PSGPOReplicationSiteLink [-Name] <string> [-Site] <string[]> [-Transport <string>] [-Cost <int>] [-ReplicationInterval <int>] [-ChangeNotification] [-Schedule <Object>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationSiteLink [-Name] <string> [-Site] <string[]> -Directory <GPOToolsDirectory> [-Transport <string>] [-Cost <int>] [-ReplicationInterval <int>] [-ChangeNotification] [-Schedule <Object>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The site link is created in its inter-site transport (IP by default): the domain controllers of its sites replicate through it, at its cost (the lowest path wins), every interval (15 to 10080 minutes, by 15), when its schedule (UTC) lets them; with -ChangeNotification as soon as a change is made, as within a site.

The change is asked first to the add-ons, then written to the audit log (NewReplicationSiteLink). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Parameters

### -Name

The name of the site link.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Site

Its sites, two at least, by name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | Yes | 2 | None | No |

### -Transport

Its inter-site transport: IP (by default) or SMTP.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `IP` | No |

### -Cost

Its cost, 1 to 32767: 100 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `100` | No |

### -ReplicationInterval

How often its sites replicate, in minutes: 15 to 10080, by 15; 180 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `180` | No |

### -ChangeNotification

The changes notified at once, as within a site (option USE_NOTIFY).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Schedule

When it replicates, in UTC: an GPOToolsReplicationSchedule (from Get-PSGPOReplicationSiteLink, changed with SetHour), a number of 0 to 15 for every hour (the quarters that replicate), or a hashtable as the sample describes them: @{ default = 15; hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }. Always by default.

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
New-PSGPOReplicationSiteLink -Name Paris-Lyon -Site Paris, Lyon -Cost 200 -ReplicationInterval 60
```

### Example 2

```powershell
# Not during the working hours (UTC), Monday to Friday
New-PSGPOReplicationSiteLink -Name Paris-Lyon -Site Paris, Lyon -Schedule @{ hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }
```

## Outputs

- `GPOToolsReplicationSiteLink`

## Related

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Set-PSGPOReplicationSiteLink](set-psgporeplicationsitelink.md)
- [Remove-PSGPOReplicationSiteLink](remove-psgporeplicationsitelink.md)
- [New-PSGPOReplicationSiteLinkBridge](new-psgporeplicationsitelinkbridge.md)
- [All the commands](../commands.md)
