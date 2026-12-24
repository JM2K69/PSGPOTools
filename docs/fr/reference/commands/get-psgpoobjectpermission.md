# Get-PSGPOObjectPermission

The permission entries of objects of the directory, in words: who may do what on them.

_L'aide de la commande, telle que `Get-Help Get-PSGPOObjectPermission -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPOObjectPermission [-Identity] <string> [-Principal <string[]>] [-Explicit] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [<CommonParameters>]
Get-PSGPOObjectPermission [-Identity] <string> -Directory <GPOToolsDirectory> [-Principal <string[]>] [-Explicit] [<CommonParameters>]
```

## Description

The entries of the DACL of each object, as Get-PSGPOObjectSecurity gives them in its Permissions: the account, Allow or Deny, the access in words, what it applies to, and for an inherited entry the container it comes from. -Principal keeps those of an account, -Explicit those set on the object itself (not inherited).

## Paramètres

### -Identity

The objects or containers: their distinguished name, account name or name; the objects of Get-PSGPOObject and Find-PSGPOObject, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Oui |

### -Principal

Only the entries of these accounts: their name as the entries give it (CORP\Helpdesk, with wildcards), their account name (Helpdesk) or their SID.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

### -Explicit

Only the entries set on the object itself, not those it inherits.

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

## Exemples

### Exemple 1

```powershell
Get-PSGPOObjectPermission -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' -Explicit
```

### Exemple 2

```powershell
Get-PSGPOObject -Container 'OU=Sites,DC=corp,DC=contoso,DC=com' -Type OrganizationalUnit |
    Get-PSGPOObjectPermission -Principal 'GG-Helpdesk' | Format-Table Access, AppliesTo
```

## Sorties

- `GPOToolsPermission`

## Voir aussi

- [Get-PSGPOObjectSecurity](get-psgpoobjectsecurity.md)
- [Toutes les commandes](../commands.md)
