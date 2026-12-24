# Get-PSGPOObject

Gives the objects of a container: its users, groups, computers, contacts and other objects.

_L'aide de la commande, telle que `Get-Help Get-PSGPOObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOObject [[-Container] <string>] [-Type <string[]>] [-Advanced] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOObject [[-Container] <string>] -Directory <GPOToolsDirectory> [-Type <string[]>] [-Advanced] [<CommonParameters>]
```

## Description

The objects of a container of the domain, as the list of Active Directory Users and Computers shows them, by name: the users (GPOToolsUser), the groups (GPOToolsGroup), the computers and the managed service accounts (GPOToolsComputer), the contacts (GPOToolsContact), and the other objects (GPOToolsObject: a printer, a shared folder...). ObjectClass gives the class of each.

One level only, and not the containers of the container (its organizational units and containers): the tree of the domain has them (Get-PSGPODirectory, GetContainers()), and they can be piped to this command to read their objects. The objects kept for the advanced view (showInAdvancedViewOnly) with -Advanced.

The container is read from the domain controller when the command runs (one search, paged), never kept: a domain of many objects is read container by container. With -Directory, the domain already read; else it is read first (-Server, else the domain of the computer). A directory imported from a file (Import-PSGPODirectory) gives the objects it holds.

## Paramètres

### -Container

Distinguished name of the container: an organizational unit, a container (CN=Users...), the domain. The root of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -Type

Only the objects of these types: User, Group, Computer, Contact, Other.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Advanced

Also the objects kept for the advanced view of Active Directory Users and Computers.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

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

## Exemples

### Exemple 1

```powershell
Get-PSGPOObject -Container 'CN=Users,DC=corp,DC=contoso,DC=com'
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
$domain = Get-PSGPODirectory -Server dc.hardenbox.labo -SkipGpo
Get-PSGPOObject -Directory $domain -Container "CN=Users,$($domain.Domain.DistinguishedName)" -Type User | Where-Object IsDisabled
```

### Exemple 3

```powershell
# The computers of every container of the domain
$domain.GetContainers() | Get-PSGPOObject -Directory $domain -Type Computer |
    Format-Table Name, OperatingSystem, IsDisabled, DistinguishedName
```

## Sorties

- `GPOToolsObject`

## Voir aussi

- [Get-PSGPODirectory](get-psgpodirectory.md)
- [Toutes les commandes](../commands.md)
