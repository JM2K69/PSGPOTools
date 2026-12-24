# Get-PSGPODhcpScope

The scopes of a DHCP server: the IPv4 networks it gives addresses in.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpScope -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpScope [[-ScopeId] <string[]>] -DhcpServer <GPOToolsDhcpServer> [<CommonParameters>]
```

## Description

The scopes read from the server, by their network: the network and its mask, the name and the description, the state (an inactive scope of Windows gives no address), the range of the addresses it gives and those it excludes, the lease duration. Kea: its subnets (the id of each one, SubnetId), the gaps between their pools as exclusions. ISC dhcpd: the subnets of dhcpd.conf and their ranges.

## Paramètres

### -DhcpServer

The DHCP server (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | Nommé | Aucune | Oui |

### -ScopeId

Only these scopes, by their network (192.168.250.0); an error for each one the server does not have.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope
```

### Exemple 2

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope 192.168.250.0
```

### Exemple 3

```powershell
Get-PSGPODhcpServer | Get-PSGPODhcpScope | Format-Table Server, ScopeId, Name, StartRange, EndRange, State
```

## Sorties

- `GPOToolsDhcpScope`

## Voir aussi

- [New-PSGPODhcpScope](new-psgpodhcpscope.md)
- [Set-PSGPODhcpScope](set-psgpodhcpscope.md)
- [Toutes les commandes](../commands.md)
