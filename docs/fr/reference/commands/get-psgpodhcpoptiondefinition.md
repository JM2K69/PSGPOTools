# Get-PSGPODhcpOptionDefinition

Gets the definitions of the options a DHCP server knows: the standard ones and those of its administrator.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpOptionDefinition -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpOptionDefinition [-DhcpServer] <GPOToolsDhcpServer> [-OptionId <int[]>] [-VendorClass <string>] [-Custom] [<CommonParameters>]
```

## Description

As "Set Predefined Options" of the DHCP console of Windows shows them: the code, name and type of each option, whether it takes a list of values, its description. Windows: the definitions of the server, those of its vendor classes too (Microsoft Windows 2000 Options). Kea: its standard options and those of its option-def. ISC dhcpd: its standard options and those of dhcpd.conf (option ... code ...).

## Paramètres

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | 1 | Aucune | Oui |

### -OptionId

Only these codes.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32[]` | Non | Nommé | Aucune | Non |

### -VendorClass

Only the options of this vendor class (Windows); an empty string: the standard options.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Custom

Only the options its administrator defined.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpOptionDefinition -OptionId 6, 15
```

### Exemple 2

```powershell
$server | Get-PSGPODhcpOptionDefinition -Custom
```

## Sorties

- `GPOToolsDhcpOptionDefinition`

## Voir aussi

- [Add-PSGPODhcpOptionDefinition](add-psgpodhcpoptiondefinition.md)
- [Toutes les commandes](../commands.md)
