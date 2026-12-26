# Show-DnsManagerAvalonia

Opens the console of the DNS of a domain, as the DNS Manager of Windows, on Windows and Linux.

_L'aide de la commande, telle que `Get-Help Show-DnsManagerAvalonia -Full` la donne (en anglais)._

## Syntaxe

```powershell
Show-DnsManagerAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-Zone <string>] [-Language <string>] [<CommonParameters>]
Show-DnsManagerAvalonia -Directory <GPOToolsDirectory> [-Zone <string>] [-Language <string>] [<CommonParameters>]
```

## Description

The zones of the domain integrated in Active Directory and their records, read over LDAP for Windows and Samba AD domains alike: the tree of the domain (its forward and reverse lookup zones, the folders of a zone as the DNS Manager shows them: _msdcs, _sites, _tcp...) and the list of the node selected (the zones of a group, the folders and records of a zone: Name, Type, Data, Timestamp; a double-click on a zone or a folder opens it). The line under the name of a zone says its type, to which DNS servers it is replicated, its dynamic updates and the aging of its records.

Refresh (F5) reads the domain again. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration.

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

### -Zone

A zone to open on, by its name.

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
Show-DnsManagerAvalonia
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-DnsManagerAvalonia -Server dc.hardenbox.labo -Zone hardenbox.labo
```

## Voir aussi

- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [Get-PSGPODnsRecord](get-psgpodnsrecord.md)
- [Start-HGPM](start-hgpm.md)
- [Toutes les commandes](../commands.md)
