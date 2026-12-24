# Disable-PSGPOObjectInheritance

Stops objects of the directory from inheriting the permissions of their container.

_L'aide de la commande, telle que `Get-Help Disable-PSGPOObjectInheritance -Full` la donne (en anglais)._

## Syntaxe

```powershell
Disable-PSGPOObjectInheritance [-Identity] <string> [-KeepInherited] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Disable-PSGPOObjectInheritance [-Identity] <string> -Directory <GPOToolsDirectory> [-KeepInherited] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Disable inheritance of Advanced Security Settings of Active Directory Users and Computers: the entries of the containers above no longer apply to the object. With -KeepInherited, those it inherits now become its own ("Convert inherited permissions into explicit permissions on this object"); without it, they are removed ("Remove all inherited permissions from this object"): only the entries set on it are left. An object whose inheritance is already disabled is left as it is.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (SetInheritance). -WhatIf says what would be changed.

## Paramètres

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -KeepInherited

The entries it inherits now become its own.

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
Disable-PSGPOObjectInheritance -Identity 'OU=Tier 1,DC=corp,DC=contoso,DC=com' -KeepInherited -WhatIf
```

## Voir aussi

- [Enable-PSGPOObjectInheritance](enable-psgpoobjectinheritance.md)
- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [Toutes les commandes](../commands.md)
