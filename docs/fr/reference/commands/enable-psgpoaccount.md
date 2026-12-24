# Enable-PSGPOAccount

Enables an account, as Enable Account of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help Enable-PSGPOAccount -Full` la donne (en anglais)._

## Syntaxe

```powershell
Enable-PSGPOAccount [-Identity] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Enable-PSGPOAccount [-Identity] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Clears ACCOUNTDISABLE in the userAccountControl of a user or a computer: it can log on again. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). The domain refuses to enable a user without a password when its policy asks one: reset its password first (Set-PSGPOAccountPassword).

## Paramètres

### -Identity

The account: distinguished name, account name (DOMAIN\name too), user principal name or name; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -PassThru

Gives the account changed.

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
Enable-PSGPOAccount -Identity 'CORP\amartin'
```

## Sorties

- `GPOToolsUser
GPOToolsComputer`

## Voir aussi

- [Disable-PSGPOAccount](disable-psgpoaccount.md)
- [Toutes les commandes](../commands.md)
