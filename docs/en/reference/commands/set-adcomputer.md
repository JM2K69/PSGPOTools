# Set-ADComputer

Changes a computer account, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADComputer -Full` gives it._

## Syntax

```powershell
Set-ADComputer [-Identity] <Object> [-AccountExpirationDate <datetime>] [-AccountNotDelegated <bool>] [-AllowReversiblePasswordEncryption <bool>] [-AuthenticationPolicy <Object>] [-AuthenticationPolicySilo <Object>] [-CannotChangePassword <bool>] [-Certificates <hashtable>] [-ChangePasswordAtLogon <bool>] [-CompoundIdentitySupported <bool>] [-Description <string>] [-DisplayName <string>] [-DNSHostName <string>] [-Enabled <bool>] [-HomePage <string>] [-KerberosEncryptionType <string[]>] [-Location <string>] [-ManagedBy <Object>] [-OperatingSystem <string>] [-OperatingSystemHotfix <string>] [-OperatingSystemServicePack <string>] [-OperatingSystemVersion <string>] [-PasswordNeverExpires <bool>] [-PasswordNotRequired <bool>] [-PrincipalsAllowedToDelegateToAccount <Object[]>] [-SamAccountName <string>] [-ServicePrincipalNames <hashtable>] [-TrustedForDelegation <bool>] [-UserPrincipalName <string>] [-Add <hashtable>] [-Remove <hashtable>] [-Replace <hashtable>] [-Clear <string[]>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADComputer -Instance <Object> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the properties of a computer account: its description, its manager, its service principal names, its permissions to be delegated.

What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its attribute.

-Instance takes an object a Get-AD command returned whose properties were changed, and writes only those: a property that was not read is not on the object, and cannot be set there. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The computer: a distinguished name, a GUID, a SID or an account name (with or without its $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Instance

An object Get-ADComputer returned, with its properties changed: those changed are written.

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

### -CompoundIdentitySupported

The account supports the authorization data of its device (compound identity).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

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

### -DNSHostName

DNS name of the computer (dNSHostName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Enabled

The account is enabled.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -HomePage

Web page (wWWHomePage).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -KerberosEncryptionType

Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Location

Location of the computer (location).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -OperatingSystem

Operating system (operatingSystem).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -OperatingSystemHotfix

Hotfix of the operating system (operatingSystemHotfix).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -OperatingSystemServicePack

Service pack of the operating system (operatingSystemServicePack).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -OperatingSystemVersion

Version of the operating system (operatingSystemVersion).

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

### -PrincipalsAllowedToDelegateToAccount

Accounts that may act on behalf of others to this one (resource-based constrained delegation). $null removes them all.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | No | Named | None | No |

### -SamAccountName

Account name before Windows 2000 (sAMAccountName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ServicePrincipalNames

Service principal names, by what to do: @{ Add = 'HTTP/web1' }, @{ Remove = 'HTTP/web1' }, @{ Replace = 'HTTP/web1', 'HTTP/web1.example.com' }. $null removes them all.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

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
Set-ADComputer -Identity SRV-WEB1 -ServicePrincipalNames @{ Add = 'HTTP/www.example.com' }
```

Adds a service principal name.

### Example 2

```powershell
Set-ADComputer SRV-SQL1 -PrincipalsAllowedToDelegateToAccount SRV-WEB1
```

Lets SRV-WEB1 act on behalf of its users to SRV-SQL1.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADComputer`

## Related

- [Set-PSGPOObject](set-psgpoobject.md)
- [Get-ADComputer](get-adcomputer.md)
- [All the commands](../commands.md)
