# Get-PSGPOReplicationSite

The sites of the forest, as Active Directory Sites and Services shows them.

_The help of the command, as `Get-Help Get-PSGPOReplicationSite -Full` gives it._

## Syntax

```powershell
Get-PSGPOReplicationSite [[-Name] <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOReplicationSite [[-Name] <string[]>] -Directory <GPOToolsDirectory> [<CommonParameters>]
```

## Description

The sites of the forest read over LDAP from its configuration partition (CN=Sites), for Windows and Samba AD domains alike: for each one its description and location, its subnets, its servers, the site links it is in, and what its NTDS Site Settings say (the server that computes the connections between sites, the caching of the universal groups). By name.

Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives the changes made since.

## Parameters

### -Name

Only these sites, by their name (wildcards).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 1 | None | No |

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
Get-PSGPOReplicationSite | Format-Table Name, Description, Subnets, Servers, SiteLinks
```

### Example 2

```powershell
Get-PSGPOReplicationSite -Name Lyon -Server dc.hardenbox.labo
```

## Outputs

- `GPOToolsReplicationSite`

## Related

- [Get-PSGPOReplicationSubnet](get-psgporeplicationsubnet.md)
- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [All the commands](../commands.md)
