# Remove-ADComputer

Deletes a computer account, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADComputer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADComputer [-Identity] <Object> [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a computer account of the domain. A computer that holds other objects (a printer, a BitLocker recovery key) is refused, as with Microsoft's module: Remove-ADObject -Recursive deletes them with it. It asks for a confirmation; a script passes -Confirm:$false. An object protected from accidental deletion is refused: clear its protection first. The deletion is written to the audit log of HGPM.

## Paramètres

### -Identity

The computer: a distinguished name, a GUID, a SID or an account name (with or without its $), or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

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
Remove-ADComputer -Identity PC01 -Confirm:$false
```

Deletes a computer account without asking.

### Exemple 2

```powershell
Get-ADComputer PC01 | Remove-ADObject -Recursive
```

Deletes a computer and the objects it holds.

## Voir aussi

- [Remove-PSGPOObject](remove-psgpoobject.md)
- [Get-ADComputer](get-adcomputer.md)
- [Toutes les commandes](../commands.md)
