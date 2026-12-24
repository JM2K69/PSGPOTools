# Get-PSGPOLapsPassword

The LAPS password of computers: the password of their local administrator, as LAPS keeps it.

_L'aide de la commande, telle que `Get-Help Get-PSGPOLapsPassword -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOLapsPassword [-Identity] <string> [-AsPlainText] [-IncludeHistory] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOLapsPassword [-Identity] <string> -Directory <GPOToolsDirectory> [-AsPlainText] [-IncludeHistory] [<CommonParameters>]
```

## Description

As the LAPS tab of Active Directory Users and Computers and Get-LapsADPassword: the password Windows LAPS keeps in the computer object (msLAPS-Password: its account, the time it was set, the password; msLAPS-EncryptedPassword when it is encrypted), else the one of legacy Microsoft LAPS (ms-Mcs-AdmPwd), and when it expires. Windows and Samba AD domains, read over LDAP from Windows and Linux.

The passwords are confidential attributes: only the accounts given the right read them (by default, the administrators of the domain). A computer without a password the account may read is an error that says why. The password is a SecureString, its text with -AsPlainText. Each read that gives a password goes to the audit log (ReadLapsPassword), never the password.

An encrypted password (msLAPS-EncryptedPassword, DPAPI-NG; msLAPS-EncryptedDSRMPassword for a domain controller) is decrypted when the account is among its readers (the policy of Windows LAPS names them): on Windows by the system, on Linux with the key the domain controller gives (GetKey of the Group Key Distribution Service, called with the Samba Python bindings and the Kerberos ticket of the session). Only Windows domain controllers give it: a Samba AD domain has no encrypted password. When it is not decrypted, an error says why. -IncludeHistory gives the passwords kept before it too (encrypted Windows LAPS).

## Paramètres

### -Identity

The computers: their distinguished name, account name (PC01$) or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -AsPlainText

The password as a text, not a SecureString.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -IncludeHistory

The passwords kept before the current one too (msLAPS-EncryptedPasswordHistory), newest first: their IsHistory is set.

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

## Exemples

### Exemple 1

```powershell
Get-PSGPOLapsPassword -Identity PAR-WS-001 -AsPlainText
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Get-PSGPOObject -Server dc.hardenbox.labo -Container 'OU=Workstations,DC=hardenbox,DC=labo' -Type Computer |
    Where-Object LapsKind | Get-PSGPOLapsPassword -Server dc.hardenbox.labo | Format-Table ComputerName, Account, ExpirationTime, Source
```

## Sorties

- `PSGPOTools.LapsPassword`

## Voir aussi

- [Set-PSGPOLapsPasswordExpiration](set-psgpolapspasswordexpiration.md)
- [Toutes les commandes](../commands.md)
