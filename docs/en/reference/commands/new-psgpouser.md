# New-PSGPOUser

Creates a user, as New User of Active Directory Users and Computers.

_The help of the command, as `Get-Help New-PSGPOUser -Full` gives it._

## Syntax

```powershell
New-PSGPOUser [-Name] <string> -Path <string> [-GivenName <string>] [-Surname <string>] [-DisplayName <string>] [-SamAccountName <string>] [-UserPrincipalName <string>] [-Description <string>] [-EmailAddress <string>] [-AccountPassword <securestring>] [-ChangePasswordAtLogon] [-PasswordNeverExpires] [-Disabled] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOUser [-Name] <string> -Path <string> -GeneratePassword [-GivenName <string>] [-Surname <string>] [-DisplayName <string>] [-SamAccountName <string>] [-UserPrincipalName <string>] [-Description <string>] [-EmailAddress <string>] [-Kind <string>] [-ChangePasswordAtLogon] [-PasswordNeverExpires] [-Disabled] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a user in a container: its full name (-Name), first and last names, user logon name (-UserPrincipalName, name@domain by default) and pre-Windows 2000 logon name (-SamAccountName, made from the logon name or the full name by default); then its password, typed (-AccountPassword) or generated (-GeneratePassword, as long as the policy of the user asks once it is made, its PSO included: given once in the output). The user is enabled when it has a password, unless -Disabled; without a password, it is made disabled.

Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). A password the policy refuses leaves nothing: the user is deleted again.

## Parameters

### -Name

The full name of the user: the name of its object (CN) in the container.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Path

The distinguished name of the container: an organizational unit, CN=Users...

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -GivenName

First name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Surname

Last name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DisplayName

Display name; the full name by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -SamAccountName

Pre-Windows 2000 logon name (20 characters at most). By default, the part of -UserPrincipalName before @, else the full name without its spaces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -UserPrincipalName

User logon name (name@suffix). By default, the pre-Windows 2000 logon name @ the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EmailAddress

E-mail.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -AccountPassword

The password.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SecureString` | No | Named | None | No |

### -GeneratePassword

A password generated (New-PSGPOPassword -Identity), given in the output.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -Kind

With -GeneratePassword: Password or Passphrase (Password.Kind of the configuration by default).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ChangePasswordAtLogon

The user must change the password at its next logon.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PasswordNeverExpires

The password never expires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Disabled

The account is made disabled.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | No | Named | None | No |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
New-PSGPOUser -Path "OU=Users,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'Zoe Martin' -GivenName Zoe -Surname Martin -SamAccountName zmartin -GeneratePassword -ChangePasswordAtLogon
```

### Example 2

```powershell
New-PSGPOUser -Directory $domain -Path "CN=Users,$($domain.Domain.DistinguishedName)" -Name 'svc-backup' -AccountPassword (Read-Host -AsSecureString) -PasswordNeverExpires
```

## Outputs

- `GPOToolsUser
PSGPOTools.GeneratedPassword`

## Related

- [Set-PSGPOAccountPassword](set-psgpoaccountpassword.md)
- [New-PSGPOPassword](new-psgpopassword.md)
- [All the commands](../commands.md)
