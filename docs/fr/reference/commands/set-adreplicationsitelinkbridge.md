# Set-ADReplicationSiteLinkBridge

Changes a site link bridge, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Set-ADReplicationSiteLinkBridge -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-ADReplicationSiteLinkBridge [-Identity] <Object> [-Add <hashtable>] [-Clear <string[]>] [-Description <string>] [-PassThru] [-Remove <hashtable>] [-Replace <hashtable>] [-SiteLinksIncluded <hashtable>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADReplicationSiteLinkBridge [-Instance <Object>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the site links and the description of a bridge. A bridge only counts when the site links are not all bridged, which is an option of the transport. What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) empties an attribute.

-Instance takes an object the Get command returned whose properties were changed, and writes only those. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The site link bridge: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Clear

LDAP names of the attributes to empty.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Description

Description of the bridge (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Instance

An object Get-ADReplicationSiteLinkBridge returned, with its properties changed: those changed are written.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Remove

Values to remove from attributes, by their LDAP names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Replace

Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone = '01', '02' }. An empty value is an error: use -Clear.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -SiteLinksIncluded

Site links the bridge joins, of its transport, by what to do: @{ Add = 'Paris-Lyon' }, @{ Remove = 'Paris-Lyon' } or @{ Replace = 'Paris-Lyon', 'Paris-Lille' }. One at least stays.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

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
Set-ADReplicationSiteLinkBridge -Identity Lyon-Lille -SiteLinksIncluded @{ Add = 'Paris-Nantes' }
```

Adds a site link to a bridge.

### Exemple 2

```powershell
Set-ADReplicationSiteLinkBridge Lyon-Lille -Description $null -PassThru
```

Empties the description of a bridge.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationSiteLinkBridge`

## Voir aussi

- [Set-PSGPOReplicationSiteLinkBridge](set-psgporeplicationsitelinkbridge.md)
- [Get-ADReplicationSiteLinkBridge](get-adreplicationsitelinkbridge.md)
- [Toutes les commandes](../commands.md)
