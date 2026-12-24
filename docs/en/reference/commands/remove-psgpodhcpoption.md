# Remove-PSGPODhcpOption

Deletes an option of a DHCP server, of a scope or of a reservation: the clients get it from the level above.

_The help of the command, as `Get-Help Remove-PSGPODhcpOption -Full` gives it._

## Syntax

```powershell
Remove-PSGPODhcpOption [-Option] <GPOToolsDhcpOption> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The deletion is asked to the add-ons of the domain, then made on the server and written to the audit log. ISC dhcpd: its options are those of dhcpd.conf, changed in the file.

## Parameters

### -Option

The option (Get-PSGPODhcpOption).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpOption` | Yes | 1 | None | Yes |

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
$scope | Get-PSGPODhcpOption -OptionId 15 | Remove-PSGPODhcpOption
```

## Related

- [Set-PSGPODhcpOption](set-psgpodhcpoption.md)
- [All the commands](../commands.md)
