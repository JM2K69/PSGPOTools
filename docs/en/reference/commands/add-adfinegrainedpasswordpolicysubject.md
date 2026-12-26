# Add-ADFineGrainedPasswordPolicySubject

Applies a fine-grained password policy to users and groups, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Add-ADFineGrainedPasswordPolicySubject -Full` gives it._

## Syntax

```powershell
Add-ADFineGrainedPasswordPolicySubject [-Identity] <Object> [-Subjects] <Object[]> [-Partition <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Applies a password settings object (PSO) to users and to groups. The members of a group get it when the group is a global security group (on Samba, any security group that is not a builtin one): HGPM warns about the others. A computer or another object is refused. One that has the policy already is left.

All the subjects of a call are looked for first: when one is not there, nothing is changed. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The password policy: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | No |

### -Partition

Distinguished name of the naming context where the policy is looked for when -Identity is not a distinguished name. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Subjects

Users and groups: distinguished names, GUIDs, SIDs, account names or objects.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | Yes | 2 | None | Yes |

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
Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects 'Domain Admins', jdoe
```

Applies the policy to a group and a user.

### Example 2

```powershell
Get-ADGroup -Filter 'Name -like "Tier0*"' | Add-ADFineGrainedPasswordPolicySubject Admins
```

Applies the policy to several groups.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy`

## Related

- [Add-PSGPOFineGrainedPasswordPolicySubject](add-psgpofinegrainedpasswordpolicysubject.md)
- [Get-ADFineGrainedPasswordPolicySubject](get-adfinegrainedpasswordpolicysubject.md)
- [All the commands](../commands.md)
