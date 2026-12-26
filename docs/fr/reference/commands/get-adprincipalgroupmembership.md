# Get-ADPrincipalGroupMembership

Gets the groups an account is in, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADPrincipalGroupMembership -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADPrincipalGroupMembership [-Identity] <Object> [-ResourceContextPartition <string>] [-ResourceContextServer <string>] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the groups a user, a computer, a service account or a group is a member of, its primary group included; not the groups these groups are in. The groups of the domain only.

## Paramètres

### -Identity

The account or the group: a distinguished name, a GUID, a SID or an account name (that of a computer ends with $), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -ResourceContextPartition

Distinguished name of the naming context whose groups are searched. By default, the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -ResourceContextServer

Domain controller whose groups are searched. By default, -Server.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Get-ADPrincipalGroupMembership -Identity jdoe
```

The groups of a user.

### Exemple 2

```powershell
Get-ADPrincipalGroupMembership jdoe | Where-Object Name -NE 'Domain Users' | Add-ADGroupMember -Members asmith
```

Puts a user in the groups of another one.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Voir aussi

- [Get-PSGPOObjectProperty](get-psgpoobjectproperty.md)
- [Add-ADPrincipalGroupMembership](add-adprincipalgroupmembership.md)
- [Toutes les commandes](../commands.md)
