# New-ADReplicationSubnet

Makes a subnet, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help New-ADReplicationSubnet -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-ADReplicationSubnet [-Name] <string> [[-Site] <Object>] [-Description <string>] [-Instance <Object>] [-Location <string>] [-OtherAttributes <hashtable>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes a subnet, in a site or in none. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Paramètres

### -Name

The subnet: its address and the length of its prefix, 10.1.0.0/16 or 2001:db8::/32. An address of a computer in it is refused.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Description

Description of the subnet (description).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Instance

An object Get-ADReplicationSubnet returned whose properties are taken for the new one (a template). -Name and the other parameters come before it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | Nommé | Aucune | Non |

### -Location

Location of the subnet (location): the printers near it are found by it.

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

### -Site

Site of the subnet: a name, a distinguished name, a GUID or an object. $null: none.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | 2 | Aucune | Oui |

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
New-ADReplicationSubnet -Name 10.1.0.0/16 -Site Lyon -Location 'France/Lyon'
```

Makes a subnet in a site.

### Exemple 2

```powershell
Import-Csv subnets.csv | New-ADReplicationSubnet
```

Makes the subnets of a file whose columns are Name, Site and Location.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationSubnet`

## Voir aussi

- [New-PSGPOReplicationSubnet](new-psgporeplicationsubnet.md)
- [Get-ADReplicationSubnet](get-adreplicationsubnet.md)
- [Toutes les commandes](../commands.md)
