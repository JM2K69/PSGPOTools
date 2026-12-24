# Revoke-PSGPODelegation

Takes back the control of containers delegated to users or groups for some tasks.

_L'aide de la commande, telle que `Get-Help Revoke-PSGPODelegation -Full` la donne (en anglais)._

## Syntaxe

```powershell
Revoke-PSGPODelegation [-Identity] <string> [-Principal <string[]>] [-Task <string[]>] [-Role <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Revoke-PSGPODelegation [-Identity] <string> -Directory <GPOToolsDirectory> [-Principal <string[]>] [-Task <string[]>] [-Role <string[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The entries the tasks set on the container for each account (as Grant-PSGPODelegation and the Delegation of Control Wizard of Active Directory Users and Computers set them) are removed; the other entries of the account are left. Let the computers write their own LAPS password is for SELF, without -Principal.

Each entry removed is asked first to the add-ons, then written to the audit log (RemovePermission). -WhatIf says what would be taken back.

## Paramètres

### -Identity

The containers: an organizational unit, a container or the domain, by its distinguished name or name; the objects of Get-PSGPOObject, piped; or a zone of the DNS, or CN=MicrosoftDNS of a partition, by its distinguished name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Principal

The users or groups: their name, account name, DOMAIN\name, a well-known name or a SID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Task

The tasks, as Get-PSGPODelegationTask names them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | `@()` | Non |

### -Role

The roles of the configuration of the domain, by their name (Get-PSGPODelegationRole): their tasks and their own permissions.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | `@()` | Non |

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
Revoke-PSGPODelegation -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Task UnlockUsers -WhatIf
```

## Voir aussi

- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [Get-PSGPODelegation](get-psgpodelegation.md)
- [Toutes les commandes](../commands.md)
