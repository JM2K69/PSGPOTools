# Remove-ADReplicationSubnet

Deletes a subnet, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADReplicationSubnet -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADReplicationSubnet [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a subnet: the computers in it no longer have a site by it. It asks for a confirmation; a script passes -Confirm:$false. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The subnet: its name (10.1.0.0/16), a distinguished name or a GUID, or an object another command returned.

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
Remove-ADReplicationSubnet -Identity 10.1.0.0/16
```

Deletes a subnet, after a confirmation.

### Exemple 2

```powershell
Get-ADReplicationSubnet -Filter 'Site -eq "Lyon"' | Remove-ADReplicationSubnet -Confirm:$false
```

Deletes the subnets of a site without asking.

## Voir aussi

- [Remove-PSGPOReplicationSubnet](remove-psgporeplicationsubnet.md)
- [Get-ADReplicationSubnet](get-adreplicationsubnet.md)
- [Toutes les commandes](../commands.md)
