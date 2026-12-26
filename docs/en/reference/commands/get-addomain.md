# Get-ADDomain

Gets the domain, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADDomain -Full` gives it._

## Syntax

```powershell
Get-ADDomain [-Current <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADDomain [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the domain: its names, its SID, its functional level, its containers, its operations masters and its domain controllers. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

DomainMode is a text with the name Microsoft gives it (Windows2016Domain).

## Parameters

### -Current

LocalComputer or LoggedOnUser: the domain of the computer or of the user. HGPM reads the one it finds for this computer, or the one of -Server, for both.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Identity

The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID. Another domain is reached by its DNS name.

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
(Get-ADDomain).DomainSID.Value
```

The SID of the domain.

### Example 2

```powershell
Get-ADDomain -Server dc1.example.com | Select-Object NetBIOSName, PDCEmulator, DomainMode
```

Reads the domain from a domain controller.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADDomain`

## Related

- [Get-PSGPODirectory](get-psgpodirectory.md)
- [Get-ADForest](get-adforest.md)
- [All the commands](../commands.md)
