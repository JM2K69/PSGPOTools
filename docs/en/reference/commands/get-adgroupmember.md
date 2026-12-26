# Get-ADGroupMember

Gets the members of a group, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADGroupMember -Full` gives it._

## Syntax

```powershell
Get-ADGroupMember [-Identity] <Object> [-Recursive] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the users, the groups, the computers and the service accounts of a group, those whose primary group it is included; not the contacts, as with Microsoft's module (the property Members of Get-ADGroup has them). With -Recursive, what the groups in it hold too, once each, and not these groups. A member of another domain of the forest is not found: HGPM searches the domain of the group.

## Parameters

### -Identity

The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Recursive

The members of the groups in the group too, at any depth, without these groups.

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

## Examples

### Example 1

```powershell
Get-ADGroupMember -Identity 'Domain Admins' -Recursive
```

Every account that is an administrator of the domain, by any group.

### Example 2

```powershell
Get-ADGroupMember 'Sales' | Where-Object ObjectClass -EQ 'user' | Get-ADUser -Properties Office
```

The users of a group, with their office.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Related

- [Get-PSGPOObjectProperty](get-psgpoobjectproperty.md)
- [Add-ADGroupMember](add-adgroupmember.md)
- [All the commands](../commands.md)
