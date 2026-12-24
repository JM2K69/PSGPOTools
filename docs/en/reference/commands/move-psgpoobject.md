# Move-PSGPOObject

Moves an object or a container to another container, as Move of Active Directory Users and Computers.

_The help of the command, as `Get-Help Move-PSGPOObject -Full` gives it._

## Syntax

```powershell
Move-PSGPOObject [-Identity] <string> [-TargetPath] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Move-PSGPOObject [-Identity] <string> [-TargetPath] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Moves an object (a user, a group, a computer, a contact) or a container (an organizational unit, with what it holds) to a container of the tree of the domain: its distinguished name changes, the domain controller keeps the links (the groups follow). A container is not moved below itself. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Parameters

### -Identity

The object: distinguished name, account name (DOMAIN\name too), user principal name or name; or the objects of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -TargetPath

The distinguished name of the container to move it to.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -PassThru

Gives the object moved.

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
Move-PSGPOObject -Identity amartin -TargetPath "OU=Disabled Objects,$($domain.Domain.DistinguishedName)"
```

### Example 2

```powershell
# The computers of CN=Computers to the workstations of Paris
Get-PSGPOObject -Directory $domain -Container "CN=Computers,$($domain.Domain.DistinguishedName)" -Type Computer |
    Move-PSGPOObject -Directory $domain -TargetPath "OU=Workstations,OU=Paris,OU=Sites,$($domain.Domain.DistinguishedName)"
```

## Outputs

- `GPOToolsObject
GPOToolsContainer`

## Related

- [Rename-PSGPOObject](rename-psgpoobject.md)
- [All the commands](../commands.md)
