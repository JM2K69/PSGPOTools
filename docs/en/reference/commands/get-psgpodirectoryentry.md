# Get-PSGPODirectoryEntry

Searches the entries of any naming context of the forest, as ADSI Edit and ldapsearch do.

_The help of the command, as `Get-Help Get-PSGPODirectoryEntry -Full` gives it._

## Syntax

```powershell
Get-PSGPODirectoryEntry [-SearchBase] <string> [-Scope <string>] [-Filter <string>] [-Property <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODirectoryEntry [-SearchBase] <string> -Directory <GPOToolsDirectory> [-Scope <string>] [-Filter <string>] [-Property <string[]>] [<CommonParameters>]
```

## Description

An LDAP search of the domain controller, for Windows and Samba AD forests alike, in any naming context: the domain, Configuration, Schema, an application partition (Default, Configuration and Schema name theirs). Each entry found gives its name, its distinguished name, its class and its attributes: those asked, or all of them; the values the directory keeps as bytes (objectGUID, objectSid, schedule...) as byte arrays.

In a directory in memory (Import-PSGPODirectory), the entries of its configuration and of its schema, and its containers and objects as entries of its domain.

## Parameters

### -SearchBase

Where the search starts: a distinguished name, or Default, Configuration, Schema for the naming context of that name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | No |

### -Scope

Base (the entry itself: by default), OneLevel (its children), Subtree (it and all below it).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Base` | No |

### -Filter

An LDAP filter (RFC 4515): (objectClass=*) by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `(objectClass=*)` | No |

### -Property

The attributes to read; all of them by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | `@('*')` | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the forest from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the forest with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
```

### Example 2

```powershell
(Get-PSGPODirectoryEntry -SearchBase 'CN=Directory Service,CN=Windows NT,CN=Services,CN=Configuration,DC=corp,DC=contoso,DC=com').GetValue('tombstoneLifetime')
```

### Example 3

```powershell
Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
```

## Outputs

- `GPOToolsDirectoryEntry`

## Related

- [Show-DirectoryEditorAvalonia](show-directoryeditoravalonia.md)
- [Get-PSGPOObject](get-psgpoobject.md)
- [All the commands](../commands.md)
