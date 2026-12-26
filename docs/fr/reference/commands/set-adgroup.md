# Set-ADGroup

Changes a group, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Set-ADGroup -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-ADGroup [-Identity] <Object> [-Description <string>] [-DisplayName <string>] [-GroupCategory <string>] [-GroupScope <string>] [-HomePage <string>] [-ManagedBy <Object>] [-SamAccountName <string>] [-Add <hashtable>] [-Remove <hashtable>] [-Replace <hashtable>] [-Clear <string[]>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADGroup -Instance <Object> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the properties of a group: its description, its manager, its scope, its category. The domain controller refuses the changes of scope the directory does not allow (global to domain local goes through universal).

What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its attribute.

-Instance takes an object a Get-AD command returned whose properties were changed, and writes only those: a property that was not read is not on the object, and cannot be set there. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Instance

An object Get-ADGroup returned, with its properties changed: those changed are written.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | Nommé | Aucune | Non |

### -Description

Description (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -DisplayName

Display name (displayName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -GroupCategory

Security (or 1), a group permissions are given to, or Distribution (or 0), a mailing list.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -GroupScope

DomainLocal (or 0), Global (or 1) or Universal (or 2).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -HomePage

Web page (wWWHomePage).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -SamAccountName

Account name before Windows 2000 (sAMAccountName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Remove

Values to remove from attributes, by their LDAP names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Replace

Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone = '01', '02' }. An empty value is an error: use -Clear.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Clear

LDAP names of the attributes to empty.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Set-ADGroup -Identity 'L-S-T0_Logon' -Description 'Logon on the tier 0' -ManagedBy 'Domain Admins'
```

Changes the description and the manager of a group.

### Exemple 2

```powershell
Get-ADGroup 'Sales' | Set-ADGroup -GroupScope Universal -PassThru
```

Makes a group universal and returns it.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Voir aussi

- [Set-PSGPOObject](set-psgpoobject.md)
- [Add-ADGroupMember](add-adgroupmember.md)
- [Toutes les commandes](../commands.md)
