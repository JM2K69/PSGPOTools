# Get-ADReplicationPartnerMetadata

Gets the partners a domain controller replicates with and how it goes, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADReplicationPartnerMetadata -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADReplicationPartnerMetadata [-Target] <Object[]> [[-Partition] <string[]>] [[-PartnerType] <string>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationPartnerMetadata [[-Target] <Object[]>] [-Scope] <string> [[-Partition] <string[]>] [[-PartnerType] <string>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets, for each naming context and each partner of a domain controller, the last attempt, the last success, the last result (0: success, else an error number of Windows) and the number of failures in a row. Each domain controller has its own state, and is asked over LDAP; one that does not answer is an error of its own, and the others are returned. It takes the rights of an administrator.

Microsoft's module asks the web services of the domain controller. HGPM reads the same data where the domain controller keeps it, in the attributes repsFrom and repsTo of the head of the naming context, as Windows and Samba write them. Partner is empty for one whose NTDS Settings is no longer in the directory; IntersiteTransport is not given (IntersiteTransportType and IntersiteTransportGuid are). Samba does not mark a writable replica in these attributes: Writable is false there.

## Paramètres

### -Filter

Which results to return, by their properties, in the filter language of the ActiveDirectory module: 'ConsecutiveReplicationFailures -gt 0'. It is applied by HGPM, not by the domain controller.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Target

Domain controllers to ask: names, DNS names, distinguished names or objects; with -Scope, sites, domains or the forest. Without a name, the ones of this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object[]` | Oui | 1 | Aucune | Oui |

### -EnumerationServer

Domain controller that finds the ones of -Target and -Scope. By default, the one HGPM finds for this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Partition

Naming contexts: Default (the domain, the default), Configuration, Schema, * for all of them, or distinguished names.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String[]` | Non | 3 | Aucune | Non |

### -PartnerType

Inbound (or 0, the default: the ones it receives from), Outbound (or 1: the ones it notifies) or Both (or 2).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 4 | Aucune | Non |

### -Scope

What -Target names: Server (or 0), Domain (or 1), Forest (or 2) or Site (or 3). Each domain controller of it is asked.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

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
Get-ADReplicationPartnerMetadata -Target DC1 -Partition * | Select-Object Partition, Partner, LastReplicationSuccess, LastReplicationResult
```

How a domain controller replicates each naming context.

### Exemple 2

```powershell
Get-ADReplicationPartnerMetadata -Scope Forest -Filter 'ConsecutiveReplicationFailures -gt 0'
```

The replications that fail in the forest.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationPartnerMetadata`

## Voir aussi

- [Get-PSGPOReplicationConnection](get-psgporeplicationconnection.md)
- [Get-ADReplicationUpToDatenessVectorTable](get-adreplicationuptodatenessvectortable.md)
- [Toutes les commandes](../commands.md)
