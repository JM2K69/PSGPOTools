# Get-PSGPODelegation

The tasks the control of containers is delegated for, and to whom.

_The help of the command, as `Get-Help Get-PSGPODelegation -Full` gives it._

## Syntax

```powershell
Get-PSGPODelegation [-Identity] <string> [-Principal <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODelegation [-Identity] <string> -Directory <GPOToolsDirectory> [-Principal <string[]>] [<CommonParameters>]
```

## Description

Read from the entries set on each container (not those it inherits): for each account they are set for, each task of Get-PSGPODelegationTask whose entries are all there (State Granted), or some of them (State Partial, Missing: how many are not). A delegation made with the Delegation of Control Wizard of Active Directory Users and Computers is found as well as one made by Grant-PSGPODelegation.

## Parameters

### -Identity

The containers: an organizational unit, a container or the domain, by its distinguished name or name; the objects of Get-PSGPOObject, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Principal

Only the delegations to these accounts: their name as the delegations give it (wildcards), their account name or their SID.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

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
Get-PSGPODelegation -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
```

## Outputs

- `GPOToolsDelegation`

## Related

- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [All the commands](../commands.md)
