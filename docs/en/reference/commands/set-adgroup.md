# Set-ADGroup

Changes a group, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADGroup -Full` gives it._

## Syntax

```powershell
Set-ADGroup [-Identity] <Object> [-Description <string>] [-DisplayName <string>] [-GroupCategory <string>] [-GroupScope <string>] [-HomePage <string>] [-ManagedBy <Object>] [-SamAccountName <string>] [-Add <hashtable>] [-Remove <hashtable>] [-Replace <hashtable>] [-Clear <string[]>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADGroup -Instance <Object> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the properties of a group: its description, its manager, its scope, its category. The domain controller refuses the changes of scope the directory does not allow (global to domain local goes through universal).

What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its attribute.

-Instance takes an object a Get-AD command returned whose properties were changed, and writes only those: a property that was not read is not on the object, and cannot be set there. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Instance

An object Get-ADGroup returned, with its properties changed: those changed are written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | No |

### -Description

Description (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DisplayName

Display name (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -GroupCategory

Security (or 1), a group permissions are given to, or Distribution (or 0), a mailing list.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -GroupScope

DomainLocal (or 0), Global (or 1) or Universal (or 2).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -HomePage

Web page (wWWHomePage).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -SamAccountName

Account name before Windows 2000 (sAMAccountName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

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

### -Clear

LDAP names of the attributes to empty.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Set-ADGroup -Identity 'L-S-T0_Logon' -Description 'Logon on the tier 0' -ManagedBy 'Domain Admins'
```

Changes the description and the manager of a group.

### Example 2

```powershell
Get-ADGroup 'Sales' | Set-ADGroup -GroupScope Universal -PassThru
```

Makes a group universal and returns it.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Related

- [Set-PSGPOObject](set-psgpoobject.md)
- [Add-ADGroupMember](add-adgroupmember.md)
- [All the commands](../commands.md)
