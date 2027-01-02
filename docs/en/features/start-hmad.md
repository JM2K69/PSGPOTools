# The HMAD window

`Start-HMAD` opens HMAD: one window with every tool of the module, those of the Group Policy and those
of the directory. The navigation bar on the left shows a tool, the header has the domain, the
language and the theme for all of them, and the status bar at the bottom is the one of the tool
shown.

```powershell
Import-Module HMAD
Start-HMAD
Start-HMAD -View Users                          # on the users and computers
Start-HMAD -Server dc.hardenbox.labo -Language fr-FR
```

![The window of HMAD, on the Group Policy](../assets/screenshots/158-window.png)

## The tools

| Key | Tool | `-View` | What it does |
|---|---|---|---|
| Ctrl+1 | Group Policy | `Gpo` | three pages, shown by the buttons above the tool: [Group Policy Management](console.md), the GPOs of the domain, their links, settings, delegation and backups, as GPMC; [WMI Filter Creator](wmi-filter-creator.md); [Policy Analyzer](policy-analyzer.md) |
| Ctrl+2 | [Users and computers](users-and-computers.md) | `Users` | the users, groups, computers and organizational units, their properties, LAPS |
| Ctrl+3 | [Passwords](password-policies.md) | `Passwords` | the fine-grained password policies (PSO), and the one a user or a group gets |
| Ctrl+4 | [Delegation](delegation-and-roles.md) | `Delegation` | the roles of the domain, who holds them and where, the tasks delegated and their drift |
| Ctrl+5 | [DNS](dns.md) | `Dns` | the DNS zones of the domain and their records |
| Ctrl+6 | [DHCP](dhcp.md) | `Dhcp` | the DHCP servers, their scopes, reservations, options and leases |
| Ctrl+7 | [Sites and services](sites-and-services.md) | `Sites` | the sites of the forest, their subnets, their links and the replication between them |
| Ctrl+8 | [AD Editor](directory-editor.md) | `Editor` | every object and attribute of the directory, as ADSI Edit shows them |
| Ctrl+9 | [Audit Log](audit-log.md) | `Audit` | what the consoles and the commands changed in the domain: who, when, from where |
| Ctrl+0 | [Configuration](configuration.md#configuration-window) | `Configuration` | the settings of HMAD for the domain, kept in its SYSVOL |

![The window of HMAD, on the users and computers](../assets/screenshots/159-window-users.png)

- **The button above the tools** hides their names and keeps their icons, which gives their room to the
  tool shown; the name is then in the tooltip of the icon. The same button shows the names again. The
  choice is kept for the next time.

  ![The window with the icons of the tools only](../assets/screenshots/163-window-icons.png)

- **A tool opens the first time it is chosen**, and says meanwhile that it reads the domain. It then
  stays as it was left when another one is shown: the selection, a search, what is typed and not
  saved.
- **A tool that cannot open** says why in its page, with **Retry**; the others go on.
- **The field of an add-on** (a ticket of change, for instance), when one is installed that gives it, is
  in the header, after the domain: what is typed in it, sent with Enter or when the field is left, holds
  for every tool ([add-ons](../technical/add-ons.md#a-value-of-the-console-before-each-change)).
- F5 reads the domain again in **Group Policy Management** and in the tools of the directory, except
  **Audit Log** and **Configuration**; Ctrl+F searches in **Group Policy Management** and in **Users
  and computers**.
- Closing the window closes every tool. Changes of the **Configuration** not saved keep it open a first
  time and say so; a central store being written keeps it open until the end. What is typed and not
  saved in the other tools is lost.

Some screenshots of this documentation were taken before 0.4.1: they show a console in a window of
its own. Its content is the same in the one window.

## The domain

Every tool works on the same domain, the one of the computer by default; the header names it.
`-Server` (a domain controller, or a domain), `-Credential` and `-UseSsl` choose another one, for
all the tools. When the computer is in no domain, the tools show a sample directory, whose changes
stay in memory.

When the domain has no central store and your account administers it, the Group Policy tool offers to
create it: see [the central store](../getting-started/installation.md#central-store-proposed).

When a setting of the DNS partitions is missing (`msDS-SDReferenceDomain`, which Samba leaves out when
it makes a domain) and your account may write it, a banner recommends the command
[`Repair-PSGPODnsPartition`](dns.md#reference-domain): without the setting, a domain controller of
Windows refuses new DNS names. It is optional, and HMAD writes nothing by itself. **Copy the command**
takes it to run in another PowerShell window, **Later** closes the banner until the next start, and
**Do not recommend again** closes it for good for this domain.

![The banner that recommends the repair of the DNS partitions](../assets/screenshots/169-window-dns-banner.png)

## The forms

The fields of the forms can be those of the domain: other labels, required, read only or hidden fields,
attributes added, lists and values calculated by a PowerShell command. One file of SYSVOL says it for every
HMAD: see [Forms of the domain](forms.md). `-FormPath` tries a file of this computer first, and
`-FormCommand` says whether the commands of the forms run.

## The command of a tool

Each tool also has its command, which opens this same window on it, the other tools beside it. The
command has the parameters `Start-HMAD` does not have: a folder of ADMX files, a file to open, a zone,
a site...

| Command | Tool |
|---|---|
| `Show-GPOManagerAvalonia` | [Group Policy Management](console.md) |
| `Show-WmiFilterCreatorAvalonia` | [WMI Filter Creator](wmi-filter-creator.md) |
| `Show-PolicyAnalyzerAvalonia` | [Policy Analyzer](policy-analyzer.md) |
| `Show-UsersAndComputersAvalonia` | [Users and computers](users-and-computers.md) |
| `Show-PSOManagerAvalonia` | [Passwords](password-policies.md) |
| `Show-DelegationAvalonia` | [Delegation](delegation-and-roles.md) |
| `Show-DnsManagerAvalonia` | [DNS](dns.md) |
| `Show-DhcpManagerAvalonia` | [DHCP](dhcp.md) |
| `Show-SitesAndServicesAvalonia` | [Sites and services](sites-and-services.md) |
| `Show-DirectoryEditorAvalonia` | [AD Editor](directory-editor.md) |
| `Show-AuditLogAvalonia` | [Audit Log](audit-log.md) |
| `Show-ConfigurationAvalonia` | [Configuration](configuration.md#configuration-window) |

Such a command, like `Start-HMAD`, gives the prompt back once the window is closed. A PowerShell
session has one window of HMAD; another session can open another one.

## Language and theme

- **The list of languages** (English, Français) changes the language of every tool. The window is
  made again on the tool shown, and the tools open are read again: HMAD asks first, since what is
  typed and not saved is lost. **At the next start** keeps the window as it is and only saves the
  choice. It is kept in the settings of the user, `Start-HMAD` starts on it the next time;
  `-Language` chooses another one.
- **Dark mode / Light mode** changes the theme of every tool and of the windows they open. The choice
  is kept in the settings of the user too, and the windows of HMAD open in other PowerShell sessions
  follow it within a second.

![The HMAD window in dark mode](../assets/screenshots/160-window-dark.png)

## About { #about }

**About**, at the right of the header, says which HMAD this is: the version of the module and the
folder it runs from, the [add-ons](../technical/add-ons.md) that are not loaded and why, the version of
PowerShell and the system. It links to the documentation, in the language of the window, to the source
code and to [hardenad.net](https://hardenad.net/): HMAD is a product of the Hardenad community. The
links open in the browser of the system; **Close**, or Escape, goes back to the tool.

![About in the window of HMAD](../assets/screenshots/162-window-about.png)
