# Move-ADDirectoryServer

Moves a domain controller to another site, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Move-ADDirectoryServer -Full` gives it._

## Syntax

```powershell
Move-ADDirectoryServer [-Identity] <Object> [-Site] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Moves the server object of a domain controller, with its NTDS Settings and its connections, to another site. The computer account stays where it is. A server that is in the site already is left. The KCC then makes the connections again. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The domain controller: its name, its DNS name, the distinguished name or the GUID of its server object, of its NTDS Settings or of its computer, or what Get-ADDomainController returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Site

Site to move it to: a name, a distinguished name, a GUID or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 2 | None | No |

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
Move-ADDirectoryServer -Identity DC2 -Site Lyon
```

Moves a domain controller to another site.

### Example 2

```powershell
Get-ADDomainController -Filter 'Site -eq "Lyon"' | Move-ADDirectoryServer -Site Paris -WhatIf
```

Says which domain controllers would be moved.

## Related

- [Move-PSGPOReplicationServer](move-psgporeplicationserver.md)
- [Get-ADDomainController](get-addomaincontroller.md)
- [All the commands](../commands.md)
