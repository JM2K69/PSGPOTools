# Get-ADReplicationUpToDatenessVectorTable

Gets how far a domain controller has the changes of the others, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADReplicationUpToDatenessVectorTable -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADReplicationUpToDatenessVectorTable [-Target] <Object[]> [[-Partition] <string[]>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADReplicationUpToDatenessVectorTable [[-Target] <Object[]>] [-Scope] <string> [[-Partition] <string[]>] [-Filter <string>] [-EnumerationServer <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets, for each naming context of a domain controller, the highest update number (USN) it has of each other domain controller, and when it last had news of it. Each domain controller has its own state, and is asked over LDAP; one that does not answer is an error of its own, and the others are returned. It takes the rights of an administrator. HGPM reads it from the attribute replUpToDateVector of the head of the naming context. The domain controllers that no longer exist stay in it: their Partner is empty.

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
Get-ADReplicationUpToDatenessVectorTable -Target DC1
```

How far a domain controller has the changes of the others.

### Exemple 2

```powershell
Get-ADReplicationUpToDatenessVectorTable -Scope Domain -Partition Configuration | Sort-Object Partner, Server
```

The same for each domain controller of the domain.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADReplicationUpToDatenessVectorTable`

## Voir aussi

- [Get-PSGPOReplicationServer](get-psgporeplicationserver.md)
- [Get-ADReplicationPartnerMetadata](get-adreplicationpartnermetadata.md)
- [Toutes les commandes](../commands.md)
