# Search-ADAccount

Finds accounts by their state, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Search-ADAccount -Full` la donne (en anglais)._

## Syntaxe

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

## Paramètres

### -AccountDisabled

The disabled accounts.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -AccountExpired

The accounts that have expired.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -AccountExpiring

The accounts that expire before -DateTime, or within -TimeSpan (10 days by default).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -AccountInactive

The accounts that have not logged on since -DateTime, or for -TimeSpan (15 days by default).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -LockedOut

The accounts locked out.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -PasswordExpired

The accounts whose password has expired, or must be changed at the next logon.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -PasswordNeverExpires

The accounts whose password never expires.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -DateTime

A time, in local time, for -AccountExpiring and -AccountInactive.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Non |

### -TimeSpan

A time from now for -AccountExpiring, before now for -AccountInactive: 90.00:00:00 for 90 days.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Non |

### -ComputersOnly

The computers only.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -UsersOnly

The users only.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -ResultPageSize

Number of objects the domain controller gives at a time. By default, 500.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -ResultSetSize

Number of objects to return at most. By default ($null), all of them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Non |

### -SearchBase

Distinguished name of the container to search. By default, the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -SearchScope

Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the default: all that is below it).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Search-ADAccount -LockedOut
```

The accounts locked out.

### Exemple 2

```powershell
Search-ADAccount -AccountInactive -TimeSpan 90.00:00:00 -UsersOnly | Where-Object Enabled
```

The enabled users that have not logged on for 90 days.

### Exemple 3

```powershell
Search-ADAccount -AccountExpiring -DateTime '1/31/2027' -SearchBase 'OU=Trainees,DC=example,DC=com'
```

The accounts of an organizational unit that expire before a date.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADAccount`

## Voir aussi

- [Find-PSGPOObject](find-psgpoobject.md)
- [Unlock-ADAccount](unlock-adaccount.md)
- [Toutes les commandes](../commands.md)
