# New-ADGroup

Makes a group, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADGroup -Full` gives it._

## Syntax

```powershell
New-ADGroup [-Name] <string> [-GroupScope] <string> [-Description <string>] [-DisplayName <string>] [-GroupCategory <string>] [-HomePage <string>] [-Instance <Object>] [-ManagedBy <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-Path <string>] [-SamAccountName <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a group in -Path, by default in the container Users of the domain: a security group unless -GroupCategory says otherwise. Without -SamAccountName its account name is -Name.

The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Parameters

### -Name

Name of the group (its cn), 64 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -GroupScope

DomainLocal (or 0), Global (or 1) or Universal (or 2).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | Yes |

### -Description

Description (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -DisplayName

Display name (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -GroupCategory

Security (or 1, the default), a group permissions are given to, or Distribution (or 0), a mailing list.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -HomePage

Web page (wWWHomePage).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Instance

An object whose properties are taken for the new one (a template): a group Get-ADGroup returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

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

### -Path

Distinguished name of the container of the group. By default, the container Users of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -SamAccountName

Account name (sAMAccountName), 256 characters at most. By default, -Name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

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
New-ADGroup -Name 'L-S-T0_Logon' -GroupScope DomainLocal -Path 'OU=Groups,DC=example,DC=com' -Description 'Logon on the tier 0'
```

Makes a domain local security group.

### Example 2

```powershell
New-ADGroup 'News' Universal -GroupCategory Distribution -OtherAttributes @{ mail = 'news@example.com' }
```

Makes a distribution group with an e-mail address.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Related

- [New-PSGPOGroup](new-psgpogroup.md)
- [Add-ADGroupMember](add-adgroupmember.md)
- [All the commands](../commands.md)
