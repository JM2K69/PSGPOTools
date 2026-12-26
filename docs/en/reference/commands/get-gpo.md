# Get-GPO

Gets a GPO of the domain by its name or its GUID, or every GPO.

_The help of the command, as `Get-Help Get-GPO -Full` gives it._

## Syntax

```powershell
Get-GPO [-Guid] <guid> [[-Domain] <string>] [[-Server] <string>] [<CommonParameters>]
Get-GPO [[-Name] <string>] [[-Domain] <string>] [[-Server] <string>] [<CommonParameters>]
Get-GPO [[-Domain] <string>] [[-Server] <string>] [-All] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPO of the GroupPolicy module of Microsoft, so that a script written for it runs on HGPM, on Linux and against a Samba domain too.

A name is the exact display name of one GPO, without its case: no wildcard, and never the start of a longer name. A GPO that does not exist is an error that does not stop the script: nothing is returned with -ErrorAction SilentlyContinue.

The GPO returned has the properties of Microsoft's: Id, DisplayName, DomainName, Owner, GpoStatus, Description, CreationTime, ModificationTime, User and Computer (DSVersion, SysvolVersion, Enabled), WmiFilter, Path; DisplayName, GpoStatus, Description, User.Enabled, Computer.Enabled and WmiFilter can be set, which changes the GPO in the domain. Its methods: GenerateReport, GenerateReportToFile, Backup, Delete, Rename, GetSecurityInfo, IsAclConsistent and MakeAclConsistent.

What differs: its .NET type is PSGPOGpo, so a parameter typed [Microsoft.GroupPolicy.Gpo] refuses it; a SysvolVersion of 65535 is a folder that cannot be read; the methods Import, CopyTo and SetSecurityInfo do not exist (Import-GPO, Copy-GPO, Set-GPPermission). Its property Source, hidden, is the GPO of the directory of HGPM (Get-PSGPODirectory).

## Parameters

### -Guid

GUID of the GPO, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | 1 | None | Yes |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 2 | None | Yes |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 3 | None | No |

### -All

Every GPO of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-GPO -Name 'Workstations - Firewall'
```

### Example 2

```powershell
Get-GPO -All | Where-Object GpoStatus -NE AllSettingsEnabled
```

The GPOs with a part of their settings disabled.

### Example 3

```powershell
(Get-GPO -Name 'Kiosks').GpoStatus = 'UserSettingsDisabled'
```

Disables the user settings of a GPO.

## Outputs

- `PSGPOGpo`

## Related

- [Get-PSGPODirectory](get-psgpodirectory.md)
- [All the commands](../commands.md)
