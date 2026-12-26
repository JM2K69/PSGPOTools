# Remove-ADReplicationSiteLinkBridge

Deletes a site link bridge, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADReplicationSiteLinkBridge -Full` gives it._

## Syntax

```powershell
Remove-ADReplicationSiteLinkBridge [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a site link bridge; its site links stay. It asks for a confirmation; a script passes -Confirm:$false. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The site link bridge: a distinguished name, a GUID or a name, or an object another command returned.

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
Remove-ADReplicationSiteLinkBridge -Identity Lyon-Lille
```

Deletes a bridge, after a confirmation.

### Example 2

```powershell
Get-ADReplicationSiteLinkBridge -Filter * | Remove-ADReplicationSiteLinkBridge -WhatIf
```

Says which bridges would be deleted.

## Related

- [Remove-PSGPOReplicationSiteLinkBridge](remove-psgporeplicationsitelinkbridge.md)
- [Get-ADReplicationSiteLinkBridge](get-adreplicationsitelinkbridge.md)
- [All the commands](../commands.md)
