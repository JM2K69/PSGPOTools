# Add-ADFineGrainedPasswordPolicySubject

Applies a fine-grained password policy to users and groups, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Add-ADFineGrainedPasswordPolicySubject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-ADFineGrainedPasswordPolicySubject [-Identity] <Object> [-Subjects] <Object[]> [-Partition <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Applies a password settings object (PSO) to users and to groups. The members of a group get it when the group is a global security group (on Samba, any security group that is not a builtin one): HGPM warns about the others. A computer or another object is refused. One that has the policy already is left.

All the subjects of a call are looked for first: when one is not there, nothing is changed. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The password policy: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Non |

### -Partition

Distinguished name of the naming context where the policy is looked for when -Identity is not a distinguished name. By default, the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Subjects

Users and groups: distinguished names, GUIDs, SIDs, account names or objects.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Oui | 2 | Aucune | Oui |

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
Add-ADFineGrainedPasswordPolicySubject -Identity Admins -Subjects 'Domain Admins', jdoe
```

Applies the policy to a group and a user.

### Exemple 2

```powershell
Get-ADGroup -Filter 'Name -like "Tier0*"' | Add-ADFineGrainedPasswordPolicySubject Admins
```

Applies the policy to several groups.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy`

## Voir aussi

- [Add-PSGPOFineGrainedPasswordPolicySubject](add-psgpofinegrainedpasswordpolicysubject.md)
- [Get-ADFineGrainedPasswordPolicySubject](get-adfinegrainedpasswordpolicysubject.md)
- [Toutes les commandes](../commands.md)
