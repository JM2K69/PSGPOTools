# Set-PSGPODhcpScope

Changes a scope of a DHCP server: its name, description, state, range, exclusions or lease duration.

_The help of the command, as `Get-Help Set-PSGPODhcpScope -Full` gives it._

## Syntax

```powershell
Set-PSGPODhcpScope [-Scope] <GPOToolsDhcpScope> [-Name <string>] [-Description <string>] [-State <string>] [-StartRange <string>] [-EndRange <string>] [-Exclusion <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Only what is given changes. The scope changed is checked first, asked to the add-ons of the domain, written to the server and to the audit log (what changed). Its network and mask do not change: a new scope is created instead. Kea: the subnet keeps its id, its pools are written again from the range and the exclusions; a scope of Kea is always active.

## Parameters

### -Scope

The scope (Get-PSGPODhcpScope).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Yes | 1 | None | Yes |

### -Name

Its new name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Its new description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -State

Active, or Inactive: it gives no address (Windows).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -StartRange

The first address it gives.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -EndRange

The last address it gives.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Exclusion

The addresses of its range it does not give, all of them ("192.168.250.150-192.168.250.159", or one address); an empty list removes them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -LeaseDuration

How long a client keeps its address.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | None | No |

### -PassThru

Gives the scope changed.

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
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -LeaseDuration 1.00:00:00 -Exclusion 192.168.250.150-192.168.250.159, 192.168.250.199
```

### Example 2

```powershell
$scope | Set-PSGPODhcpScope -State Inactive -WhatIf
```

## Outputs

- `GPOToolsDhcpScope`

## Related

- [Get-PSGPODhcpScope](get-psgpodhcpscope.md)
- [All the commands](../commands.md)
