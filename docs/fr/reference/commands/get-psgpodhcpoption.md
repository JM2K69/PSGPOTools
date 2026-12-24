# Get-PSGPODhcpOption

The options a DHCP server gives its clients: of the server (every scope), of a scope, of a reservation, of a policy.

_L'aide de la commande, telle que `Get-Help Get-PSGPODhcpOption -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODhcpOption [-DhcpServer] <GPOToolsDhcpServer> [-OptionId <int[]>] [-PolicyName <string>] [-VendorClass <string>] [-UserClass <string>] [<CommonParameters>]
Get-PSGPODhcpOption [-Scope] <GPOToolsDhcpScope> [-OptionId <int[]>] [-PolicyName <string>] [-VendorClass <string>] [-UserClass <string>] [<CommonParameters>]
Get-PSGPODhcpOption [-Reservation] <GPOToolsDhcpReservation> [-OptionId <int[]>] [-PolicyName <string>] [-VendorClass <string>] [-UserClass <string>] [<CommonParameters>]
Get-PSGPODhcpOption [-Policy] <GPOToolsDhcpPolicy> [-OptionId <int[]>] [-PolicyName <string>] [-VendorClass <string>] [-UserClass <string>] [<CommonParameters>]
```

## Description

The options set at one level, by their code: their name as the DHCP console of Windows gives it (Router, DNS Servers, DNS Domain Name...), their type and values. A client gets those of its reservation, then of its scope, then of the server. The lease duration is a property of the scope (Get-PSGPODhcpScope), not an option here. Kea: the option-data of the global configuration, of a subnet, of a reservation. ISC dhcpd: the option statements of dhcpd.conf. All the options of the level are given, those of its policies and of the user and vendor classes (Windows) too, as the DHCP console of Windows lists them: -PolicyName, -VendorClass and -UserClass choose among them ('' for none).

## Paramètres

### -DhcpServer

The options of the server (Get-PSGPODhcpServer).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpServer` | Oui | 1 | Aucune | Oui |

### -Scope

The options of a scope (Get-PSGPODhcpScope).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpScope` | Oui | 1 | Aucune | Oui |

### -Reservation

The options of a reservation (Get-PSGPODhcpReservation).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpReservation` | Oui | 1 | Aucune | Oui |

### -Policy

The options of a policy (Get-PSGPODhcpPolicy).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDhcpPolicy` | Oui | 1 | Aucune | Oui |

### -OptionId

Only these options, by their code: 3 (Router), 6 (DNS Servers), 15 (DNS Domain Name).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32[]` | Non | Nommé | Aucune | Non |

### -PolicyName

Only the options of this policy; '': those given to every client.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -VendorClass

Only the options of this vendor class (Windows); '': the standard options.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -UserClass

Only the options of this user class (Windows); '': those of no user class.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpOption
```

### Exemple 2

```powershell
$scope | Get-PSGPODhcpOption -OptionId 3, 6
```

### Exemple 3

```powershell
$scope | Get-PSGPODhcpPolicy -Name Phones | Get-PSGPODhcpOption
```

## Sorties

- `GPOToolsDhcpOption`

## Voir aussi

- [Set-PSGPODhcpOption](set-psgpodhcpoption.md)
- [Toutes les commandes](../commands.md)
