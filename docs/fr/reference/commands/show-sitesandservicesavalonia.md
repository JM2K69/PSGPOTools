# Show-SitesAndServicesAvalonia

Opens the console of the sites of a forest, as Active Directory Sites and Services, on Windows and Linux.

_L'aide de la commande, telle que `Get-Help Show-SitesAndServicesAvalonia -Full` la donne (en anglais)._

## Syntaxe

```powershell
Show-SitesAndServicesAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-Site <string>] [-Language <string>] [<CommonParameters>]
Show-SitesAndServicesAvalonia -Directory <GPOToolsDirectory> [-Site <string>] [-Language <string>] [<CommonParameters>]
```

## Description

The topology of the replication of the forest, read over LDAP from CN=Sites of its configuration partition for Windows and Samba AD forests alike: the tree (Sites, its Inter-Site Transports IP and SMTP, its Subnets, each site, its Servers, each server and its NTDS Settings) and the list of the node selected (the sites, the site links and bridges of a transport with their sites, cost and interval, the subnets and their site, the servers of a site, the connections of a domain controller with the server they replicate from and their schedule; a double-click on a folder, a site, a transport or a server opens it). The schedules are in UTC, as the directory keeps them.

Refresh (F5) reads the forest again. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration.

Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the window is closed.

## Paramètres

### -Server

Domain controller to read the forest from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the forest with, instead of the current identity (Kerberos).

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

### -Site

A site to open on, by its name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the language of the session, English when the module has no translation for it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `[cultureinfo]::CurrentUICulture.Name` | Non |

## Exemples

### Exemple 1

```powershell
Show-SitesAndServicesAvalonia
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-SitesAndServicesAvalonia -Server dc.hardenbox.labo -Site Default-First-Site-Name
```

## Voir aussi

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Start-HGPM](start-hgpm.md)
- [Toutes les commandes](../commands.md)
