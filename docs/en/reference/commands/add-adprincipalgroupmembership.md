# Add-ADPrincipalGroupMembership

Adds an account to groups, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Add-ADPrincipalGroupMembership -Full` gives it._

## Syntax

```powershell
Add-ADPrincipalGroupMembership [-Identity] <Object> [-MemberOf] <Object[]> [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Adds a user, a computer, a service account or a group to one or several groups. When one of the groups is not found, it is added to none. A group it is in already is left. The change is written to the audit log of HGPM, group by group.

## Parameters

### -Identity

The account or the group: a distinguished name, a GUID, a SID or an account name (that of a computer ends with $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -MemberOf

The groups: a distinguished name, a GUID, a SID or an account name (sAMAccountName) for each, or objects another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | Yes | 2 | None | No |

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
Add-ADPrincipalGroupMembership -Identity jdoe -MemberOf 'Sales', 'Paris'
```

Adds a user to two groups.

### Example 2

```powershell
Get-ADUser -Filter 'City -eq "Paris"' | Add-ADPrincipalGroupMembership -MemberOf 'Paris'
```

Adds the users of a city to a group.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Related

- [Add-PSGPOGroupMember](add-psgpogroupmember.md)
- [Get-ADPrincipalGroupMembership](get-adprincipalgroupmembership.md)
- [All the commands](../commands.md)
