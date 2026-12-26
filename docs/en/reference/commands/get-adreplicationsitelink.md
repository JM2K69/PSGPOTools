# Get-ADReplicationSiteLink

Gets site links, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADReplicationSiteLink -Full` gives it._

## Syntax

```powershell
Get-ADReplicationSiteLink -Filter <string> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationSiteLink [-Identity] <Object> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the site links of the forest -Filter describes, or the one -Identity names. The transport and the schedule are given by -Properties InterSiteTransportProtocol, ReplicationSchedule. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The objects returned have the properties and the type names of Microsoft's (default properties, those of -Properties, * for all of them), but they are not instances of its classes.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

ReplicationSchedule is an ActiveDirectorySchedule on Windows; elsewhere there is none, and it is the schedule of HGPM (Hours, GetHour, SetHour). Both are in UTC, as the directory keeps them, and both can be given back to the commands.

## Parameters

### -Identity

The site link: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Filter

What to find, in the filter language of the ActiveDirectory module: 'SitesIncluded -eq "Lyon"', 'Cost -gt 100 -and ReplicationFrequencyInMinutes -lt 60'. * finds all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Properties

Properties to read besides the default ones: names of the ActiveDirectory module (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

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
Get-ADReplicationSiteLink -Filter 'SitesIncluded -eq "Lyon"'
```

The site links of a site.

### Example 2

```powershell
Get-ADReplicationSiteLink DEFAULTIPSITELINK -Properties *
```

A site link with all its properties, its schedule too.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationSiteLink`

## Related

- [Get-PSGPOReplicationSiteLink](get-psgporeplicationsitelink.md)
- [Set-ADReplicationSiteLink](set-adreplicationsitelink.md)
- [All the commands](../commands.md)
