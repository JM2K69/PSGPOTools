# Get-PSGPODhcpServer

The DHCP servers of a domain, or a DHCP server by its address: Windows Server, Kea or ISC dhcpd.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpServer [[-Name] <string[]>] [-KeaCredential <pscredential>] [-OmapiKey <pscredential>] [-Domain <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODhcpServer [[-Name] <string[]>] -Directory <GPOToolsDirectory> [-KeaCredential <pscredential>] [-OmapiKey <pscredential>] [<CommonParameters>]
Get-PSGPODhcpServer -ComputerName <string> [-Domain <string>] [-Directory <GPOToolsDirectory>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODhcpServer -KeaUri <uri> [-KeaCredential <pscredential>] [-Domain <string>] [-Directory <GPOToolsDirectory>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODhcpServer -OmapiHost <string> [-OmapiPort <int>] [-OmapiKey <pscredential>] [-ConfigurationPath <string>] [-LeasesPath <string>] [-Domain <string>] [-Directory <GPOToolsDirectory>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
```

## Description

Without -ComputerName, -KeaUri or -OmapiHost, the DHCP servers of the domain: the DHCP servers of Windows authorized in it (Get-PSGPODhcpAuthorizedServer), then those of Kea and ISC dhcpd its configuration names (Register-PSGPODhcpServer); in memory, those of its description (Import-PSGPODirectory). Nothing is read from a server yet: Get-PSGPODhcpScope reads its scopes.

A server by its address, of the domain or not:
- -ComputerName: the DHCP server of Windows Server, over its RPC ([MS-DHCPM]) with the
identity of the user: dhcpsapi.dll on Windows, the RPC client of Samba (python3-samba)
with the Kerberos ticket of the user on Linux. Its administrators (DHCP Administrators)
change it; its users (DHCP Users) read it.
- -KeaUri: Kea, over the REST API of its control agent; -KeaCredential when the API asks a
user and password (basic authentication). The hooks lease_cmds (leases) and, for the
changes, config-write are used.
- -OmapiHost: ISC dhcpd, its scopes and options read in dhcpd.conf (-ConfigurationPath),
its leases in dhcpd.leases (-LeasesPath), its reservations added and deleted and its leases
freed over OMAPI with its key (-OmapiKey). dhcpd.conf is never written.

With -Domain or -Directory too, the changes of the server are asked to the add-ons of the domain and written to its audit log. The secrets are kept for the session only.

## Paramètres

### -Name

Only these servers of the domain, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -ComputerName

The DNS name of a DHCP server of Windows Server.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -KeaUri

The address of the REST API of Kea: http://dhcp1.contoso.com:8000/.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Uri` | Oui | Nommé | Aucune | Non |

### -KeaCredential

The user and password of the REST API of Kea, when it has some; for a Kea of the configuration of the domain, of those -Name selects.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -OmapiHost

The DNS name or address of ISC dhcpd, for OMAPI.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -OmapiPort

The port of OMAPI: 7911 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `7911` | Non |

### -OmapiKey

The key of OMAPI (omapi-key of dhcpd.conf): its name as the user, its secret in Base64 as the password; for an ISC dhcpd of the configuration of the domain, of those -Name selects.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -ConfigurationPath

dhcpd.conf of ISC dhcpd, on this computer or on a share: its scopes and options.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -LeasesPath

dhcpd.leases of ISC dhcpd, on this computer or on a share: its leases.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Domain

The domain of the server (its changes to its add-ons and audit log): the DNS name of a domain controller; with no server named, the domain of the computer is read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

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

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -Domain dc.hardenbox.labo
```

### Exemple 2

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope
```

### Exemple 3

```powershell
Get-PSGPODhcpServer -KeaUri http://10.0.0.51:8000/ -KeaCredential (Get-Credential kea-api)
```

### Exemple 4

```powershell
Get-PSGPODhcpServer -OmapiHost dhcp2 -OmapiKey (Get-Credential omapi_key) -ConfigurationPath \\dhcp2\dhcp\dhcpd.conf -LeasesPath \\dhcp2\dhcp\dhcpd.leases
```

## Sorties

- `GPOToolsDhcpServer`

## Voir aussi

- [Get-PSGPODhcpScope](get-psgpodhcpscope.md)
- [Register-PSGPODhcpServer](register-psgpodhcpserver.md)
- [Toutes les commandes](../commands.md)
