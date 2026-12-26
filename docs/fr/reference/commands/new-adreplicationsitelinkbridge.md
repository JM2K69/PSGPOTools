# New-ADReplicationSiteLinkBridge

Makes a site link bridge, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADReplicationSiteLinkBridge -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADReplicationSiteLinkBridge [-Name] <string> [[-SiteLinksIncluded] <Object[]>] [-Description <string>] [-Instance <Object>] [-InterSiteTransportProtocol <string>] [-OtherAttributes <hashtable>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a bridge between site links of the same transport. A bridge only counts when the site links are not all bridged, which is an option of the transport. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the bridge, 64 characters at most. A site link of the same transport cannot have it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Description

Description of the bridge (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object Get-ADReplicationSiteLinkBridge returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -InterSiteTransportProtocol

IP (or 0, the default), or SMTP (or 1), which does not replicate a domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -SiteLinksIncluded

Site links the bridge joins, of its transport: names, distinguished names, GUIDs or objects.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Non | 2 | Aucune | Oui |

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
New-ADReplicationSiteLinkBridge -Name Lyon-Lille -SiteLinksIncluded Paris-Lyon, Paris-Lille
```

Makes a bridge between two site links.

### Exemple 2

```powershell
New-ADReplicationSiteLinkBridge Lyon-Lille Paris-Lyon, Paris-Lille -Description 'By Paris' -PassThru
```

Makes a bridge and returns it.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationSiteLinkBridge`

## Voir aussi

- [New-PSGPOReplicationSiteLinkBridge](new-psgporeplicationsitelinkbridge.md)
- [New-ADReplicationSiteLink](new-adreplicationsitelink.md)
- [Toutes les commandes](../commands.md)
