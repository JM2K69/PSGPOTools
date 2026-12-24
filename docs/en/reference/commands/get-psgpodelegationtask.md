# Get-PSGPODelegationTask

The tasks the control of a container can be delegated for.

_The help of the command, as `Get-Help Get-PSGPODelegationTask -Full` gives it._

## Syntax

```powershell
Get-PSGPODelegationTask [[-Target] <string>] [<CommonParameters>]
```

## Description

The common tasks of the Delegation of Control Wizard of Active Directory Users and Computers (Create, delete, and manage user accounts, Reset user passwords and force password change at next logon, Read all user information, Create, delete and manage groups, Modify the membership of a group, Manage Group Policy links, Generate Resultant Set of Policy, and those of inetOrgPerson), with Unlock user accounts and Create, delete, and manage computer accounts, and the tasks of LAPS: Read the LAPS passwords of the computers, Expire the LAPS passwords of the computers, Let the computers write their own LAPS password (for SELF, as Set-LapsADComputerSelfPermission). And the tasks of the DNS, each delegated where it acts (Target): on a zone (DnsZone), Create, delete, and manage the records of the DNS zone and Manage the DNS zone: its properties and its records; on the container of the zones of a partition, CN=MicrosoftDNS (DnsServer), Create, delete, and manage DNS zones. Their Name is what Grant-PSGPODelegation and Revoke-PSGPODelegation take; their Text is in the language of the interface.

## Parameters

### -Target

The tasks delegated there only: Directory (an organizational unit, a container, the domain), DnsZone, DnsServer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | No |

## Examples

### Example 1

```powershell
Get-PSGPODelegationTask | Format-Table Name, Text, IsLaps, Target
```

### Example 2

```powershell
Get-PSGPODelegationTask -Target DnsZone
```

## Outputs

- `GPOToolsDelegationTask`

## Related

- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [All the commands](../commands.md)
