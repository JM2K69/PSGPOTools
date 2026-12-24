# Remove-PSGPODnsZone

Deletes a DNS zone integrated in Active Directory with its records, as the DNS Manager does.

_The help of the command, as `Get-Help Remove-PSGPODnsZone -Full` gives it._

## Syntax

```powershell
Remove-PSGPODnsZone [-Zone] <Object> [-Force] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPODnsZone [-Zone] <Object> -Directory <GPOToolsDirectory> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The dnsZone object of the zone is deleted over LDAP with its nodes (a tree delete), for Windows and Samba AD domains alike. The zone of the domain and _msdcs of the forest are what the domain needs to work: they are deleted only with -Force.

The DNS servers of the domain controllers stop serving the zone once they read the directory again. The deletion is asked first to the add-ons, then written to the audit log (RemoveDnsZone). -WhatIf says what would be deleted; -Confirm is asked by default.

## Parameters

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Force

The zone of the domain or _msdcs of the forest deleted all the same.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -WhatIf

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Confirm

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
Remove-PSGPODnsZone -Zone apps.corp.contoso.com -Confirm:$false
```

## Related

- [New-PSGPODnsZone](new-psgpodnszone.md)
- [All the commands](../commands.md)
