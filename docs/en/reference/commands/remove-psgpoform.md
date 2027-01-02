# Remove-PSGPOForm

Removes the Forms.json of the domain: its forms are those of HMAD again.

_The help of the command, as `Get-Help Remove-PSGPOForm -Full` gives it._

## Syntax

```powershell
Remove-PSGPOForm [-Directory] <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes SYSVOL\<domain>\PSGPOTools\Forms.json on the domain controller of -Directory. The change is in the audit log (SaveForms). Export-PSGPOForm -Directory saves the file first.

## Parameters

### -Directory

Directory of the domain (Get-PSGPODirectory).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | 1 | None | No |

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
Remove-PSGPOForm -Directory (Get-PSGPODirectory)
```

## Related

- [Import-PSGPOForm](import-psgpoform.md)
- [All the commands](../commands.md)
