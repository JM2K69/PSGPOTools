# New-PSGPOContact

Creates a contact, as New Contact of Active Directory Users and Computers.

_The help of the command, as `Get-Help New-PSGPOContact -Full` gives it._

## Syntax

```powershell
New-PSGPOContact [-Name] <string> -Path <string> [-GivenName <string>] [-Surname <string>] [-DisplayName <string>] [-EmailAddress <string>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOContact [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-GivenName <string>] [-Surname <string>] [-DisplayName <string>] [-EmailAddress <string>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a contact in a container: a person outside the domain, with no account (a supplier, a partner), its first and last names, display name and e-mail. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Parameters

### -Name

The full name of the contact: the name of its object (CN) in the container.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Path

The distinguished name of the container.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -GivenName

First name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Surname

Last name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DisplayName

Display name; the full name by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EmailAddress

E-mail.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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

### -WhatIf

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Confirm

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
New-PSGPOContact -Path "OU=Users,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'Paul Lambert (supplier)' -GivenName Paul -Surname Lambert -EmailAddress paul.lambert@fabrikam.com
```

## Outputs

- `GPOToolsContact`

## Related

- [All the commands](../commands.md)
