# Remove-PSGPODhcpAuthorizedServer

Takes the authorization of a DHCP server out of a domain, as Remove-DhcpServerInDC and "Unauthorize" of the DHCP console of Windows do.

_L'aide de la commande, telle que `Get-Help Remove-PSGPODhcpAuthorizedServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPODhcpAuthorizedServer [[-AuthorizedServer] <GPOToolsDhcpAuthorizedServer>] [-DnsName <string>] [-IPAddress <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPODhcpAuthorizedServer [[-AuthorizedServer] <GPOToolsDhcpAuthorizedServer>] -Directory <GPOToolsDirectory> [-DnsName <string>] [-IPAddress <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Its address is removed from its object in CN=NetServices,CN=Services of the configuration of the forest, the object deleted with its last address; the older list of CN=DhcpRoot loses it too. The change is asked to the add-ons of the domain and written to its audit log. The DHCP server of Windows stops giving addresses once it reads its authorization again.

## Paramètres

### -AuthorizedServer

The server (Get-PSGPODhcpAuthorizedServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpAuthorizedServer` | Non | 1 | Aucune | Oui |

### -DnsName

The DNS name of the server, instead of -AuthorizedServer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -IPAddress

Its IPv4 address, with -DnsName.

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
Get-PSGPODhcpAuthorizedServer dhcp-old* | Remove-PSGPODhcpAuthorizedServer
```

### Exemple 2

```powershell
Remove-PSGPODhcpAuthorizedServer -DnsName dhcp1.contoso.com -IPAddress 10.0.0.20 -WhatIf
```

## Voir aussi

- [Add-PSGPODhcpAuthorizedServer](add-psgpodhcpauthorizedserver.md)
- [Toutes les commandes](../commands.md)
