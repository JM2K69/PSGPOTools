# Get-ADReplicationSubnet

Gets subnets, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADReplicationSubnet -Full` gives it._

## Syntax

```powershell
Get-ADReplicationSubnet -Filter <string> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationSubnet [-Identity] <Object> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the subnets of the forest -Filter describes, or the one -Identity names. Site is the distinguished name of the site of the subnet. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The objects returned have the properties and the type names of Microsoft's (default properties, those of -Properties, * for all of them), but they are not instances of its classes.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Parameters

### -Identity

The subnet: its name (10.1.0.0/16), a distinguished name or a GUID, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Filter

What to find, in the filter language of the ActiveDirectory module: 'Location -like "*Paris"', 'Site -eq "Lyon"'. * finds all of them.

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
Get-ADReplicationSubnet -Filter * | Select-Object Name, Site
```

The subnets and their sites.

### Example 2

```powershell
Get-ADReplicationSubnet -Filter 'Site -notlike "*"'
```

The subnets that are in no site.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationSubnet`

## Related

- [Get-PSGPOReplicationSubnet](get-psgporeplicationsubnet.md)
- [New-ADReplicationSubnet](new-adreplicationsubnet.md)
- [All the commands](../commands.md)
