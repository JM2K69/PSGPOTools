# Revoke-PSGPODelegation

Takes back the control of containers delegated to users or groups for some tasks.

_The help of the command, as `Get-Help Revoke-PSGPODelegation -Full` gives it._

## Syntax

```powershell
Revoke-PSGPODelegation [-Identity] <string> [-Principal <string[]>] [-Task <string[]>] [-Role <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Revoke-PSGPODelegation [-Identity] <string> -Directory <GPOToolsDirectory> [-Principal <string[]>] [-Task <string[]>] [-Role <string[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The entries the tasks set on the container for each account (as Grant-PSGPODelegation and the Delegation of Control Wizard of Active Directory Users and Computers set them) are removed; the other entries of the account are left. Let the computers write their own LAPS password is for SELF, without -Principal.

Each entry removed is asked first to the add-ons, then written to the audit log (RemovePermission). -WhatIf says what would be taken back.

## Parameters

### -Identity

The containers: an organizational unit, a container or the domain, by its distinguished name or name; the objects of Get-PSGPOObject, piped; or a zone of the DNS, or CN=MicrosoftDNS of a partition, by its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Principal

The users or groups: their name, account name, DOMAIN\name, a well-known name or a SID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Task

The tasks, as Get-PSGPODelegationTask names them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | `@()` | No |

### -Role

The roles of the configuration of the domain, by their name (Get-PSGPODelegationRole): their tasks and their own permissions.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | `@()` | No |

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
Revoke-PSGPODelegation -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Task UnlockUsers -WhatIf
```

## Related

- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [Get-PSGPODelegation](get-psgpodelegation.md)
- [All the commands](../commands.md)
