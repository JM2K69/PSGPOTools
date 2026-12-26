# New-ADReplicationSiteLink

Makes a site link, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADReplicationSiteLink -Full` gives it._

## Syntax

```powershell
New-ADReplicationSiteLink [-Name] <string> [[-SitesIncluded] <Object[]>] [-Cost <int>] [-Description <string>] [-Instance <Object>] [-InterSiteTransportProtocol <string>] [-OtherAttributes <hashtable>] [-PassThru] [-ReplicationFrequencyInMinutes <int>] [-ReplicationSchedule <Object>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a site link between sites. A link needs one site at least; it is useful with two. For the change notification between sites, -OtherAttributes @{ options = 1 }. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Parameters

### -Name

Name of the site link, 64 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Cost

Cost of the link, 1 to 32767: the replication takes the cheapest way. 100 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | Yes |

### -Description

Description of the site link (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Instance

An object Get-ADReplicationSiteLink returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -InterSiteTransportProtocol

IP (or 0, the default), or SMTP (or 1), which does not replicate a domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -ReplicationFrequencyInMinutes

Minutes between two replications, 15 to 10080, by 15. 180 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | Yes |

### -ReplicationSchedule

When it replicates: what the property ReplicationSchedule of another object gives, an ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days = 1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value the quarters of each hour as bits), or a number of 0 to 15 for every hour. Nothing: always.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -SitesIncluded

Sites the link joins: names, distinguished names, GUIDs or objects.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | No | 2 | None | Yes |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
New-ADReplicationSiteLink -Name Paris-Lyon -SitesIncluded Paris, Lyon -Cost 50 -ReplicationFrequencyInMinutes 15
```

Makes a site link that replicates every 15 minutes.

### Example 2

```powershell
New-ADReplicationSiteLink Paris-Lyon Paris, Lyon -OtherAttributes @{ options = 1 } -PassThru
```

Makes a site link with the change notification: the changes go at once.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationSiteLink`

## Related

- [New-PSGPOReplicationSiteLink](new-psgporeplicationsitelink.md)
- [New-ADReplicationSiteLinkBridge](new-adreplicationsitelinkbridge.md)
- [All the commands](../commands.md)
