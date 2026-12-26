# Invoke-GPUpdate

Makes a computer apply its GPOs now.

_The help of the command, as `Get-Help Invoke-GPUpdate -Full` gives it._

## Syntax

```powershell
Invoke-GPUpdate [[-Computer] <string>] [[-RandomDelayInMinutes] <int>] [-Force] [-Target <string>] [-AsJob] [-Boot] [-LogOff] [-WhatIf] [-Confirm] [<CommonParameters>]
Invoke-GPUpdate [[-Computer] <string>] [[-RandomDelayInMinutes] <int>] [-Target <string>] [-AsJob] [-Boot] [-LogOff] [-Sync] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name and parameters as Invoke-GPUpdate of the GroupPolicy module of Microsoft.

What differs: the GPOs are applied at once, the command waits for the end, and says so when it failed; nothing is scheduled. On Windows, gpupdate on this computer; on another one, the command of Microsoft when RSAT is there, which schedules it with no delay, else gpupdate through PowerShell remoting. On Linux, samba-gpupdate as root, on this computer only, for the computer part: Invoke-PSGPOUpdate -User applies the one of a user.

-RandomDelayInMinutes, -Boot, -LogOff and -Sync are accepted and do nothing, with a warning.

## Parameters

### -Computer

The computer: name, DNS name, DOMAIN\name or contoso.com\name; this one by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -RandomDelayInMinutes

Not honoured: the GPOs are applied at once, as with 0.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | 2 | `0` | No |

### -Force

Applies all the settings again, not only those that changed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Target

User or Computer: this part only; the two of them by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -AsJob

Gives a job for each computer, and does not wait: Receive-Job says what failed.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Boot

Not honoured: the computer is not restarted.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -LogOff

Not honoured: the user is not logged off.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Sync

Not honoured: the next startup and logon apply the GPOs as they do.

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
Invoke-GPUpdate -Force
```

### Example 2

```powershell
'srv1.contoso.com', 'srv2.contoso.com' | Invoke-GPUpdate -Target Computer -RandomDelayInMinutes 0
```

### Example 3

```powershell
Get-ADComputer -Filter "Name -like 'SRV*'" | Invoke-GPUpdate -AsJob | Wait-Job | Receive-Job
```

## Outputs

- `System.Void`
- `System.Management.Automation.Job`

## Related

- [Invoke-PSGPOUpdate](invoke-psgpoupdate.md)
- [All the commands](../commands.md)
