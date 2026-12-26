# Remove-ADReplicationSubnet

Deletes a subnet, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADReplicationSubnet -Full` gives it._

## Syntax

```powershell
Remove-ADReplicationSubnet [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a subnet: the computers in it no longer have a site by it. It asks for a confirmation; a script passes -Confirm:$false. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The subnet: its name (10.1.0.0/16), a distinguished name or a GUID, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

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
Remove-ADReplicationSubnet -Identity 10.1.0.0/16
```

Deletes a subnet, after a confirmation.

### Example 2

```powershell
Get-ADReplicationSubnet -Filter 'Site -eq "Lyon"' | Remove-ADReplicationSubnet -Confirm:$false
```

Deletes the subnets of a site without asking.

## Related

- [Remove-PSGPOReplicationSubnet](remove-psgporeplicationsubnet.md)
- [Get-ADReplicationSubnet](get-adreplicationsubnet.md)
- [All the commands](../commands.md)
