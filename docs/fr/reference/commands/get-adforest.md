# Get-ADForest

Gets the forest, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADForest -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADForest [-Current <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADForest [-Identity] <Object> [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the forest: its domains, its sites, its global catalogs, its functional level, its schema and domain naming masters, its suffixes. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

ForestMode is a text with the name Microsoft gives it (Windows2016Forest). CrossForestReferences is always empty.

## Paramètres

### -Current

LocalComputer or LoggedOnUser: the forest of the computer or of the user. HGPM reads the one it finds for this computer, or the one of -Server, for both.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Identity

The forest: the DNS name of its root domain.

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

## Exemples

### Exemple 1

```powershell
(Get-ADForest).UPNSuffixes
```

The suffixes of the user logon names added to the forest.

### Exemple 2

```powershell
Get-ADForest -Server dc1.example.com | Select-Object Name, ForestMode, GlobalCatalogs
```

Reads the forest from a domain controller.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADForest`

## Voir aussi

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Get-ADDomain](get-addomain.md)
- [Toutes les commandes](../commands.md)
