# Get-ADForest

Gets the forest, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADForest -Full` gives it._

## Syntax

```powershell
Get-ADForest [-Current <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADForest [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the forest: its domains, its sites, its global catalogs, its functional level, its schema and domain naming masters, its suffixes. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

ForestMode is a text with the name Microsoft gives it (Windows2016Forest). CrossForestReferences is always empty.

## Parameters

### -Current

LocalComputer or LoggedOnUser: the forest of the computer or of the user. HGPM reads the one it finds for this computer, or the one of -Server, for both.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Identity

The forest: the DNS name of its root domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
(Get-ADForest).UPNSuffixes
```

The suffixes of the user logon names added to the forest.

### Example 2

```powershell
Get-ADForest -Server dc1.example.com | Select-Object Name, ForestMode, GlobalCatalogs
```

Reads the forest from a domain controller.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADForest`

## Related

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Get-ADDomain](get-addomain.md)
- [All the commands](../commands.md)
