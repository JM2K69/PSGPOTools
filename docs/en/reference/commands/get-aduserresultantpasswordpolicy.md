# Get-ADUserResultantPasswordPolicy

Gets the fine-grained password policy a user gets, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADUserResultantPasswordPolicy -Full` gives it._

## Syntax

```powershell
Get-ADUserResultantPasswordPolicy [-Identity] <Object> [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the password settings object (PSO) that applies to a user, directly or by its groups, as the domain controller says it (msDS-ResultantPSO). Nothing is returned when none applies: the user has the policy of the domain, Get-ADDefaultDomainPasswordPolicy. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Parameters

### -Identity

The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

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
Get-ADUserResultantPasswordPolicy -Identity jdoe
```

The policy of a user.

### Example 2

```powershell
Get-ADGroupMember 'Domain Admins' | Get-ADUserResultantPasswordPolicy | Select-Object -Unique Name
```

The policies the administrators have.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy`

## Related

- [Get-PSGPOResultantPasswordPolicy](get-psgporesultantpasswordpolicy.md)
- [Get-ADFineGrainedPasswordPolicy](get-adfinegrainedpasswordpolicy.md)
- [All the commands](../commands.md)
