# Unlock-PSGPOAccount

Unlocks a user locked out by its failed logons.

_L'aide de la commande, telle que `Get-Help Unlock-PSGPOAccount -Full` la donne (en anglais)._

## Syntaxe

```powershell
Unlock-PSGPOAccount [-Identity] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Unlock-PSGPOAccount [-Identity] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Unlock account" of the Account page of Active Directory Users and Computers: the lockoutTime of the user is set to 0, it can log on again before the end of its lockout duration. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Paramètres

### -Identity

The user: distinguished name, account name (DOMAIN\name too), user principal name or name; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -PassThru

Gives the user changed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
Unlock-PSGPOAccount -Identity amartin
```

### Exemple 2

```powershell
# Every user locked out of a container
Get-PSGPOObject -Directory $domain -Container "CN=Users,$($domain.Domain.DistinguishedName)" -Type User |
    Where-Object LockoutTime | Unlock-PSGPOAccount -Directory $domain
```

## Sorties

- `GPOToolsUser`

## Voir aussi

- [Set-PSGPOAccountPassword](set-psgpoaccountpassword.md)
- [Toutes les commandes](../commands.md)
