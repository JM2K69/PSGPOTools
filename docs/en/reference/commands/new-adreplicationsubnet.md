# New-ADReplicationSubnet

Makes a subnet, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADReplicationSubnet -Full` gives it._

## Syntax

```powershell
New-ADReplicationSubnet [-Name] <string> [[-Site] <Object>] [-Description <string>] [-Instance <Object>] [-Location <string>] [-OtherAttributes <hashtable>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a subnet, in a site or in none. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Parameters

### -Name

The subnet: its address and the length of its prefix, 10.1.0.0/16 or 2001:db8::/32. An address of a computer in it is refused.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -Description

Description of the subnet (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Instance

An object Get-ADReplicationSubnet returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -Location

Location of the subnet (location): the printers near it are found by it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Site

Site of the subnet: a name, a distinguished name, a GUID or an object. $null: none.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | 2 | None | Yes |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
New-ADReplicationSubnet -Name 10.1.0.0/16 -Site Lyon -Location 'France/Lyon'
```

Makes a subnet in a site.

### Example 2

```powershell
Import-Csv subnets.csv | New-ADReplicationSubnet
```

Makes the subnets of a file whose columns are Name, Site and Location.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationSubnet`

## Related

- [New-PSGPOReplicationSubnet](new-psgporeplicationsubnet.md)
- [Get-ADReplicationSubnet](get-adreplicationsubnet.md)
- [All the commands](../commands.md)
