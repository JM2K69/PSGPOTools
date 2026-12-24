# New-PSGPODhcpPolicy

Creates a policy on a DHCP server or in a scope: the clients its conditions choose get its options, and in a scope the addresses of its ranges.

_The help of the command, as `Get-Help New-PSGPODhcpPolicy -Full` gives it._

## Syntax

```powershell
New-PSGPODhcpPolicy [-Name] <string> -DhcpServer <GPOToolsDhcpServer> [-Condition <string>] [-VendorClass <string[]>] [-UserClass <string[]>] [-MacAddress <string[]>] [-ClientId <string[]>] [-Fqdn <string[]>] [-RelayAgent <string[]>] [-CircuitId <string[]>] [-RemoteId <string[]>] [-SubscriberId <string[]>] [-Description <string>] [-Disabled] [-ProcessingOrder <int>] [-Range <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODhcpPolicy [-Name] <string> -Scope <GPOToolsDhcpScope> [-Condition <string>] [-VendorClass <string[]>] [-UserClass <string[]>] [-MacAddress <string[]>] [-ClientId <string[]>] [-Fqdn <string[]>] [-RelayAgent <string[]>] [-CircuitId <string[]>] [-RemoteId <string[]>] [-SubscriberId <string[]>] [-Description <string>] [-Disabled] [-ProcessingOrder <int>] [-Range <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "New Policy" of the DHCP console of Windows. Each condition is given as the cmdlets of Windows take it: its operator (EQ, the default, or NE) then its values; a value ending with * takes what starts so (00-15-5d*), a name starting with * what ends so (*.contoso.com). The conditions combine with AND (the default) or OR. Its options are then given with Set-PSGPODhcpOption -Policy. The policy is checked, asked to the add-ons of the domain, written to the server and to the audit log. Windows: the classes are named by their name (Get-PSGPODhcpClass). Kea: a client class, its conditions as its test, the values of the classes being what the clients send; its ranges are pools of its scope kept for its clients. ISC dhcpd: its classes are those of dhcpd.conf, changed in the file.

## Parameters

### -DhcpServer

A policy of the server, for every scope (Get-PSGPODhcpServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Yes | Named | None | Yes |

### -Scope

A policy of a scope (Get-PSGPODhcpScope).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Yes | Named | None | Yes |

### -Name

Its name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Condition

How its conditions combine: AND, OR.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `AND` | No |

### -VendorClass

The vendor class of the client (option 60): EQ, 'Microsoft Windows 2000 Options'.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -UserClass

The user class of the client (option 77).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -MacAddress

The MAC address of the client: EQ, 00-15-5d*.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -ClientId

The client identifier (option 61), in hexadecimal.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Fqdn

The name of the client (option 81): EQ, *.contoso.com.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -RelayAgent

The relay agent information (option 82), in hexadecimal.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -CircuitId

Its circuit identifier (sub-option 1), in hexadecimal.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -RemoteId

Its remote identifier (sub-option 2), in hexadecimal.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -SubscriberId

Its subscriber identifier (sub-option 6), in hexadecimal.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Description

What it is for.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Disabled

Created disabled.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -ProcessingOrder

Its rank among the policies of its level; the last when not given.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -Range

A policy of a scope: the addresses it gives (192.168.250.120-192.168.250.129), in the range of the scope.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -LeaseDuration

How long its clients keep their address (Windows); that of the scope when not given.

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
$scope | New-PSGPODhcpPolicy -Name Phones -VendorClass EQ, 'IP Phones' -Range 192.168.250.120-192.168.250.129
```

### Example 2

```powershell
$server | New-PSGPODhcpPolicy -Name 'Hyper-V' -MacAddress EQ, 00-15-5d* -Description 'The virtual machines'
```

## Outputs

- `GPOToolsDhcpPolicy`

## Related

- [Get-PSGPODhcpPolicy](get-psgpodhcppolicy.md)
- [All the commands](../commands.md)
