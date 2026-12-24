# New-PSGPOReplicationSubnet

Creates a subnet of the forest, in a site, as Active Directory Sites and Services does.

_L'aide de la commande, telle que `Get-Help New-PSGPOReplicationSubnet -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPOReplicationSubnet [-Name] <string> [[-Site] <string>] [-Description <string>] [-Location <string>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPOReplicationSubnet [-Name] <string> [[-Site] <string>] -Directory <GPOToolsDirectory> [-Description <string>] [-Location <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The subnet is created in CN=Subnets of the configuration partition: the computers whose address is in it belong to its site (they look for the domain controllers of that site first). Its name is the address of its network and the length of its prefix, IPv4 or IPv6.

The change is asked first to the add-ons, then written to the audit log (NewReplicationSubnet). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition.

## Paramètres

### -Name

The subnet: 10.1.0.0/16, 2001:db8::/48.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Site

Its site; none by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 2 | Aucune | Non |

### -Description

Its description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Location

Its location.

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
New-PSGPOReplicationSubnet -Name 10.0.3.0/24 -Site Lyon
```

## Sorties

- `GPOToolsReplicationSubnet`

## Voir aussi

- [Get-PSGPOReplicationSubnet](get-psgporeplicationsubnet.md)
- [Set-PSGPOReplicationSubnet](set-psgporeplicationsubnet.md)
- [Remove-PSGPOReplicationSubnet](remove-psgporeplicationsubnet.md)
- [Toutes les commandes](../commands.md)
