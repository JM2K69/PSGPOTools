# New-ADOrganizationalUnit

Makes an organizational unit, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADOrganizationalUnit -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADOrganizationalUnit [-Name] <string> [-City <string>] [-Country <string>] [-Description <string>] [-DisplayName <string>] [-Instance <Object>] [-ManagedBy <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-Path <string>] [-PostalCode <string>] [-ProtectedFromAccidentalDeletion <bool>] [-State <string>] [-StreetAddress <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes an organizational unit in -Path, by default at the root of the domain. As with Microsoft's module it is protected from accidental deletion unless -ProtectedFromAccidentalDeletion $false.

The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the organizational unit (its ou), 64 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -City

City (l).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Country

Country, by its two letters (c).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Description

Description (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -DisplayName

Display name (displayName).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object whose properties are taken for the new one (a template): an organizational unit Get-ADOrganizationalUnit returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Path

Distinguished name of the container of the organizational unit. By default, the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -PostalCode

Postal code (postalCode).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -ProtectedFromAccidentalDeletion

Protects it from accidental deletion: the default. $false does not.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Nullable`1` | Non | Nommé | Aucune | Oui |

### -State

State or province (st).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -StreetAddress

Street address (streetAddress for a user, street for an organizational unit).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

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
New-ADOrganizationalUnit -Name Paris -Path 'OU=Sites,DC=example,DC=com' -City Paris -Country FR
```

Makes a protected organizational unit.

### Exemple 2

```powershell
New-ADOrganizationalUnit -Name Test -ProtectedFromAccidentalDeletion $false
```

Makes one at the root of the domain that can be deleted at once.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADOrganizationalUnit`

## Voir aussi

- [New-PSGPOOrganizationalUnit](new-psgpoorganizationalunit.md)
- [Remove-ADOrganizationalUnit](remove-adorganizationalunit.md)
- [Toutes les commandes](../commands.md)
