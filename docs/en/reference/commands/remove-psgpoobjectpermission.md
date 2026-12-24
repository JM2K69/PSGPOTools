# Remove-PSGPOObjectPermission

Removes entries set on objects of the directory: the entries Get-PSGPOObjectPermission gives, or those of an account.

_The help of the command, as `Get-Help Remove-PSGPOObjectPermission -Full` gives it._

## Syntax

```powershell
Remove-PSGPOObjectPermission [-Identity] <string> -Principal <string> [-Rights <string[]>] [-Type <string>] [-ObjectType <string>] [-AppliesTo <string>] [-InheritedObjectType <string>] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOObjectPermission -InputObject <GPOToolsPermission> [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Remove of Advanced Security Settings of Active Directory Users and Computers: the entries piped from Get-PSGPOObjectPermission, or those of an account set on the object (with -Rights, -Type, -ObjectType, -AppliesTo and -InheritedObjectType, only those that match). An inherited entry is not removed here: remove it from the container it comes from, or disable the inheritance (Disable-PSGPOObjectInheritance). The entry that protects an object from accidental deletion removed, it is no longer protected.

Each change is asked first to the add-ons (BeforeChange), then written to the audit log (RemovePermission), the entry in SDDL. -WhatIf says what would be removed.

## Parameters

### -InputObject

The entries to remove, as Get-PSGPOObjectPermission gives them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsPermission` | Yes | Named | None | Yes |

### -Identity

The objects or containers: their distinguished name, account name or name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Principal

The account whose entries are removed: its name, account name, DOMAIN\name, a well-known name or a SID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Rights

Only the entries of these rights (all of them, as Add-PSGPOObjectPermission names them).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Type

Only the entries of this type: Allow or Deny.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ObjectType

Only the entries for this class, attribute, property set, extended right or validated write.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -AppliesTo

Only the entries that apply to it: This, ThisAndDescendants, Descendants, Children, ThisAndChildren.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -InheritedObjectType

Only the entries for the descendants of this class.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | No | Named | None | No |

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
Get-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Explicit |
    Remove-PSGPOObjectPermission -WhatIf
```

### Example 2

```powershell
Remove-PSGPOObjectPermission -Identity 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -ObjectType computer
```

## Related

- [Add-PSGPOObjectPermission](add-psgpoobjectpermission.md)
- [Get-PSGPOObjectPermission](get-psgpoobjectpermission.md)
- [All the commands](../commands.md)
