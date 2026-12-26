# Move-ADObject

Moves an object to another container, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Move-ADObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Move-ADObject [-Identity] <Object> [-TargetPath] <string> [-TargetServer <string>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Moves an object, or a container with all it holds, to another container of the same domain. Another domain (-TargetServer) is not supported: an error. An object protected from accidental deletion is refused by the domain controller: clear its protection first. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The object: a distinguished name or a GUID, or an object another command returned. Not an account name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -TargetPath

Distinguished name, or GUID, of the container the object goes to.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

### -TargetServer

Domain controller of another domain the object goes to, which HGPM does not do: an error.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Move-ADObject -Identity 'CN=John Doe,CN=Users,DC=example,DC=com' -TargetPath 'OU=Users,OU=Paris,DC=example,DC=com'
```

Moves a user to an organizational unit.

### Exemple 2

```powershell
Get-ADComputer -Filter 'Name -like "PAR-*"' | Move-ADObject -TargetPath 'OU=Computers,OU=Paris,DC=example,DC=com'
```

Moves the computers of a site.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADObject`

## Voir aussi

- [Move-PSGPOObject](move-psgpoobject.md)
- [Rename-ADObject](rename-adobject.md)
- [Toutes les commandes](../commands.md)
