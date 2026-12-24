# Get-PSGPODhcpPolicy

Gets the policies of a DHCP server or of a scope.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpPolicy [-DhcpServer] <GPOToolsDhcpServer> [-Name <string[]>] [<CommonParameters>]
Get-PSGPODhcpPolicy [-Scope] <GPOToolsDhcpScope> [-Name <string[]>] [<CommonParameters>]
```

## Description

As the Policies of the DHCP console of Windows show them: the clients the conditions of a policy choose (their vendor or user class, MAC address, client identifier, name, relay agent) get its options, and in a scope the addresses of its ranges. By their processing order. Kea: its client classes, as policies; ISC dhcpd: its classes of dhcpd.conf, read only.

## Paramètres

### -DhcpServer

The policies of the server, for every scope (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | 1 | Aucune | Oui |

### -Scope

The policies of a scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | 1 | Aucune | Oui |

### -Name

Only the policies of these names (wildcards accepted).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpPolicy
```

### Exemple 2

```powershell
$scope | Get-PSGPODhcpPolicy -Name Phones | Get-PSGPODhcpOption
```

## Sorties

- `GPOToolsDhcpPolicy`

## Voir aussi

- [New-PSGPODhcpPolicy](new-psgpodhcppolicy.md)
- [Toutes les commandes](../commands.md)
