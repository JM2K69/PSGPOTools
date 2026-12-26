# New-ADReplicationSite

Makes a site, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADReplicationSite -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADReplicationSite [-Name] <string> [-AutomaticInterSiteTopologyGenerationEnabled <bool>] [-AutomaticTopologyGenerationEnabled <bool>] [-Description <string>] [-Instance <Object>] [-InterSiteTopologyGenerator <Object>] [-ManagedBy <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-ProtectedFromAccidentalDeletion <bool>] [-RedundantServerTopologyEnabled <bool>] [-ReplicationSchedule <Object>] [-ScheduleHashingEnabled <bool>] [-TopologyCleanupEnabled <bool>] [-TopologyDetectStaleEnabled <bool>] [-TopologyMinimumHopsEnabled <bool>] [-UniversalGroupCachingEnabled <bool>] [-UniversalGroupCachingRefreshSite <Object>] [-WindowsServer2000BridgeheadSelectionMethodEnabled <bool>] [-WindowsServer2000KCCISTGSelectionBehaviorEnabled <bool>] [-WindowsServer2003KCCBehaviorEnabled <bool>] [-WindowsServer2003KCCIgnoreScheduleEnabled <bool>] [-WindowsServer2003KCCSiteLinkBridgingEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a site with its NTDS Site Settings and its container of servers. It is in no site link yet: Set-ADReplicationSiteLink -SitesIncluded @{ Add = ... } puts it in one. A Samba domain has its own KCC, which reads some of these options only. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the site: letters, digits and hyphens, 63 at most, as the domain controllers register it in the DNS.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -AutomaticInterSiteTopologyGenerationEnabled

The KCC makes the connections with the other sites.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -AutomaticTopologyGenerationEnabled

The KCC makes the connections within the site.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Description

Description of the site (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object Get-ADReplicationSite returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -InterSiteTopologyGenerator

Domain controller that makes the connections with the other sites: its name, a distinguished name, a GUID or an object. The domain controllers choose another one when it does not answer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -ProtectedFromAccidentalDeletion

Protects the site from accidental deletion, or no longer with $false.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -RedundantServerTopologyEnabled

The KCC makes redundant connections between the sites.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -ReplicationSchedule

When it replicates: what the property ReplicationSchedule of another object gives, an ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days = 1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value the quarters of each hour as bits), or a number of 0 to 15 for every hour. It is the schedule of the connections the KCC makes within the site.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -ScheduleHashingEnabled

The connections with the other sites start at spread times within the schedule.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -TopologyCleanupEnabled

The KCC deletes the connections that are no longer needed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -TopologyDetectStaleEnabled

The KCC replaces the domain controllers that do not answer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -TopologyMinimumHopsEnabled

The KCC adds connections so that a change goes through three domain controllers at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -UniversalGroupCachingEnabled

The domain controllers of the site keep the universal groups of the users who log on: no global catalog is needed each time.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -UniversalGroupCachingRefreshSite

Site whose global catalog gives these universal groups: a name, a distinguished name, a GUID or an object. $null: the nearest one.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -WindowsServer2000BridgeheadSelectionMethodEnabled

One bridgehead server is chosen for the site, as Windows 2000 does, instead of sharing the connections out.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -WindowsServer2000KCCISTGSelectionBehaviorEnabled

The generator of the topology is chosen as Windows 2000 does.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -WindowsServer2003KCCBehaviorEnabled

The KCC works as the one of Windows Server 2003.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -WindowsServer2003KCCIgnoreScheduleEnabled

The KCC ignores the schedules of the site links.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -WindowsServer2003KCCSiteLinkBridgingEnabled

The bit NTDSSETTINGS_OPT_W2K3_BRIDGES_REQUIRED of the options of the site: only the site links that a bridge joins are transitive.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -WhatIf

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Confirm

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
New-ADReplicationSite -Name Lyon -Description 'Lyon office'
```

Makes a site.

### Exemple 2

```powershell
New-ADReplicationSite Lyon -UniversalGroupCachingEnabled $true -UniversalGroupCachingRefreshSite Paris -PassThru
```

Makes a site whose domain controllers keep the universal groups, and returns it.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationSite`

## Voir aussi

- [New-PSGPOReplicationSite](new-psgporeplicationsite.md)
- [Set-ADReplicationSiteLink](set-adreplicationsitelink.md)
- [Toutes les commandes](../commands.md)
