# Set-PSGPODhcpPolicy

Changes a policy of a DHCP server or of a scope: its name, description, state, rank, conditions, ranges and lease duration.

_The help of the command, as `Get-Help Set-PSGPODhcpPolicy -Full` gives it._

## Syntax

```powershell
Set-PSGPODhcpPolicy [-Policy] <GPOToolsDhcpPolicy> [-NewName <string>] [-Description <string>] [-Enabled <bool>] [-ProcessingOrder <int>] [-Condition <string>] [-VendorClass <string[]>] [-UserClass <string[]>] [-MacAddress <string[]>] [-ClientId <string[]>] [-Fqdn <string[]>] [-RelayAgent <string[]>] [-CircuitId <string[]>] [-RemoteId <string[]>] [-SubscriberId <string[]>] [-Range <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As the properties of a policy in the DHCP console of Windows. A condition given replaces the condition of its kind (-MacAddress EQ, 00-15-5d*); given without values (-Fqdn @()), it is taken out. -Range replaces its ranges. The change is checked, asked to the add-ons of the domain, written to the server and to the audit log.

## Parameters

### -Policy

The policy (Get-PSGPODhcpPolicy).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpPolicy` | Yes | 1 | None | Yes |

### -NewName

Its new name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Its new description.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Enabled

Enabled ($true) or disabled ($false).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | None | No |

### -ProcessingOrder

Its new rank among the policies of its level.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Condition

How its conditions combine: AND, OR.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -VendorClass

The condition on the vendor class of the client.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -UserClass

The condition on the user class of the client.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -MacAddress

The condition on the MAC address of the client.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -ClientId

The condition on the client identifier.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Fqdn

The condition on the name of the client.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -RelayAgent

The condition on the relay agent information.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -CircuitId

The condition on its circuit identifier.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -RemoteId

The condition on its remote identifier.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -SubscriberId

The condition on its subscriber identifier.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Range

Its ranges, replaced; @() takes them out.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -LeaseDuration

How long its clients keep their address; 0 takes it out: its clients get that of the scope.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `TimeSpan` | No | Named | None | No |

### -PassThru

Gives the policy written.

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
$scope | Get-PSGPODhcpPolicy -Name Phones | Set-PSGPODhcpPolicy -Enabled $false
```

### Example 2

```powershell
$server | Get-PSGPODhcpPolicy -Name 'Hyper-V' | Set-PSGPODhcpPolicy -MacAddress EQ, 00-15-5d*, 00-15-5e* -ProcessingOrder 1
```

## Outputs

- `GPOToolsDhcpPolicy`

## Related

- [Get-PSGPODhcpPolicy](get-psgpodhcppolicy.md)
- [All the commands](../commands.md)
