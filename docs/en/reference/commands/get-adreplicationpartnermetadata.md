# Get-ADReplicationPartnerMetadata

Gets the partners a domain controller replicates with and how it goes, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADReplicationPartnerMetadata -Full` gives it._

## Syntax

```powershell
Get-ADReplicationPartnerMetadata [-Target] <Object[]> [[-Partition] <string[]>] [[-PartnerType] <string>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationPartnerMetadata [[-Target] <Object[]>] [-Scope] <string> [[-Partition] <string[]>] [[-PartnerType] <string>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets, for each naming context and each partner of a domain controller, the last attempt, the last success, the last result (0: success, else an error number of Windows) and the number of failures in a row. Each domain controller has its own state, and is asked over LDAP; one that does not answer is an error of its own, and the others are returned. It takes the rights of an administrator.

Microsoft's module asks the web services of the domain controller. HGPM reads the same data where the domain controller keeps it, in the attributes repsFrom and repsTo of the head of the naming context, as Windows and Samba write them. Partner is empty for one whose NTDS Settings is no longer in the directory; IntersiteTransport is not given (IntersiteTransportType and IntersiteTransportGuid are). Samba does not mark a writable replica in these attributes: Writable is false there.

## Parameters

### -Filter

Which results to return, by their properties, in the filter language of the ActiveDirectory module: 'ConsecutiveReplicationFailures -gt 0'. It is applied by HGPM, not by the domain controller.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Target

Domain controllers to ask: names, DNS names, distinguished names or objects; with -Scope, sites, domains or the forest. Without a name, the ones of this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object[]` | Yes | 1 | None | Yes |

### -EnumerationServer

Domain controller that finds the ones of -Target and -Scope. By default, the one HGPM finds for this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Partition

Naming contexts: Default (the domain, the default), Configuration, Schema, * for all of them, or distinguished names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | 3 | None | No |

### -PartnerType

Inbound (or 0, the default: the ones it receives from), Outbound (or 1: the ones it notifies) or Both (or 2).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 4 | None | No |

### -Scope

What -Target names: Server (or 0), Domain (or 1), Forest (or 2) or Site (or 3). Each domain controller of it is asked.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 2 | None | No |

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
Get-ADReplicationPartnerMetadata -Target DC1 -Partition * | Select-Object Partition, Partner, LastReplicationSuccess, LastReplicationResult
```

How a domain controller replicates each naming context.

### Example 2

```powershell
Get-ADReplicationPartnerMetadata -Scope Forest -Filter 'ConsecutiveReplicationFailures -gt 0'
```

The replications that fail in the forest.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationPartnerMetadata`

## Related

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [Get-ADReplicationUpToDatenessVectorTable](get-adreplicationuptodatenessvectortable.md)
- [All the commands](../commands.md)
