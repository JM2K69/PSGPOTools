# Get-PSGPOObjectSecurity

The permissions of objects of the directory: their owner and the entries of their DACL, in words.

_The help of the command, as `Get-Help Get-PSGPOObjectSecurity -Full` gives it._

## Syntax

```powershell
Get-PSGPOObjectSecurity [-Identity] <string> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOObjectSecurity [-Identity] <string> -Directory <GPOToolsDirectory> [<CommonParameters>]
```

## Description

As the Security tab of Active Directory Users and Computers (Advanced Security Settings): the owner of the object, whether it inherits the permissions of its container, and each access control entry of its DACL: the account (CORP\Helpdesk, NT AUTHORITY\SYSTEM...), Allow or Deny, the access in words (Full control, Read, Reset Password, Create User objects, Read and write Personal Information...), what it applies to (This object only, Descendant User objects...), and for an inherited entry the container it comes from.

The names of the classes, attributes, property sets, extended rights and validated writes are read once from the schema and the extended rights of the forest; the accounts from the domain. Windows and Samba AD domains, read over LDAP from Windows and Linux.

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

## Examples

### Example 1

```powershell
(Get-PSGPOObjectSecurity -Identity 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com').Permissions |
    Format-Table Type, Principal, Access, AppliesTo, InheritedFrom
```

### Example 2

```powershell
Get-PSGPOObjectSecurity -Server dc.hardenbox.labo -Identity amartin | Select-Object Owner, InheritanceEnabled
```

## Outputs

- `GPOToolsObjectSecurity`

## Related

- [Get-PSGPOObjectPermission](get-psgpoobjectpermission.md)
- [All the commands](../commands.md)
