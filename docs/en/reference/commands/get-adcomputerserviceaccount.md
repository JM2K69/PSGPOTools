# Get-ADComputerServiceAccount

Gets the service accounts a computer hosts, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADComputerServiceAccount -Full` gives it._

## Syntax

```powershell
Get-ADComputerServiceAccount [-Identity] <Object> [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the managed service accounts linked to a computer (msDS-HostServiceAccount): the standalone ones. A group managed service account is not linked to a computer: Get-ADServiceAccount says who may read its password. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

## Parameters

### -Identity

The computer: a distinguished name, a GUID, a SID or an account name (with or without its $), or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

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
Get-ADComputerServiceAccount -Identity SRV01
```

The service accounts of a computer.

### Example 2

```powershell
Get-ADComputer -Filter * | Get-ADComputerServiceAccount | Select-Object Name, HostComputers
```

Those of all the computers.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADServiceAccount`

## Related

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADServiceAccount](get-adserviceaccount.md)
- [All the commands](../commands.md)
