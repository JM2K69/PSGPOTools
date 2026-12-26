# Get-GPOReport

Makes the report of a GPO, or of every GPO of the domain, in XML or in HTML.

_The help of the command, as `Get-Help Get-GPOReport -Full` gives it._

## Syntax

```powershell
Get-GPOReport [-Guid] <guid> [-ReportType] <string> [[-Path] <string>] [[-Domain] <string>] [[-Server] <string>] [<CommonParameters>]
Get-GPOReport [[-Name] <string>] [-ReportType] <string> [[-Path] <string>] [[-Domain] <string>] [[-Server] <string>] [<CommonParameters>]
Get-GPOReport [-ReportType] <string> [[-Path] <string>] [[-Domain] <string>] [[-Server] <string>] [-All] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPOReport of the GroupPolicy module of Microsoft: the text of the report, or a file with -Path and no output.

The XML report follows the schema of GPMC: GPO.Name, GPO.Identifier, GPO.LinksTo.SOMPath, GPO.Computer.Enabled, GPO.Computer.ExtensionData, GPO.SecurityDescriptor, GPO.FilterName... With -All, the GPOs are the elements GPO of the root element report. The Administrative Templates are named by the ADMX files the console loads, once in the session (the central store of the domain first; Initialize-PSGPOAdmx loads others); without them, they are registry values.

What differs: the extensions of the report are the Administrative Templates, the security settings, the advanced audit policy, the scripts and the preferences. The other ones are not written as GPMC does: the Windows Firewall, AppLocker, the certificates and the name resolution policy are registry values of the extension Registry; the software installation, the folder redirection and the wireless policies are left out. The HTML report is the one of HGPM.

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

### -ReportType

Xml or Html.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -Path

File to write the report in; the text is returned without it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 3 | None | No |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 4 | None | Yes |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 5 | None | No |

### -All

One report for every GPO of the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | 6 | None | No |

## Examples

### Example 1

```powershell
Get-GPOReport -Name 'Workstations' -ReportType Html -Path ./workstations.html
```

### Example 2

```powershell
([xml](Get-GPOReport -Name 'Workstations' -ReportType Xml)).GPO.LinksTo.SOMPath
```

Where a GPO is linked.

### Example 3

```powershell
Get-GPO -All | Where-Object { -not ([xml]$($_.GenerateReport('Xml'))).GPO.LinksTo }
```

The GPOs linked nowhere.

## Outputs

- `System.String`

## Related

- [Get-PSGPOReport](get-psgporeport.md)
- [All the commands](../commands.md)
