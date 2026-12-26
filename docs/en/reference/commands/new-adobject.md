# New-ADObject

Makes an object of any class, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADObject -Full` gives it._

## Syntax

```powershell
New-ADObject [-Name] <string> [-Type] <string> [-Description <string>] [-DisplayName <string>] [-Instance <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-Path <string>] [-ProtectedFromAccidentalDeletion <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes an object of the class -Type in -Path: a contact, a container, a user, a group, an organizational unit, a computer, or another class of the schema whose required attributes are given by -OtherAttributes.

A user, a group and a computer get what New-ADUser, New-ADGroup and New-ADComputer give them by default (an account name from -Name; a global security group). The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Parameters

### -Name

Name of the object, 64 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Type

Class of the object, by its LDAP name: contact, container, organizationalUnit...

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | Yes |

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

### -Instance

An object whose properties are taken for the new one (a template): an object Get-ADObject returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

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

### -Path

Distinguished name of the container of the object. By default, the domain; Users for a user or a group, Computers for a computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -ProtectedFromAccidentalDeletion

Protects the object from accidental deletion, or no longer with $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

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
New-ADObject -Name 'Jane Partner' -Type contact -Path 'OU=Contacts,DC=example,DC=com' -OtherAttributes @{ mail = 'jane@partner.com'; givenName = 'Jane'; sn = 'Partner' }
```

Makes a contact.

### Example 2

```powershell
New-ADObject -Name Templates -Type container -Path 'CN=System,DC=example,DC=com'
```

Makes a container below System.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADObject`

## Related

- [New-PSGPOContact](new-psgpocontact.md)
- [Set-ADObject](set-adobject.md)
- [All the commands](../commands.md)
