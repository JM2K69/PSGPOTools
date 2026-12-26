# Set-GPPermission

Gives an account a permission level on a GPO, or on all of them.

_The help of the command, as `Get-Help Set-GPPermission -Full` gives it._

## Syntax

```powershell
Set-GPPermission -Guid <guid> -PermissionLevel <string> -TargetName <string> -TargetType <string> [-Replace] [-DomainName <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPPermission [[-Name] <string>] -PermissionLevel <string> -TargetName <string> -TargetType <string> [-Replace] [-DomainName <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-GPPermission -PermissionLevel <string> -TargetName <string> -TargetType <string> [-All] [-Replace] [-DomainName <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, alias (Set-GPPermissions), parameters and output (the GPO) as Set-GPPermission of the GroupPolicy module of Microsoft: without -Replace the level can only be raised, and None removes the account. The rights are written on the container of the GPO and on its folder in SYSVOL.

What differs: an account whose rights are not a level of GPMC (custom or denied ones) is changed with -Replace only, with a warning otherwise; without -Replace, an account that applies the GPO and gets the right to edit it goes on applying it; an account of another domain is given by its SID. A warning says when the computers can no longer read the GPO, whose user settings would not apply anymore.

## Parameters

### -Guid

GUID of the GPO, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -All

All the GPOs of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PermissionLevel

None, GpoRead, GpoApply (read, and the GPO applies), GpoEdit, or GpoEditDeleteModifySecurity. The other values of Microsoft are not levels of a GPO.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -TargetName

The account: name, DOMAIN\name, name@domain, NT AUTHORITY\name or its SID; a computer with or without its final $.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -TargetType

User, Group or Computer: an account of another type is an error.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Replace

Removes the permissions the account has first, so that a lower level can be given.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -DomainName

DNS name of the domain of the GPO; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Set-GPPermission -Name 'Servers - Baseline' -TargetName 'CONTOSO\GPO Editors' -TargetType Group -PermissionLevel GpoEdit
```

### Example 2

```powershell
Get-GPO -Name 'Servers - Baseline' | Set-GPPermission -TargetName 'Authenticated Users' -TargetType Group -PermissionLevel GpoRead -Replace
```

The GPO does not apply to everyone anymore; the computers still read it.

## Outputs

- `PSGPOGpo`

## Related

- [Set-PSGPOPermission](set-psgpopermission.md)
- [All the commands](../commands.md)
