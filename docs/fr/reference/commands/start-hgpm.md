# Start-HGPM

Opens the launcher of HGPM: its graphical consoles by group, and a search.

_L'aide de la commande, telle que `Get-Help Start-HGPM -Full` la donne (en anglais)._

## Syntaxe

```powershell
Start-HGPM [[-Language] <string>] [<CommonParameters>]
```

## Description

A window with the consoles of HGPM by group, a line for each one: the Group Policies (Group Policy Management, Policy Analyzer, WMI Filter Creator), the directory (Users and Computers, Delegation and Roles, Password Settings, Directory Editor), the network (DNS Manager, DHCP, Sites and Services), the audit log and the configuration. The tooltip of a console says what it does, and its command. The search keeps the consoles whose name, acronym or description has the words typed; Enter opens the one highlighted.

A click opens the console with its default parameters, in the language of the launcher, chosen in its menu (EN, FR) and kept for the next time. Each console runs in a PowerShell process of its own (the same pwsh and HGPM, without the profile): several consoles can be open at once, one that fails does not close the others, and they stay open once the launcher is closed; the line of an open console is disabled until its window is closed. The theme (Dark mode / Light mode) is kept in the settings of the user, and the open consoles follow it. To give a console parameters (-Server, -Credential, -PolicyDefinitions...), run its command instead. About gives the version of HGPM installed and the folder it runs from, and links to its documentation, its source code and https://hardenad.net/: HGPM is a product of the Hardenad community.

Hosted on Avalonia UI under PowerShell 7+, as Show-GPOManagerAvalonia; the call blocks until the launcher is closed.

## Paramètres

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the one last chosen in the launcher, else the language of the session, English when the module has no translation for it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Start-HGPM
```

### Exemple 2

```powershell
Start-HGPM -Language fr-FR
```

## Voir aussi

- [Show-GPOManagerAvalonia](show-gpomanageravalonia.md)
- [Show-PolicyAnalyzerAvalonia](show-policyanalyzeravalonia.md)
- [Show-WmiFilterCreatorAvalonia](show-wmifiltercreatoravalonia.md)
- [Show-UsersAndComputersAvalonia](show-usersandcomputersavalonia.md)
- [Show-DelegationAvalonia](show-delegationavalonia.md)
- [Show-PSOManagerAvalonia](show-psomanageravalonia.md)
- [Show-DirectoryEditorAvalonia](show-directoryeditoravalonia.md)
- [Show-DnsManagerAvalonia](show-dnsmanageravalonia.md)
- [Show-DhcpManagerAvalonia](show-dhcpmanageravalonia.md)
- [Show-SitesAndServicesAvalonia](show-sitesandservicesavalonia.md)
- [Show-AuditLogAvalonia](show-auditlogavalonia.md)
- [Show-ConfigurationAvalonia](show-configurationavalonia.md)
- [Toutes les commandes](../commands.md)
