# Get-PSGPOLapsPassword

The LAPS password of computers: the password of their local administrator, as LAPS keeps it.

_The help of the command, as `Get-Help Get-PSGPOLapsPassword -Full` gives it._

## Syntax

```powershell
Get-PSGPOLapsPassword [-Identity] <string> [-AsPlainText] [-IncludeHistory] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOLapsPassword [-Identity] <string> -Directory <GPOToolsDirectory> [-AsPlainText] [-IncludeHistory] [<CommonParameters>]
```

## Description

As the LAPS tab of Active Directory Users and Computers and Get-LapsADPassword: the password Windows LAPS keeps in the computer object (msLAPS-Password: its account, the time it was set, the password; msLAPS-EncryptedPassword when it is encrypted), else the one of legacy Microsoft LAPS (ms-Mcs-AdmPwd), and when it expires. Windows and Samba AD domains, read over LDAP from Windows and Linux.

The passwords are confidential attributes: only the accounts given the right read them (by default, the administrators of the domain). A computer without a password the account may read is an error that says why. The password is a SecureString, its text with -AsPlainText. Each read that gives a password goes to the audit log (ReadLapsPassword), never the password.

An encrypted password (msLAPS-EncryptedPassword, DPAPI-NG; msLAPS-EncryptedDSRMPassword for a domain controller) is decrypted when the account is among its readers (the policy of Windows LAPS names them): on Windows by the system, on Linux with the key the domain controller gives (GetKey of the Group Key Distribution Service, called with the Samba Python bindings and the Kerberos ticket of the session). Only Windows domain controllers give it: a Samba AD domain has no encrypted password. When it is not decrypted, an error says why. -IncludeHistory gives the passwords kept before it too (encrypted Windows LAPS).

## Parameters

### -Identity

The computers: their distinguished name, account name (PC01$) or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -AsPlainText

The password as a text, not a SecureString.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -IncludeHistory

The passwords kept before the current one too (msLAPS-EncryptedPasswordHistory), newest first: their IsHistory is set.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPOLapsPassword -Identity PAR-WS-001 -AsPlainText
```

### Example 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Get-PSGPOObject -Server dc.hardenbox.labo -Container 'OU=Workstations,DC=hardenbox,DC=labo' -Type Computer |
    Where-Object LapsKind | Get-PSGPOLapsPassword -Server dc.hardenbox.labo | Format-Table ComputerName, Account, ExpirationTime, Source
```

## Outputs

- `PSGPOTools.LapsPassword`

## Related

- [Set-PSGPOLapsPasswordExpiration](set-psgpolapspasswordexpiration.md)
- [All the commands](../commands.md)
