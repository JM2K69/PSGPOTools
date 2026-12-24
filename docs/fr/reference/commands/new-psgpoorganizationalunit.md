# New-PSGPOOrganizationalUnit

Creates an organizational unit, as New Organizational Unit of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help New-PSGPOOrganizationalUnit -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOOrganizationalUnit [-Name] <string> -Path <string> [-Description <string>] [-ProtectedFromAccidentalDeletion <bool>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOOrganizationalUnit [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-Description <string>] [-ProtectedFromAccidentalDeletion <bool>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes an organizational unit below the domain or another one, protected from accidental deletion by default (as dsa.msc does: Everyone is denied to delete it, and to delete the objects of its container). Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). It is added to the tree of the directory.

## Paramètres

### -Name

The name of the organizational unit.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Path

The distinguished name of its parent: the domain, or an organizational unit.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Description

Description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -ProtectedFromAccidentalDeletion

Protected from accidental deletion: $true by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | `True` | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
New-PSGPOOrganizationalUnit -Path "OU=Sites,$($domain.Domain.DistinguishedName)" -Name 'Lyon' -Description 'The site of Lyon'
```

## Sorties

- `GPOToolsContainer`

## Voir aussi

- [Toutes les commandes](../commands.md)
