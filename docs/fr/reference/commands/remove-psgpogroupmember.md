# Remove-PSGPOGroupMember

Removes users, groups, computers or contacts from a group, as Remove of the page Members of Active Directory Users and Computers.

_L'aide de la commande, telle que `Get-Help Remove-PSGPOGroupMember -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPOGroupMember [-Identity] <string> [-Members] <string[]> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOGroupMember [-Identity] <string> [-Members] <string[]> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Removes members from a group; those no longer members are left as they are. An account is not removed from its primary group: set another primary group first. Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

It asks to confirm: -Confirm:$false not to.

## Paramètres

### -Identity

The group: distinguished name, account name (DOMAIN\name too) or name; or the groups of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Members

The members to remove: distinguished names, account names or names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Oui | 2 | Aucune | Non |

### -PassThru

Gives the members removed.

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
Remove-PSGPOGroupMember -Identity 'GL-Paris-Share-RW' -Members amartin -Confirm:$false
```

## Sorties

- `GPOToolsObject`

## Voir aussi

- [Add-PSGPOGroupMember](add-psgpogroupmember.md)
- [Toutes les commandes](../commands.md)
