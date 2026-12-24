# Get-PSGPODelegationTask

The tasks the control of a container can be delegated for.

_L'aide de la commande, telle que `Get-Help Get-PSGPODelegationTask -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODelegationTask [[-Target] <string>] [<CommonParameters>]
```

## Description

The common tasks of the Delegation of Control Wizard of Active Directory Users and Computers (Create, delete, and manage user accounts, Reset user passwords and force password change at next logon, Read all user information, Create, delete and manage groups, Modify the membership of a group, Manage Group Policy links, Generate Resultant Set of Policy, and those of inetOrgPerson), with Unlock user accounts and Create, delete, and manage computer accounts, and the tasks of LAPS: Read the LAPS passwords of the computers, Expire the LAPS passwords of the computers, Let the computers write their own LAPS password (for SELF, as Set-LapsADComputerSelfPermission). And the tasks of the DNS, each delegated where it acts (Target): on a zone (DnsZone), Create, delete, and manage the records of the DNS zone and Manage the DNS zone: its properties and its records; on the container of the zones of a partition, CN=MicrosoftDNS (DnsServer), Create, delete, and manage DNS zones. Their Name is what Grant-PSGPODelegation and Revoke-PSGPODelegation take; their Text is in the language of the interface.

## Paramètres

### -Target

The tasks delegated there only: Directory (an organizational unit, a container, the domain), DnsZone, DnsServer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-PSGPODelegationTask | Format-Table Name, Text, IsLaps, Target
```

### Exemple 2

```powershell
Get-PSGPODelegationTask -Target DnsZone
```

## Sorties

- `GPOToolsDelegationTask`

## Voir aussi

- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [Toutes les commandes](../commands.md)
