# Show-DhcpManagerAvalonia

Opens the console of the DHCP servers of a domain, as the DHCP console of Windows, on Windows and Linux.

_L'aide de la commande, telle que `Get-Help Show-DhcpManagerAvalonia -Full` la donne (en anglais)._

## Syntaxe

```powershell
Show-DhcpManagerAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-Language <string>] [<CommonParameters>]
Show-DhcpManagerAvalonia -Directory <GPOToolsDirectory> [-Language <string>] [<CommonParameters>]
Show-DhcpManagerAvalonia -DhcpServer <GPOToolsDhcpServer[]> [-Language <string>] [<CommonParameters>]
```

## Description

The DHCP servers of the domain: those of Windows Server authorized in its Active Directory, and the servers of Kea and ISC dhcpd of Dhcp.Servers of its configuration (Register- GPOToolsDhcpServer). The tree: the servers, their scopes and server options; a scope its address pool, address leases, reservations (each with its options) and scope options. The list: what the node selected holds, its columns those of its kind (a double-click on a server, a scope, a folder or a reservation opens it).

A right-click gives what can be done where it is clicked: New Scope, New Exclusion Range, New Reservation, Add to Reservation (a lease), Configure Options, Activate and Deactivate (a scope of Windows), Credentials (the password of the API of Kea, the key of OMAPI of ISC dhcpd, kept for the session), Authorize a DHCP Server and Unauthorize (Windows), Delete and Properties. Each change goes through the commands of HGPM: the add-ons of the domain are asked first, and the change is written to its audit log.

Refresh (F5) reads the servers again. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration.

Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the window is closed.

## Paramètres

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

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

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -DhcpServer

The DHCP servers to show instead of those of the domain (Get-PSGPODhcpServer): a server of Kea or ISC dhcpd outside a domain, for instance.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer[]` | Oui | Nommé | Aucune | Non |

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the language of the session, English when the module has no translation for it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `[cultureinfo]::CurrentUICulture.Name` | Non |

## Exemples

### Exemple 1

```powershell
Show-DhcpManagerAvalonia
```

### Exemple 2

```powershell
# Linux, a DHCP server of Windows: a Kerberos ticket first
kinit administrator@CONTOSO.COM
Show-DhcpManagerAvalonia -Server dc1.contoso.com
```

### Exemple 3

```powershell
Show-DhcpManagerAvalonia -DhcpServer (Get-PSGPODhcpServer -KeaUri http://kea1:8000/ -KeaCredential (Get-Credential kea-api))
```

## Voir aussi

- [Get-PSGPODhcpServer](get-psgpodhcpserver.md)
- [Get-PSGPODhcpScope](get-psgpodhcpscope.md)
- [Start-HGPM](start-hgpm.md)
- [Toutes les commandes](../commands.md)
