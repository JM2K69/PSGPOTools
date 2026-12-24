# Set-PSGPOReplicationServer

Changes a server of a site: its description, whether it is a global catalog, the transports it is a preferred bridgehead server for.

_The help of the command, as `Get-Help Set-PSGPOReplicationServer -Full` gives it._

## Syntax

```powershell
Set-PSGPOReplicationServer [-Identity] <Object> [-Description <string>] [-GlobalCatalog <bool>] [-BridgeheadTransport <string[]>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationServer [-Identity] <Object> -Directory <GPOToolsDirectory> [-Description <string>] [-GlobalCatalog <bool>] [-BridgeheadTransport <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the description of the server, the global catalog (the option of its NTDS Settings: the domain controller then holds a partial copy of every domain of the forest, or gives it up), the inter-site transports it is a preferred bridgehead server for (none: the KCC chooses).

The change is asked first to the add-ons, then written to the audit log (SetReplicationServer). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition. -Confirm is asked by default: a domain controller that becomes a global catalog replicates every domain of the forest.

## Parameters

### -Identity

The server: its name, its distinguished name, or one of Get-PSGPOReplicationServer, piped.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Description

Its description; empty to clear it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -GlobalCatalog

A global catalog, or no longer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Boolean` | No | Named | None | No |

### -BridgeheadTransport

The transports it is a preferred bridgehead server for: IP, SMTP; none (@()) to let the KCC choose.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -PassThru

Gives the object changed, read again.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -Server

Domain controller to read the forest from and write to: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to write with, instead of the current identity (Kerberos).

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
Set-PSGPOReplicationServer -Identity DC02 -GlobalCatalog $true
```

### Example 2

```powershell
Set-PSGPOReplicationServer -Identity DC01 -BridgeheadTransport IP
```

## Outputs

- `GPOToolsReplicationServer`

## Related

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Move-PSGPOReplicationServer](move-psgporeplicationserver.md)
- [All the commands](../commands.md)
