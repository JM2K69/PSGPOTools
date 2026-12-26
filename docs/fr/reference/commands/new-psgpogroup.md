# New-PSGPOGroup

Creates a group, as New Group of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help New-PSGPOGroup -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOGroup [-Name] <string> -Path <string> [-SamAccountName <string>] [-GroupScope <string>] [-GroupCategory <string>] [-Description <string>] [-EmailAddress <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOGroup [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-SamAccountName <string>] [-GroupScope <string>] [-GroupCategory <string>] [-Description <string>] [-EmailAddress <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a group in a container: its name, its pre-Windows 2000 name (the name by default), its scope (Global by default, Domain local or Universal) and its type (Security by default, or Distribution). Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Paramètres

### -Name

The name of the group: the name of its object (CN) in the container.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Path

The distinguished name of the container.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -SamAccountName

Group name (pre-Windows 2000), 256 characters at most; the name by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -GroupScope

Global (the default), DomainLocal or Universal.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Global` | Non |

### -GroupCategory

Security (the default) or Distribution.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Security` | Non |

### -Description

Description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -EmailAddress

E-mail.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
New-PSGPOGroup -Path "OU=Groups,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'GL-Paris-Print' -GroupScope DomainLocal
```

## Sorties

- `GPOToolsGroup`

## Voir aussi

- [Toutes les commandes](../commands.md)
