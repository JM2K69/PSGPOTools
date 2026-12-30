# Convert-PSGPODnsZone

Takes a primary DNS zone out of Active Directory to a file of the DNS server, or puts it in Active Directory, as Store the zone in Active Directory of the DNS Manager does.

_L'aide de la commande, telle que `Get-Help Convert-PSGPODnsZone -Full` la donne (en anglais)._

## Syntaxe

```powershell
Convert-PSGPODnsZone [-Zone] <Object> [-ZoneFile <string>] [-Partition <string>] [-Force] [-PassThru] [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Convert-PSGPODnsZone [-Zone] <Object> -Directory <GPOToolsDirectory> [-ZoneFile <string>] [-Partition <string>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

A primary zone of a DNS server of Windows is stored in Active Directory, and every DNS server of its partition has it, or in a file of one DNS server. The DNS server converts it with its records: HGPM asks it with ConvertTo-DnsServerPrimaryZone from Windows (the DnsServer module must be there), and with the same operation of its RPC from Linux (python3-samba).

-ZoneFile takes the zone out of Active Directory: only the domain controller asked (-Server) has it then, the others no longer answer it, and the secure dynamic updates and the permissions of its records are lost. The DNS server would let anybody change the names of a zone that had secure updates only: HGPM turns its dynamic updates off. -Partition puts the zone in Active Directory: choose its secure updates again then (Set-PSGPODnsZone -DynamicUpdate Secure).

Only the DNS server of Windows does this. The one of Samba keeps every primary zone in Active Directory: the command says so and changes nothing.

The zone of the domain and _msdcs of the forest are what the domain needs to work: they are taken out of Active Directory only with -Force. The run is asked first to the add-ons, then written to the audit log (ConvertDnsZone). -WhatIf says what would be converted; -Confirm is asked by default.

## Paramètres

### -Zone

The zone: its name, or a zone of Get-PSGPODnsZone (with -FileBacked, one that is in a file), piped.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -ZoneFile

Takes the zone out of Active Directory, to this file: a name without a folder, such as apps.contoso.com.dns. The DNS server keeps it in %SystemRoot%\System32\dns.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Partition

Puts the zone in Active Directory, in this partition: Domain (DomainDnsZones), Forest (ForestDnsZones) or Legacy (CN=MicrosoftDNS,CN=System of the domain).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Force

The zone of the domain or _msdcs of the forest taken out of Active Directory all the same.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PassThru

Returns the zone as it is after.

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
Convert-PSGPODnsZone -Zone apps.corp.contoso.com -ZoneFile apps.corp.contoso.com.dns -Server dc1.corp.contoso.com
```

### Exemple 2

```powershell
Get-PSGPODnsZone -FileBacked -Server dc1.corp.contoso.com | Convert-PSGPODnsZone -Partition Domain -Server dc1.corp.contoso.com -PassThru
```

## Sorties

- `GPOToolsDnsZone, with -PassThru`

## Voir aussi

- [Move-PSGPODnsZone](move-psgpodnszone.md)
- [Get-PSGPODnsZone](get-psgpodnszone.md)
- [Toutes les commandes](../commands.md)
