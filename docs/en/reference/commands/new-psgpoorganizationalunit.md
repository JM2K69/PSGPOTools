# New-PSGPOOrganizationalUnit

Creates an organizational unit, as New Organizational Unit of Active Directory Users and Computers.

_The help of the command, as `Get-Help New-PSGPOOrganizationalUnit -Full` gives it._

## Syntax

```powershell
New-PSGPOOrganizationalUnit [-Name] <string> -Path <string> [-Description <string>] [-ProtectedFromAccidentalDeletion <bool>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOOrganizationalUnit [-Name] <string> -Path <string> -Directory <GPOToolsDirectory> [-Description <string>] [-ProtectedFromAccidentalDeletion <bool>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes an organizational unit below the domain or another one, protected from accidental deletion by default (as dsa.msc does: Everyone is denied to delete it, and to delete the objects of its container). Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange). It is added to the tree of the directory.

## Parameters

### -Name

The name of the organizational unit.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Path

The distinguished name of its parent: the domain, or an organizational unit.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Description

Description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ProtectedFromAccidentalDeletion

Protected from accidental deletion: $true by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | `True` | No |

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
New-PSGPOOrganizationalUnit -Path "OU=Sites,$($domain.Domain.DistinguishedName)" -Name 'Lyon' -Description 'The site of Lyon'
```

## Outputs

- `GPOToolsContainer`

## Related

- [All the commands](../commands.md)
