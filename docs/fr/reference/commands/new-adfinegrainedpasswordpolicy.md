# New-ADFineGrainedPasswordPolicy

Makes a fine-grained password policy, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADFineGrainedPasswordPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADFineGrainedPasswordPolicy [-Name] <string> [-Precedence] <int> [-ComplexityEnabled <bool>] [-Description <string>] [-DisplayName <string>] [-Instance <Object>] [-LockoutDuration <timespan>] [-LockoutObservationWindow <timespan>] [-LockoutThreshold <int>] [-MaxPasswordAge <timespan>] [-MinPasswordAge <timespan>] [-MinPasswordLength <int>] [-OtherAttributes <hashtable>] [-PassThru] [-PasswordHistoryCount <int>] [-ProtectedFromAccidentalDeletion <bool>] [-ReversibleEncryptionEnabled <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a password settings object (PSO) in the container of the domain. It applies to nobody yet: Add-ADFineGrainedPasswordPolicySubject says to whom.

What is not given has the values of a new domain: 7 characters, 24 passwords remembered, complexity, 1 to 42 days, no lockout (30 minutes when a threshold is given), no reversible encryption. The settings are checked together before anything is written: a minimum age shorter than the maximum one, a count of failed logons reset before the end of the lockout. When an attribute of -OtherAttributes or -DisplayName is refused, the policy is deleted again. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the policy, 64 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -ComplexityEnabled

The password must be complex: three kinds of characters of four at least, and no part of the name of the user.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Description

Description of the policy (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -DisplayName

Display name of the policy (displayName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object Get-ADFineGrainedPasswordPolicy returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -LockoutDuration

How long an account stays locked out. Zero: until an administrator unlocks it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Oui |

### -LockoutObservationWindow

Time after which the count of failed logons is reset. Not longer than the lockout duration.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Oui |

### -LockoutThreshold

Number of failed logons that locks the account out. 0: never.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -MaxPasswordAge

How long a password is valid. Zero: it never expires.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Oui |

### -MinPasswordAge

How long a password must be kept before it is changed. Shorter than the maximum age.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Oui |

### -MinPasswordLength

Number of characters of a password at least, 0 to 255.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PasswordHistoryCount

Number of former passwords that cannot be used again.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -Precedence

Order of the policy, 1 or more: of two that apply to a user, the smaller one wins.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Oui | 2 | `0` | Oui |

### -ProtectedFromAccidentalDeletion

Protects the policy from accidental deletion, or no longer with $false.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -ReversibleEncryptionEnabled

The passwords are kept with reversible encryption, which is as good as in clear: leave it to $false.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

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
New-ADFineGrainedPasswordPolicy -Name Admins -Precedence 10 -MinPasswordLength 16 -LockoutThreshold 5 -ProtectedFromAccidentalDeletion $true
```

Makes a policy of 16 characters that locks an account out after 5 failed logons.

### Exemple 2

```powershell
New-ADFineGrainedPasswordPolicy Services 20 -MinPasswordLength 30 -MaxPasswordAge 0; Add-ADFineGrainedPasswordPolicySubject Services 'Service accounts'
```

Makes a policy whose passwords never expire, then applies it to a group.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy`

## Voir aussi

- [New-PSGPOFineGrainedPasswordPolicy](new-psgpofinegrainedpasswordpolicy.md)
- [Add-ADFineGrainedPasswordPolicySubject](add-adfinegrainedpasswordpolicysubject.md)
- [Toutes les commandes](../commands.md)
