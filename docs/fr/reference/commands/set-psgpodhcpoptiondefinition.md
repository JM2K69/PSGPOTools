# Set-PSGPODhcpOptionDefinition

Changes the definition of an option: its name, its description, its default value.

_L'aide de la commande, telle que `Get-Help Set-PSGPODhcpOptionDefinition -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPODhcpOptionDefinition [-Definition] <GPOToolsDhcpOptionDefinition> [-Name <string>] [-Description <string>] [-DefaultValue <string[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As "Set Predefined Options > Edit" of the DHCP console of Windows. The code, the type and the vendor class stay: to change them, delete the definition and define it again. A standard option keeps its name; on Kea and ISC dhcpd it does not change at all. The change is asked to the add-ons of the domain, written to the server and to the audit log.

## Paramètres

### -Definition

The definition (Get-PSGPODhcpOptionDefinition).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpOptionDefinition` | Oui | 1 | Aucune | Oui |

### -Name

Its new name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

Its new description.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -DefaultValue

Windows: its new default value.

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
$server | Get-PSGPODhcpOptionDefinition -OptionId 252 | Set-PSGPODhcpOptionDefinition -Description 'Proxy of the sites'
```

## Sorties

- `GPOToolsDhcpOptionDefinition`

## Voir aussi

- [Get-PSGPODhcpOptionDefinition](get-psgpodhcpoptiondefinition.md)
- [Toutes les commandes](../commands.md)
