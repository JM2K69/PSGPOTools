# Get-PSGPOAddOnConfiguration

Gives the settings of an add-on for the domain: AddOns.<name> of the configuration of the domain.

_The help of the command, as `Get-Help Get-PSGPOAddOnConfiguration -Full` gives it._

## Syntax

```powershell
Get-PSGPOAddOnConfiguration [-Name] <string> [[-Directory] <GPOToolsDirectory>] [<CommonParameters>]
```

## Description

An add-on of HGPM keeps its settings for the domain in the configuration of the domain, in AddOns.<Name>: every console of the domain reads them, only an administrator of the domain writes them (Save-PSGPOAddOnConfiguration). HGPM keeps them as they are: the add-on checks its own.

Without -Directory, the configuration in use: the one of the last domain read (the console, Get-PSGPODirectory, or a command given -Directory). With -Directory, the configuration of its domain.

The result is a copy of the settings, a hashtable: empty when the domain has none.

## Parameters

### -Name

The name of the add-on in the configuration: letters and digits (Contoso for HGPM.Contoso).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Directory

Directory of the domain (Get-PSGPODirectory), whose configuration is read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | No | 2 | None | No |

## Examples

### Example 1

```powershell
Get-PSGPOAddOnConfiguration -Name Contoso
```

### Example 2

```powershell
# In a hook of the add-on, given the directory of the domain:
$Settings = Get-PSGPOAddOnConfiguration -Name Contoso -Directory $Directory
if ($Settings.Required) { throw 'Type the ticket of the change first.' }
```

## Outputs

- `System.Collections.Hashtable`

## Related

- [All the commands](../commands.md)
