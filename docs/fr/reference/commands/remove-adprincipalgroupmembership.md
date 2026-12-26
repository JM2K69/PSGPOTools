# Remove-ADPrincipalGroupMembership

Removes an account from groups, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADPrincipalGroupMembership -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADPrincipalGroupMembership [-Identity] <Object> [-MemberOf] <Object[]> [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Removes a user, a computer, a service account or a group from one or several groups. It asks for a confirmation; a script passes -Confirm:$false. When one of the groups is not found, it is removed from none. An account is not removed from its primary group. The change is written to the audit log of HGPM, group by group.

## Paramètres

### -Identity

The account or the group: a distinguished name, a GUID, a SID or an account name (that of a computer ends with $), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -MemberOf

The groups: a distinguished name, a GUID, a SID or an account name (sAMAccountName) for each, or objects another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Oui | 2 | Aucune | Non |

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
Remove-ADPrincipalGroupMembership -Identity jdoe -MemberOf 'Sales'
```

Removes a user from a group, after a confirmation.

### Exemple 2

```powershell
Get-ADUser jdoe | Remove-ADPrincipalGroupMembership -MemberOf 'Sales', 'Paris' -Confirm:$false
```

Removes a user from two groups without asking.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Voir aussi

- [Remove-PSGPOGroupMember](remove-psgpogroupmember.md)
- [Get-ADPrincipalGroupMembership](get-adprincipalgroupmembership.md)
- [Toutes les commandes](../commands.md)
