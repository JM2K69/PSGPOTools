# Get-ADTrust

Gets the trusts of the domain, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADTrust -Full` gives it._

## Syntax

```powershell
Get-ADTrust -Filter <string> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADTrust [-Identity] <Object> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADTrust -InputObject <Object> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADTrust -LDAPFilter <string> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the trusts of the domain -Filter or -LDAPFilter describe, the one -Identity names, or the one with the domain or the forest given to -InputObject. Direction, TrustType and the options of trustAttributes are read as Microsoft's module names them; TGTDelegation is true when the trust lets the tickets be delegated (the bit that forbids it wins). HGPM only reads them. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The objects returned have the properties and the type names of Microsoft's (default properties, those of -Properties, * for all of them), but they are not instances of its classes.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Parameters

### -Identity

The trust: the DNS name or the NetBIOS name of the other domain, a distinguished name or a GUID, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | No |

### -Filter

What to find, in the filter language of the ActiveDirectory module: 'Direction -eq "Inbound"', 'Target -eq "partner.example"', 'ForestTransitive -eq $true'. * finds all of them.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -InputObject

The other domain or forest: what Get-ADDomain or Get-ADForest returned, its name, or an object of a trust.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | Yes |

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
Get-ADTrust -Filter * | Select-Object Target, Direction, TrustType, SelectiveAuthentication
```

The trusts of the domain.

### Example 2

```powershell
Get-ADTrust -Identity partner.example
```

The trust with a domain.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADTrust`

## Related

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADDomain](get-addomain.md)
- [All the commands](../commands.md)
