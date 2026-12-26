# New-ADComputer

Makes a computer account, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADComputer -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADComputer [-Name] <string> [-AccountExpirationDate <datetime>] [-AccountNotDelegated <bool>] [-AccountPassword <securestring>] [-AllowReversiblePasswordEncryption <bool>] [-AuthenticationPolicy <Object>] [-AuthenticationPolicySilo <Object>] [-CannotChangePassword <bool>] [-Certificates <X509Certificate[]>] [-ChangePasswordAtLogon <bool>] [-CompoundIdentitySupported <bool>] [-Description <string>] [-DisplayName <string>] [-DNSHostName <string>] [-Enabled <bool>] [-HomePage <string>] [-Instance <Object>] [-KerberosEncryptionType <string[]>] [-Location <string>] [-ManagedBy <Object>] [-OperatingSystem <string>] [-OperatingSystemHotfix <string>] [-OperatingSystemServicePack <string>] [-OperatingSystemVersion <string>] [-OtherAttributes <hashtable>] [-PassThru] [-PasswordNeverExpires <bool>] [-PasswordNotRequired <bool>] [-Path <string>] [-PrincipalsAllowedToDelegateToAccount <Object[]>] [-SamAccountName <string>] [-ServicePrincipalNames <string[]>] [-TrustedForDelegation <bool>] [-UserPrincipalName <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a computer account in -Path, by default in the container Computers of the domain, for a computer that joins later. Its account name is -Name and a $ unless -SamAccountName says another one; 15 characters at most without the $.

The account is enabled, as Microsoft's module makes it; -Enabled $false makes it disabled. The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the computer (its cn), 15 characters at most.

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

### -CompoundIdentitySupported

The account supports the authorization data of its device (compound identity).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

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

### -DNSHostName

DNS name of the computer (dNSHostName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Enabled

The account is enabled.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -HomePage

Web page (wWWHomePage).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object whose properties are taken for the new one (a template): a computer Get-ADComputer returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -KerberosEncryptionType

Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Oui |

### -Location

Location of the computer (location).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -OperatingSystem

Operating system (operatingSystem).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -OperatingSystemHotfix

Hotfix of the operating system (operatingSystemHotfix).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -OperatingSystemServicePack

Service pack of the operating system (operatingSystemServicePack).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -OperatingSystemVersion

Version of the operating system (operatingSystemVersion).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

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

Distinguished name of the container of the computer. By default, the container Computers of the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -PrincipalsAllowedToDelegateToAccount

Accounts that may act on behalf of others to this one (resource-based constrained delegation). $null removes them all.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Non | Nommé | Aucune | Oui |

### -SamAccountName

Account name (sAMAccountName); a $ is added when it has none. By default, -Name and a $.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -ServicePrincipalNames

Service principal names of the account.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Oui |

### -TrustedForDelegation

The account is trusted for Kerberos delegation to any service (unconstrained).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -UserPrincipalName

User logon name, name@suffix (userPrincipalName).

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
New-ADComputer -Name SRV-FILE1 -Path 'OU=Servers,DC=example,DC=com' -Description 'File server'
```

Makes the account of a server before it joins the domain.

### Exemple 2

```powershell
New-ADComputer -Name PC01 -ManagedBy jdoe -PassThru
```

Makes a computer in the container Computers and returns it.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADComputer`

## Voir aussi

- [New-PSGPOComputer](new-psgpocomputer.md)
- [Set-ADComputer](set-adcomputer.md)
- [Toutes les commandes](../commands.md)
