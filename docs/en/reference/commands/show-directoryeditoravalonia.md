# Show-DirectoryEditorAvalonia

Opens the Directory Editor, the equivalent of ADSI Edit, on Windows and Linux.

_The help of the command, as `Get-Help Show-DirectoryEditorAvalonia -Full` gives it._

## Syntax

```powershell
Show-DirectoryEditorAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-Path <string>] [-Language <string>] [<CommonParameters>]
Show-DirectoryEditorAvalonia -Directory <GPOToolsDirectory> [-Path <string>] [-Language <string>] [<CommonParameters>]
```

## Description

Every entry of the forest over LDAP, for Windows and Samba AD forests alike: the tree of its naming contexts (the domain, Configuration, Schema, the application partitions such as DomainDnsZones), the children of an entry read when it is opened, and the list of the children of the entry selected (Name, Class, Distinguished Name). Properties gives the Attribute Editor and the Security of an entry, as the properties of an object.

The editor opens read only: Allow changes in its header unlocks it for the session. The schema is never written. Refresh (F5) reads the forest again. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration.

Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the window is closed.

## Parameters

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

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Path

An entry to open on, by its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the language of the session, English when the module has no translation for it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `[cultureinfo]::CurrentUICulture.Name` | No |

## Examples

### Example 1

```powershell
Show-DirectoryEditorAvalonia
```

### Example 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-DirectoryEditorAvalonia -Server dc.hardenbox.labo -Path 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
```

## Related

- [Get-PSGPODirectoryEntry](get-psgpodirectoryentry.md)
- [Start-HGPM](start-hgpm.md)
- [All the commands](../commands.md)
