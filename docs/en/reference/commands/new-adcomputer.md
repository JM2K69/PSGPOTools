# New-ADComputer

Makes a computer account, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADComputer -Full` gives it._

## Syntax

```powershell
New-ADComputer [-Name] <string> [-AccountExpirationDate <datetime>] [-AccountNotDelegated <bool>] [-AccountPassword <securestring>] [-AllowReversiblePasswordEncryption <bool>] [-AuthenticationPolicy <Object>] [-AuthenticationPolicySilo <Object>] [-CannotChangePassword <bool>] [-Certificates <X509Certificate[]>] [-ChangePasswordAtLogon <bool>] [-CompoundIdentitySupported <bool>] [-Description <string>] [-DisplayName <string>] [-DNSHostName <string>] [-Enabled <bool>] [-HomePage <string>] [-Instance <Object>] [-KerberosEncryptionType <string[]>] [-Location <string>] [-ManagedBy <Object>] [-OperatingSystem <string>] [-OperatingSystemHotfix <string>] [-OperatingSystemServicePack <string>] [-OperatingSystemVersion <string>] [-OtherAttributes <hashtable>] [-PassThru] [-PasswordNeverExpires <bool>] [-PasswordNotRequired <bool>] [-Path <string>] [-PrincipalsAllowedToDelegateToAccount <Object[]>] [-SamAccountName <string>] [-ServicePrincipalNames <string[]>] [-TrustedForDelegation <bool>] [-UserPrincipalName <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a computer account in -Path, by default in the container Computers of the domain, for a computer that joins later. Its account name is -Name and a $ unless -SamAccountName says another one; 15 characters at most without the $.

The account is enabled, as Microsoft's module makes it; -Enabled $false makes it disabled. The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Parameters

### -Name

Name of the computer (its cn), 15 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -AccountExpirationDate

When the account expires, in local time. On an account that exists, $null: never.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -AccountNotDelegated

The account cannot be delegated (sensitive).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -AccountPassword

Password of the account. The policy of the domain checks it: when it is refused, nothing is made.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SecureString` | No | Named | None | Yes |

### -AllowReversiblePasswordEncryption

The password is kept with reversible encryption.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -AuthenticationPolicy

Authentication policy of the account, by its name or its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -AuthenticationPolicySilo

Authentication policy silo of the account, by its name or its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -CannotChangePassword

The user cannot change its password: the permission is denied on the account, as Active Directory Users and Computers does.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -Certificates

Certificates of the account.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `X509Certificate[]` | No | Named | None | Yes |

### -ChangePasswordAtLogon

The password must be changed at the next logon ($false: no longer). Not with -PasswordNeverExpires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -CompoundIdentitySupported

The account supports the authorization data of its device (compound identity).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -Description

Description (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -DisplayName

Display name (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -DNSHostName

DNS name of the computer (dNSHostName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Enabled

The account is enabled.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -HomePage

Web page (wWWHomePage).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Instance

An object whose properties are taken for the new one (a template): a computer Get-ADComputer returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -KerberosEncryptionType

Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | Yes |

### -Location

Location of the computer (location).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -OperatingSystem

Operating system (operatingSystem).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -OperatingSystemHotfix

Hotfix of the operating system (operatingSystemHotfix).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -OperatingSystemServicePack

Service pack of the operating system (operatingSystemServicePack).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -OperatingSystemVersion

Version of the operating system (operatingSystemVersion).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PasswordNeverExpires

The password never expires.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -PasswordNotRequired

No password is required.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -Path

Distinguished name of the container of the computer. By default, the container Computers of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -PrincipalsAllowedToDelegateToAccount

Accounts that may act on behalf of others to this one (resource-based constrained delegation). $null removes them all.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | No | Named | None | Yes |

### -SamAccountName

Account name (sAMAccountName); a $ is added when it has none. By default, -Name and a $.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -ServicePrincipalNames

Service principal names of the account.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | Yes |

### -TrustedForDelegation

The account is trusted for Kerberos delegation to any service (unconstrained).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -UserPrincipalName

User logon name, name@suffix (userPrincipalName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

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
New-ADComputer -Name SRV-FILE1 -Path 'OU=Servers,DC=example,DC=com' -Description 'File server'
```

Makes the account of a server before it joins the domain.

### Example 2

```powershell
New-ADComputer -Name PC01 -ManagedBy jdoe -PassThru
```

Makes a computer in the container Computers and returns it.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADComputer`

## Related

- [New-PSGPOComputer](new-psgpocomputer.md)
- [Set-ADComputer](set-adcomputer.md)
- [All the commands](../commands.md)
