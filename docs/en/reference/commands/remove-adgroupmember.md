# Remove-ADGroupMember

Removes members from a group, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADGroupMember -Full` gives it._

## Syntax

```powershell
Remove-ADGroupMember [-Identity] <Object> [-Members] <Object[]> [-DisablePermissiveModify] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Removes users, groups, computers or service accounts from a group. It asks for a confirmation; a script passes -Confirm:$false. When one of them is not found, none is removed. What is not a member is left, unless -DisablePermissiveModify. An account is not removed from its primary group. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Members

What to remove: a distinguished name, a GUID, a SID, an account name (that of a computer ends with $) or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | Yes | 2 | None | No |

### -DisablePermissiveModify

Refuses the change when one of them is already as asked (a member, or not one). By default they are left as they are.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
Remove-ADGroupMember -Identity 'Domain Admins' -Members jdoe
```

Removes a user from a group, after a confirmation.

### Example 2

```powershell
Remove-ADGroupMember 'Project' -Members (Get-ADGroupMember 'Project') -Confirm:$false
```

Empties a group without asking.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Related

- [Remove-PSGPOGroupMember](remove-psgpogroupmember.md)
- [Add-ADGroupMember](add-adgroupmember.md)
- [All the commands](../commands.md)
