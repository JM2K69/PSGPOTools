# Set-PSGPOLapsPasswordExpiration

Sets when the LAPS password of computers expires: now, to have a new one at once.

_L'aide de la commande, telle que `Get-Help Set-PSGPOLapsPasswordExpiration -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPOLapsPasswordExpiration [-Identity] <string> [-WhenEffective <datetime>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOLapsPasswordExpiration [-Identity] <string> -Directory <GPOToolsDirectory> [-WhenEffective <datetime>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Expire now" of the LAPS tab of Active Directory Users and Computers and Set-LapsADPasswordExpirationTime: the expiration time of the LAPS password of the computer (msLAPS-PasswordExpirationTime for Windows LAPS, ms-Mcs-AdmPwdExpirationTime for legacy LAPS). Once it is past, the computer sets a new password at its next processing cycle (every hour by default), or at once with Invoke-LapsPolicyProcessing on it.

The time is written to the domain controller the domain is read from, then to the audit log (SetLapsPasswordExpiration); an add-on may refuse it. A computer without LAPS is an error.

## Paramètres

### -Identity

The computers: their distinguished name, account name (PC01$) or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -WhenEffective

When the password expires; now by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `DateTime` | Non | Nommé | `[datetime]::Now` | Non |

### -PassThru

Gives the computers changed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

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
Set-PSGPOLapsPasswordExpiration -Identity PAR-WS-001
```

### Exemple 2

```powershell
# Every computer of an organizational unit, tonight
Get-PSGPOObject -Container 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type Computer |
    Where-Object LapsKind | Set-PSGPOLapsPasswordExpiration -WhenEffective (Get-Date).Date.AddHours(22)
```

## Sorties

- `GPOToolsComputer`

## Voir aussi

- [Get-PSGPOLapsPassword](get-psgpolapspassword.md)
- [Toutes les commandes](../commands.md)
