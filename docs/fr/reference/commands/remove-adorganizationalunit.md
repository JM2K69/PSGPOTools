# Remove-ADOrganizationalUnit

Deletes an organizational unit, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADOrganizationalUnit -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADOrganizationalUnit [-Identity] <Object> [-Recursive] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes an organizational unit; with what it holds only when -Recursive is given. It asks for a confirmation; a script passes -Confirm:$false. An object protected from accidental deletion is refused: clear its protection first. The deletion is written to the audit log of HGPM.

## Paramètres

### -Identity

The organizational unit: a distinguished name or a GUID, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Recursive

Deletes what the organizational unit holds too, the protected objects in it included. Without it, one that is not empty is refused.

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
Set-ADOrganizationalUnit 'OU=Test,DC=example,DC=com' -ProtectedFromAccidentalDeletion $false; Remove-ADOrganizationalUnit 'OU=Test,DC=example,DC=com'
```

Clears the protection of an organizational unit, then deletes it.

### Exemple 2

```powershell
Remove-ADOrganizationalUnit -Identity 'OU=Test,DC=example,DC=com' -Recursive -Confirm:$false
```

Deletes an organizational unit and all it holds, without asking.

## Voir aussi

- [Remove-PSGPOObject](remove-psgpoobject.md)
- [Set-ADOrganizationalUnit](set-adorganizationalunit.md)
- [Toutes les commandes](../commands.md)
