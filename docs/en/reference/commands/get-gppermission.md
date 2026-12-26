# Get-GPPermission

Gets the permission level of the accounts on a GPO.

_The help of the command, as `Get-Help Get-GPPermission -Full` gives it._

## Syntax

```powershell
Get-GPPermission -Guid <guid> [-TargetName <string>] [-TargetType <string>] [-All] [-DomainName <string>] [-Server <string>] [<CommonParameters>]
Get-GPPermission [[-Name] <string>] [-TargetName <string>] [-TargetType <string>] [-All] [-DomainName <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, alias (Get-GPPermissions), parameters and output as Get-GPPermission of the GroupPolicy module of Microsoft: Trustee (Name, Domain, Sid, SidType, DSPath), Permission (GpoRead, GpoApply, GpoEdit, GpoEditDeleteModifySecurity, GpoCustom), Inherited and Denied. An account with no permission of its own on the GPO is an error, not terminating.

What differs: Sid is a text, with its Value property, as the class of Windows does not exist on Linux; an account of another domain is given by its SID; -TargetType may be left out.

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

### -TargetName

The account: name, DOMAIN\name, name@domain, NT AUTHORITY\name or its SID; a computer with or without its final $.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -TargetType

User, Group or Computer: an account of another type is an error.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -All

The permissions of all the accounts.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -DomainName

DNS name of the domain of the GPO; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to read; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-GPPermission -Name 'Servers - Baseline' -TargetName 'Domain Admins' -TargetType Group
```

### Example 2

```powershell
Get-GPO -All | ForEach-Object { $gpo = $_; $gpo | Get-GPPermission -All | Select-Object @{ n = 'Gpo'; e = { $gpo.DisplayName } }, Trustee, Permission }
```

The permissions of all the GPOs of the domain.

## Outputs

- `PSGPOGpoPermission`

## Related

- [Get-PSGPOPermission](get-psgpopermission.md)
- [All the commands](../commands.md)
