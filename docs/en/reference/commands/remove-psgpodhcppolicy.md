# Remove-PSGPODhcpPolicy

Deletes a policy of a DHCP server or of a scope, with its options.

_The help of the command, as `Get-Help Remove-PSGPODhcpPolicy -Full` gives it._

## Syntax

```powershell
Remove-PSGPODhcpPolicy [-Policy] <GPOToolsDhcpPolicy> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Delete" on a policy in the DHCP console of Windows: its options go with it, its ranges are given to every client again, the ranks of the policies after it close up. The deletion is asked to the add-ons of the domain, made on the server and written to the audit log.

## Parameters

### -Policy

The policy (Get-PSGPODhcpPolicy).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpPolicy` | Yes | 1 | None | Yes |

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
$scope | Get-PSGPODhcpPolicy -Name Phones | Remove-PSGPODhcpPolicy
```

## Related

- [New-PSGPODhcpPolicy](new-psgpodhcppolicy.md)
- [All the commands](../commands.md)
