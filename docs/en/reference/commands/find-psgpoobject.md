# Find-PSGPOObject

Finds the users, groups, computers and contacts of a container and of those below it, by their name.

_The help of the command, as `Get-Help Find-PSGPOObject -Full` gives it._

## Syntax

```powershell
Find-PSGPOObject [[-Name] <string>] [-SearchBase <string>] [-Type <string[]>] [-Advanced] [-First <int>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Find-PSGPOObject [[-Name] <string>] -Directory <GPOToolsDirectory> [-SearchBase <string>] [-Type <string[]>] [-Advanced] [-First <int>] [<CommonParameters>]
```

## Description

As Find Users, Contacts, and Groups of Active Directory Users and Computers: the objects whose name is like the text, by ambiguous name resolution. The domain controller compares the text with the beginning of the name, the display name, the given name, the surname and the account (sAMAccountName); "Alice Martin" also finds the given name Alice with the surname Martin. Without -Name, every object of the types asked.

The search reads the container given and every container below it (the domain by default), in one search of the domain controller, and gives the objects found by name: users (GPOToolsUser), groups (GPOToolsGroup), computers and managed service accounts (GPOToolsComputer), contacts (GPOToolsContact). -First stops after that many objects (1000 by default; 0: all): a search of a large domain says so rather than reading it all. Their DistinguishedName tells where each one is.

With -Directory, the domain already read; else it is read first (-Server, else the domain of the computer). A directory imported from a file (Import-PSGPODirectory) is searched in memory, the same way.

## Parameters

### -Name

The text to find: the beginning of a name, of a display name, of a given name or a surname, of an account. Every object of the types without it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | No |

### -SearchBase

Distinguished name of the container searched, with the containers below it. The domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Type

Only the objects of these types: User, Group, Computer, Contact. All four by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -Advanced

Also the objects kept for the advanced view of Active Directory Users and Computers.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -First

The number of objects found at most; 0 for all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `1000` | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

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
Find-PSGPOObject -Name 'martin'
```

### Example 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Find-PSGPOObject -Server dc.hardenbox.labo -Name 'adm' -Type Group | Format-Table Name, Scope, DistinguishedName
```

### Example 3

```powershell
# The disabled users of an organizational unit and of those below it
$domain = Get-PSGPODirectory
Find-PSGPOObject -Directory $domain -SearchBase "OU=Sites,$($domain.Domain.DistinguishedName)" -Type User -First 0 | Where-Object IsDisabled
```

## Outputs

- `GPOToolsObject`

## Related

- [Get-PSGPOObject](get-psgpoobject.md)
- [Show-UsersAndComputersAvalonia](show-usersandcomputersavalonia.md)
- [All the commands](../commands.md)
