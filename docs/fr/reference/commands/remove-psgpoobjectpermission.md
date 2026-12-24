# Remove-PSGPOObjectPermission

Removes entries set on objects of the directory: the entries Get-PSGPOObjectPermission gives, or those of an account.

_L'aide de la commande, telle que `Get-Help Remove-PSGPOObjectPermission -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPOObjectPermission [-Identity] <string> -Principal <string> [-Rights <string[]>] [-Type <string>] [-ObjectType <string>] [-AppliesTo <string>] [-InheritedObjectType <string>] [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPOObjectPermission -InputObject <GPOToolsPermission> [-Directory <GPOToolsDirectory>] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Remove of Advanced Security Settings of Active Directory Users and Computers: the entries piped from Get-PSGPOObjectPermission, or those of an account set on the object (with -Rights, -Type, -ObjectType, -AppliesTo and -InheritedObjectType, only those that match). An inherited entry is not removed here: remove it from the container it comes from, or disable the inheritance (Disable-PSGPOObjectInheritance). The entry that protects an object from accidental deletion removed, it is no longer protected.

Each change is asked first to the add-ons (BeforeChange), then written to the audit log (RemovePermission), the entry in SDDL. -WhatIf says what would be removed.

## Paramètres

### -InputObject

The entries to remove, as Get-PSGPOObjectPermission gives them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsPermission` | Oui | Nommé | Aucune | Oui |

### -Identity

The objects or containers: their distinguished name, account name or name.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

### -Principal

The account whose entries are removed: its name, account name, DOMAIN\name, a well-known name or a SID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Rights

Only the entries of these rights (all of them, as Add-PSGPOObjectPermission names them).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Type

Only the entries of this type: Allow or Deny.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -ObjectType

Only the entries for this class, attribute, property set, extended right or validated write.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -AppliesTo

Only the entries that apply to it: This, ThisAndDescendants, Descendants, Children, ThisAndChildren.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -InheritedObjectType

Only the entries for the descendants of this class.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Non | Nommé | Aucune | Non |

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
Get-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Explicit |
    Remove-PSGPOObjectPermission -WhatIf
```

### Exemple 2

```powershell
Remove-PSGPOObjectPermission -Identity 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -ObjectType computer
```

## Voir aussi

- [Add-PSGPOObjectPermission](add-psgpoobjectpermission.md)
- [Get-PSGPOObjectPermission](get-psgpoobjectpermission.md)
- [Toutes les commandes](../commands.md)
