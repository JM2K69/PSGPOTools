# Set-ADFineGrainedPasswordPolicy

Changes a fine-grained password policy, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADFineGrainedPasswordPolicy -Full` gives it._

## Syntax

```powershell
Set-ADFineGrainedPasswordPolicy [-Identity] <Object> [-Add <hashtable>] [-Clear <string[]>] [-ComplexityEnabled <bool>] [-Description <string>] [-DisplayName <string>] [-LockoutDuration <timespan>] [-LockoutObservationWindow <timespan>] [-LockoutThreshold <int>] [-MaxPasswordAge <timespan>] [-MinPasswordAge <timespan>] [-MinPasswordLength <int>] [-PassThru] [-PasswordHistoryCount <int>] [-Precedence <int>] [-ProtectedFromAccidentalDeletion <bool>] [-Remove <hashtable>] [-Replace <hashtable>] [-ReversibleEncryptionEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADFineGrainedPasswordPolicy -Instance <Object> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the settings of a password settings object (PSO). They are checked together before anything is written, as New-ADFineGrainedPasswordPolicy does. What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) empties an attribute.

-Instance takes an object the Get command returned whose properties were changed, and writes only those. Who the policy applies to is changed by Add-ADFineGrainedPasswordPolicySubject and Remove-ADFineGrainedPasswordPolicySubject. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The password policy: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -Clear

LDAP names of the attributes to empty.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -ComplexityEnabled

The password must be complex: three kinds of characters of four at least, and no part of the name of the user.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -Description

Description of the policy (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DisplayName

Display name of the policy (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Instance

An object Get-ADFineGrainedPasswordPolicy returned, with its properties changed: those changed are written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | No |

### -LockoutDuration

How long an account stays locked out. Zero: until an administrator unlocks it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | None | No |

### -LockoutObservationWindow

Time after which the count of failed logons is reset. Not longer than the lockout duration.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | None | No |

### -LockoutThreshold

Number of failed logons that locks the account out. 0: never.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -MaxPasswordAge

How long a password is valid. Zero: it never expires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | None | No |

### -MinPasswordAge

How long a password must be kept before it is changed. Shorter than the maximum age.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | None | No |

### -MinPasswordLength

Number of characters of a password at least, 0 to 255.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PasswordHistoryCount

Number of former passwords that cannot be used again.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Precedence

Order of the policy, 1 or more: of two that apply to a user, the smaller one wins.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -ProtectedFromAccidentalDeletion

Protects the policy from accidental deletion, or no longer with $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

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

### -ReversibleEncryptionEnabled

The passwords are kept with reversible encryption, which is as good as in clear: leave it to $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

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
Set-ADFineGrainedPasswordPolicy -Identity Admins -MinPasswordLength 20 -MaxPasswordAge 180.00:00:00
```

Asks for 20 characters, changed every 180 days.

### Example 2

```powershell
Get-ADFineGrainedPasswordPolicy -Filter 'LockoutThreshold -eq 0' | Set-ADFineGrainedPasswordPolicy -LockoutThreshold 10 -WhatIf
```

Says which policies would get a lockout.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy`

## Related

- [Set-PSGPOFineGrainedPasswordPolicy](set-psgpofinegrainedpasswordpolicy.md)
- [Get-ADFineGrainedPasswordPolicy](get-adfinegrainedpasswordpolicy.md)
- [All the commands](../commands.md)
