# Get-PSGPOObjectProperty

Gives the properties of an object, as its property pages in Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help Get-PSGPOObjectProperty -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOObjectProperty [-DistinguishedName] <string> [-Advanced] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOObjectProperty [-DistinguishedName] <string> -Directory <GPOToolsDirectory> [-Advanced] [<CommonParameters>]
```

## Description

Reads every attribute of an object (one search of the domain controller), then gives its pages as Active Directory Users and Computers shows them for its kind:

- a user: General, Address, Account (its logon names and options: disabled, locked out,
password never expires...), Profile, Telephones, Organization (its manager, its direct
reports), Member Of (its primary group included), Object;
- a contact: General, Address, Telephones, Organization, Member Of, Object;
- a group: General (its scope and type), Members, Member Of, Managed By, Object;
- a computer: General (its role: workstation or server, domain controller, read-only
domain controller), Operating System, Member Of, Location, Managed By, Object;
- an organizational unit: General, Managed By, Object; another object: General, Object.

With -Advanced, the page Attributes too: every attribute and its values, as the attribute editor of the advanced view. The members of a large group are all read (range by range on Active Directory). The attributes read are in Attributes, by their name: the values of each, objectGUID and objectSid as their text.

With -Directory, the domain already read; else it is read first (-Server, else the domain of the computer). A directory imported from a file (Import-PSGPODirectory) gives the attributes of its objects.

## Paramètres

### -DistinguishedName

Distinguished name of the object: a user, a group, a computer, a contact, an organizational unit...; or an object of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Advanced

Also the page Attributes: every attribute of the object.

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
$sheet = Get-PSGPOObjectProperty -DistinguishedName 'CN=Alice Martin,OU=Users,DC=corp,DC=contoso,DC=com'
$sheet.GetPage('Account').Fields | Format-Table Label, Value, Checked
```

### Exemple 2

```powershell
# The members of a group
(Get-PSGPOObjectProperty -Directory $domain -DistinguishedName "CN=Domain Admins,CN=Users,$($domain.Domain.DistinguishedName)").GetPage('Members').Items
```

### Exemple 3

```powershell
# Every attribute of the users found
Find-PSGPOObject -Directory $domain -Name 'martin' -Type User | Get-PSGPOObjectProperty -Directory $domain |
    ForEach-Object { $_.Attributes['telephoneNumber'] }
```

## Sorties

- `GPOToolsPropertySheet`

## Voir aussi

- [Get-PSGPOObject](get-psgpoobject.md)
- [Find-PSGPOObject](find-psgpoobject.md)
- [Toutes les commandes](../commands.md)
