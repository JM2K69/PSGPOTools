# Get-ADUserResultantPasswordPolicy

Gets the fine-grained password policy a user gets, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADUserResultantPasswordPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADUserResultantPasswordPolicy [-Identity] <Object> [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the password settings object (PSO) that applies to a user, directly or by its groups, as the domain controller says it (msDS-ResultantPSO). Nothing is returned when none applies: the user has the policy of the domain, Get-ADDefaultDomainPasswordPolicy. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Paramètres

### -Identity

The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an object another command returned.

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
Get-ADUserResultantPasswordPolicy -Identity jdoe
```

The policy of a user.

### Exemple 2

```powershell
Get-ADGroupMember 'Domain Admins' | Get-ADUserResultantPasswordPolicy | Select-Object -Unique Name
```

The policies the administrators have.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy`

## Voir aussi

- [Get-PSGPOResultantPasswordPolicy](get-psgporesultantpasswordpolicy.md)
- [Get-ADFineGrainedPasswordPolicy](get-adfinegrainedpasswordpolicy.md)
- [Toutes les commandes](../commands.md)
