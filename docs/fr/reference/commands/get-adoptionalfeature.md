# Get-ADOptionalFeature

Gets the optional features of the forest, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADOptionalFeature -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADOptionalFeature -Filter <string> [-Properties <string[]>] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADOptionalFeature [-Identity] <Object> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADOptionalFeature -LDAPFilter <string> [-Properties <string[]>] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the optional features of the forest -Filter or -LDAPFilter describe, or the one -Identity names: the recycle bin (Recycle Bin Feature), privileged access management. EnabledScopes says where one is enabled: it is empty when it is not. HGPM only reads them. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The objects returned have the properties and the type names of Microsoft's (default properties, those of -Properties, * for all of them), but they are not instances of its classes.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Paramètres

### -Identity

The feature: a distinguished name, its GUID (FeatureGUID or ObjectGUID) or its name, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Filter

What to find, in the filter language of the ActiveDirectory module: 'Surname -like "Mar*" -and Enabled -eq $true'. * finds everything. The variables it names are those of the caller; their values are escaped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -LDAPFilter

What to find, as an LDAP filter: (&(sn=Mar*)(l=Paris)).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Properties

Properties to read besides the default ones: names of the ActiveDirectory module (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -ResultPageSize

Number of objects the domain controller gives at a time. By default, 500.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -ResultSetSize

Number of objects to return at most. By default ($null), all of them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Non |

### -SearchBase

Distinguished name of the container to search. By default, the optional features of the forest.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -SearchScope

Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the default: all that is below it).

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
(Get-ADOptionalFeature 'Recycle Bin Feature').EnabledScopes.Count -gt 0
```

Says whether the recycle bin is enabled.

### Exemple 2

```powershell
Get-ADOptionalFeature -Filter * | Select-Object Name, RequiredForestMode, IsDisableable
```

The optional features of the forest.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADOptionalFeature`

## Voir aussi

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADForest](get-adforest.md)
- [Toutes les commandes](../commands.md)
