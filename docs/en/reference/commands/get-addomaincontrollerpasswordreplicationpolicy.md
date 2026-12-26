# Get-ADDomainControllerPasswordReplicationPolicy

Gets the password replication policy of a read-only domain controller, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADDomainControllerPasswordReplicationPolicy -Full` gives it._

## Syntax

```powershell
Get-ADDomainControllerPasswordReplicationPolicy [-Identity] <Object> [-Allowed] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADDomainControllerPasswordReplicationPolicy [-Identity] <Object> -Denied [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the users, the computers and the groups whose passwords a read-only domain controller may keep (-Allowed, the default: msDS-RevealOnDemandGroup) or never keeps (-Denied: msDS-NeverRevealGroup). A writable domain controller has no such policy: it is an error. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

## Parameters

### -Identity

The read-only domain controller: its name, its DNS name, a distinguished name, a GUID, or what Get-ADDomainController returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Allowed

Those whose passwords it may keep. The default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Denied

Those whose passwords it never keeps.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | Yes | Named | None | No |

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
Get-ADDomainControllerPasswordReplicationPolicy -Identity RODC1 -Allowed
```

Whose passwords a read-only domain controller may keep.

### Example 2

```powershell
Get-ADDomainController -Filter 'IsReadOnly -eq $true' | Get-ADDomainControllerPasswordReplicationPolicy -Denied
```

Whose passwords the read-only domain controllers never keep.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Related

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADDomainController](get-addomaincontroller.md)
- [All the commands](../commands.md)
