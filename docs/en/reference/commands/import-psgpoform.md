# Import-PSGPOForm

Gives a Forms.json to the domain: every HMAD of the domain uses its forms.

_The help of the command, as `Get-Help Import-PSGPOForm -Full` gives it._

## Syntax

```powershell
Import-PSGPOForm [-Path] <string> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Checks the file (Test-PSGPOForm, with the schema of the forest), then writes it in SYSVOL\<domain>\PSGPOTools\Forms.json on the domain controller of -Directory, instead of the one the domain had. Nothing is written when one form of the file is not valid. The change is in the audit log (SaveForms).

Only an administrator of the domain can write there. The commands of the file then run in the session of every administrator who opens a form, with their account: import only a file you have read, as you would a logon script.

A console that is open uses the new forms after F5 or once it is opened again. Samba does not replicate SYSVOL by itself: the other domain controllers have the file when your replication of SYSVOL has copied it.

## Parameters

### -Path

The file.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Directory

Directory of the domain (Get-PSGPODirectory).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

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
Import-PSGPOForm -Path ./Forms.json -Directory (Get-PSGPODirectory)
```

## Related

- [Export-PSGPOForm](export-psgpoform.md)
- [Remove-PSGPOForm](remove-psgpoform.md)
- [All the commands](../commands.md)
