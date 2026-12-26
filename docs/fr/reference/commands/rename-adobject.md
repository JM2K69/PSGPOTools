# Rename-ADObject

Renames an object, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Rename-ADObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Rename-ADObject [-Identity] <Object> [-NewName] <string> [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the name of an object (its cn, its ou): its distinguished name changes, and those of what it holds. The account name of a user, of a group or of a computer stays: Set-ADUser and the others change it. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The object: a distinguished name or a GUID, or an object another command returned. Not an account name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -NewName

New name of the object, 64 characters at most, without CN= or OU=.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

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
Rename-ADObject -Identity 'OU=Paris,OU=Sites,DC=example,DC=com' -NewName 'Paris-Nord'
```

Renames an organizational unit.

### Exemple 2

```powershell
Get-ADUser jdoe | Rename-ADObject -NewName 'John Doe (external)' -PassThru
```

Renames a user and returns it.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADObject`

## Voir aussi

- [Rename-PSGPOObject](rename-psgpoobject.md)
- [Move-ADObject](move-adobject.md)
- [Toutes les commandes](../commands.md)
