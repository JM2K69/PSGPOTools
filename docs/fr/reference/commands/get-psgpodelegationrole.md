# Get-PSGPODelegationRole

The roles of the delegation of control of the domain: tasks and permissions under a name.

_L'aide de la commande, telle que `Get-Help Get-PSGPODelegationRole -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODelegationRole [[-Name] <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODelegationRole [[-Name] <string[]>] -Directory <GPOToolsDirectory> [<CommonParameters>]
```

## Description

The roles the configuration of the domain defines (Delegation.Roles of SYSVOL\<domain>\PSGPOTools\Configuration.psd1, the same for every console of the domain): for each one its name, its description, its tasks (those of Get-PSGPODelegationTask) and its own permissions. Grant-PSGPODelegation -Role gives one to users or groups on containers; Get-PSGPORoleAssignment says who holds which role where.

Then the roles OADUC, now part of HGPM, left in the domain (Source: OADUC), those whose name no role of HGPM has: they are read in its configuration, and copied in the one of HGPM with the first change of a role or of a DHCP server.

## Paramètres

### -Name

Only these roles, by their name (wildcards).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 1 | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODelegationRole | Format-Table Name, Source, Tasks, Description
```

## Sorties

- `GPOToolsDelegationRole`

## Voir aussi

- [New-PSGPODelegationRole](new-psgpodelegationrole.md)
- [Toutes les commandes](../commands.md)
