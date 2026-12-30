# Sync-ADObject

Replicates one object to a domain controller now, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Sync-ADObject -Full` gives it._

## Syntax

```powershell
Sync-ADObject [-Object] <Object> [[-Source] <string>] [-Destination] <string> [-PassThru] [-PasswordOnly] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Asks the domain controller of -Destination to take an object from the one of -Source at once, instead of waiting for the replication: a password just reset, an account just created. The command ends once the object is there.

A domain controller of Windows replicates the object alone. One of Samba has no such operation: it replicates the whole naming context the object is in, and the object with it. To replicate everything, between any domain controllers, use Sync-PSGPOReplication. The replication is written to the audit log of HGPM.

## Parameters

### -Object

The object: a distinguished name or a GUID, or an object another command returned. It may not be on the destination yet; give then its distinguished name, or -Source.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Source

Domain controller the object is taken from: its name or its DNS name. By default, the first partner of the destination that has the naming context of the object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 2 | None | No |

### -Destination

Domain controller that takes the object, by its DNS name (dc2.example.com).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 3 | None | No |

### -PassThru

Returns the object, read on the destination. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -PasswordOnly

Only the passwords of the object, to a read-only domain controller of Windows, which then keeps them. An error with a domain controller of Samba.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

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
Sync-ADObject -Object 'CN=John Doe,OU=Users,DC=example,DC=com' -Source dc1.example.com -Destination dc2.example.com
```

Replicates a user from dc1 to dc2.

### Example 2

```powershell
Get-ADUser -Identity jdoe -Server dc1.example.com | Sync-ADObject -Destination dc2.example.com -PassThru
```

Replicates a user to dc2 from one of its partners, and returns it as dc2 has it.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADObject`

## Related

- [Sync-PSGPOReplication](sync-psgporeplication.md)
- [Get-ADReplicationPartnerMetadata](get-adreplicationpartnermetadata.md)
- [All the commands](../commands.md)
