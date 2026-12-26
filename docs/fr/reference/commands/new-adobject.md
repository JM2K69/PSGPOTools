# New-ADObject

Makes an object of any class, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADObject [-Name] <string> [-Type] <string> [-Description <string>] [-DisplayName <string>] [-Instance <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-Path <string>] [-ProtectedFromAccidentalDeletion <bool>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes an object of the class -Type in -Path: a contact, a container, a user, a group, an organizational unit, a computer, or another class of the schema whose required attributes are given by -OtherAttributes.

A user, a group and a computer get what New-ADUser, New-ADGroup and New-ADComputer give them by default (an account name from -Name; a global security group). The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the object, 64 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Type

Class of the object, by its LDAP name: contact, container, organizationalUnit...

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Oui |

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

### -Instance

An object whose properties are taken for the new one (a template): an object Get-ADObject returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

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

### -Path

Distinguished name of the container of the object. By default, the domain; Users for a user or a group, Computers for a computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -ProtectedFromAccidentalDeletion

Protects the object from accidental deletion, or no longer with $false.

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
New-ADObject -Name 'Jane Partner' -Type contact -Path 'OU=Contacts,DC=example,DC=com' -OtherAttributes @{ mail = 'jane@partner.com'; givenName = 'Jane'; sn = 'Partner' }
```

Makes a contact.

### Exemple 2

```powershell
New-ADObject -Name Templates -Type container -Path 'CN=System,DC=example,DC=com'
```

Makes a container below System.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADObject`

## Voir aussi

- [New-PSGPOContact](new-psgpocontact.md)
- [Set-ADObject](set-adobject.md)
- [Toutes les commandes](../commands.md)
