# Get-ADRootDSE

Gets the root of the directory of a domain controller, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADRootDSE -Full` gives it._

## Syntax

```powershell
Get-ADRootDSE [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets what a domain controller says of itself (rootDSE): its naming contexts, its name, its functional levels, what it supports. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

The functional levels are texts with the names Microsoft gives them (Windows2016Domain).

## Parameters

### -Properties

Attributes to read besides those a domain controller gives by itself, by their LDAP names, or *.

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
(Get-ADRootDSE).defaultNamingContext
```

The distinguished name of the domain.

### Example 2

```powershell
Get-ADRootDSE -Server dc2.example.com | Select-Object dnsHostName, currentTime, highestCommittedUSN
```

The clock and the update number of a domain controller.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADRootDSE`

## Related

- [Get-PSGPODirectory](get-psgpodirectory.md)
- [Get-ADDomain](get-addomain.md)
- [All the commands](../commands.md)
