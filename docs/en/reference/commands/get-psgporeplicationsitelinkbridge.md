# Get-PSGPOReplicationSiteLinkBridge

The site link bridges of the forest, as Active Directory Sites and Services shows them.

_The help of the command, as `Get-Help Get-PSGPOReplicationSiteLinkBridge -Full` gives it._

## Syntax

```powershell
Get-PSGPOReplicationSiteLinkBridge [[-Name] <string[]>] [-Transport <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationSiteLinkBridge [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-Transport <string>] [<CommonParameters>]
```

## Description

The site link bridges of the forest read over LDAP from the inter-site transports of its configuration partition: the site links of a transport whose costs add up. They matter when the transport does not bridge all its site links (Get-PSGPOReplicationTransport).

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Parameters

### -Name

Only these bridges, by their name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 1 | None | No |

### -Transport

Only the bridges of this transport: IP or SMTP.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the forest from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the forest with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPOReplicationSiteLinkBridge | Format-Table Name, Transport, SiteLinks
```

## Outputs

- `GPOToolsReplicationSiteLinkBridge`

## Related

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Get-PSGPOReplicationTransport](get-psgporeplicationtransport.md)
- [All the commands](../commands.md)
