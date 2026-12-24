# Add-PSGPODhcpOptionDefinition

Defines an option on a DHCP server: its code, its name, the type of its values.

_L'aide de la commande, telle que `Get-Help Add-PSGPODhcpOptionDefinition -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-PSGPODhcpOptionDefinition [-DhcpServer] <GPOToolsDhcpServer> -OptionId <int> -Name <string> -Type <string> [-Multiple] [-Description <string>] [-VendorClass <string>] [-RecordType <string[]>] [-DefaultValue <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Set Predefined Options > Add" of the DHCP console of Windows: once defined, the option is given a value as the standard ones (Set-PSGPODhcpOption). The definition is checked (a code from 1 to 254 not defined yet, a name, a type of the server), asked to the add-ons of the domain, written to the server and to the audit log. Windows: a standard option or one of a vendor class. Kea: an option-def of its space dhcp4, the configuration written (config-write). ISC dhcpd: its definitions are those of dhcpd.conf, changed in the file.

## Paramètres

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | 1 | Aucune | Oui |

### -OptionId

Its code, from 1 to 254: one the server does not define yet.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Oui | Nommé | `0` | Non |

### -Name

Its name. Kea: letters, digits, - and _ (wpad-url).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Type

The type of its values: UInt8, UInt16, UInt32, IPv4Address, String, Binary (Windows: also UInt64, Encapsulated, IPv6Address; Kea: also Int8, Int16, Int32, Boolean, Fqdn, IPv6Address, Record).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Multiple

It takes a list of values.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Description

What it is for.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -VendorClass

Windows: the vendor class it belongs to (Get-PSGPODhcpClass -Type Vendor).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -RecordType

Kea, a Record: the types of its fields (uint8, ipv4-address, string...).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -DefaultValue

Windows: its value when it is given without one.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the definition written.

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
$server | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name WPAD -Type String -Description 'Web Proxy Auto-Discovery'
```

### Exemple 2

```powershell
$kea | Add-PSGPODhcpOptionDefinition -OptionId 224 -Name site-servers -Type IPv4Address -Multiple
```

## Sorties

- `GPOToolsDhcpOptionDefinition`

## Voir aussi

- [Get-PSGPODhcpOptionDefinition](get-psgpodhcpoptiondefinition.md)
- [Toutes les commandes](../commands.md)
