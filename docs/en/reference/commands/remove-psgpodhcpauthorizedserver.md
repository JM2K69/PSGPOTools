# Remove-PSGPODhcpAuthorizedServer

Takes the authorization of a DHCP server out of a domain, as Remove-DhcpServerInDC and "Unauthorize" of the DHCP console of Windows do.

_The help of the command, as `Get-Help Remove-PSGPODhcpAuthorizedServer -Full` gives it._

## Syntax

```powershell
Remove-PSGPODhcpAuthorizedServer [[-AuthorizedServer] <GPOToolsDhcpAuthorizedServer>] [-DnsName <string>] [-IPAddress <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPODhcpAuthorizedServer [[-AuthorizedServer] <GPOToolsDhcpAuthorizedServer>] -Directory <GPOToolsDirectory> [-DnsName <string>] [-IPAddress <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Its address is removed from its object in CN=NetServices,CN=Services of the configuration of the forest, the object deleted with its last address; the older list of CN=DhcpRoot loses it too. The change is asked to the add-ons of the domain and written to its audit log. The DHCP server of Windows stops giving addresses once it reads its authorization again.

## Parameters

### -AuthorizedServer

The server (Get-PSGPODhcpAuthorizedServer).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDhcpAuthorizedServer` | No | 1 | None | Yes |

### -DnsName

The DNS name of the server, instead of -AuthorizedServer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -IPAddress

Its IPv4 address, with -DnsName.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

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
Get-PSGPODhcpAuthorizedServer dhcp-old* | Remove-PSGPODhcpAuthorizedServer
```

### Example 2

```powershell
Remove-PSGPODhcpAuthorizedServer -DnsName dhcp1.contoso.com -IPAddress 10.0.0.20 -WhatIf
```

## Related

- [Add-PSGPODhcpAuthorizedServer](add-psgpodhcpauthorizedserver.md)
- [All the commands](../commands.md)
