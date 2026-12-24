# Add-PSGPOObjectPermission

Adds an entry to the permissions of objects of the directory: an account allowed or denied rights on them.

_L'aide de la commande, telle que `Get-Help Add-PSGPOObjectPermission -Full` la donne (en anglais)._

## Syntaxe

```powershell
Add-PSGPOObjectPermission [-Identity] <string> -Principal <string> -Rights <string[]> [-Type <string>] [-ObjectType <string>] [-AppliesTo <string>] [-InheritedObjectType <string>] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Add-PSGPOObjectPermission [-Identity] <string> -Principal <string> -Rights <string[]> -Directory <GPOToolsDirectory> [-Type <string>] [-ObjectType <string>] [-AppliesTo <string>] [-InheritedObjectType <string>] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Add of Advanced Security Settings of Active Directory Users and Computers: an entry set on the object (not inherited) that allows or denies rights to an account, for a class, an attribute, a property set, an extended right or a validated write when -ObjectType names one, on the object, its descendants or those of a class (-AppliesTo, -InheritedObjectType). The denied entries come first, as Windows orders them; an entry the object already has is left. The domain controller computes again the entries its descendants inherit.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (AddPermission), the entry in SDDL. -WhatIf says what would be added.

## Paramètres

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Principal

The account: its name, account name, DOMAIN\name, a well-known name (Everyone, NT AUTHORITY\SELF, BUILTIN\Administrators, Domain Admins in English or in French) or a SID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Rights

The rights: GenericAll (Full control), GenericRead (Read), GenericWrite (Write), CreateChild, DeleteChild, ListChildren, Self (validated writes), ReadProperty, WriteProperty, DeleteTree, ListObject, ControlAccess (extended rights), Delete, ReadControl (Read permissions), WriteDacl (Modify permissions), WriteOwner (Modify owner).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Oui | Nommé | Aucune | Non |

### -Type

Allow, the default, or Deny.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `Allow` | Non |

### -ObjectType

What the rights are for: a class for CreateChild and DeleteChild (user, computer...), an attribute or a property set for ReadProperty and WriteProperty (pwdLastSet, Personal Information...), an extended right for ControlAccess (Reset Password...), a validated write for Self; its name or GUID. Every one of them without it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -AppliesTo

This (this object only, the default), ThisAndDescendants, Descendants, Children (its child objects only) or ThisAndChildren.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `This` | Non |

### -InheritedObjectType

The class of the descendants it applies to (user, group, computer...): its name or GUID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -PassThru

Gives the entry added, in words.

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
# The helpdesk resets the passwords of the users of an OU
Add-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
    -Rights ControlAccess -ObjectType 'Reset Password' -AppliesTo Descendants -InheritedObjectType user
```

### Exemple 2

```powershell
Add-PSGPOObjectPermission -Identity 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
    -Rights CreateChild, DeleteChild -ObjectType computer -AppliesTo ThisAndDescendants -WhatIf
```

## Sorties

- `GPOToolsPermission`

## Voir aussi

- [Remove-PSGPOObjectPermission](remove-psgpoobjectpermission.md)
- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [Toutes les commandes](../commands.md)
