# Set-ADDefaultDomainPasswordPolicy

Changes the password policy of a domain, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Set-ADDefaultDomainPasswordPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-ADDefaultDomainPasswordPolicy [-Identity] <Object> [-ComplexityEnabled <bool>] [-LockoutDuration <timespan>] [-LockoutObservationWindow <timespan>] [-LockoutThreshold <int>] [-MaxPasswordAge <timespan>] [-MinPasswordAge <timespan>] [-MinPasswordLength <int>] [-PassThru] [-PasswordHistoryCount <int>] [-ReversibleEncryptionEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the password and lockout policy of a domain in the attributes of its head (minPwdLength, maxPwdAge, pwdProperties...), as Microsoft's command does. The settings are checked together before anything is written, and the other bits of pwdProperties are kept.

On a Windows domain a group policy sets the same values: Default Domain Policy, or another one linked to the domain. The PDC emulator applies it again and puts its values back in the head: change that group policy too, or what this command writes does not last. HGPM says it in a warning.

On a Samba domain the head is what counts: samba-tool domain passwordsettings writes the same attributes. A group policy only changes it when the domain controllers apply them (apply group policies = yes in smb.conf).

The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID, or what Get-ADDomain returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -ComplexityEnabled

The password must be complex: three kinds of characters of four at least, and no part of the name of the user.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Non |

### -LockoutDuration

How long an account stays locked out. Zero: until an administrator unlocks it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -LockoutObservationWindow

Time after which the count of failed logons is reset. Not longer than the lockout duration.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -LockoutThreshold

Number of failed logons that locks the account out. 0: never.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -MaxPasswordAge

How long a password is valid. Zero: it never expires.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -MinPasswordAge

How long a password must be kept before it is changed. Shorter than the maximum age.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -MinPasswordLength

Number of characters of a password at least, 0 to 255.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PasswordHistoryCount

Number of former passwords that cannot be used again.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -ReversibleEncryptionEnabled

The passwords are kept with reversible encryption, which is as good as in clear: leave it to $false.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Non |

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

### -WhatIf

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Confirm

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Set-ADDefaultDomainPasswordPolicy -Identity example.com -MinPasswordLength 12 -PasswordHistoryCount 24
```

Asks for 12 characters in the domain.

### Exemple 2

```powershell
Get-ADDefaultDomainPasswordPolicy | Set-ADDefaultDomainPasswordPolicy -LockoutThreshold 10 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00 -WhatIf
```

Says what would be changed, and changes nothing.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADDefaultDomainPasswordPolicy`

## Voir aussi

- [Set-PSGPOObject](set-psgpoobject.md)
- [Get-ADDefaultDomainPasswordPolicy](get-addefaultdomainpasswordpolicy.md)
- [Toutes les commandes](../commands.md)
