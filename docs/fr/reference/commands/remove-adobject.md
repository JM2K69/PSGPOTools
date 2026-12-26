# Remove-ADObject

Deletes an object of any class, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADObject [-Identity] <Object> [-Recursive] [-IncludeDeletedObjects] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes an object; with what it holds only when -Recursive is given. It asks for a confirmation; a script passes -Confirm:$false. An object protected from accidental deletion is refused: clear its protection first. The deletion is written to the audit log of HGPM. HGPM does not delete for good an object already deleted: -IncludeDeletedObjects is an error.

## Paramètres

### -Identity

The object: a distinguished name or a GUID, or an object another command returned. Not an account name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Recursive

Deletes what the object holds too. Without it, one that is not empty is refused.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -IncludeDeletedObjects

Finds the deleted objects too, to delete them for good, which HGPM does not do: an error.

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
Remove-ADObject -Identity 'CN=Jane Partner,OU=Contacts,DC=example,DC=com'
```

Deletes a contact, after a confirmation.

### Exemple 2

```powershell
Get-ADObject -Filter 'ObjectClass -eq "contact"' -SearchBase 'OU=Old,DC=example,DC=com' | Remove-ADObject -Confirm:$false
```

Deletes the contacts of an organizational unit without asking.

## Voir aussi

- [Remove-PSGPOObject](remove-psgpoobject.md)
- [Get-ADObject](get-adobject.md)
- [Toutes les commandes](../commands.md)
