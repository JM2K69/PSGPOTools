# Set-PSGPOReplicationServer

Changes a server of a site: its description, whether it is a global catalog, the transports it is a preferred bridgehead server for.

_L'aide de la commande, telle que `Get-Help Set-PSGPOReplicationServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPOReplicationServer [-Identity] <Object> [-Description <string>] [-GlobalCatalog <bool>] [-BridgeheadTransport <string[]>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOReplicationServer [-Identity] <Object> -Directory <GPOToolsDirectory> [-Description <string>] [-GlobalCatalog <bool>] [-BridgeheadTransport <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

What is given is written, the rest kept: the description of the server, the global catalog (the option of its NTDS Settings: the domain controller then holds a partial copy of every domain of the forest, or gives it up), the inter-site transports it is a preferred bridgehead server for (none: the KCC chooses).

The change is asked first to the add-ons, then written to the audit log (SetReplicationServer). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition. -Confirm is asked by default: a domain controller that becomes a global catalog replicates every domain of the forest.

## Paramètres

### -Identity

The server: its name, its distinguished name, or one of Get-PSGPOReplicationServer, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Description

Its description; empty to clear it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -GlobalCatalog

A global catalog, or no longer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | Aucune | Non |

### -BridgeheadTransport

The transports it is a preferred bridgehead server for: IP, SMTP; none (@()) to let the KCC choose.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the object changed, read again.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the forest from and write to: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to write with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -WhatIf

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Confirm

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Set-PSGPOReplicationServer -Identity DC02 -GlobalCatalog $true
```

### Exemple 2

```powershell
Set-PSGPOReplicationServer -Identity DC01 -BridgeheadTransport IP
```

## Sorties

- `GPOToolsReplicationServer`

## Voir aussi

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Move-PSGPOReplicationServer](move-psgporeplicationserver.md)
- [Toutes les commandes](../commands.md)
