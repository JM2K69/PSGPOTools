# Get-ADAccountAuthorizationGroup

Gets the security groups in the token of an account, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADAccountAuthorizationGroup -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADAccountAuthorizationGroup [-Identity] <Object> [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the security groups a user, a computer or a service account belongs to, directly or through other groups, its primary group too: those the domain controller puts in its token (tokenGroups). A group of another domain, or an identity that is no object of this one, is not returned. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Paramètres

### -Identity

The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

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
Get-ADAccountAuthorizationGroup -Identity jdoe | Select-Object Name, GroupScope
```

All the security groups of a user.

### Exemple 2

```powershell
(Get-ADAccountAuthorizationGroup jdoe).Name -contains 'Domain Admins'
```

Says whether a user is an administrator of the domain, by any way.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Voir aussi

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADPrincipalGroupMembership](get-adprincipalgroupmembership.md)
- [Toutes les commandes](../commands.md)
