# New-PSGPODhcpScope

Creates a scope on a DHCP server: a network it gives addresses in.

_The help of the command, as `Get-Help New-PSGPODhcpScope -Full` gives it._

## Syntax

```powershell
New-PSGPODhcpScope [-ScopeId] <string> -DhcpServer <GPOToolsDhcpServer> -SubnetMask <string> -StartRange <string> -EndRange <string> [-Name <string>] [-Description <string>] [-Exclusion <string[]>] [-LeaseDuration <timespan>] [-Inactive] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODhcpScope [-ScopeId] <string> -DhcpServer <GPOToolsDhcpServer> -PrefixLength <int> -StartRange <string> -EndRange <string> [-Name <string>] [-Description <string>] [-Exclusion <string[]>] [-LeaseDuration <timespan>] [-Inactive] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The scope is checked first (its network and mask, its range within the network, its exclusions within its range), then asked to the add-ons of the domain, written to the server and to the audit log of the domain. Windows: the scope, its range, its exclusions and its lease duration (option 51), the scope deleted again when a part fails. Kea: a subnet (the next id), its pools (the range without the exclusions) and its valid-lifetime, the configuration tested, set and written (config-write). ISC dhcpd: its scopes are those of dhcpd.conf, changed in the file.

## Parameters

### -DhcpServer

The DHCP server (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | Named | None | Yes |

### -ScopeId

The network of the scope: 192.168.250.0.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -SubnetMask

Its mask: 255.255.255.0.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -PrefixLength

Its mask as a length (24), instead of -SubnetMask.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | Yes | Named | `0` | No |

### -StartRange

The first address it gives.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -EndRange

The last address it gives.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Name

Its name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Its description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Exclusion

The addresses of its range it does not give: "192.168.250.150-192.168.250.159", or one address.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -LeaseDuration

How long a client keeps its address: 8 days by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | `[timespan]::FromDays(8)` | No |

### -Inactive

The scope created inactive, giving no address yet (Windows).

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
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | New-PSGPODhcpScope -ScopeId 192.168.250.0 -PrefixLength 24 -StartRange 192.168.250.100 -EndRange 192.168.250.200 -Name 'HGPM Tests' -Exclusion 192.168.250.150-192.168.250.159
```

## Outputs

- `GPOToolsDhcpScope`

## Related

- [Set-PSGPODhcpScope](set-psgpodhcpscope.md)
- [Remove-PSGPODhcpScope](remove-psgpodhcpscope.md)
- [All the commands](../commands.md)
