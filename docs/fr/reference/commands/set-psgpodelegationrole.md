# Set-PSGPODelegationRole

Changes a role of the delegation of control of the domain: its name, its description, its tasks, its permissions.

_L'aide de la commande, telle que `Get-Help Set-PSGPODelegationRole -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPODelegationRole [-Name] <string> [-NewName <string>] [-Description <string>] [-Task <string[]>] [-Permission <hashtable[]>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPODelegationRole [-Name] <string> -Directory <GPOToolsDirectory> [-NewName <string>] [-Description <string>] [-Task <string[]>] [-Permission <hashtable[]>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The role is changed in the configuration of the domain (Delegation.Roles), only what is given: -Task and -Permission replace those it has. The containers it was granted on keep their entries: Get-PSGPORoleAssignment says where it is now partial, Grant-PSGPODelegation -Role gives it again as it is.

Only the administrators of the domain write its configuration; its other settings are kept. A role OADUC left in the domain is changed the same way: the first change copies its roles and its DHCP servers in the configuration of HGPM. -WhatIf says what would be written.

## Paramètres

### -Name

The role, by its name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -NewName

Its new name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Description

What the role is for.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Task

Its tasks, as Get-PSGPODelegationTask names them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Permission

Its own permissions, as New-PSGPODelegationRole takes them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable[]` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the role once written.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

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
Set-PSGPODelegationRole -Name 'Helpdesk' -Task ResetUserPasswords, UnlockUsers, ReadLapsPasswords, ExpireLapsPasswords
```

## Sorties

- `GPOToolsDelegationRole`

## Voir aussi

- [Get-PSGPODelegationRole](get-psgpodelegationrole.md)
- [Toutes les commandes](../commands.md)
