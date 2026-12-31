# Repair-PSGPODnsPartition

Sets the domain of reference of the DNS partitions of the domain, which Samba leaves out when it makes a domain.

_L'aide de la commande, telle que `Get-Help Repair-PSGPODnsPartition -Full` la donne (en anglais)._

## Syntaxe

```powershell
Repair-PSGPODnsPartition [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-WhatIf] [-Confirm] [<CommonParameters>]
Repair-PSGPODnsPartition -Directory <GPOToolsDirectory> [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The partitions DomainDnsZones and ForestDnsZones have a setting that says to what domain the permissions of their objects refer: msDS-SDReferenceDomain, on their crossRef object, in the configuration of the forest. Samba does not write it when it makes a domain, and does without it. A domain controller of Windows added later does not: its DNS server refuses new names in the zones of these partitions, and to move or convert a zone there. dcdiag /test:CheckSDRefDom reports it.

This command writes the setting where it is missing: the domain for DomainDnsZones, the root domain of the forest for ForestDnsZones. A setting that is there is never changed, whatever its value, and neither the zones nor their records are touched. The records refused before are not created: add them again, or let the computers register them.

It is needed once for the domain, with an enterprise administrator. A domain that has only domain controllers of Samba works without it. Start-HMAD recommends the command when the setting is missing and the account may write it.

The setting is written on the domain naming master of the forest, whatever domain controller the domain is read from: the others of Windows do not change it. They have it once they replicated the configuration of the forest (Sync-PSGPOReplication does it at once); a warning says so when it is the case of the one the domain is read from. Each change is asked first to the add-ons, then written to the audit log (RepairDnsPartition). -WhatIf says what is missing and writes nothing; -Confirm is asked by default.

## Paramètres

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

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
Repair-PSGPODnsPartition -WhatIf
```

Says whether the setting is there, for each partition, and changes nothing.

### Exemple 2

```powershell
Repair-PSGPODnsPartition
```

### Exemple 3

```powershell
Repair-PSGPODnsPartition -Confirm:$false; Sync-PSGPOReplication
```

Sets it without a question, then has the domain controllers replicate it.

## Sorties

- `An object for each partition: Partition (Domain, Forest), Name, ReferenceDomain, and Status:
Correct (it was there already), Repaired (written now), Missing (not written).`

## Voir aussi

- [Move-PSGPODnsZone](move-psgpodnszone.md)
- [Convert-PSGPODnsZone](convert-psgpodnszone.md)
- [Sync-PSGPOReplication](sync-psgporeplication.md)
- [Toutes les commandes](../commands.md)
