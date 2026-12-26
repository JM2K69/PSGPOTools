# Set-ADUser

Changes a user, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADUser -Full` gives it._

## Syntax

```powershell
Set-ADUser [-Identity] <Object> [-AccountExpirationDate <datetime>] [-AccountNotDelegated <bool>] [-AllowReversiblePasswordEncryption <bool>] [-AuthenticationPolicy <Object>] [-AuthenticationPolicySilo <Object>] [-CannotChangePassword <bool>] [-Certificates <hashtable>] [-ChangePasswordAtLogon <bool>] [-City <string>] [-Company <string>] [-CompoundIdentitySupported <bool>] [-Country <string>] [-Department <string>] [-Description <string>] [-DisplayName <string>] [-Division <string>] [-EmailAddress <string>] [-EmployeeID <string>] [-EmployeeNumber <string>] [-Enabled <bool>] [-Fax <string>] [-GivenName <string>] [-HomeDirectory <string>] [-HomeDrive <string>] [-HomePage <string>] [-HomePhone <string>] [-Initials <string>] [-KerberosEncryptionType <string[]>] [-LogonWorkstations <string>] [-Manager <Object>] [-MobilePhone <string>] [-Office <string>] [-OfficePhone <string>] [-Organization <string>] [-OtherName <string>] [-PasswordNeverExpires <bool>] [-PasswordNotRequired <bool>] [-POBox <string>] [-PostalCode <string>] [-PrincipalsAllowedToDelegateToAccount <Object[]>] [-ProfilePath <string>] [-SamAccountName <string>] [-ScriptPath <string>] [-ServicePrincipalNames <hashtable>] [-SmartcardLogonRequired <bool>] [-State <string>] [-StreetAddress <string>] [-Surname <string>] [-Title <string>] [-TrustedForDelegation <bool>] [-UserPrincipalName <string>] [-Add <hashtable>] [-Remove <hashtable>] [-Replace <hashtable>] [-Clear <string[]>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADUser -Instance <Object> [-SamAccountName <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the properties of a user: its names, its organization, its options, its permissions to be delegated.

What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its attribute.

-Instance takes an object a Get-AD command returned whose properties were changed, and writes only those: a property that was not read is not on the object, and cannot be set there. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Instance

An object Get-ADUser returned, with its properties changed: those changed are written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | No |

### -AccountExpirationDate

When the account expires, in local time. On an account that exists, $null: never.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -AccountNotDelegated

The account cannot be delegated (sensitive).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -AllowReversiblePasswordEncryption

The password is kept with reversible encryption.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -AuthenticationPolicy

Authentication policy of the account, by its name or its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -AuthenticationPolicySilo

Authentication policy silo of the account, by its name or its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -CannotChangePassword

The user cannot change its password: the permission is denied on the account, as Active Directory Users and Computers does.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -Certificates

Certificates, by what to do: @{ Add = $certificate }, @{ Remove = $certificate }, @{ Replace = $certificate }. $null removes them all.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -ChangePasswordAtLogon

The password must be changed at the next logon ($false: no longer). Not with -PasswordNeverExpires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -City

City (l).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Company

Company (company).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -CompoundIdentitySupported

The account supports the authorization data of its device (compound identity).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -Country

Country, by its two letters (c).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Department

Department (department).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Description (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DisplayName

Display name (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Division

Division (division).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EmailAddress

E-mail address (mail).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EmployeeID

Employee ID (employeeID).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EmployeeNumber

Employee number (employeeNumber).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Enabled

The account is enabled.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -Fax

Fax number (facsimileTelephoneNumber).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -GivenName

First name (givenName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -HomeDirectory

Home folder, a path or a share (homeDirectory).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -HomeDrive

Letter the home folder is connected to, H: (homeDrive).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -HomePage

Web page (wWWHomePage).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -HomePhone

Home telephone number (homePhone).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Initials

Initials (initials).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -KerberosEncryptionType

Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -LogonWorkstations

Computers the user may log on to, separated by commas (userWorkstations).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Manager

Manager of the user: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -MobilePhone

Mobile telephone number (mobile).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Office

Office (physicalDeliveryOfficeName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -OfficePhone

Telephone number (telephoneNumber).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Organization

Organization (o).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -OtherName

Other name, a middle name for instance (middleName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PasswordNeverExpires

The password never expires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -PasswordNotRequired

No password is required.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -POBox

Post office box (postOfficeBox).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PostalCode

Postal code (postalCode).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PrincipalsAllowedToDelegateToAccount

Accounts that may act on behalf of others to this one (resource-based constrained delegation). $null removes them all.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | No | Named | None | No |

### -ProfilePath

Path of the roaming profile (profilePath).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -SamAccountName

Account name before Windows 2000 (sAMAccountName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ScriptPath

Logon script (scriptPath).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ServicePrincipalNames

Service principal names, by what to do: @{ Add = 'HTTP/web1' }, @{ Remove = 'HTTP/web1' }, @{ Replace = 'HTTP/web1', 'HTTP/web1.example.com' }. $null removes them all.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -SmartcardLogonRequired

A smart card is required for an interactive logon.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -State

State or province (st).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -StreetAddress

Street address (streetAddress for a user, street for an organizational unit).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Surname

Last name (sn).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Title

Job title (title).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -TrustedForDelegation

The account is trusted for Kerberos delegation to any service (unconstrained).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -UserPrincipalName

User logon name, name@suffix (userPrincipalName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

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

### -Clear

LDAP names of the attributes to empty.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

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
Set-ADUser -Identity jdoe -Department IT -Manager asmith -Clear fax
```

Changes the department and the manager of a user, and empties an attribute.

### Example 2

```powershell
Get-ADUser -Filter 'City -eq "Lyon"' | Set-ADUser -Replace @{ extensionAttribute1 = 'south' }
```

Writes an attribute of each user of a city.

### Example 3

```powershell
$user = Get-ADUser jdoe -Properties Title; $user.Title = 'Engineer'; Set-ADUser -Instance $user
```

Changes a user by its object.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADUser`

## Related

- [Set-PSGPOObject](set-psgpoobject.md)
- [Get-ADUser](get-aduser.md)
- [All the commands](../commands.md)
