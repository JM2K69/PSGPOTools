# Get-ADPrincipalGroupMembership

Gets the groups an account is in, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADPrincipalGroupMembership -Full` gives it._

## Syntax

```powershell
Get-ADPrincipalGroupMembership [-Identity] <Object> [-ResourceContextPartition <string>] [-ResourceContextServer <string>] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the groups a user, a computer, a service account or a group is a member of, its primary group included; not the groups these groups are in. The groups of the domain only.

## Parameters

### -Identity

The account or the group: a distinguished name, a GUID, a SID or an account name (that of a computer ends with $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -ResourceContextPartition

Distinguished name of the naming context whose groups are searched. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ResourceContextServer

Domain controller whose groups are searched. By default, -Server.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Get-ADPrincipalGroupMembership -Identity jdoe
```

The groups of a user.

### Example 2

```powershell
Get-ADPrincipalGroupMembership jdoe | Where-Object Name -NE 'Domain Users' | Add-ADGroupMember -Members asmith
```

Puts a user in the groups of another one.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Related

- [Get-PSGPOObjectProperty](get-psgpoobjectproperty.md)
- [Add-ADPrincipalGroupMembership](add-adprincipalgroupmembership.md)
- [All the commands](../commands.md)
