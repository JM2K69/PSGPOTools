# Get-PSGPODirectoryEntry

Searches the entries of any naming context of the forest, as ADSI Edit and ldapsearch do.

_L'aide de la commande, telle que `Get-Help Get-PSGPODirectoryEntry -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODirectoryEntry [-SearchBase] <string> [-Scope <string>] [-Filter <string>] [-Property <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODirectoryEntry [-SearchBase] <string> -Directory <GPOToolsDirectory> [-Scope <string>] [-Filter <string>] [-Property <string[]>] [<CommonParameters>]
```

## Description

An LDAP search of the domain controller, for Windows and Samba AD forests alike, in any naming context: the domain, Configuration, Schema, an application partition (Default, Configuration and Schema name theirs). Each entry found gives its name, its distinguished name, its class and its attributes: those asked, or all of them; the values the directory keeps as bytes (objectGUID, objectSid, schedule...) as byte arrays.

In a directory in memory (Import-PSGPODirectory), the entries of its configuration and of its schema, and its containers and objects as entries of its domain.

## Paramètres

### -SearchBase

Where the search starts: a distinguished name, or Default, Configuration, Schema for the naming context of that name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Scope

Base (the entry itself: by default), OneLevel (its children), Subtree (it and all below it).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Base` | Non |

### -Filter

An LDAP filter (RFC 4515): (objectClass=*) by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `(objectClass=*)` | Non |

### -Property

The attributes to read; all of them by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | `@('*')` | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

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

## Exemples

### Exemple 1

```powershell
Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
```

### Exemple 2

```powershell
(Get-PSGPODirectoryEntry -SearchBase 'CN=Directory Service,CN=Windows NT,CN=Services,CN=Configuration,DC=corp,DC=contoso,DC=com').GetValue('tombstoneLifetime')
```

### Exemple 3

```powershell
Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
```

## Sorties

- `GPOToolsDirectoryEntry`

## Voir aussi

- [Show-DirectoryEditorAvalonia](show-directoryeditoravalonia.md)
- [Get-PSGPOObject](get-psgpoobject.md)
- [Toutes les commandes](../commands.md)
