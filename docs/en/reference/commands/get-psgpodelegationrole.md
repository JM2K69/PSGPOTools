# Get-PSGPODelegationRole

The roles of the delegation of control of the domain: tasks and permissions under a name.

_The help of the command, as `Get-Help Get-PSGPODelegationRole -Full` gives it._

## Syntax

```powershell
Get-PSGPODelegationRole [[-Name] <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODelegationRole [[-Name] <string[]>] -Directory <GPOToolsDirectory> [<CommonParameters>]
```

## Description

The roles the configuration of the domain defines (Delegation.Roles of SYSVOL\<domain>\PSGPOTools\Configuration.psd1, the same for every console of the domain): for each one its name, its description, its tasks (those of Get-PSGPODelegationTask) and its own permissions. Grant-PSGPODelegation -Role gives one to users or groups on containers; Get-PSGPORoleAssignment says who holds which role where.

Then the roles OADUC, now part of HGPM, left in the domain (Source: OADUC), those whose name no role of HGPM has: they are read in its configuration, and copied in the one of HGPM with the first change of a role or of a DHCP server.

## Parameters

### -Name

Only these roles, by their name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 1 | None | No |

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
Get-PSGPODelegationRole | Format-Table Name, Source, Tasks, Description
```

## Outputs

- `GPOToolsDelegationRole`

## Related

- [New-PSGPODelegationRole](new-psgpodelegationrole.md)
- [All the commands](../commands.md)
