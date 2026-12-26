# Get-ADReplicationSite

Gets sites, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADReplicationSite -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADReplicationSite [[-Identity] <Object>] [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationSite -Filter <string> [-Properties <string[]>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Finds the sites of the forest -Filter describes, or the one -Identity names. Without either, the site of this computer: the one of the smallest subnet that has one of its addresses, else the site of the domain controller that answers. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The objects returned have the properties and the type names of Microsoft's (default properties, those of -Properties, * for all of them), but they are not instances of its classes.

An object that is not there is an error a script catches with try and catch (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's module; -ErrorAction SilentlyContinue gives nothing.

The options of the site, its schedule and its generator are read from its NTDS Site Settings. ReplicationSchedule is an ActiveDirectorySchedule on Windows; elsewhere there is none, and it is the schedule of HGPM (Hours, GetHour, SetHour). Both are in UTC, as the directory keeps them, and both can be given back to the commands.

## Paramètres

### -Identity

The site: a distinguished name, a GUID or a name, or an object another command returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Non | 1 | Aucune | Oui |

### -Filter

What to find, in the filter language of the ActiveDirectory module: 'Name -like "FR-*"', 'UniversalGroupCachingEnabled -eq $true'. * finds all of them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -Properties

Properties to read besides the default ones: names of the ActiveDirectory module (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of them.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | Nommé | Aucune | Non |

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
Get-ADReplicationSite
```

The site of this computer.

### Exemple 2

```powershell
Get-ADReplicationSite -Filter 'WindowsServer2003KCCSiteLinkBridgingEnabled -eq $true' -Properties *
```

The sites with an option, with all their properties.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationSite`

## Voir aussi

- [Get-PSGPOReplicationSite](get-psgporeplicationsite.md)
- [Set-ADReplicationSite](set-adreplicationsite.md)
- [Toutes les commandes](../commands.md)
