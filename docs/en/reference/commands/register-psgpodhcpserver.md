# Register-PSGPODhcpServer

Adds a Kea or ISC dhcpd server to the DHCP servers of a domain: every console of the domain lists it.

_The help of the command, as `Get-Help Register-PSGPODhcpServer -Full` gives it._

## Syntax

```powershell
Register-PSGPODhcpServer [-Name] <string> -KeaUri <uri> [-UserName <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Register-PSGPODhcpServer [-Name] <string> -KeaUri <uri> -Directory <GPOToolsDirectory> [-UserName <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Register-PSGPODhcpServer [-Name] <string> -OmapiHost <string> -ConfigurationPath <string> -Directory <GPOToolsDirectory> [-OmapiPort <int>] [-KeyName <string>] [-LeasesPath <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Register-PSGPODhcpServer [-Name] <string> -OmapiHost <string> -ConfigurationPath <string> [-OmapiPort <int>] [-KeyName <string>] [-LeasesPath <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The server is written to the configuration of the domain (Dhcp.Servers of SYSVOL\<domain>\PSGPOTools\Configuration.psd1), which only the administrators of the domain can write; registered again under its name, it is replaced. Its secrets are never written: the user name of the API of Kea and the name of the key of OMAPI are, the console asks the password or the secret, Get-PSGPODhcpServer takes them (-KeaCredential, -OmapiKey). The DHCP servers of Windows are those authorized in the domain (Add-PSGPODhcpAuthorizedServer).

The servers OADUC left in the domain are listed with those of HGPM: the first change copies them in the configuration of HGPM, with the roles of OADUC, and the one of OADUC is read no more.

## Parameters

### -Name

The name the consoles show.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -KeaUri

Kea: the address of its REST API, http://dhcp1.contoso.com:8000/.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Uri` | Yes | Named | None | No |

### -UserName

Kea: the user of its API, when it asks one.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -OmapiHost

ISC dhcpd: its DNS name or address, for OMAPI.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -OmapiPort

ISC dhcpd: the port of OMAPI, 7911 by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `7911` | No |

### -KeyName

ISC dhcpd: the name of the key of OMAPI (omapi-key of dhcpd.conf).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `omapi_key` | No |

### -ConfigurationPath

ISC dhcpd: its dhcpd.conf, on a share the consoles read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -LeasesPath

ISC dhcpd: its dhcpd.leases, on a share the consoles read.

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
Register-PSGPODhcpServer -Name 'Kea lab' -KeaUri http://10.0.0.51:8000/ -UserName kea-api
```

### Example 2

```powershell
Register-PSGPODhcpServer -Name dhcp2 -OmapiHost dhcp2.contoso.com -KeyName omapi_key -ConfigurationPath \\dhcp2\dhcp\dhcpd.conf -LeasesPath \\dhcp2\dhcp\dhcpd.leases
```

## Related

- [Unregister-PSGPODhcpServer](unregister-psgpodhcpserver.md)
- [Get-PSGPODhcpServer](get-psgpodhcpserver.md)
- [All the commands](../commands.md)
