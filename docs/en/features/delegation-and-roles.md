# Delegation and Roles

`Show-DelegationAvalonia` (or **Delegation** in the [window of HGPM](start-hgpm.md), `Start-HGPM`) opens the console of
the **delegation of control** of the domain, its role-based access: the **roles** of the domain, who
holds them and where, the tasks delegated, and the **drift** of what was granted. For Windows and
Samba AD domains, from Windows or Linux.

```powershell
Show-DelegationAvalonia                                         # the domain of the computer
Show-DelegationAvalonia -Server dc.hardenbox.labo               # Linux: a Kerberos ticket first (kinit)
Show-DelegationAvalonia -View Assignments                       # opens on Who holds what
```

A **role** is tasks of the Delegation of Control Wizard and permissions of its own under a name
(Helpdesk: reset the passwords and unlock the users, read and write their phone numbers). It is
defined once for the domain, in its configuration (`Delegation.Roles` of
[`Configuration.psd1`](../reference/configuration.md#delegation), the same for every console), then
granted to users or groups on organizational units or containers. Granting a role sets on the
container the entries of its tasks and permissions for the account, as
[Delegate Control](users-and-computers.md#delegate-control) does for a task: nothing else marks it.
Which roles the containers give is read back from their entries: a role whose entries are all there
is **granted**; one with some of them only is **partial**.

## Roles

The view it opens on: the roles of the domain, each with its tasks and permissions in short and how
often it is granted (and how many of them are partial). The details of the selected role: its
description, its tasks, its own permissions (in words, as the [Security](users-and-computers.md#security)
page says them), and the accounts that **hold** it, on which container, granted or partial.

![Roles](../assets/screenshots/115-delegation-roles.png)

A right-click on the list opens its menu:

| Menu | For | Does |
|---|---|---|
| **New role...** | an administrator of the domain | a role defined in the window of a role |
| **Add the predefined roles** | an administrator of the domain, while some are missing | the predefined roles of HGPM the domain has not yet, named in the language of the interface |
| **Edit role...** (or a double-click) | an administrator of the domain | the role clicked changed in its window |
| **Delete role** | an administrator of the domain | the role deleted once confirmed; the containers it was granted on keep its entries |
| **Delegate this role...** | an account that may change the domain | the organizational unit or container chosen in the tree of the domain, then the window Delegation of Control with the role checked: the users or groups to give it to |

The roles are written to the configuration of the domain in SYSVOL, which only its administrators
change; the other accounts see them, and delegate them where they may change the permissions.

The roles [OADUC](../getting-started/from-oaduc.md) left in the domain are in the list, *from OADUC* below
their name: they are granted as the others. The first change of a role copies them all to the
configuration of HGPM.

![The roles of OADUC in the list](../assets/screenshots/165-delegation-roles-oaduc.png)

### The predefined roles { #predefined-roles }

A domain starts with no role. **Add the predefined roles** (or `New-PSGPODelegationRole -Predefined`)
writes those of HGPM it has not yet, by their name; once added, they are roles as the others,
changed or deleted as the domain needs:

| Role | Tasks and permissions |
|---|---|
| **Helpdesk** | reset the passwords of the users, unlock them, read their information |
| **Account managers** | create, delete and manage the user accounts, reset their passwords, unlock them |
| **Group managers** | create, delete and manage the groups, change their members |
| **Group members** | change the members of the groups |
| **Workstation technicians** | create and manage the computers, read and expire their LAPS passwords |
| **LAPS readers** | read the LAPS passwords of the computers (left out when the schema has no LAPS) |
| **Readers** | read all the information of the users and inetOrgPerson accounts |
| **Group Policy links** | manage the Group Policy links, Resultant Set of Policy (Planning and Logging) |
| **Phone book** | read and write the phone number, the mobile and the office of the users |
| **User accounts** | create, delete and manage the user accounts |
| **Groups** | create, delete and manage the groups |
| **Computers** | create, delete and manage the computer accounts |
| **Contact managers** | create, delete and manage the contacts |
| **Domain join** | join computers to the domain on accounts created beforehand: read and write all the properties of the unit and of everything below it, list them, read their permissions; reset the password of the computers |
| **BitLocker recovery** | full control of the BitLocker recovery information of the computers (left out when the schema has no `msFVE-RecoveryInformation`) |
| **LAPS expiration** | expire the LAPS passwords of the computers (left out when the schema has no LAPS) |

They are named in the language of the interface (Support, Gestion des comptes... in French). The
last seven are those of a [tiered administration](#tiered-administration).

### The roles of a tiered administration { #tiered-administration }

A tiered administration separates Tier 0 (the domain controllers and what controls them), Tier 1
(the servers) and Tier 2 (the workstations and their users). Its permissions follow **AGDLP**: the
accounts of the administrators in global groups, one for each profile of a tier (Managers,
Administrators, Operators); these global groups in domain local groups, one for each function of a
tier; the permissions given to the domain local groups only. The delegation model of
[HardenAD](https://github.com/LoicVeirman/HardenAD), by Loïc Veirman, is the source of these roles
(its `Configs/TasksSequence_HardenAD.xml`, read at commit `19291d0`): each predefined role is one of
its functions, with the entries HardenAD sets. A function gives the same entries in every tier: the
tier is the group the role is granted to and the organizational units it is granted on. Below, a
unit of Tier 1 or Tier 2 is that of `Harden_T12` and of `Harden_TL` (the legacy resources), unless
said otherwise.

| Role | HardenAD group of the function (`Tx`: `T1`, `T2`) | Units of HardenAD it is granted on |
|---|---|---|
| **User accounts** | `L-S-Tx-DELEG_User - Create and Delete` | Tier 1: `Services`; Tier 2: `Users`; both: `Provisioning\Users` |
| **User accounts** | `L-S-Tx-DELEG_User - Create and Delete (administration)` | `_Administration\UsersTx` and `UsersTxL` |
| **Groups** | `L-S-T1-DELEG_Group - Create and Delete` | Tier 1: `Groups` |
| **Groups** | `L-S-Tx-DELEG_Group - Create and Delete (administration)` | `_Administration\GroupsTx` and `GroupsTxL` |
| **Group members** | `L-S-T2-DELEG_Group - Manage Membership` | Tier 2: `Groups` |
| **Computers** | `L-S-Tx-DELEG_Computer - Create and Delete` | Tier 1: `Servers`; Tier 2: `Workstations`; both: `Provisioning\Computers` |
| **Contact managers** | `L-S-T2-DELEG_Contact - Create and Delete` | Tier 2: `Contacts` (of `Harden_T12` only) |
| **BitLocker recovery** | `L-S-Tx-DELEG_Group - Manage BitlockerKey` | Tier 1: `Servers`; Tier 2: `Workstations` (of `Harden_T12` only) |
| **Domain join** | `L-S-T0-DELEG_Computer - Join Domain`, `L-S-Tx-...` | Tier 0: `Servers` and `Workstations` of `Harden_T0`; Tier 1: `Servers`, Tier 2: `Workstations` (of `Harden_T12` only); both: `Provisioning\Computers` |
| **LAPS readers** | `L-S-Tx-DELEG_LAPS_PwdRead` | Tier 1: `Servers`; Tier 2: `Workstations` |
| **LAPS expiration** | `L-S-Tx-DELEG_LAPS_PwdReset` | the same |

The profiles of each tier hold the roles through the domain local groups their global group is a
member of:

| Profile (global group) | Roles |
|---|---|
| **Tier 0 Managers** (`G-S-T0_Managers`) | none: members of Enterprise Admins (and Protected Users), they control the whole forest |
| **Tier 0 Operators** (`G-S-T0_Operators`) | Domain join on the servers and workstations of Tier 0; local administrators of the servers of Tier 0, by Group Policy |
| **Tier 1 and Tier 2 Operators** | Domain join, LAPS readers, LAPS expiration on the servers (Tier 1) or the workstations (Tier 2); local administrators of them, by Group Policy |
| **Tier 1 Administrators** | User accounts (the service accounts), Groups, Computers (the servers), BitLocker recovery |
| **Tier 2 Administrators** | User accounts, Group members, Computers (the workstations), Contact managers, BitLocker recovery |
| **Tier 1 and Tier 2 Managers** | the roles of the Administrators of their tier, and User accounts and Groups on the units of their tier in `_Administration` |
| **Tier 1 and Tier 2 Legacy Operators** | none: local administrators of the legacy servers or workstations, by Group Policy |

![The roles of a tiered administration](../assets/screenshots/143-delegation-tiered-roles.png)

In a domain where HardenAD was applied, with the predefined roles added, **Who holds what** shows
each of its delegation groups holding its role, granted, on the units of the table above: every
entry of these groups is one of a role.

- The Operators do not create computers: Domain join has no Create. They join a computer on the
  account an Administrator created (HardenAD sets `ms-DS-MachineAccountQuota` to 0).
- Domain join gives Read and Write all properties on the unit and on everything below it, as
  HardenAD does: grant it on units of computers only. HardenAD also writes three entries of control
  access for the validated writes DNS host name and service principal name and for the property set
  Account Restrictions: they give nothing (a validated write is given by its own right, not by
  control access) and Write all properties already gives what they name, so the role leaves them
  out. A unit HardenAD delegated shows Domain join granted.
- HardenAD delegates legacy LAPS (`ms-Mcs-AdmPwd`); the roles of LAPS of HGPM give Windows LAPS and
  legacy LAPS, those the schema has. Where the schema has Windows LAPS only, HardenAD gives its
  groups `L-S-Tx-DELEG_LAPS_PwdRead` and `L-S-Tx-DELEG_LAPS_PwdReset` no entry: grant them
  **LAPS readers** and **LAPS expiration** with HGPM.
- HGPM defines the roles; it creates neither the groups nor the units: grant each role to the
  domain local group of its tier on its units (**Delegate this role...**, or `Grant-PSGPODelegation`).

```powershell
New-PSGPODelegationRole -Predefined
$Tier12 = 'OU=Harden_T12,DC=corp,DC=contoso,DC=com'
Grant-PSGPODelegation -Identity "OU=Workstations,$Tier12" -Principal 'L-S-T2-DELEG_Computer - Join Domain' -Role 'Domain join'
Grant-PSGPODelegation -Identity "OU=Workstations,$Tier12" -Principal 'L-S-T2-DELEG_LAPS_PwdRead' -Role 'LAPS readers'
Get-PSGPORoleAssignment -SearchBase $Tier12 | Format-Table Role, Principal, State, DistinguishedName
```

## The window of a role

Its name, its description, the tasks it gives (those of the wizard of Windows, Unlock user accounts,
Create, delete, and manage computer accounts, and those of LAPS), and its own permissions: a
right-click on their list adds, edits or removes one in the window of an entry, without its account
(the account is the one the role is granted to). OK checks the role (a name, not another role's; a
task or a permission at least), then writes the roles of the domain.

![The window of a role](../assets/screenshots/117-delegation-role-editor.png)

The roles can be granted from the window **Delegation of Control** of the
[users and computers](users-and-computers.md#delegate-control) too: they are listed above the tasks,
and an administrator of the domain creates, changes and deletes them there by a right-click.

## Who holds what

Each role and each task the containers of the domain give: the container, the account, the role or
the task, and its state: **Granted**, or **Partial** and how many of its entries are missing. A task
of a role granted to the same account on the same container is said by the role. The text typed
above the list filters it by account, container, role or task. The tasks of the DNS the zones and the
containers of the zones give are listed too, their folder a path of the DNS
(`corp.contoso.com/DomainDnsZones/MicrosoftDNS/corp.contoso.com`; [DNS](dns.md#delegation)).

![Who holds what](../assets/screenshots/116-delegation-assignments.png)

On a Windows Server domain: the computers of `CN=Computers` write their own LAPS password (the task
for SELF, granted by HGPM), and the administrators of each tier manage the Group Policy links of
their organizational unit.

A partial role is the **drift** from the role: it was changed since it was granted (a task added), or
an entry was removed by hand. The entries are read, not a history: a container that delegates by the
wizard some tasks of a role, and not the others, shows the role partial too. The shields of the
[users and computers](users-and-computers.md) say these tasks instead: where a role is partial only
by tasks granted in full there (Manage Group Policy links delegated to a Tier 1 by the wizard, the
predefined role Group Policy links defined), the shield is green and names the tasks; this console
still shows the role partial, its drift.

When roles share entries, the entries of an account on a container are said by the role that explains
them best: a role within a wider role granted there (Helpdesk within Account managers) is not listed
apart; of partial roles, only the one with the most entries there, or as many but fewer missing.

A right-click on a row opens its menu, for a container whose permissions the account may change
(Modify permissions):

| Menu | Does |
|---|---|
| **Grant the missing entries again** | for a partial role or task: the entries it lacks set on the container (the others are left) |
| **Take back...** | once confirmed, the entries of the role or task for the account removed from the container |
| **Delegate Control...** | the window Delegation of Control of the container of the row (anywhere else: of a container chosen in the tree) |

For an account that is not an administrator of the domain, the rows of the containers it does not
manage are greyed, without these actions, as in the
[users and computers](users-and-computers.md#who-may-do-what). Each change is written to the domain
controller the domain is read from, asked first to the add-ons, then written to the audit log
(`AddPermission`, `RemovePermission`). **Refresh** (F5) reads the domain again, and its configuration
with it.

## Commands

| What | Commands |
|---|---|
| The roles | [`Get-PSGPODelegationRole`](../reference/commands/get-psgpodelegationrole.md), [`New-PSGPODelegationRole`](../reference/commands/new-psgpodelegationrole.md), [`Set-PSGPODelegationRole`](../reference/commands/set-psgpodelegationrole.md), [`Remove-PSGPODelegationRole`](../reference/commands/remove-psgpodelegationrole.md) |
| Grant, take back | [`Grant-PSGPODelegation -Role`](../reference/commands/grant-psgpodelegation.md), [`Revoke-PSGPODelegation -Role`](../reference/commands/revoke-psgpodelegation.md) |
| Who holds what | [`Get-PSGPORoleAssignment`](../reference/commands/get-psgporoleassignment.md) (the roles), [`Get-PSGPODelegation`](../reference/commands/get-psgpodelegation.md) (the tasks of a container) |

```powershell
New-PSGPODelegationRole -Name 'Helpdesk' -Description 'Passwords and unlocking' -Task ResetUserPasswords, UnlockUsers `
    -Permission @{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }
Grant-PSGPODelegation -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Role 'Helpdesk'
Get-PSGPORoleAssignment -Role 'Helpdesk' | Where-Object State -EQ 'Partial'    # the drift
New-PSGPODelegationRole -Predefined -PassThru | Format-Table Name, Description    # the predefined roles
```
