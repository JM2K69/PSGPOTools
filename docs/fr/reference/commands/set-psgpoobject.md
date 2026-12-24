# Set-PSGPOObject

Changes an object or a container: its attributes, its protection from accidental deletion.

_L'aide de la commande, telle que `Get-Help Set-PSGPOObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPOObject [-Identity] <string> [-Replace <hashtable>] [-Add <hashtable>] [-Remove <hashtable>] [-Clear <string[]>] [-ProtectedFromAccidentalDeletion <bool>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOObject [-Identity] <string> -Directory <GPOToolsDirectory> [-Replace <hashtable>] [-Add <hashtable>] [-Remove <hashtable>] [-Clear <string[]>] [-ProtectedFromAccidentalDeletion <bool>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes its attributes, as its property pages and the Attribute Editor of Active Directory Users and Computers do, and as Set-ADObject: -Replace gives an attribute its values (an empty one clears it), -Add and -Remove add values to an attribute of several values or remove some, -Clear clears attributes. Over LDAP in one request, the domain controller checking each value; the names, the groups, the passwords and what the domain controller keeps are not changed here (Rename-PSGPOObject, Add-PSGPOGroupMember, Set-PSGPOAccountPassword).

Protects an object or a container from accidental deletion, or no longer, as "Protect object from accidental deletion" of its properties in Active Directory Users and Computers: an explicit ACE denies Everyone to delete it (and the objects of its container). Written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it (BeforeChange).

## Paramètres

### -Identity

The object: distinguished name, account name (DOMAIN\name too), user principal name or name; or the objects of Get-PSGPOObject or Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Replace

The attributes and their new values: @{ description = 'Helpdesk'; otherTelephone = '01 02', '03 04' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Add

Values added to attributes of several values: @{ otherTelephone = '05 06' }.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Remove

Values removed from attributes of several values.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Hashtable` | Non | Nommé | Aucune | Non |

### -Clear

The attributes cleared: their values removed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -ProtectedFromAccidentalDeletion

$true: protected from accidental deletion; $false: no longer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Boolean` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the object changed.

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
Set-PSGPOObject -Identity "OU=Staging,$($domain.Domain.DistinguishedName)" -ProtectedFromAccidentalDeletion $false
```

### Exemple 2

```powershell
Set-PSGPOObject -Identity amartin -Replace @{ title = 'Accountant'; department = 'Finance' } -Clear pager
```

### Exemple 3

```powershell
Get-PSGPOObject -Container 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Type User | Set-PSGPOObject -Replace @{ company = 'Contoso' } -WhatIf
```

## Sorties

- `GPOToolsObject
GPOToolsContainer`

## Voir aussi

- [Remove-PSGPOObject](remove-psgpoobject.md)
- [Toutes les commandes](../commands.md)
