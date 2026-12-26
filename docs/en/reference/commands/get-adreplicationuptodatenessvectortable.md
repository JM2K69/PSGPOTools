# Get-ADReplicationUpToDatenessVectorTable

Gets how far a domain controller has the changes of the others, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Get-ADReplicationUpToDatenessVectorTable -Full` gives it._

## Syntax

```powershell
Get-ADReplicationUpToDatenessVectorTable [-Target] <Object[]> [[-Partition] <string[]>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationUpToDatenessVectorTable [[-Target] <Object[]>] [-Scope] <string> [[-Partition] <string[]>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets, for each naming context of a domain controller, the highest update number (USN) it has of each other domain controller, and when it last had news of it. Each domain controller has its own state, and is asked over LDAP; one that does not answer is an error of its own, and the others are returned. It takes the rights of an administrator. HGPM reads it from the attribute replUpToDateVector of the head of the naming context. The domain controllers that no longer exist stay in it: their Partner is empty.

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
Get-ADReplicationUpToDatenessVectorTable -Target DC1
```

How far a domain controller has the changes of the others.

### Example 2

```powershell
Get-ADReplicationUpToDatenessVectorTable -Scope Domain -Partition Configuration | Sort-Object Partner, Server
```

The same for each domain controller of the domain.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADReplicationUpToDatenessVectorTable`

## Related

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Get-ADReplicationPartnerMetadata](get-adreplicationpartnermetadata.md)
- [All the commands](../commands.md)
