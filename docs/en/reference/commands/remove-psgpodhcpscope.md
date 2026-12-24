# Remove-PSGPODhcpScope

Deletes a scope of a DHCP server, with its reservations, leases and options.

_The help of the command, as `Get-Help Remove-PSGPODhcpScope -Full` gives it._

## Syntax

```powershell
Remove-PSGPODhcpScope [-Scope] <GPOToolsDhcpScope> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The deletion is asked to the add-ons of the domain, then made on the server and written to the audit log. Windows deletes the scope even when clients hold leases in it (they keep their address until it ends, then ask another server). Kea: the subnet is taken out of its configuration, written (config-write).

## Parameters

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Yes | 1 | None | Yes |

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
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope 192.168.250.0 | Remove-PSGPODhcpScope -WhatIf
```

## Related

- [New-PSGPODhcpScope](new-psgpodhcpscope.md)
- [All the commands](../commands.md)
