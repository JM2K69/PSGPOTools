# New-PSGPOReplicationSiteLinkBridge

Creates a site link bridge between site links of a transport.

_L'aide de la commande, telle que `Get-Help New-PSGPOReplicationSiteLinkBridge -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOReplicationSiteLinkBridge [-Name] <string> [-SiteLink] <string[]> [-Transport <string>] [-Description <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationSiteLinkBridge [-Name] <string> [-SiteLink] <string[]> -Directory <GPOToolsDirectory> [-Transport <string>] [-Description <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The bridge is created in its inter-site transport (IP by default) with two of its site links at least: the sites of its site links replicate through them, the costs added, when the transport does not bridge all its site links already (Set-PSGPOReplicationTransport -BridgeAllSiteLinks $false).

The change is asked first to the add-ons, then written to the audit log (NewReplicationSiteLinkBridge). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -Name

The name of the bridge.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -SiteLink

Its site links, two at least, of its transport, by name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Oui | 2 | Aucune | Non |

### -Transport

Its inter-site transport: IP (by default) or SMTP.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `IP` | Non |

### -Description

Its description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
New-PSGPOReplicationSiteLinkBridge -Name Paris-Lyon -SiteLink DEFAULTIPSITELINK, Datacenter-Lyon
```

## Sorties

- `GPOToolsReplicationSiteLinkBridge`

## Voir aussi

- [Get-PSGPOReplicationSiteLinkBridge](get-psgporeplicationsitelinkbridge.md)
- [Set-PSGPOReplicationSiteLinkBridge](set-psgporeplicationsitelinkbridge.md)
- [Remove-PSGPOReplicationSiteLinkBridge](remove-psgporeplicationsitelinkbridge.md)
- [Set-PSGPOReplicationTransport](set-psgporeplicationtransport.md)
- [Toutes les commandes](../commands.md)
