# Remove-ADFineGrainedPasswordPolicy

Deletes a fine-grained password policy, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADFineGrainedPasswordPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADFineGrainedPasswordPolicy [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a password settings object (PSO): those it applied to get the next one that applies to them, or the policy of the domain. It asks for a confirmation; a script passes -Confirm:$false. A policy protected from accidental deletion is refused: clear its protection first. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The password policy: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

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
Remove-ADFineGrainedPasswordPolicy -Identity Test
```

Deletes a policy, after a confirmation.

### Exemple 2

```powershell
Get-ADFineGrainedPasswordPolicy -Filter 'Name -like "tmp-*"' | Remove-ADFineGrainedPasswordPolicy -Confirm:$false
```

Deletes several policies without asking.

## Voir aussi

- [Remove-PSGPOFineGrainedPasswordPolicy](remove-psgpofinegrainedpasswordpolicy.md)
- [Set-ADFineGrainedPasswordPolicy](set-adfinegrainedpasswordpolicy.md)
- [Toutes les commandes](../commands.md)
