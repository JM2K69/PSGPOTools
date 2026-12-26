# New-ADReplicationSite

Makes a site, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADReplicationSite -Full` gives it._

## Syntax

```powershell
New-ADReplicationSite [-Name] <string> [-AutomaticInterSiteTopologyGenerationEnabled <bool>] [-AutomaticTopologyGenerationEnabled <bool>] [-Description <string>] [-Instance <Object>] [-InterSiteTopologyGenerator <Object>] [-ManagedBy <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-ProtectedFromAccidentalDeletion <bool>] [-RedundantServerTopologyEnabled <bool>] [-ReplicationSchedule <Object>] [-ScheduleHashingEnabled <bool>] [-TopologyCleanupEnabled <bool>] [-TopologyDetectStaleEnabled <bool>] [-TopologyMinimumHopsEnabled <bool>] [-UniversalGroupCachingEnabled <bool>] [-UniversalGroupCachingRefreshSite <Object>] [-WindowsServer2000BridgeheadSelectionMethodEnabled <bool>] [-WindowsServer2000KCCISTGSelectionBehaviorEnabled <bool>] [-WindowsServer2003KCCBehaviorEnabled <bool>] [-WindowsServer2003KCCIgnoreScheduleEnabled <bool>] [-WindowsServer2003KCCSiteLinkBridgingEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a site with its NTDS Site Settings and its container of servers. It is in no site link yet: Set-ADReplicationSiteLink -SitesIncluded @{ Add = ... } puts it in one. A Samba domain has its own KCC, which reads some of these options only. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Parameters

### -Name

Name of the site: letters, digits and hyphens, 63 at most, as the domain controllers register it in the DNS.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -AutomaticInterSiteTopologyGenerationEnabled

The KCC makes the connections with the other sites.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -AutomaticTopologyGenerationEnabled

The KCC makes the connections within the site.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -Description

Description of the site (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Instance

An object Get-ADReplicationSite returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -InterSiteTopologyGenerator

Domain controller that makes the connections with the other sites: its name, a distinguished name, a GUID or an object. The domain controllers choose another one when it does not answer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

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

### -ProtectedFromAccidentalDeletion

Protects the site from accidental deletion, or no longer with $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -RedundantServerTopologyEnabled

The KCC makes redundant connections between the sites.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -ReplicationSchedule

When it replicates: what the property ReplicationSchedule of another object gives, an ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days = 1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value the quarters of each hour as bits), or a number of 0 to 15 for every hour. It is the schedule of the connections the KCC makes within the site.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -ScheduleHashingEnabled

The connections with the other sites start at spread times within the schedule.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -TopologyCleanupEnabled

The KCC deletes the connections that are no longer needed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -TopologyDetectStaleEnabled

The KCC replaces the domain controllers that do not answer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -TopologyMinimumHopsEnabled

The KCC adds connections so that a change goes through three domain controllers at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -UniversalGroupCachingEnabled

The domain controllers of the site keep the universal groups of the users who log on: no global catalog is needed each time.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -UniversalGroupCachingRefreshSite

Site whose global catalog gives these universal groups: a name, a distinguished name, a GUID or an object. $null: the nearest one.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -WindowsServer2000BridgeheadSelectionMethodEnabled

One bridgehead server is chosen for the site, as Windows 2000 does, instead of sharing the connections out.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -WindowsServer2000KCCISTGSelectionBehaviorEnabled

The generator of the topology is chosen as Windows 2000 does.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -WindowsServer2003KCCBehaviorEnabled

The KCC works as the one of Windows Server 2003.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -WindowsServer2003KCCIgnoreScheduleEnabled

The KCC ignores the schedules of the site links.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -WindowsServer2003KCCSiteLinkBridgingEnabled

The bit NTDSSETTINGS_OPT_W2K3_BRIDGES_REQUIRED of the options of the site: only the site links that a bridge joins are transitive.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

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
New-ADReplicationSite -Name Lyon -Description 'Lyon office'
```

Makes a site.

### Example 2

```powershell
New-ADReplicationSite Lyon -UniversalGroupCachingEnabled $true -UniversalGroupCachingRefreshSite Paris -PassThru
```

Makes a site whose domain controllers keep the universal groups, and returns it.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationSite`

## Related

- [New-PSGPOReplicationSite](new-psgporeplicationsite.md)
- [Set-ADReplicationSiteLink](set-adreplicationsitelink.md)
- [All the commands](../commands.md)
