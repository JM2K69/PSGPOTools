# Move-ADDirectoryServer

Moves a domain controller to another site, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Move-ADDirectoryServer -Full` la donne (en anglais)._

## Syntaxe

```powershell
Move-ADDirectoryServer [-Identity] <Object> [-Site] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Moves the server object of a domain controller, with its NTDS Settings and its connections, to another site. The computer account stays where it is. A server that is in the site already is left. The KCC then makes the connections again. The change is written to the audit log of HGPM.

## Paramètres

### -Identity

The domain controller: its name, its DNS name, the distinguished name or the GUID of its server object, of its NTDS Settings or of its computer, or what Get-ADDomainController returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Site

Site to move it to: a name, a distinguished name, a GUID or an object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 2 | Aucune | Non |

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
Move-ADDirectoryServer -Identity DC2 -Site Lyon
```

Moves a domain controller to another site.

### Exemple 2

```powershell
Get-ADDomainController -Filter 'Site -eq "Lyon"' | Move-ADDirectoryServer -Site Paris -WhatIf
```

Says which domain controllers would be moved.

## Voir aussi

- [Move-PSGPOReplicationServer](move-psgporeplicationserver.md)
- [Get-ADDomainController](get-addomaincontroller.md)
- [Toutes les commandes](../commands.md)
