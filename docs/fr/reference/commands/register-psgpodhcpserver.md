# Register-PSGPODhcpServer

Adds a Kea or ISC dhcpd server to the DHCP servers of a domain: every console of the domain lists it.

_L'aide de la commande, telle que `Get-Help Register-PSGPODhcpServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Register-PSGPODhcpServer [-Name] <string> -KeaUri <uri> [-UserName <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Register-PSGPODhcpServer [-Name] <string> -KeaUri <uri> -Directory <GPOToolsDirectory> [-UserName <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Register-PSGPODhcpServer [-Name] <string> -OmapiHost <string> -ConfigurationPath <string> -Directory <GPOToolsDirectory> [-OmapiPort <int>] [-KeyName <string>] [-LeasesPath <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Register-PSGPODhcpServer [-Name] <string> -OmapiHost <string> -ConfigurationPath <string> [-OmapiPort <int>] [-KeyName <string>] [-LeasesPath <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The server is written to the configuration of the domain (Dhcp.Servers of SYSVOL\<domain>\PSGPOTools\Configuration.psd1), which only the administrators of the domain can write; registered again under its name, it is replaced. Its secrets are never written: the user name of the API of Kea and the name of the key of OMAPI are, the console asks the password or the secret, Get-PSGPODhcpServer takes them (-KeaCredential, -OmapiKey). The DHCP servers of Windows are those authorized in the domain (Add-PSGPODhcpAuthorizedServer).

The servers OADUC left in the domain are listed with those of HGPM: the first change copies them in the configuration of HGPM, with the roles of OADUC, and the one of OADUC is read no more.

## Paramètres

### -Name

The name the consoles show.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -KeaUri

Kea: the address of its REST API, http://dhcp1.contoso.com:8000/.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Uri` | Oui | Nommé | Aucune | Non |

### -UserName

Kea: the user of its API, when it asks one.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -OmapiHost

ISC dhcpd: its DNS name or address, for OMAPI.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -OmapiPort

ISC dhcpd: the port of OMAPI, 7911 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `7911` | Non |

### -KeyName

ISC dhcpd: the name of the key of OMAPI (omapi-key of dhcpd.conf).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `omapi_key` | Non |

### -ConfigurationPath

ISC dhcpd: its dhcpd.conf, on a share the consoles read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -LeasesPath

ISC dhcpd: its dhcpd.leases, on a share the consoles read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -WhatIf

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Confirm

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Register-PSGPODhcpServer -Name 'Kea lab' -KeaUri http://10.0.0.51:8000/ -UserName kea-api
```

### Exemple 2

```powershell
Register-PSGPODhcpServer -Name dhcp2 -OmapiHost dhcp2.contoso.com -KeyName omapi_key -ConfigurationPath \\dhcp2\dhcp\dhcpd.conf -LeasesPath \\dhcp2\dhcp\dhcpd.leases
```

## Voir aussi

- [Unregister-PSGPODhcpServer](unregister-psgpodhcpserver.md)
- [Get-PSGPODhcpServer](get-psgpodhcpserver.md)
- [Toutes les commandes](../commands.md)
