# Remove-ADFineGrainedPasswordPolicy

Deletes a fine-grained password policy, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADFineGrainedPasswordPolicy -Full` gives it._

## Syntax

```powershell
Remove-ADFineGrainedPasswordPolicy [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a password settings object (PSO): those it applied to get the next one that applies to them, or the policy of the domain. It asks for a confirmation; a script passes -Confirm:$false. A policy protected from accidental deletion is refused: clear its protection first. The change is written to the audit log of HGPM.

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
Remove-ADFineGrainedPasswordPolicy -Identity Test
```

Deletes a policy, after a confirmation.

### Example 2

```powershell
Get-ADFineGrainedPasswordPolicy -Filter 'Name -like "tmp-*"' | Remove-ADFineGrainedPasswordPolicy -Confirm:$false
```

Deletes several policies without asking.

## Related

- [Remove-PSGPOFineGrainedPasswordPolicy](remove-psgpofinegrainedpasswordpolicy.md)
- [Set-ADFineGrainedPasswordPolicy](set-adfinegrainedpasswordpolicy.md)
- [All the commands](../commands.md)
