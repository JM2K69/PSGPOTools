# Set-ADReplicationConnection

Changes a replication connection, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADReplicationConnection -Full` gives it._

## Syntax

```powershell
Set-ADReplicationConnection [-Identity] <Object> [-Add <hashtable>] [-Clear <string[]>] [-PassThru] [-Remove <hashtable>] [-Replace <hashtable>] [-ReplicateFromDirectoryServer <Object>] [-ReplicationSchedule <Object>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADReplicationConnection -Instance <Object> [-Clear <string[]>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the source or the schedule of a connection. One the KCC made becomes one made by hand: the KCC would put it back as it wants it. Microsoft's module has no command that makes or deletes a connection: New-PSGPOReplicationConnection and Remove-PSGPOReplicationConnection of HGPM do. What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) empties an attribute.

-Instance takes an object the Get command returned whose properties were changed, and writes only those. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The connection: a distinguished name, a GUID or a name, or an object another command returned. The connections made by hand often have the name of a server: when several have it, give the distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -Clear

LDAP names of the attributes to empty.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Instance

An object Get-ADReplicationConnection returned, with its properties changed: those changed are written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | Yes |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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

### -ReplicateFromDirectoryServer

Domain controller the connection replicates from: its name, a distinguished name, a GUID or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -ReplicationSchedule

When it replicates: what the property ReplicationSchedule of another object gives, an ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days = 1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value the quarters of each hour as bits), or a number of 0 to 15 for every hour.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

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
Get-ADReplicationConnection -Filter 'ReplicateToDirectoryServer -eq "DC2"' | Set-ADReplicationConnection -ReplicateFromDirectoryServer DC3
```

A domain controller replicates from another one.

### Example 2

```powershell
Set-ADReplicationConnection -Identity DC1 -ReplicationSchedule 1
```

A connection replicates in the first quarter of every hour.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationConnection`

## Related

- [Set-PSGPOReplicationConnection](set-psgporeplicationconnection.md)
- [Get-ADReplicationConnection](get-adreplicationconnection.md)
- [All the commands](../commands.md)
