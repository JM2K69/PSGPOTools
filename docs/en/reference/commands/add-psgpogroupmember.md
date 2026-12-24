# Add-PSGPOGroupMember

Adds users, groups, computers or contacts to a group, as Add to a group of Active Directory Users and Computers.

_The help of the command, as `Get-Help Add-PSGPOGroupMember -Full` gives it._

## Syntax

```powershell
Add-PSGPOGroupMember [-Identity] <string> [-Members] <string[]> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPOGroupMember [-Identity] <string> [-Members] <string[]> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Adds members to a group: those its scope can hold (a global group: users, computers and global groups; a universal group: global and universal groups too; a domain local group: any of them), a group not to itself. Those already members are left as they are. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Parameters

### -Identity

The group: distinguished name, account name (DOMAIN\name too) or name; or the groups of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Members

The members to add: distinguished names, account names or names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | Yes | 2 | None | No |

### -PassThru

Gives the members added.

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
Add-PSGPOGroupMember -Identity 'GL-Paris-Share-RW' -Members amartin, bdurand
```

### Example 2

```powershell
# Every user of a container in a group
$users = Get-PSGPOObject -Directory $domain -Container "OU=Users,OU=Paris,OU=Sites,$($domain.Domain.DistinguishedName)" -Type User
Add-PSGPOGroupMember -Directory $domain -Identity 'Paris - All' -Members $users.DistinguishedName
```

## Outputs

- `GPOToolsObject`

## Related

- [Remove-PSGPOGroupMember](remove-psgpogroupmember.md)
- [All the commands](../commands.md)
