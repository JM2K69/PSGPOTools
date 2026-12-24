# Set-PSGPOObjectOwner

Gives objects of the directory another owner.

_The help of the command, as `Get-Help Set-PSGPOObjectOwner -Full` gives it._

## Syntax

```powershell
Set-PSGPOObjectOwner [-Identity] <string> -Owner <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOObjectOwner [-Identity] <string> -Owner <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Owner Change of Advanced Security Settings of Active Directory Users and Computers: the owner of the object, the account that may always change its permissions. The domain controller decides which owners the account may give: itself or a group it is a member of, any account for an administrator of the domain.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (SetOwner), the owner before and after. -WhatIf says what would be changed.

## Parameters

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Owner

The new owner: its name, account name, DOMAIN\name, a well-known name (Domain Admins, BUILTIN\Administrators, in English or in French) or a SID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -PassThru

Gives the permissions of the object once changed (Get-PSGPOObjectSecurity).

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
Set-PSGPOObjectOwner -Identity 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Owner 'Domain Admins'
```

## Outputs

- `GPOToolsObjectSecurity`

## Related

- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [All the commands](../commands.md)
