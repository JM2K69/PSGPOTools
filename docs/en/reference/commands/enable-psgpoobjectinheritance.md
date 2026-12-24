# Enable-PSGPOObjectInheritance

Lets objects of the directory inherit the permissions of their container again.

_The help of the command, as `Get-Help Enable-PSGPOObjectInheritance -Full` gives it._

## Syntax

```powershell
Enable-PSGPOObjectInheritance [-Identity] <string> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Enable-PSGPOObjectInheritance [-Identity] <string> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Enable inheritance of Advanced Security Settings of Active Directory Users and Computers: the entries the containers above pass on apply to the object again, beside those set on it (the entries kept when the inheritance was disabled stay its own). An object that inherits already is left as it is.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (SetInheritance). -WhatIf says what would be changed.

## Parameters

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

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
Enable-PSGPOObjectInheritance -Identity 'OU=Tier 1,DC=corp,DC=contoso,DC=com'
```

## Related

- [Disable-PSGPOObjectInheritance](disable-psgpoobjectinheritance.md)
- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [All the commands](../commands.md)
