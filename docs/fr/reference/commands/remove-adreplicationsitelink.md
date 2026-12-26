# Remove-ADReplicationSiteLink

Deletes a site link, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Remove-ADReplicationSiteLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-ADReplicationSiteLink [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Deletes a site link, and takes it out of its bridges. It asks for a confirmation; a script passes -Confirm:$false. The changes are written in order, and undone when one is refused. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The site link: a distinguished name, a GUID or a name, or an object another command returned.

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
Remove-ADReplicationSiteLink -Identity Paris-Lyon
```

Deletes a site link, after a confirmation.

### Exemple 2

```powershell
Get-ADReplicationSiteLink -Filter 'SitesIncluded -eq "Lyon"' | Remove-ADReplicationSiteLink -Confirm:$false
```

Deletes the site links of a site without asking.

## Voir aussi

- [Remove-PSGPOReplicationSiteLink](remove-psgporeplicationsitelink.md)
- [Get-ADReplicationSiteLink](get-adreplicationsitelink.md)
- [Toutes les commandes](../commands.md)
