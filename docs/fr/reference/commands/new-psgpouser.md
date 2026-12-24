# New-PSGPOUser

Creates a user, as New User of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help New-PSGPOUser -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOUser [-Name] <string> -Path <string> [-GivenName <string>] [-Surname <string>] [-DisplayName <string>] [-SamAccountName <string>] [-UserPrincipalName <string>] [-Description <string>] [-EmailAddress <string>] [-AccountPassword <securestring>] [-ChangePasswordAtLogon] [-PasswordNeverExpires] [-Disabled] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOUser [-Name] <string> -Path <string> -GeneratePassword [-GivenName <string>] [-Surname <string>] [-DisplayName <string>] [-SamAccountName <string>] [-UserPrincipalName <string>] [-Description <string>] [-EmailAddress <string>] [-Kind <string>] [-ChangePasswordAtLogon] [-PasswordNeverExpires] [-Disabled] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a user in a container: its full name (-Name), first and last names, user logon name (-UserPrincipalName, name@domain by default) and pre-Windows 2000 logon name (-SamAccountName, made from the logon name or the full name by default); then its password, typed (-AccountPassword) or generated (-GeneratePassword, as long as the policy of the user asks once it is made, its PSO included: given once in the output). The user is enabled when it has a password, unless -Disabled; without a password, it is made disabled.

Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). A password the policy refuses leaves nothing: the user is deleted again.

## Paramètres

### -Name

The full name of the user: the name of its object (CN) in the container.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Path

The distinguished name of the container: an organizational unit, CN=Users...

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -GivenName

First name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Surname

Last name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -DisplayName

Display name; the full name by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -SamAccountName

Pre-Windows 2000 logon name (20 characters at most). By default, the part of -UserPrincipalName before @, else the full name without its spaces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -UserPrincipalName

User logon name (name@suffix). By default, the pre-Windows 2000 logon name @ the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -EmailAddress

E-mail.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -AccountPassword

The password.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SecureString` | Non | Nommé | Aucune | Non |

### -GeneratePassword

A password generated (New-PSGPOPassword -Identity), given in the output.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -Kind

With -GeneratePassword: Password or Passphrase (Password.Kind of the configuration by default).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -ChangePasswordAtLogon

The user must change the password at its next logon.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PasswordNeverExpires

The password never expires.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Disabled

The account is made disabled.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Non | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
New-PSGPOUser -Path "OU=Users,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'Zoe Martin' -GivenName Zoe -Surname Martin -SamAccountName zmartin -GeneratePassword -ChangePasswordAtLogon
```

### Exemple 2

```powershell
New-PSGPOUser -Directory $domain -Path "CN=Users,$($domain.Domain.DistinguishedName)" -Name 'svc-backup' -AccountPassword (Read-Host -AsSecureString) -PasswordNeverExpires
```

## Sorties

- `GPOToolsUser
PSGPOTools.GeneratedPassword`

## Voir aussi

- [Set-PSGPOAccountPassword](set-psgpoaccountpassword.md)
- [New-PSGPOPassword](new-psgpopassword.md)
- [Toutes les commandes](../commands.md)
