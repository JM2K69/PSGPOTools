# Search-ADAccount

Finds accounts by their state, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Search-ADAccount -Full` gives it._

## Syntax

```powershell
Search-ADAccount -AccountDisabled [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Search-ADAccount -AccountExpired [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Search-ADAccount -AccountExpiring [-DateTime <datetime>] [-TimeSpan <timespan>] [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Search-ADAccount -AccountInactive [-DateTime <datetime>] [-TimeSpan <timespan>] [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Search-ADAccount -LockedOut [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Search-ADAccount -PasswordExpired [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Search-ADAccount -PasswordNeverExpires [-ComputersOnly] [-UsersOnly] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the users, the computers and the service accounts that are disabled, expired, about to expire, inactive, locked out, or whose password has expired or never expires. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

LockedOut and PasswordExpired are what the domain controller computes now. An account is inactive by lastLogonTimestamp, replicated up to two weeks late, and one that never logged on is inactive too. Without -DateTime nor -TimeSpan, -AccountExpiring looks 10 days ahead, -AccountInactive 15 days back.

## Parameters

### -AccountDisabled

The disabled accounts.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -AccountExpired

The accounts that have expired.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -AccountExpiring

The accounts that expire before -DateTime, or within -TimeSpan (10 days by default).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -AccountInactive

The accounts that have not logged on since -DateTime, or for -TimeSpan (15 days by default).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -LockedOut

The accounts locked out.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -PasswordExpired

The accounts whose password has expired, or must be changed at the next logon.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -PasswordNeverExpires

The accounts whose password never expires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -DateTime

A time, in local time, for -AccountExpiring and -AccountInactive.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -TimeSpan

A time from now for -AccountExpiring, before now for -AccountInactive: 90.00:00:00 for 90 days.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -ComputersOnly

The computers only.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -UsersOnly

The users only.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -ResultPageSize

Number of objects the domain controller gives at a time. By default, 500.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -ResultSetSize

Number of objects to return at most. By default ($null), all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -SearchBase

Distinguished name of the container to search. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -SearchScope

Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the default: all that is below it).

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
Search-ADAccount -LockedOut
```

The accounts locked out.

### Example 2

```powershell
Search-ADAccount -AccountInactive -TimeSpan 90.00:00:00 -UsersOnly | Where-Object Enabled
```

The enabled users that have not logged on for 90 days.

### Example 3

```powershell
Search-ADAccount -AccountExpiring -DateTime '1/31/2027' -SearchBase 'OU=Trainees,DC=example,DC=com'
```

The accounts of an organizational unit that expire before a date.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADAccount`

## Related

- [Find-PSGPOObject](find-psgpoobject.md)
- [Unlock-ADAccount](unlock-adaccount.md)
- [All the commands](../commands.md)
