# Enable-PSGPOObjectInheritance

Lets objects of the directory inherit the permissions of their container again.

_L'aide de la commande, telle que `Get-Help Enable-PSGPOObjectInheritance -Full` la donne (en anglais)._

## Syntaxe

```powershell
Enable-PSGPOObjectInheritance [-Identity] <string> [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Enable-PSGPOObjectInheritance [-Identity] <string> -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Enable inheritance of Advanced Security Settings of Active Directory Users and Computers: the entries the containers above pass on apply to the object again, beside those set on it (the entries kept when the inheritance was disabled stay its own). An object that inherits already is left as it is.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (SetInheritance). -WhatIf says what would be changed.

## Paramètres

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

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
Enable-PSGPOObjectInheritance -Identity 'OU=Tier 1,DC=corp,DC=contoso,DC=com'
```

## Voir aussi

- [Disable-PSGPOObjectInheritance](disable-psgpoobjectinheritance.md)
- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [Toutes les commandes](../commands.md)
