# Add-ADGroupMember

Adds members to a group, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Add-ADGroupMember -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-ADGroupMember [-Identity] <Object> [-Members] <Object[]> [-DisablePermissiveModify] [-MemberTimeToLive <timespan>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Adds users, groups, computers or service accounts to a group. When one of them is not found, or cannot be in a group of this scope, none is added. A member that is one already is left, unless -DisablePermissiveModify. A temporary member (-MemberTimeToLive) is not supported: an error. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Members

What to add: a distinguished name, a GUID, a SID, an account name (that of a computer ends with $) or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Oui | 2 | Aucune | Non |

### -DisablePermissiveModify

Refuses the change when one of them is already as asked (a member, or not one). By default they are left as they are.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -MemberTimeToLive

How long the members stay in the group, which HGPM does not write: an error.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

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
Add-ADGroupMember -Identity 'L-S-T0_Logon' -Members jdoe, 'Domain Admins'
```

Adds a user and a group to a group.

### Exemple 2

```powershell
Add-ADGroupMember -Identity 'Paris computers' -Members (Get-ADComputer -Filter 'Name -like "PAR-*"')
```

Adds the computers of a site to a group.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADGroup`

## Voir aussi

- [Add-PSGPOGroupMember](add-psgpogroupmember.md)
- [Get-ADGroupMember](get-adgroupmember.md)
- [Toutes les commandes](../commands.md)
