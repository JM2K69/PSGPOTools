# Add-PSGPODhcpAuthorizedServer

Authorizes a DHCP server in a domain, as Add-DhcpServerInDC and "Authorize" of the DHCP console of Windows do.

_L'aide de la commande, telle que `Get-Help Add-PSGPODhcpAuthorizedServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-PSGPODhcpAuthorizedServer [-DnsName] <string> [-IPAddress] <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPODhcpAuthorizedServer [-DnsName] <string> [-IPAddress] <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The object of the server is created in CN=NetServices,CN=Services of the configuration of the forest (CN=<its DNS name>, dHCPClass, its address in dhcpServers), or its address added to it; CN=DhcpRoot is created first when the forest has none (Samba AD). Only the administrators of the forest (Enterprise Admins) can write there. The change is asked to the add-ons of the domain and written to its audit log. The DHCP server of Windows starts giving addresses once it reads its authorization again (at its start, then every hour).

## Paramètres

### -DnsName

The DNS name of the server: dhcp1.contoso.com.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -IPAddress

Its IPv4 address.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

### -PassThru

Gives the server authorized.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
Add-PSGPODhcpAuthorizedServer -DnsName dhcp1.contoso.com -IPAddress 10.0.0.20
```

## Sorties

- `GPOToolsDhcpAuthorizedServer`

## Voir aussi

- [Remove-PSGPODhcpAuthorizedServer](remove-psgpodhcpauthorizedserver.md)
- [Toutes les commandes](../commands.md)
