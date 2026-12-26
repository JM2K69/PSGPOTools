# New-ADUser

Makes a user, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADUser -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADUser [-Name] <string> [-AccountExpirationDate <datetime>] [-AccountNotDelegated <bool>] [-AccountPassword <securestring>] [-AllowReversiblePasswordEncryption <bool>] [-AuthenticationPolicy <Object>] [-AuthenticationPolicySilo <Object>] [-CannotChangePassword <bool>] [-Certificates <X509Certificate[]>] [-ChangePasswordAtLogon <bool>] [-City <string>] [-Company <string>] [-CompoundIdentitySupported <bool>] [-Country <string>] [-Department <string>] [-Description <string>] [-DisplayName <string>] [-Division <string>] [-EmailAddress <string>] [-EmployeeID <string>] [-EmployeeNumber <string>] [-Enabled <bool>] [-Fax <string>] [-GivenName <string>] [-HomeDirectory <string>] [-HomeDrive <string>] [-HomePage <string>] [-HomePhone <string>] [-Initials <string>] [-Instance <Object>] [-KerberosEncryptionType <string[]>] [-LogonWorkstations <string>] [-Manager <Object>] [-MobilePhone <string>] [-Office <string>] [-OfficePhone <string>] [-Organization <string>] [-OtherAttributes <hashtable>] [-OtherName <string>] [-PassThru] [-PasswordNeverExpires <bool>] [-PasswordNotRequired <bool>] [-Path <string>] [-POBox <string>] [-PostalCode <string>] [-PrincipalsAllowedToDelegateToAccount <Object[]>] [-ProfilePath <string>] [-SamAccountName <string>] [-ScriptPath <string>] [-ServicePrincipalNames <string[]>] [-SmartcardLogonRequired <bool>] [-State <string>] [-StreetAddress <string>] [-Surname <string>] [-Title <string>] [-TrustedForDelegation <bool>] [-Type <string>] [-UserPrincipalName <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a user in -Path, by default in the container Users of the domain. Without -SamAccountName its account name is -Name. A user is disabled unless -Enabled $true and -AccountPassword are given.

The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM. Microsoft's module leaves a disabled user when its password is refused; HGPM leaves nothing. An enabled user without a password is refused before anything is made, unless -PasswordNotRequired $true.

## Paramètres

### -Name

Name of the user (its cn), 64 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -AccountExpirationDate

When the account expires, in local time. On an account that exists, $null: never.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -AccountNotDelegated

The account cannot be delegated (sensitive).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -AccountPassword

Password of the account. The policy of the domain checks it: when it is refused, nothing is made.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SecureString` | Non | Nommé | Aucune | Oui |

### -AllowReversiblePasswordEncryption

The password is kept with reversible encryption.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -AuthenticationPolicy

Authentication policy of the account, by its name or its distinguished name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -AuthenticationPolicySilo

Authentication policy silo of the account, by its name or its distinguished name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -CannotChangePassword

The user cannot change its password: the permission is denied on the account, as Active Directory Users and Computers does.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Certificates

Certificates of the account.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `X509Certificate[]` | Non | Nommé | Aucune | Oui |

### -ChangePasswordAtLogon

The password must be changed at the next logon ($false: no longer). Not with -PasswordNeverExpires.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -City

City (l).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Company

Company (company).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -CompoundIdentitySupported

The account supports the authorization data of its device (compound identity).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Country

Country, by its two letters (c).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Department

Department (department).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Description

Description (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -DisplayName

Display name (displayName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Division

Division (division).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -EmailAddress

E-mail address (mail).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -EmployeeID

Employee ID (employeeID).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -EmployeeNumber

Employee number (employeeNumber).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Enabled

The account is enabled.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Fax

Fax number (facsimileTelephoneNumber).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -GivenName

First name (givenName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -HomeDirectory

Home folder, a path or a share (homeDirectory).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -HomeDrive

Letter the home folder is connected to, H: (homeDrive).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -HomePage

Web page (wWWHomePage).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -HomePhone

Home telephone number (homePhone).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Initials

Initials (initials).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object whose properties are taken for the new one (a template): a user Get-ADUser returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -KerberosEncryptionType

Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Oui |

### -LogonWorkstations

Computers the user may log on to, separated by commas (userWorkstations).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Manager

Manager of the user: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -MobilePhone

Mobile telephone number (mobile).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Office

Office (physicalDeliveryOfficeName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -OfficePhone

Telephone number (telephoneNumber).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Organization

Organization (o).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -OtherName

Other name, a middle name for instance (middleName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PasswordNeverExpires

The password never expires.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -PasswordNotRequired

No password is required.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Path

Distinguished name of the container of the user. By default, the container Users of the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -POBox

Post office box (postOfficeBox).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -PostalCode

Postal code (postalCode).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -PrincipalsAllowedToDelegateToAccount

Accounts that may act on behalf of others to this one (resource-based constrained delegation). $null removes them all.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Non | Nommé | Aucune | Oui |

### -ProfilePath

Path of the roaming profile (profilePath).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -SamAccountName

Account name before Windows 2000 (sAMAccountName), 20 characters at most. By default, -Name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -ScriptPath

Logon script (scriptPath).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -ServicePrincipalNames

Service principal names of the account.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Oui |

### -SmartcardLogonRequired

A smart card is required for an interactive logon.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -State

State or province (st).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -StreetAddress

Street address (streetAddress for a user, street for an organizational unit).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Surname

Last name (sn).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Title

Job title (title).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -TrustedForDelegation

The account is trusted for Kerberos delegation to any service (unconstrained).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -Type

Class of the user: user (the default), or a class made from it (inetOrgPerson).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -UserPrincipalName

User logon name, name@suffix (userPrincipalName). None by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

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
New-ADUser -Name 'John Doe' -SamAccountName jdoe -Path 'OU=Users,OU=Paris,DC=example,DC=com' -AccountPassword (Read-Host -AsSecureString) -Enabled $true
```

Makes an enabled user.

### Exemple 2

```powershell
Import-Csv users.csv | New-ADUser -OtherAttributes @{ extensionAttribute1 = 'import' }
```

Makes a user for each line of a file, whose columns have the names of the parameters.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADUser`

## Voir aussi

- [New-PSGPOUser](new-psgpouser.md)
- [Set-ADUser](set-aduser.md)
- [Toutes les commandes](../commands.md)
