# Remove-PSGPOReplicationSubnet

Deletes a subnet of the forest.

_L'aide de la commande, telle que `Get-Help Remove-PSGPOReplicationSubnet -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPOReplicationSubnet [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOReplicationSubnet [-Identity] <Object> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The subnet is deleted: the computers of its addresses no longer belong to its site.

The change is asked first to the add-ons, then written to the audit log (RemoveReplicationSubnet). -WhatIf says what would be done. It reaches the other domain controllers by the replication of the configuration partition. -Confirm is asked by default.

## Paramètres

### -Identity

The subnet: its name, its distinguished name, or one of Get-PSGPOReplicationSubnet, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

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
Remove-PSGPOReplicationSubnet -Identity 10.0.9.0/24 -Confirm:$false
```

## Voir aussi

- [New-PSGPOReplicationSubnet](new-psgporeplicationsubnet.md)
- [Toutes les commandes](../commands.md)
