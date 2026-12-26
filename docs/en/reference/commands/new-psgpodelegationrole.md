# New-PSGPODelegationRole

Defines a role of the delegation of control of the domain: tasks and permissions under a name.

_The help of the command, as `Get-Help New-PSGPODelegationRole -Full` gives it._

## Syntax

```powershell
New-PSGPODelegationRole [-Name] <string> [-Description <string>] [-Task <string[]>] [-Permission <hashtable[]>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODelegationRole [-Name] <string> -Directory <GPOToolsDirectory> [-Description <string>] [-Task <string[]>] [-Permission <hashtable[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODelegationRole -Predefined -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODelegationRole -Predefined [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

A role (a helpdesk, a team, a service) is written to the configuration of the domain (Delegation.Roles of SYSVOL\<domain>\PSGPOTools\Configuration.psd1), for every console of the domain: its tasks (those of Get-PSGPODelegationTask) and its own permissions, as Add-PSGPOObjectPermission takes them (without the account: the role gives them to the account it is granted to). Grant-PSGPODelegation -Role gives it on containers.

-Predefined adds the predefined roles of HGPM the domain has not yet, named in the language of the interface: Helpdesk, Account managers, Group managers, Group members, Workstation technicians, LAPS readers, Readers, Group Policy links, Phone book; then the roles of a tiered administration, one for each function a domain local group of the tiers is given (AGDLP): User accounts, Groups, Computers, Contact managers, Domain join, BitLocker recovery, LAPS expiration. A role of LAPS is left out when the schema has no LAPS, BitLocker recovery when it has no msFVE-RecoveryInformation. Once added, they are roles as the others: Set-PSGPODelegationRole and Remove-PSGPODelegationRole change and delete them.

Only the administrators of the domain write its configuration; its other settings are kept. The first change of a role copies there the roles and the DHCP servers OADUC left in the domain (Get-PSGPOConfiguration, Oaduc). A name already used is refused. -WhatIf says what would be written.

## Parameters

### -Name

The name of the role: Helpdesk Paris, Tier 1 servers...

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Description

What the role is for.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Task

Its tasks, as Get-PSGPODelegationTask names them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | `@()` | No |

### -Permission

Its own permissions: tables @{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' } (type: Allow, the default, or Deny).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable[]` | No | Named | `@()` | No |

### -Predefined

Adds the predefined roles the domain has not yet, instead of a role of its own.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

### -PassThru

Gives the role once written; with -Predefined, the roles added.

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
New-PSGPODelegationRole -Name 'Helpdesk' -Description 'The passwords of the users, the LAPS passwords' -Task ResetUserPasswords, UnlockUsers, ReadLapsPasswords
```

### Example 2

```powershell
New-PSGPODelegationRole -Predefined -PassThru | Format-Table Name, Tasks
```

### Example 3

```powershell
New-PSGPODelegationRole -Name 'Phone book' -Permission @{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }
```

## Outputs

- `GPOToolsDelegationRole`

## Related

- [Get-PSGPODelegationRole](get-psgpodelegationrole.md)
- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [All the commands](../commands.md)
