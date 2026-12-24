# New-PSGPODhcpPolicy

Creates a policy on a DHCP server or in a scope: the clients its conditions choose get its options, and in a scope the addresses of its ranges.

_L'aide de la commande, telle que `Get-Help New-PSGPODhcpPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
New-PSGPODhcpPolicy [-Name] <string> -DhcpServer <GPOToolsDhcpServer> [-Condition <string>] [-VendorClass <string[]>] [-UserClass <string[]>] [-MacAddress <string[]>] [-ClientId <string[]>] [-Fqdn <string[]>] [-RelayAgent <string[]>] [-CircuitId <string[]>] [-RemoteId <string[]>] [-SubscriberId <string[]>] [-Description <string>] [-Disabled] [-ProcessingOrder <int>] [-Range <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
New-PSGPODhcpPolicy [-Name] <string> -Scope <GPOToolsDhcpScope> [-Condition <string>] [-VendorClass <string[]>] [-UserClass <string[]>] [-MacAddress <string[]>] [-ClientId <string[]>] [-Fqdn <string[]>] [-RelayAgent <string[]>] [-CircuitId <string[]>] [-RemoteId <string[]>] [-SubscriberId <string[]>] [-Description <string>] [-Disabled] [-ProcessingOrder <int>] [-Range <string[]>] [-LeaseDuration <timespan>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "New Policy" of the DHCP console of Windows. Each condition is given as the cmdlets of Windows take it: its operator (EQ, the default, or NE) then its values; a value ending with * takes what starts so (00-15-5d*), a name starting with * what ends so (*.contoso.com). The conditions combine with AND (the default) or OR. Its options are then given with Set-PSGPODhcpOption -Policy. The policy is checked, asked to the add-ons of the domain, written to the server and to the audit log. Windows: the classes are named by their name (Get-PSGPODhcpClass). Kea: a client class, its conditions as its test, the values of the classes being what the clients send; its ranges are pools of its scope kept for its clients. ISC dhcpd: its classes are those of dhcpd.conf, changed in the file.

## Paramètres

### -DhcpServer

A policy of the server, for every scope (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | Nommé | Aucune | Oui |

### -Scope

A policy of a scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | Nommé | Aucune | Oui |

### -Name

Its name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Condition

How its conditions combine: AND, OR.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `AND` | Non |

### -VendorClass

The vendor class of the client (option 60): EQ, 'Microsoft Windows 2000 Options'.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -UserClass

The user class of the client (option 77).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -MacAddress

The MAC address of the client: EQ, 00-15-5d*.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -ClientId

The client identifier (option 61), in hexadecimal.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Fqdn

The name of the client (option 81): EQ, *.contoso.com.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -RelayAgent

The relay agent information (option 82), in hexadecimal.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -CircuitId

Its circuit identifier (sub-option 1), in hexadecimal.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -RemoteId

Its remote identifier (sub-option 2), in hexadecimal.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -SubscriberId

Its subscriber identifier (sub-option 6), in hexadecimal.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Description

What it is for.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Disabled

Created disabled.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -ProcessingOrder

Its rank among the policies of its level; the last when not given.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | Nommé | `0` | Non |

### -Range

A policy of a scope: the addresses it gives (192.168.250.120-192.168.250.129), in the range of the scope.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -LeaseDuration

How long its clients keep their address (Windows); that of the scope when not given.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `TimeSpan` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the policy written.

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
$scope | New-PSGPODhcpPolicy -Name Phones -VendorClass EQ, 'IP Phones' -Range 192.168.250.120-192.168.250.129
```

### Exemple 2

```powershell
$server | New-PSGPODhcpPolicy -Name 'Hyper-V' -MacAddress EQ, 00-15-5d* -Description 'The virtual machines'
```

## Sorties

- `GPOToolsDhcpPolicy`

## Voir aussi

- [Get-PSGPODhcpPolicy](get-psgpodhcppolicy.md)
- [Toutes les commandes](../commands.md)
