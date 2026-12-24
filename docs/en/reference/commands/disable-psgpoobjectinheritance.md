# Disable-PSGPOObjectInheritance

Stops objects of the directory from inheriting the permissions of their container.

_The help of the command, as `Get-Help Disable-PSGPOObjectInheritance -Full` gives it._

## Syntax

```powershell
Disable-PSGPOObjectInheritance [-Identity] <string> [-KeepInherited] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Disable-PSGPOObjectInheritance [-Identity] <string> -Directory <GPOToolsDirectory> [-KeepInherited] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Disable inheritance of Advanced Security Settings of Active Directory Users and Computers: the entries of the containers above no longer apply to the object. With -KeepInherited, those it inherits now become its own ("Convert inherited permissions into explicit permissions on this object"); without it, they are removed ("Remove all inherited permissions from this object"): only the entries set on it are left. An object whose inheritance is already disabled is left as it is.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (SetInheritance). -WhatIf says what would be changed.

## Parameters

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -KeepInherited

The entries it inherits now become its own.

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
Disable-PSGPOObjectInheritance -Identity 'OU=Tier 1,DC=corp,DC=contoso,DC=com' -KeepInherited -WhatIf
```

## Related

- [Enable-PSGPOObjectInheritance](enable-psgpoobjectinheritance.md)
- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [All the commands](../commands.md)
