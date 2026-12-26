# Get-GPInheritance

Gets the GPO links of the domain or of an organizational unit, and what it inherits.

_L'aide de la commande, telle que `Get-Help Get-GPInheritance -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPInheritance [-Target] <string> [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPInheritance of the GroupPolicy module of Microsoft: Name, ContainerType, Path, GpoInheritanceBlocked, GpoLinks (the links of the target, by link order) and InheritedGpoLinks (all the enabled links that apply there, its own ones too, the highest precedence first). As with Microsoft's command, Order is the link order of a GPO where it is linked, not its precedence, and the links of the sites are not in it. GpoInheritanceBlocked, and Enabled and Enforced of a link, may be set: the domain is changed.

What differs: a site is accepted too, with its own links.

## Paramètres

### -Target

Distinguished name of the domain or of the organizational unit; a site by its name or its distinguished name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to read; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com'
```

### Exemple 2

```powershell
(Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com').InheritedGpoLinks | Format-Table DisplayName, Enforced, Target, Order
```

The GPOs that apply to an organizational unit, the one that wins first.

## Sorties

- `PSGPOSom`

## Voir aussi

- [Get-PSGPOInheritance](get-psgpoinheritance.md)
- [Toutes les commandes](../commands.md)
