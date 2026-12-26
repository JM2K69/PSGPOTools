# Get-ADGroupMember

Gets the members of a group, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADGroupMember -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADGroupMember [-Identity] <Object> [-Recursive] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the users, the groups, the computers and the service accounts of a group, those whose primary group it is included; not the contacts, as with Microsoft's module (the property Members of Get-ADGroup has them). With -Recursive, what the groups in it hold too, once each, and not these groups. A member of another domain of the forest is not found: HGPM searches the domain of the group.

## Paramètres

### -Identity

The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Recursive

The members of the groups in the group too, at any depth, without these groups.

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

## Exemples

### Exemple 1

```powershell
Get-ADGroupMember -Identity 'Domain Admins' -Recursive
```

Every account that is an administrator of the domain, by any group.

### Exemple 2

```powershell
Get-ADGroupMember 'Sales' | Where-Object ObjectClass -EQ 'user' | Get-ADUser -Properties Office
```

The users of a group, with their office.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Voir aussi

- [Get-PSGPOObjectProperty](get-psgpoobjectproperty.md)
- [Add-ADGroupMember](add-adgroupmember.md)
- [Toutes les commandes](../commands.md)
