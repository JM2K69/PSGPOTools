# HMAD

**HMAD** (Harden Box for Samba AD - Management Tools) manages the Group Policies and the objects of a domain, in the spirit of GPMC and of Active
Directory Users and Computers, written in PowerShell 7 with an [Avalonia](https://avaloniaui.net/)
interface: the GPOs, the users and computers, the delegation, the password policies, the DNS, the
DHCP and the sites. It runs on **Windows and Linux**, with **Samba AD** and **Windows Active
Directory** domains alike. It was named HGPM up to 0.5.2: `Start-HGPM` still opens it, and a domain
in service needs nothing to change.

!!! info "A product of the Hardenad community"
    HMAD is a product of the [Hardenad](https://hardenad.net/) community. **About**, in the
    [window of HMAD](features/start-hmad.md#about), gives the version of the module installed
    and links to [hardenad.net](https://hardenad.net/).

=== "Samba AD (Linux)"

    ![The Group Policy Management view on a Samba AD domain](assets/screenshots/01-console-domain.png)

=== "Active Directory (Windows)"

    ![The Group Policy Management view on an Active Directory domain](assets/screenshots/65-console-active-directory.png)

## What it does

<div class="grid cards" markdown>

- **One window**

    `Start-HMAD`: every tool of the module in one window, in the same language, the same theme and on
    the same domain.
    [The HMAD window](features/start-hmad.md)

- **The commands of Microsoft**

    `Get-GPO`, `New-GPO`, `Get-ADUser`, `New-ADUser`...: the commands of the GroupPolicy and
    ActiveDirectory modules, with their names and their parameters, for Samba AD and Active Directory,
    from Windows and Linux.
    [GroupPolicy](reference/compatibility-grouppolicy.md), [ActiveDirectory](reference/compatibility-activedirectory.md)

- **Group Policy Management view**

    The domain, its OUs and their GPO links, the Group Policy Objects, as GPMC shows them; create,
    link, delete and restore GPOs, enforce, disable and order their links, block the inheritance, set their status and security filtering.
    [The console](features/console.md)

- **Users and Computers**

    The tree of the domain, its objects and their properties, as Active Directory Users and Computers:
    create, move, rename, delete, the accounts and their passwords, the members of the groups, LAPS,
    the permissions, the delegation of control.
    [Users and Computers](features/users-and-computers.md)

- **Delegation and Roles**

    The roles of the domain (tasks and permissions under a name), who holds them and where, and the
    drift of what was granted; predefined roles, those of a tiered administration included.
    [Delegation and Roles](features/delegation-and-roles.md)

- **DNS and DHCP**

    The zones integrated in Active Directory and their records, over LDAP; the DHCP servers of
    Windows, Kea and ISC dhcpd: scopes, leases, reservations, options, classes and policies.
    [DNS](features/dns.md) and [DHCP](features/dhcp.md)

- **Sites and Services, Directory Editor**

    The sites, the subnets, the site links and the replication of the forest; every entry of every
    naming context and its attributes, as ADSI Edit.
    [Sites and Services](features/sites-and-services.md) and
    [Directory Editor](features/directory-editor.md)

- **Policy editor**

    The administrative templates (ADMX/ADML), the security settings (GptTmpl.inf) and the Group
    Policy Preferences of a GPO, read from SYSVOL and saved there.
    [The policy editor](features/policy-editor.md)

- **History and approval**

    Backups with comments and labels, a timeline of each GPO, the differences between two
    versions, restore, drift from the approved version, and an approval workflow Tier 0 / Tier 1.
    [Backups and history](features/backup-history.md)

- **Rights of the domain**

    The console offers what the account manages (its delegations) and shows the rest read only, the configuration is the one of
    the domain (SYSVOL), and the workflow relies on the ACLs of the directory and of SYSVOL only.
    [Delegation](features/delegation.md)

- **Password policies (PSO)**

    A console of their own, `Show-PSOManagerAvalonia`, for the fine-grained password policies, as the
    Active Directory Administrative Center: create and apply them, and see which one applies to a
    user or a group, and why.
    [Password policies](features/password-policies.md)

- **WMI Filter Creator**

    WMI filters built from ready-made queries or a query builder, checked as they are typed,
    tested on the computer, exported to `.mof` or created in the domain.
    [WMI filter creator](features/wmi-filter-creator.md)

- **Policy Analyzer**

    GPOs, backups and the security baselines of Microsoft compared setting by setting, with the
    `.PolicyRules` files of the Security Compliance Toolkit; a baseline written in a GPO.
    [Policy Analyzer](features/policy-analyzer.md)

- **Audit log**

    What the consoles and the commands changed in the domain, on by default: who, when, from
    where, on which GPO or object, filtered and exported to CSV.
    [Audit log](features/audit-log.md)

</div>

## At a glance

| | |
|---|---|
| **Runs on** | Windows 10/11 and Server, Linux (Debian, Ubuntu, RHEL...), with PowerShell 7.4 or later |
| **Domains** | Samba AD (4.x) and Active Directory (Windows Server domain controllers) |
| **Directory** | LDAP (System.DirectoryServices.Protocols), Kerberos; LDAPS with a password |
| **SYSVOL** | The UNC path on Windows; `smbclient` and the Samba Python bindings on Linux |
| **DNS, DHCP** | the zones in LDAP; the RPC of the DHCP server of Windows, the REST API of Kea, OMAPI and the files of ISC dhcpd |
| **GPO creation and deletion** | RSAT (`New-GPO`, `Remove-GPO`) on Windows; `samba-tool` on Linux |
| **Interface** | Avalonia 11, installed on the first opening of the window |

## Where to start

1. [Install the module](getting-started/installation.md) and what it needs on your platform.
2. [Open HMAD](getting-started/first-steps.md) on your domain.
3. Follow a [workflow](workflows/index.md): create and link a GPO, back it up and restore it,
   approve the GPOs of the Tier 1 technicians.

The screenshots of this documentation come from the [lab](getting-started/lab.md): a Samba AD
domain `hardenbox.labo` and a Windows domain `powershell.labo`.
