# Copy-GPO

Creates a GPO with the settings of another one, in the same domain or in another one.

_L'aide de la commande, telle que `Get-Help Copy-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Copy-GPO -SourceGuid <guid> -TargetName <string> [-SourceDomain <string>] [-TargetDomain <string>] [-SourceDomainController <string>] [-TargetDomainController <string>] [-MigrationTable <string>] [-CopyAcl] [-WhatIf] [-Confirm] [<CommonParameters>]
Copy-GPO [[-SourceName] <string>] -TargetName <string> [-SourceDomain <string>] [-TargetDomain <string>] [-SourceDomainController <string>] [-TargetDomainController <string>] [-MigrationTable <string>] [-CopyAcl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output as Copy-GPO of the GroupPolicy module of Microsoft. The new GPO takes the settings and the status of the source, not its links. Its permissions are those of a new GPO, or those of the source with -CopyAcl. The target name must be free.

The WMI filter comes along in the same domain. In another domain it does not, nor do the permissions of the accounts that domain does not have, unless a migration table names them: a warning says so.

What differs: with the approval workflow of HGPM, -CopyAcl is refused to an account whose GPOs wait for an approval, which gives the permissions.

## Paramètres

### -SourceGuid

GUID of the GPO to copy, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Oui |

### -SourceName

Exact display name of the GPO to copy, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -TargetName

Name of the new GPO.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -SourceDomain

DNS name of the domain of the GPO to copy; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -TargetDomain

DNS name of the domain of the new GPO; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -SourceDomainController

Domain controller to read the source from; the PDC emulator of its domain by default. In one domain, both GPOs are those of the domain controller of the target.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -TargetDomainController

Domain controller to create the GPO on; the PDC emulator of its domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -MigrationTable

Migration table (.migtable) for the accounts and the UNC paths the settings name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -CopyAcl

Gives the new GPO the permissions of the source.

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
Copy-GPO -SourceName 'Workstations' -TargetName 'Workstations - Test'
```

### Exemple 2

```powershell
Copy-GPO -SourceName 'Workstations' -SourceDomain lab.contoso.com -TargetName 'Workstations' -TargetDomain contoso.com -MigrationTable ./lab.migtable
```

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Copy-PSGPO](copy-psgpo.md)
- [Toutes les commandes](../commands.md)
