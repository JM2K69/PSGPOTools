# Get-PSGPORoleAssignment

Who holds which role of the delegation of control, and where: granted, or partial.

_The help of the command, as `Get-Help Get-PSGPORoleAssignment -Full` gives it._

## Syntax

```powershell
Get-PSGPORoleAssignment [-Role <string[]>] [-Principal <string[]>] [-SearchBase <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPORoleAssignment -Directory <GPOToolsDirectory> [-Role <string[]>] [-Principal <string[]>] [-SearchBase <string>] [<CommonParameters>]
```

## Description

The containers of the domain (or those below -SearchBase) are read: for each account their own entries are set for, each role of the configuration of the domain (Get-PSGPODelegationRole) whose entries are all there (State Granted), or some of them (State Partial, Missing: how many are not): the drift of a container from a role, a role changed since it was granted, an entry removed by hand. Their permissions are read in one search for the containers of a same container.

## Parameters

### -Role

Only these roles, by their name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Principal

Only the roles of these accounts: their name as the results give it (wildcards), their account name or their SID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -SearchBase

The container to read and those below it: its distinguished name or name. The domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Get-PSGPORoleAssignment | Format-Table Role, Principal, DistinguishedName, State
```

### Example 2

```powershell
# The drift: the roles no longer whole
Get-PSGPORoleAssignment -Role 'Helpdesk*' | Where-Object State -EQ 'Partial'
```

## Outputs

- `GPOToolsRoleAssignment`

## Related

- [Get-PSGPODelegationRole](get-psgpodelegationrole.md)
- [All the commands](../commands.md)
