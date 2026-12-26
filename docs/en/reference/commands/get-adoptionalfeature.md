# Get-ADOptionalFeature

Gets the optional features of the forest, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADOptionalFeature -Full` gives it._

## Syntax

```powershell
Get-ADOptionalFeature -Filter <string> [-Properties <string[]>] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADOptionalFeature [-Identity] <Object> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADOptionalFeature -LDAPFilter <string> [-Properties <string[]>] [-ResultPageSize <int>] [-ResultSetSize <int>] [-SearchBase <string>] [-SearchScope <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the optional features of the forest -Filter or -LDAPFilter describe, or the one -Identity names: the recycle bin (Recycle Bin Feature), privileged access management. EnabledScopes says where one is enabled: it is empty when it is not. HGPM only reads them. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The objects returned have the properties and the type names of Microsoft's (default properties, those of -Properties, * for all of them), but they are not instances of its classes.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Parameters

### -Identity

The feature: a distinguished name, its GUID (FeatureGUID or ObjectGUID) or its name, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Filter

What to find, in the filter language of the ActiveDirectory module: 'Surname -like "Mar*" -and Enabled -eq $true'. * finds everything. The variables it names are those of the caller; their values are escaped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -LDAPFilter

What to find, as an LDAP filter: (&(sn=Mar*)(l=Paris)).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -Properties

Properties to read besides the default ones: names of the ActiveDirectory module (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -ResultPageSize

Number of objects the domain controller gives at a time. By default, 500.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Int32` | No | Named | `0` | No |

### -ResultSetSize

Number of objects to return at most. By default ($null), all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -SearchBase

Distinguished name of the container to search. By default, the optional features of the forest.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -SearchScope

Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the default: all that is below it).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
(Get-ADOptionalFeature 'Recycle Bin Feature').EnabledScopes.Count -gt 0
```

Says whether the recycle bin is enabled.

### Example 2

```powershell
Get-ADOptionalFeature -Filter * | Select-Object Name, RequiredForestMode, IsDisableable
```

The optional features of the forest.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADOptionalFeature`

## Related

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADForest](get-adforest.md)
- [All the commands](../commands.md)
