# Configuration reference

Every setting, with its default. The [configuration of the domain](../features/configuration.md)
holds only those it changes.

## NewGpo

What the window proposes for a new GPO.

| Setting | Default | |
|---|---|---|
| `NewGpo.DefaultName` | `New Group Policy Object` | name proposed |
| `NewGpo.Status` | `Enabled` | `Enabled`, `ComputerOnly` (user settings disabled), `UserOnly` (computer settings disabled) |
| `NewGpo.SecurityFilteringGroups.Create` | `$false` | *Create the security filtering groups* checked when the form opens |
| `NewGpo.SecurityFilteringGroups.Container` | empty | where the groups are created: a distinguished name, or a path below the domain (`OU=GPO,OU=Groups`); empty: the users container |
| `NewGpo.SecurityFilteringGroups.ApplyPrefix` | `APPLY_` | prefix of the group whose members alone apply the GPO |
| `NewGpo.SecurityFilteringGroups.DenyPrefix` | `DENY_` | prefix of the group whose members never apply it |
| `NewGpo.SecurityFilteringGroups.Scope` | `Global` | `Global`, `DomainLocal`, `Universal` |
| `NewGpo.SecurityFilteringGroups.ApplyDescription` | `Members apply the GPO {0}` | description; `{0}` is the name of the GPO |
| `NewGpo.SecurityFilteringGroups.DenyDescription` | `Members do not apply the GPO {0}` | description |

The prefixes cannot be empty, hold a character a group name cannot hold (`" / \ [ ] : ; | = , + * ? < > @`),
nor be the same.

## Backup

| Setting | Default | |
|---|---|---|
| `Backup.Path` | empty | the [central backups](../features/backup-history.md#central-backups-for-tier-0), the same for every console: a share of a file server (`\\server\gpo-backups`), not SYSVOL, prepared by `Initialize-PSGPOBackupShare`, for Tier 0 only; empty: the folder of the History tab of each account |
| `Backup.ApprovedLabel` | `Approved` | label of the approved versions: the newest backup with it is the reference of the drift |
| `Backup.TemplateLabel` | `Template` | label of the templates of new GPOs |

A label has at most 64 characters, without comma, tab or line break; the two labels differ.

## Audit

| Setting | Default | |
|---|---|---|
| `Audit.Enabled` | `$true` | the changes are written to the [audit log](../features/audit-log.md); `$false`: they are not (the changes are still made) |
| `Audit.Path` | empty | the [central audit log](../features/audit-log.md#the-central-log-a-folder-per-tier), the same for every console: a share of a file server (`\\server\gpo-audit`), not SYSVOL, prepared by `Initialize-PSGPOAuditShare`; empty: the folder `Audit` of the backups of the account |
| `Audit.Tiers.Tier1` | empty | groups of Tier 1, separated by commas: they write in the folder `Tier1` of the central log and read the changes of their tier |
| `Audit.Tiers.Tier2` | empty | groups of Tier 2: the folder `Tier2` |
| `Audit.Readers` | empty | groups that read every tier without writing (auditors) |
| `Audit.TierReaders.Tier1`, `Audit.TierReaders.Tier2` | empty | groups that read the folder of one tier only, without writing, never the one of Tier 0: an auditor of a tier, the account of a service that sends the changes outside Tier 0 |
| `Audit.Purgers` | empty | groups that run the retention (`Invoke-PSGPOAuditRetention`): they read every tier, delete the files of the old months and write the archives, without being administrators of the domain (the group of a gMSA) |
| `Audit.RetentionMonths` | `13` | months the central log keeps: `Invoke-PSGPOAuditRetention` archives the older ones in `Archive`, then deletes their files; `0` keeps everything |

## Log

| Setting | Default | |
|---|---|---|
| `Log.Level` | `Warning` | what the [technical log](../features/audit-log.md#the-technical-log) of each console keeps: `Error`, `Warning`, `Information` (the commands that fail), `Verbose` (every command) |
| `Log.RetentionDays` | `30` | days the files of the technical log are kept |
| `Log.SystemLog` | `$true` | the changes of the audit log and the errors sent to the [log of the system](../features/audit-log.md#the-log-of-the-system-for-a-siem): the Windows event log (source HGPM) or syslog/journald |

## Console

| Setting | Default | |
|---|---|---|
| `Console.MinimumVersion` | empty | version of HGPM a console needs at least (`0.1.14`): an older console does not use the configuration, and the accounts that are not administrators of the domain create no GPO with it ([hardening](../technical/hardening.md#configuration-fails-closed)); empty: every version |

A setting a console does not know (a newer version of HGPM added it) is left out with a warning,
the others are used, and the console keeps it when it saves the configuration. Update every console
first, then set `Console.MinimumVersion`: the consoles older than 0.1.14 do not know it, and leave
out the whole configuration.

## View

| Setting | Default | |
|---|---|---|
| `View.ShowUnmanaged` | `$true` | every account sees the whole domain, as GPMC: what it does not manage is greyed, read only; `$false`: it sees only what it manages, and an account without delegation sees nothing ([delegation](../features/delegation.md)) |
| `View.HideUnmanagedFor` | empty | groups whose members see only what they manage, the rest of the domain hidden, even when the other accounts see it greyed (Tier 1, the groups the roles are delegated to), separated by commas |

The console of the users and computers reads them for an account that is not an administrator of
the domain: what it manages is read from the permissions (see
[What the account manages](../features/users-and-computers.md#what-the-account-manages)). The domain
controller refuses anyway what the account may not change. An account that sees the rest greyed can
hide it itself, with **What I manage** in the header of the console; for a member of a group of
`View.HideUnmanagedFor`, or every account with `View.ShowUnmanaged = $false`, it is pressed and
cannot be released. The groups are names of the domain, as those of the audit log; a group the
domain does not know is left out. An administrator of the domain always sees it all.

```powershell
View = @{
    HideUnmanagedFor = 'AD-Tier1-Admins, GG-Paris-Helpdesk'
}
```

## Workflow

The [approval workflow](../workflows/approval.md).

| Setting | Default | |
|---|---|---|
| `Workflow.Enabled` | `$false` | the workflow is used |
| `Workflow.Approvers` | `Domain Admins` | groups of the approvers (Tier 0), separated by commas |
| `Workflow.Creators` | empty | groups of the creators (Tier 1), separated by commas; required when the workflow is enabled |
| `Workflow.ApprovedOwner` | `Domain Admins` | owner of the approved GPOs: one group of the approvers |
| `Workflow.CreatorRights` | `ReadOnly` | what the approval proposes for the creators: `ReadOnly` or `EditSettings` |

The groups are names of the domain (`sAMAccountName`, with or without `DOMAIN\`), or SIDs. A name
the domain does not know stops the creation of GPOs, rather than give the wrong rights.

## Password

The passwords HGPM generates: `New-PSGPOPassword`, and the reset of a password and the new accounts
of the console. Each one meets the complexity of a domain and has at least the minimum length of its
password policy, whatever these settings say.

| Setting | Default | |
|---|---|---|
| `Password.Kind` | `Password` | what is generated: `Password`, random characters, or `Passphrase`, words of the language of the interface (English or French) capitalized, separated by dashes, with a digit at the end |
| `Password.Length` | `16` | characters of a password, from 8 to 256; the minimum length of the domain when it asks more |
| `Password.Words` | `6` | words of a passphrase, from 3 to 20, each of a list of 2048 (11 bits a word) |
| `Password.Symbols` | `$true` | a password holds symbols (`!#%&*+-=?@_`), not only letters and digits |
| `Password.ExcludeAmbiguous` | `$true` | the characters that look alike are left out: `0` and `O`, `1`, `l` and `I` |

## Delegation

| Setting | Default | |
|---|---|---|
| `Delegation.Roles` | `@()` | the roles of the domain: a table for each one, its `Name`, its `Description`, its `Tasks` (the names of `Get-PSGPODelegationTask`) and its `Permissions` (as `Add-PSGPOObjectPermission` describes them, without `principal`: the account is the one the role is granted to) |

The console [Delegation and Roles](../features/delegation-and-roles.md) and `New-`, `Set-` and
`Remove-PSGPODelegationRole` write them (an administrator of the domain), the other settings as they
are, with those [of OADUC](#oaduc) the first time; `Grant-PSGPODelegation -Role` grants them. A role has a name no other role has, a task or a
permission at least.

```powershell
Delegation = @{
    Roles = @(
        @{ Name = 'Helpdesk'; Description = 'Passwords and unlocking'; Tasks = @('ResetUserPasswords', 'UnlockUsers')
           Permissions = @(@{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }) }
        @{ Name = 'Workstation technicians'; Tasks = @('ManageComputers', 'ReadLapsPasswords', 'ExpireLapsPasswords') }
    )
}
```

## Dhcp

| Setting | Default | |
|---|---|---|
| `Dhcp.Servers` | `@()` | the DHCP servers of Kea and ISC dhcpd of the domain, a table for each one: its `Name` (shown by the consoles) and its `Kind`, `Kea` (its `Uri`, the address of the REST API of its control agent, and its `UserName` when the API asks one) or `Isc` (its `Host` and `Port` for OMAPI, 7911 by default, the `KeyName` of its key of OMAPI, the `ConfigurationPath` of its `dhcpd.conf` and the `LeasesPath` of its `dhcpd.leases`, on a share the consoles read) |

The DHCP servers of Windows are not there: they are those authorized in the domain. The secrets never
are: the console of the [DHCP](../features/dhcp.md) asks the password of the API of Kea and the secret
of the key of OMAPI, `Get-PSGPODhcpServer` takes them (`-KeaCredential`, `-OmapiKey`), kept for the
session only; a setting HGPM does not know is refused. `Register-PSGPODhcpServer` and
`Unregister-PSGPODhcpServer` write them (an administrator of the domain), the other settings as they
are.

```powershell
Dhcp = @{
    Servers = @(
        @{ Name = 'Kea Lyon'; Kind = 'Kea'; Uri = 'http://kea1.corp.contoso.com:8000/'; UserName = 'kea-api' }
        @{ Name = 'ISC Lille'; Kind = 'Isc'; Host = 'isc1.corp.contoso.com'; KeyName = 'omapi_key'
           ConfigurationPath = '\\isc1\dhcp\dhcpd.conf'; LeasesPath = '\\isc1\dhcp\dhcpd.leases' }
    )
}
```

## Oaduc

What [OADUC](../getting-started/from-oaduc.md), now part of HGPM, left in the domain.

| Setting | Default | |
|---|---|---|
| `Oaduc.Read` | `$true` | the roles and the DHCP servers of `SYSVOL\<domain>\OADUC\Configuration.psd1` are used with those of HGPM, whose role or server wins when both have the same name. The first change of a role or of a server copies them all here and writes `$false` |
| `Oaduc.AuditPath` | empty | the folder of the audit log of OADUC, when it is not the one of `Audit.Path`: its changes are shown with those of HGPM, its old months archived. Empty: the folder the configuration of OADUC names, else its own on the computer |

HGPM never writes the configuration of OADUC. `(Get-PSGPOConfiguration).Oaduc` says what was found there,
or why it is not used.

## AddOns

The settings of the [add-ons](../technical/add-ons.md) for the domain: a table per add-on, named
after it without `HGPM.` (`Contoso` for `HGPM.Contoso`). HGPM keeps them as they are and each
add-on checks its own; the Settings window does not show them, and keeps them when it saves.

```powershell
AddOns = @{
    Contoso = @{ Ticket = $true }
}
```

## Example

```powershell
# \\dc.hardenbox.labo\SYSVOL\hardenbox.labo\PSGPOTools\Configuration.psd1
@{
    NewGpo = @{
        Status = 'ComputerOnly'
        SecurityFilteringGroups = @{
            Create = $true
            Container = 'OU=Groups,OU=Tier 1'
            Scope = 'DomainLocal'
        }
    }
    Workflow = @{
        Enabled = $true
        Creators = 'GPO-Tier1-Admins, GPO-Tier2-Admins'
        CreatorRights = 'EditSettings'
    }
}
```
