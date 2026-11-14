# Save-PSGPOAddOnConfiguration

Writes the settings of an add-on for the domain: AddOns.<name> of the configuration of the domain.

_The help of the command, as `Get-Help Save-PSGPOAddOnConfiguration -Full` gives it._

## Syntax

```powershell
Save-PSGPOAddOnConfiguration [-Directory] <GPOToolsDirectory> [-Name] <string> [-Settings] <hashtable> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Writes the settings of an add-on of HGPM in the configuration of the domain of -Directory (Configuration.psd1 in SYSVOL\<domain>\PSGPOTools), in AddOns.<Name>: every console of the domain reads them (Get-PSGPOAddOnConfiguration). The other settings stay as the domain has them now, those of the other add-ons too: the configuration is read again first, as another console may have changed it.

Only an administrator of the domain writes the configuration. It is written in the audit log, as every configuration saved. $null, or an empty table, removes the settings of the add-on. HGPM keeps the settings as they are: the add-on checks its own before it writes them.

## Parameters

### -Directory

Directory of the domain (Get-PSGPODirectory), whose configuration is written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | 1 | None | No |

### -Name

The name of the add-on in the configuration: letters and digits (Contoso for HGPM.Contoso).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

### -Settings

Its settings, a hashtable of values the configuration can hold (texts, numbers, booleans, tables and lists of them); $null removes them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | Yes | 3 | None | No |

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
Save-PSGPOAddOnConfiguration -Directory (Get-PSGPODirectory) -Name Contoso -Settings @{ Required = $true; Pattern = '^CHG\d{7}$' }
```

### Example 2

```powershell
Save-PSGPOAddOnConfiguration -Directory (Get-PSGPODirectory) -Name Contoso -Settings $null -WhatIf
```

## Related

- [All the commands](../commands.md)
