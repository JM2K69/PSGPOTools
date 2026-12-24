# Get-PSGPODelegation

The tasks the control of containers is delegated for, and to whom.

_L'aide de la commande, telle que `Get-Help Get-PSGPODelegation -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODelegation [-Identity] <string> [-Principal <string[]>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPODelegation [-Identity] <string> -Directory <GPOToolsDirectory> [-Principal <string[]>] [<CommonParameters>]
```

## Description

Read from the entries set on each container (not those it inherits): for each account they are set for, each task of Get-PSGPODelegationTask whose entries are all there (State Granted), or some of them (State Partial, Missing: how many are not). A delegation made with the Delegation of Control Wizard of Active Directory Users and Computers is found as well as one made by Grant-PSGPODelegation.

## Paramètres

### -Identity

The containers: an organizational unit, a container or the domain, by its distinguished name or name; the objects of Get-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Principal

Only the delegations to these accounts: their name as the delegations give it (wildcards), their account name or their SID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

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
Get-PSGPODelegation -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
```

## Sorties

- `GPOToolsDelegation`

## Voir aussi

- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [Toutes les commandes](../commands.md)
