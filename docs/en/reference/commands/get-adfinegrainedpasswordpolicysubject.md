# Get-ADFineGrainedPasswordPolicySubject

Gets the users and groups a fine-grained password policy applies to, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADFineGrainedPasswordPolicySubject -Full` gives it._

## Syntax

```powershell
Get-ADFineGrainedPasswordPolicySubject [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the users and the groups a password settings object (PSO) is applied to directly, not the members of these groups. They have the properties of Get-ADObject for an account (Name, SamAccountName, SID, ObjectClass). HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Parameters

### -Identity

The password policy: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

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
Get-ADFineGrainedPasswordPolicySubject -Identity Admins
```

Who the policy applies to.

### Example 2

```powershell
Get-ADFineGrainedPasswordPolicy -Filter * | Get-ADFineGrainedPasswordPolicySubject | Where-Object ObjectClass -eq user
```

The users a policy is applied to one by one.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Related

- [Get-PSGPOFineGrainedPasswordPolicy](get-psgpofinegrainedpasswordpolicy.md)
- [Add-ADFineGrainedPasswordPolicySubject](add-adfinegrainedpasswordpolicysubject.md)
- [All the commands](../commands.md)
