# New-PSGPOComputer

Creates a computer account, as New Computer of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help New-PSGPOComputer -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOComputer [-Name] <string> -Path <string> [-SamAccountName <string>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOComputer [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-SamAccountName <string>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes the account of a computer in a container before it joins the domain: its name and its pre-Windows 2000 name (the name in capitals, 15 characters at most, and $). The computer sets its password when it joins. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Paramètres

### -Name

The name of the computer: the name of its object (CN) in the container.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Path

The distinguished name of the container: an organizational unit, CN=Computers...

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -SamAccountName

Computer name (pre-Windows 2000), with or without its $; by default, the name in capitals, 15 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Description.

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
New-PSGPOComputer -Path "OU=Workstations,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'PAR-WS-003'
```

## Sorties

- `GPOToolsComputer`

## Voir aussi

- [Toutes les commandes](../commands.md)
