# Set-ADDefaultDomainPasswordPolicy

Changes the password policy of a domain, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADDefaultDomainPasswordPolicy -Full` gives it._

## Syntax

```powershell
Set-ADDefaultDomainPasswordPolicy [-Identity] <Object> [-ComplexityEnabled <bool>] [-LockoutDuration <timespan>] [-LockoutObservationWindow <timespan>] [-LockoutThreshold <int>] [-MaxPasswordAge <timespan>] [-MinPasswordAge <timespan>] [-MinPasswordLength <int>] [-PassThru] [-PasswordHistoryCount <int>] [-ReversibleEncryptionEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the password and lockout policy of a domain in the attributes of its head (minPwdLength, maxPwdAge, pwdProperties...), as Microsoft's command does. The settings are checked together before anything is written, and the other bits of pwdProperties are kept.

On a Windows domain a group policy sets the same values: Default Domain Policy, or another one linked to the domain. The PDC emulator applies it again and puts its values back in the head: change that group policy too, or what this command writes does not last. HGPM says it in a warning.

On a Samba domain the head is what counts: samba-tool domain passwordsettings writes the same attributes. A group policy only changes it when the domain controllers apply them (apply group policies = yes in smb.conf).

The change is written to the audit log of HGPM.

## Parameters

### -Identity

The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID, or what Get-ADDomain returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -ComplexityEnabled

The password must be complex: three kinds of characters of four at least, and no part of the name of the user.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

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
Set-ADDefaultDomainPasswordPolicy -Identity example.com -MinPasswordLength 12 -PasswordHistoryCount 24
```

Asks for 12 characters in the domain.

### Example 2

```powershell
Get-ADDefaultDomainPasswordPolicy | Set-ADDefaultDomainPasswordPolicy -LockoutThreshold 10 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00 -WhatIf
```

Says what would be changed, and changes nothing.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADDefaultDomainPasswordPolicy`

## Related

- [Set-PSGPOObject](set-psgpoobject.md)
- [Get-ADDefaultDomainPasswordPolicy](get-addefaultdomainpasswordpolicy.md)
- [All the commands](../commands.md)
