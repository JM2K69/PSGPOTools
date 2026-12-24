# Add-PSGPOObjectPermission

Adds an entry to the permissions of objects of the directory: an account allowed or denied rights on them.

_The help of the command, as `Get-Help Add-PSGPOObjectPermission -Full` gives it._

## Syntax

```powershell
Add-PSGPOObjectPermission [-Identity] <string> -Principal <string> -Rights <string[]> [-Type <string>] [-ObjectType <string>] [-AppliesTo <string>] [-InheritedObjectType <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPOObjectPermission [-Identity] <string> -Principal <string> -Rights <string[]> -Directory <GPOToolsDirectory> [-Type <string>] [-ObjectType <string>] [-AppliesTo <string>] [-InheritedObjectType <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Add of Advanced Security Settings of Active Directory Users and Computers: an entry set on the object (not inherited) that allows or denies rights to an account, for a class, an attribute, a property set, an extended right or a validated write when -ObjectType names one, on the object, its descendants or those of a class (-AppliesTo, -InheritedObjectType). The denied entries come first, as Windows orders them; an entry the object already has is left. The domain controller computes again the entries its descendants inherit.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (AddPermission), the entry in SDDL. -WhatIf says what would be added.

## Parameters

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Principal

The account: its name, account name, DOMAIN\name, a well-known name (Everyone, NT AUTHORITY\SELF, BUILTIN\Administrators, Domain Admins in English or in French) or a SID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Rights

The rights: GenericAll (Full control), GenericRead (Read), GenericWrite (Write), CreateChild, DeleteChild, ListChildren, Self (validated writes), ReadProperty, WriteProperty, DeleteTree, ListObject, ControlAccess (extended rights), Delete, ReadControl (Read permissions), WriteDacl (Modify permissions), WriteOwner (Modify owner).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | Yes | Named | None | No |

### -Type

Allow, the default, or Deny.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Allow` | No |

### -ObjectType

What the rights are for: a class for CreateChild and DeleteChild (user, computer...), an attribute or a property set for ReadProperty and WriteProperty (pwdLastSet, Personal Information...), an extended right for ControlAccess (Reset Password...), a validated write for Self; its name or GUID. Every one of them without it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -AppliesTo

This (this object only, the default), ThisAndDescendants, Descendants, Children (its child objects only) or ThisAndChildren.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `This` | No |

### -InheritedObjectType

The class of the descendants it applies to (user, group, computer...): its name or GUID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -PassThru

Gives the entry added, in words.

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
# The helpdesk resets the passwords of the users of an OU
Add-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
    -Rights ControlAccess -ObjectType 'Reset Password' -AppliesTo Descendants -InheritedObjectType user
```

### Example 2

```powershell
Add-PSGPOObjectPermission -Identity 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
    -Rights CreateChild, DeleteChild -ObjectType computer -AppliesTo ThisAndDescendants -WhatIf
```

## Outputs

- `GPOToolsPermission`

## Related

- [Remove-PSGPOObjectPermission](remove-psgpoobjectpermission.md)
- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [All the commands](../commands.md)
