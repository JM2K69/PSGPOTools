# Start-HMAD

Opens HMAD: every tool of the module in one window.

_The help of the command, as `Get-Help Start-HMAD -Full` gives it._

## Syntax

```powershell
Start-HMAD [[-View] <string>] [[-Server] <string>] [[-Credential] <pscredential>] [[-Language] <string>] [[-FormPath] <string>] [[-FormCommand] <string>] [-UseSsl] [<CommonParameters>]
```

## Description

One window with a navigation bar: Group Policy (the management of the GPOs, the WMI filter creator, Policy Analyzer), the users and computers, the password policies, the delegation, the DNS, the DHCP, the sites, the AD editor, the audit log and the configuration. A tool opens the first time it is chosen and stays as it was left when another one is chosen, so that nothing typed or selected is lost.

The language and the theme are chosen in the header, for every tool, and kept for the next time; the button above the tools hides their names and keeps their icons. The keys Ctrl+1 to Ctrl+0 show the tools in their order. F5 reads the domain again in Group Policy Management and in the tools of the directory, except the audit log and the configuration; Ctrl+F searches in Group Policy Management and in the users and computers.

When the domain has no central store, the Group Policy tool offers to create it and to download the ADMX files of Microsoft and of the products chosen.

The window opens on the Group Policy tool, or on the one of -View. The command of a tool opens this same window on it, with its own parameters (Show-GPOManagerAvalonia, Show-UsersAndComputersAvalonia, Show-DnsManagerAvalonia...): HMAD has one window. About gives the version of HMAD installed and the folder it runs from, and links to its documentation, its source code and https://hardenad.net/: HMAD is a product of the Hardenad community.

When the DNS partitions of the domain have no domain of reference for their permissions, which Samba leaves out when it makes a domain, a banner recommends Repair-PSGPODnsPartition to an account that may write it. It is optional: HMAD writes nothing by itself, and the banner can be closed for now (Later) or for good (Do not recommend again).

The forms are those of the domain when it changes them (Forms.json in SYSVOL\<domain>\PSGPOTools, Import-PSGPOForm): the fields, their labels, those required, read only or hidden, the lists of values. Forms.json can have commands of PowerShell, which run with the account of this session.

HMAD (Harden Box for Samba AD - Management Tools) was named HGPM up to 0.5.2: Start-HGPM is an alias of this command.

Hosted on Avalonia UI under PowerShell 7.4+, on Windows and Linux; the call blocks until the window is closed. On Debian and Ubuntu, the package hmad has the command hmad, which runs this one with the same parameters.

## Parameters

### -View

The tool shown first: Gpo, Users, Passwords, Delegation, Dns, Dhcp, Sites, Editor, Audit or Configuration.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | No |

### -Server

Domain controller, or domain, to work on; by default, those of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 2 | None | No |

### -Credential

Account to connect with; by default, the account of the session (its Kerberos ticket on Linux: run kinit first).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | 3 | None | No |

### -UseSsl

Connects with LDAPS (port 636).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Language

Language of the interface: en-US or fr-FR; by default the one chosen last in the window, else the one of the session, English when the module has no translation for it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 4 | None | No |

### -FormPath

A Forms.json of this computer, used instead of the one of the domain: to try it before Import-PSGPOForm. It is read again when it changes: close a form and open it again.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 5 | None | No |

### -FormCommand

Whether the commands of Forms.json run: Auto (by default: only those of the domain of this computer or of the account of the session, and those of -FormPath), Always (those of the domain of -Server too, which you trust) or Never (the forms are used without what their commands give).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 6 | `Auto` | No |

## Examples

### Example 1

```powershell
Start-HMAD
```

Opens HMAD on the domain of the computer.

### Example 2

```powershell
Start-HMAD -View Users -Server dc1.corp.example -Credential (Get-Credential)
```

Opens it on the users and computers of a domain the computer is not in.

### Example 3

```powershell
Start-HMAD -Language fr-FR
```

The window in French, kept for the next time when it is chosen in its header.

### Example 4

```powershell
Start-HMAD -View Users -FormPath ./Forms.json
```

Tries the forms of a file before the domain has them.

## Related

- [Get-PSGPOForm](get-psgpoform.md)
- [Show-GPOManagerAvalonia](show-gpomanageravalonia.md)
- [Show-WmiFilterCreatorAvalonia](show-wmifiltercreatoravalonia.md)
- [Show-PolicyAnalyzerAvalonia](show-policyanalyzeravalonia.md)
- [Show-UsersAndComputersAvalonia](show-usersandcomputersavalonia.md)
- [Show-PSOManagerAvalonia](show-psomanageravalonia.md)
- [Show-DelegationAvalonia](show-delegationavalonia.md)
- [Show-DnsManagerAvalonia](show-dnsmanageravalonia.md)
- [Show-DhcpManagerAvalonia](show-dhcpmanageravalonia.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [Show-DirectoryEditorAvalonia](show-directoryeditoravalonia.md)
- [Show-AuditLogAvalonia](show-auditlogavalonia.md)
- [Show-ConfigurationAvalonia](show-configurationavalonia.md)
- [All the commands](../commands.md)
