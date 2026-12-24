# The launcher

`Start-HGPM` opens the launcher of HGPM: its tools by group, a line for each one. A click on a tool
opens it, in the language of the launcher, in a PowerShell process of its own: several tools can be
open at once, a tool that fails does not close the others, and they stay open once the launcher is
closed. The line of an open tool is greyed until its window is closed; its tooltip says what the tool
does, and its command.

```powershell
Import-Module HGPM
Start-HGPM
Start-HGPM -Language fr-FR      # the launcher and the tools in French
```

![The launcher](../assets/screenshots/56-launcher.png)

## The tools

| Group | Tool | Command | What it does |
|---|---|---|---|
| **Group Policies** | [Group Policy Management](console.md) | `Show-GPOManagerAvalonia` | The GPOs of the domain, their links, settings, delegation and backups, as GPMC |
|  | [Policy Analyzer](policy-analyzer.md) | `Show-PolicyAnalyzerAvalonia` | GPOs and the security baselines of Microsoft compared setting by setting |
|  | [WMI Filter Creator](wmi-filter-creator.md) | `Show-WmiFilterCreatorAvalonia` | WMI filters built from ready-made queries, checked, tested, exported to `.mof` |
| **Directory** | [Users and Computers](users-and-computers.md) | `Show-UsersAndComputersAvalonia` | The users, groups, computers and organizational units of the domain, their properties and LAPS passwords, as Active Directory Users and Computers |
|  | [Delegation and Roles](delegation-and-roles.md) | `Show-DelegationAvalonia` | The roles of the domain, who holds them and where, the tasks delegated and their drift |
|  | [Password Settings](password-policies.md) | `Show-PSOManagerAvalonia` | The fine-grained password policies (PSO), and the one a user or a group gets |
|  | [Directory Editor](directory-editor.md) | `Show-DirectoryEditorAvalonia` | Every entry of the forest and its attributes, in every naming context, as ADSI Edit |
| **Network** | [DNS Manager](dns.md) | `Show-DnsManagerAvalonia` | The DNS zones of the domain integrated in Active Directory and their records, as the DNS Manager |
|  | [DHCP](dhcp.md) | `Show-DhcpManagerAvalonia` | The DHCP servers of Windows, Kea and ISC dhcpd: their scopes, leases, reservations, options and policies, as the DHCP console |
|  | [Sites and Services](sites-and-services.md) | `Show-SitesAndServicesAvalonia` | The sites of the forest, their subnets, the site links and the replication of the domain controllers, as Active Directory Sites and Services |
| **Audit and settings** | [Audit Log](audit-log.md) | `Show-AuditLogAvalonia` | What the consoles and the commands changed in the domain: who, when, from where, on which GPO or object |
|  | [Configuration](configuration.md#configuration-window) | `Show-ConfigurationAvalonia` | The settings of HGPM for the domain: the new GPOs, the approval workflow, the backups, the audit log, the passwords |

The launcher opens a tool with its default parameters: the domain of the computer, the ADMX files last
chosen. To give a tool parameters (`-Server`, `-Credential`, `-PolicyDefinitions`...), run its
command instead. When a tool cannot open, the launcher says why at the bottom of its window.

## Search

The launcher opens ready to type: the tools whose name, acronym or description has the words typed
stay, whatever the case and the accents. `pso` finds Password Settings, `laps` Users and Computers,
`adsi` the Directory Editor, `lease` the DHCP. **Enter** opens the tool highlighted, the one the
search names best; **Escape** clears the search.

![The search of the launcher](../assets/screenshots/157-launcher-search.png)

## Language and theme

- **EN / FR**, the button of the languages (English, Français), changes the language of the launcher at once, and
  of the tools opened after. The choice is kept in the settings of the user: `Start-HGPM` starts on
  it the next time; `Start-HGPM -Language` still chooses another one.
- **Dark mode / Light mode**, the moon or the sun, changes the theme of every window of HGPM: the launcher, the tools open
  and those opened after, and the windows they open (ADMX files, configuration...). The choice is
  kept in the settings of the user too: the tools open in their own processes follow it within a
  second, and the next start begins on it.

## About { #about }

**About**, the last button of the header, says which HGPM this is: the version of the module
installed and the folder it runs from, the version of PowerShell and the system. It links to the
documentation (in the language of the launcher), to the source code, and to
[hardenad.net](https://hardenad.net/): HGPM is a product of the Hardenad community. The links open
in the browser of the system; **Close**, or Escape, goes back to the tools.

![About in the launcher](../assets/screenshots/89-launcher-about.png)
