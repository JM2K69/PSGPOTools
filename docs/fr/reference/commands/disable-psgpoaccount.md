# Disable-PSGPOAccount

Disables an account, as Disable Account of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help Disable-PSGPOAccount -Full` la donne (en anglais)._

## Syntaxe

```powershell
Disable-PSGPOAccount [-Identity] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Disable-PSGPOAccount [-Identity] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Sets ACCOUNTDISABLE in the userAccountControl of a user or a computer: it can no longer log on. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). An account already disabled is left as it is.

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
Disable-PSGPOAccount -Identity amartin
```

### Exemple 2

```powershell
# The accounts of a container that never logged on
Get-PSGPOObject -Directory $domain -Container "OU=Staging,$($domain.Domain.DistinguishedName)" -Type User |
    Where-Object { -not $_.LastLogon } | Disable-PSGPOAccount -Directory $domain -WhatIf
```

## Sorties

- `GPOToolsUser
GPOToolsComputer`

## Voir aussi

- [Enable-PSGPOAccount](enable-psgpoaccount.md)
- [Toutes les commandes](../commands.md)
