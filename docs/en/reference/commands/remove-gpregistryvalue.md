# Remove-GPRegistryValue

Removes registry values from a GPO, which then says nothing of them.

_The help of the command, as `Get-Help Remove-GPRegistryValue -Full` gives it._

## Syntax

```powershell
Remove-GPRegistryValue [-Guid] <guid> [-Key] <string> [[-ValueName] <string>] [[-Domain] <string>] [[-Server] <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPRegistryValue [[-Name] <string>] [-Key] <string> [[-ValueName] <string>] [[-Domain] <string>] [[-Server] <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Remove-GPRegistryValue of the GroupPolicy module of Microsoft: the value of -ValueName, set or deleted by the GPO, or all the values of the key without it. A key under which subkeys are configured is an error, and nothing is removed, as with Microsoft's command.

The clients put back what they had before; Set-GPRegistryValue -Disable makes them delete the value instead.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: a subkey given by the pipeline of Get-GPRegistryValue is refused: it is only a way to go down.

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

### -Key

The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... .

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | Yes |

### -ValueName

The value; '' or (default) for the default value of the key. All the values of the key without it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 3 | None | Yes |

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
Remove-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Contoso' -ValueName Mode
```

### Example 2

```powershell
Get-GPO -All | Remove-GPRegistryValue -Key 'HKCU\Software\Policies\Contoso' -ErrorAction SilentlyContinue -WhatIf
```

Says from which GPOs the values of a key would be removed.

## Outputs

- `PSGPOGpo`

## Related

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [All the commands](../commands.md)
