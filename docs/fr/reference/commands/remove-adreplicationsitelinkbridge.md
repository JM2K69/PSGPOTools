# Remove-ADReplicationSiteLinkBridge

Deletes a site link bridge, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADReplicationSiteLinkBridge -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADReplicationSiteLinkBridge [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a site link bridge; its site links stay. It asks for a confirmation; a script passes -Confirm:$false. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The site link bridge: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Remove-ADReplicationSiteLinkBridge -Identity Lyon-Lille
```

Deletes a bridge, after a confirmation.

### Exemple 2

```powershell
Get-ADReplicationSiteLinkBridge -Filter * | Remove-ADReplicationSiteLinkBridge -WhatIf
```

Says which bridges would be deleted.

## Voir aussi

- [Remove-PSGPOReplicationSiteLinkBridge](remove-psgporeplicationsitelinkbridge.md)
- [Get-ADReplicationSiteLinkBridge](get-adreplicationsitelinkbridge.md)
- [Toutes les commandes](../commands.md)
