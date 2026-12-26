# New-ADReplicationSiteLink

Makes a site link, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADReplicationSiteLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADReplicationSiteLink [-Name] <string> [[-SitesIncluded] <Object[]>] [-Cost <int>] [-Description <string>] [-Instance <Object>] [-InterSiteTransportProtocol <string>] [-OtherAttributes <hashtable>] [-PassThru] [-ReplicationFrequencyInMinutes <int>] [-ReplicationSchedule <Object>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a site link between sites. A link needs one site at least; it is useful with two. For the change notification between sites, -OtherAttributes @{ options = 1 }. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Paramètres

### -Name

Name of the site link, 64 characters at most.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Cost

Cost of the link, 1 to 32767: the replication takes the cheapest way. 100 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -Description

Description of the site link (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object Get-ADReplicationSiteLink returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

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

### -ReplicationFrequencyInMinutes

Minutes between two replications, 15 to 10080, by 15. 180 by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Oui |

### -ReplicationSchedule

When it replicates: what the property ReplicationSchedule of another object gives, an ActiveDirectorySchedule of .NET (Windows), a hashtable (@{ default = 0; hours = @(@{ days = 1, 2, 3, 4, 5; from = 20; to = 24; value = 15 }) }: days from 0, Sunday, hours in UTC, value the quarters of each hour as bits), or a number of 0 to 15 for every hour. Nothing: always.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Oui |

### -SitesIncluded

Sites the link joins: names, distinguished names, GUIDs or objects.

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
New-ADReplicationSiteLink -Name Paris-Lyon -SitesIncluded Paris, Lyon -Cost 50 -ReplicationFrequencyInMinutes 15
```

Makes a site link that replicates every 15 minutes.

### Exemple 2

```powershell
New-ADReplicationSiteLink Paris-Lyon Paris, Lyon -OtherAttributes @{ options = 1 } -PassThru
```

Makes a site link with the change notification: the changes go at once.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationSiteLink`

## Voir aussi

- [New-PSGPOReplicationSiteLink](new-psgporeplicationsitelink.md)
- [New-ADReplicationSiteLinkBridge](new-adreplicationsitelinkbridge.md)
- [Toutes les commandes](../commands.md)
