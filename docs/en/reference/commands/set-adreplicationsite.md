# Set-ADReplicationSite

Changes a site, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADReplicationSite -Full` gives it._

## Syntax

```powershell
Set-ADReplicationSite [-Identity] <Object> [-Add <hashtable>] [-AutomaticInterSiteTopologyGenerationEnabled <bool>] [-AutomaticTopologyGenerationEnabled <bool>] [-Clear <string[]>] [-Description <string>] [-InterSiteTopologyGenerator <Object>] [-ManagedBy <Object>] [-PassThru] [-ProtectedFromAccidentalDeletion <bool>] [-RedundantServerTopologyEnabled <bool>] [-Remove <hashtable>] [-Replace <hashtable>] [-ReplicationSchedule <Object>] [-ScheduleHashingEnabled <bool>] [-TopologyCleanupEnabled <bool>] [-TopologyDetectStaleEnabled <bool>] [-TopologyMinimumHopsEnabled <bool>] [-UniversalGroupCachingEnabled <bool>] [-UniversalGroupCachingRefreshSite <Object>] [-WindowsServer2000BridgeheadSelectionMethodEnabled <bool>] [-WindowsServer2000KCCISTGSelectionBehaviorEnabled <bool>] [-WindowsServer2003KCCBehaviorEnabled <bool>] [-WindowsServer2003KCCIgnoreScheduleEnabled <bool>] [-WindowsServer2003KCCSiteLinkBridgingEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADReplicationSite -Instance <Object> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes a site: its description, its manager, and in its NTDS Site Settings its options, its schedule and its generator. A Samba domain has its own KCC, which reads some of these options only. What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) empties an attribute.

-Instance takes an object the Get command returned whose properties were changed, and writes only those. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The site: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -AutomaticInterSiteTopologyGenerationEnabled

The KCC makes the connections with the other sites.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -AutomaticTopologyGenerationEnabled

The KCC makes the connections within the site.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -Clear

LDAP names of the attributes to empty.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Description

Description of the site (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Instance

An object Get-ADReplicationSite returned, with its properties changed: those changed are written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | No |

### -InterSiteTopologyGenerator

Domain controller that makes the connections with the other sites: its name, a distinguished name, a GUID or an object. The domain controllers choose another one when it does not answer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -ProtectedFromAccidentalDeletion

Protects the site from accidental deletion, or no longer with $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -RedundantServerTopologyEnabled

The KCC makes redundant connections between the sites.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -Remove

Values to remove from attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -Replace

Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone = '01', '02' }. An empty value is an error: use -Clear.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -ReplicationSchedule

When it replicates: what the property ReplicationSchedule of another object gives, an ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days = 1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value the quarters of each hour as bits), or a number of 0 to 15 for every hour. It is the schedule of the connections the KCC makes within the site.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -ScheduleHashingEnabled

The connections with the other sites start at spread times within the schedule.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -TopologyCleanupEnabled

The KCC deletes the connections that are no longer needed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -TopologyDetectStaleEnabled

The KCC replaces the domain controllers that do not answer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -TopologyMinimumHopsEnabled

The KCC adds connections so that a change goes through three domain controllers at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -UniversalGroupCachingEnabled

The domain controllers of the site keep the universal groups of the users who log on: no global catalog is needed each time.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -UniversalGroupCachingRefreshSite

Site whose global catalog gives these universal groups: a name, a distinguished name, a GUID or an object. $null: the nearest one.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -WindowsServer2000BridgeheadSelectionMethodEnabled

One bridgehead server is chosen for the site, as Windows 2000 does, instead of sharing the connections out.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -WindowsServer2000KCCISTGSelectionBehaviorEnabled

The generator of the topology is chosen as Windows 2000 does.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -WindowsServer2003KCCBehaviorEnabled

The KCC works as the one of Windows Server 2003.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -WindowsServer2003KCCIgnoreScheduleEnabled

The KCC ignores the schedules of the site links.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -WindowsServer2003KCCSiteLinkBridgingEnabled

The bit NTDSSETTINGS_OPT_W2K3_BRIDGES_REQUIRED of the options of the site: only the site links that a bridge joins are transitive.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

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
Set-ADReplicationSite -Identity Lyon -AutomaticInterSiteTopologyGenerationEnabled $false
```

The KCC no longer makes the connections with the other sites.

### Example 2

```powershell
Get-ADReplicationSite -Filter * | Set-ADReplicationSite -ProtectedFromAccidentalDeletion $true
```

Protects all the sites from accidental deletion.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationSite`

## Related

- [Set-PSGPOReplicationSite](set-psgporeplicationsite.md)
- [Get-ADReplicationSite](get-adreplicationsite.md)
- [All the commands](../commands.md)
