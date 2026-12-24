# Remove-PSGPODnsZone

Deletes a DNS zone integrated in Active Directory with its records, as the DNS Manager does.

_L'aide de la commande, telle que `Get-Help Remove-PSGPODnsZone -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-PSGPODnsZone [-Zone] <Object> [-Force] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-PSGPODnsZone [-Zone] <Object> -Directory <GPOToolsDirectory> [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The dnsZone object of the zone is deleted over LDAP with its nodes (a tree delete), for Windows and Samba AD domains alike. The zone of the domain and _msdcs of the forest are what the domain needs to work: they are deleted only with -Force.

The DNS servers of the domain controllers stop serving the zone once they read the directory again. The deletion is asked first to the add-ons, then written to the audit log (RemoveDnsZone). -WhatIf says what would be deleted; -Confirm is asked by default.

## Paramètres

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone, piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Force

The zone of the domain or _msdcs of the forest deleted all the same.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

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
Remove-PSGPODnsZone -Zone apps.corp.contoso.com -Confirm:$false
```

## Voir aussi

- [New-PSGPODnsZone](new-psgpodnszone.md)
- [Toutes les commandes](../commands.md)
