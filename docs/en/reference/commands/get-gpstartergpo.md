# Get-GPStarterGPO

Gets a Starter GPO of the domain by its name or its GUID, or every Starter GPO.

_The help of the command, as `Get-Help Get-GPStarterGPO -Full` gives it._

## Syntax

```powershell
Get-GPStarterGPO -Guid <guid> [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPStarterGPO [[-Name] <string>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPStarterGPO [-All] [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPStarterGPO of the GroupPolicy module of Microsoft: DisplayName, Id, Owner, CreationTime, ModificationTime, UserVersion, ComputerVersion, StarterGpoVersion, StarterGpoType, Author, Description. Give one to New-GPO through the pipeline to start a GPO from it.

A Starter GPO is a folder of SYSVOL with no object in the directory: its owner and its dates are those of this folder. A domain without Starter GPOs returns nothing with -All.

What differs: the object has no method.

## Parameters

### -Guid

GUID of the Starter GPO, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -Name

Exact name of the Starter GPO, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -All

Every Starter GPO of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-GPStarterGPO -All
```

### Example 2

```powershell
Get-GPStarterGPO -Name 'Base' | New-GPO -Name 'Servers - Base'
```

## Outputs

- `PSGPOStarterGpo`

## Related

- [Get-PSGPOStarterGpo](get-psgpostartergpo.md)
- [All the commands](../commands.md)
