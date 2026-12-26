# Get-GPPermission

Gets the permission level of the accounts on a GPO.

_L'aide de la commande, telle que `Get-Help Get-GPPermission -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPPermission -Guid <guid> [-TargetName <string>] [-TargetType <string>] [-All] [-DomainName <string>] [-Server <string>] [<CommonParameters>]
Get-GPPermission [[-Name] <string>] [-TargetName <string>] [-TargetType <string>] [-All] [-DomainName <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, alias (Get-GPPermissions), parameters and output as Get-GPPermission of the GroupPolicy module of Microsoft: Trustee (Name, Domain, Sid, SidType, DSPath), Permission (GpoRead, GpoApply, GpoEdit, GpoEditDeleteModifySecurity, GpoCustom), Inherited and Denied. An account with no permission of its own on the GPO is an error, not terminating.

What differs: Sid is a text, with its Value property, as the class of Windows does not exist on Linux; an account of another domain is given by its SID; -TargetType may be left out.

## Paramètres

### -Guid

GUID of the GPO, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Oui |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -TargetName

The account: name, DOMAIN\name, name@domain, NT AUTHORITY\name or its SID; a computer with or without its final $.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -TargetType

User, Group or Computer: an account of another type is an error.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -All

The permissions of all the accounts.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -DomainName

DNS name of the domain of the GPO; the one of the computer by default.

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
Get-GPPermission -Name 'Servers - Baseline' -TargetName 'Domain Admins' -TargetType Group
```

### Exemple 2

```powershell
Get-GPO -All | ForEach-Object { $gpo = $_; $gpo | Get-GPPermission -All | Select-Object @{ n = 'Gpo'; e = { $gpo.DisplayName } }, Trustee, Permission }
```

The permissions of all the GPOs of the domain.

## Sorties

- `PSGPOGpoPermission`

## Voir aussi

- [Get-PSGPOPermission](get-psgpopermission.md)
- [Toutes les commandes](../commands.md)
