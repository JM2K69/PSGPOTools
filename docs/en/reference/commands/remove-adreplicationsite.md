# Remove-ADReplicationSite

Deletes a site, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Remove-ADReplicationSite -Full` gives it._

## Syntax

```powershell
Remove-ADReplicationSite [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a site, takes it out of its site links, and leaves its subnets in no site. A site that has domain controllers is refused, and so is the last one of the forest: Move-ADDirectoryServer moves the servers first. It asks for a confirmation; a script passes -Confirm:$false. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The site: a distinguished name, a GUID or a name, or an object another command returned.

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
Remove-ADReplicationSite -Identity Lyon
```

Deletes a site, after a confirmation.

### Example 2

```powershell
Get-ADReplicationSite -Filter 'Name -like "tmp-*"' | Remove-ADReplicationSite -Confirm:$false
```

Deletes several sites without asking.

## Related

- [Remove-PSGPOReplicationSite](remove-psgporeplicationsite.md)
- [Move-ADDirectoryServer](move-addirectoryserver.md)
- [All the commands](../commands.md)
