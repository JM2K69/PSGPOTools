# Set-PSGPOObjectOwner

Gives objects of the directory another owner.

_L'aide de la commande, telle que `Get-Help Set-PSGPOObjectOwner -Full` la donne (en anglais)._

## Syntaxe

```powershell
Set-PSGPOObjectOwner [-Identity] <string> -Owner <string> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-PSGPOObjectOwner [-Identity] <string> -Owner <string> -Directory <GPOToolsDirectory> [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

As Owner Change of Advanced Security Settings of Active Directory Users and Computers: the owner of the object, the account that may always change its permissions. The domain controller decides which owners the account may give: itself or a group it is a member of, any account for an administrator of the domain.

The change is asked first to the add-ons (BeforeChange), then written to the audit log (SetOwner), the owner before and after. -WhatIf says what would be changed.

## Paramètres

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Owner

The new owner: its name, account name, DOMAIN\name, a well-known name (Domain Admins, BUILTIN\Administrators, in English or in French) or a SID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -PassThru

Gives the permissions of the object once changed (Get-PSGPOObjectSecurity).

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
Set-PSGPOObjectOwner -Identity 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Owner 'Domain Admins'
```

## Sorties

- `GPOToolsObjectSecurity`

## Voir aussi

- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [Toutes les commandes](../commands.md)
