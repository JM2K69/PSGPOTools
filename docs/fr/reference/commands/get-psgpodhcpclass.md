# Get-PSGPODhcpClass

Gets the user and vendor classes of a DHCP server of Windows.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpClass -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpClass [-DhcpServer] <GPOToolsDhcpServer> [-Name <string[]>] [-Type <string>] [<CommonParameters>]
```

## Description

As "Define User Classes" and "Define Vendor Classes" of the DHCP console of Windows: a class names what a client sends as its user class (option 77) or its vendor class (option 60); the conditions of the policies and the options of a vendor class name them. Its data as text when it is text, and in hexadecimal. Kea and ISC dhcpd have none: their policies test what the clients send.

## Paramètres

### -DhcpServer

The server (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | 1 | Aucune | Oui |

### -Name

Only the classes of these names (wildcards accepted).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Type

Only the User or the Vendor classes.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpClass -Type Vendor
```

## Sorties

- `GPOToolsDhcpClass`

## Voir aussi

- [Add-PSGPODhcpClass](add-psgpodhcpclass.md)
- [Toutes les commandes](../commands.md)
