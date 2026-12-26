# Disable-ADAccount

Disables an account, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Disable-ADAccount -Full` la donne (en anglais)._

## Syntaxe

```powershell
Disable-ADAccount [-Identity] <Object> [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Disables a user, a computer or a service account. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of a computer ends with $), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Disable-ADAccount -Identity jdoe
```

Disables a user.

### Exemple 2

```powershell
Search-ADAccount -AccountInactive -TimeSpan 180.00:00:00 -UsersOnly | Disable-ADAccount -WhatIf
```

Says which users that no longer log on would be disabled.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADAccount`

## Voir aussi

- [Disable-PSGPOAccount](disable-psgpoaccount.md)
- [Enable-ADAccount](enable-adaccount.md)
- [Toutes les commandes](../commands.md)
