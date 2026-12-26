# Get-ADDefaultDomainPasswordPolicy

Gets the password policy of a domain, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADDefaultDomainPasswordPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADDefaultDomainPasswordPolicy [[-Current] <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADDefaultDomainPasswordPolicy [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the password and lockout policy of a domain, which applies to the users no fine-grained policy applies to. It is read from the head of the domain, where the domain controllers take it. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

A duration is a TimeSpan; zero means never for MaxPasswordAge (the password does not expire) and LockoutDuration (until an administrator unlocks the account).

## Paramètres

### -Identity

The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID, or what Get-ADDomain returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Current

LocalComputer (or 0) or LoggedOnUser (or 1): the domain of the computer or of the user. HGPM knows one: the domain it finds, or the one of -Server.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 2 | Aucune | Non |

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
Get-ADDefaultDomainPasswordPolicy
```

The password policy of the domain.

### Exemple 2

```powershell
(Get-ADForest).Domains | Get-ADDefaultDomainPasswordPolicy | Select-Object DistinguishedName, MinPasswordLength, LockoutThreshold
```

The one of each domain of the forest.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADDefaultDomainPasswordPolicy`

## Voir aussi

- [Get-PSGPODefaultPasswordPolicy](get-psgpodefaultpasswordpolicy.md)
- [Set-ADDefaultDomainPasswordPolicy](set-addefaultdomainpasswordpolicy.md)
- [Toutes les commandes](../commands.md)
