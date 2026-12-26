# Show-UsersAndComputersAvalonia

Opens the console of the users and computers of a domain, as Active Directory Users and Computers (dsa.msc), on Windows and Linux.

_L'aide de la commande, telle que `Get-Help Show-UsersAndComputersAvalonia -Full` la donne (en anglais)._

## Syntaxe

```powershell
Show-UsersAndComputersAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-Language <string>] [<CommonParameters>]
Show-UsersAndComputersAvalonia -Directory <GPOToolsDirectory> [-Language <string>] [<CommonParameters>]
```

## Description

The tree of the domain on the left: the domain, its organizational units and containers (CN=Users, CN=Computers...), the builtin domain. On the right, the containers and objects of the selected container, by name: its users, groups, computers, contacts and other objects, their type as Active Directory Users and Computers names it (Security Group - Global...) and their description; a disabled account is greyed. A double-click on a container opens it.

- The objects of a container are read when it is selected, one level, never the whole
domain at once (Get-PSGPOObject): a domain of many objects opens as fast as a small one.
- Advanced Features shows the containers and objects kept for the advanced view (CN=System
and what is in it, LostAndFound...), read the first time, and the page Security of the
properties.
- A shield on the icon of a container says that it delegates (green granted, orange
partial), its tooltip to whom and what: the roles of the domain, the tasks of the
Delegation of Control Wizard, the other permissions set by hand for an account. Delegated
OUs keeps in the tree only those containers and the path to them; the page Delegation of
their properties lists what they delegate (Grant the missing entries again, Take back,
Delegate Control).
- Refresh (F5) reads the domain again, the container selected and the advanced view kept.
- The search above the list (Ctrl+F) finds the users, groups, computers and contacts of the
container and below it whose name begins with the text (Find-PSGPOObject), listed with
their folder; Open the folder opens the container of one.
- A double-click on an object, or Properties, opens its properties in a window of their own
(Get-PSGPOObjectProperty); the pages Members and Member Of have Add and Remove.
- The actions are in the menu of a right-click on a container of the tree or an object of
the list, as in Active Directory Users and Computers: New (User, Group, Computer, Contact,
Organizational unit, those the account may create there), Delegate a role (the roles of
the domain, the one chosen checked in the window Delegation of Control), Delegate
Control, Enable Account, Disable
Account, Reset Password (a password generated as long as the policy of the user asks),
Add to a group, Move, Delete (once confirmed; the protection from accidental deletion),
Rename. Each change goes to the audit log; a directory read only shows none.
- The status bar gives this computer, its domain, the domain controller read and the account
it was read with, and the version of HGPM.

The domain is read before the window opens (-Server, else the domain of the computer, from its PDC emulator); -Directory gives one already read. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration: its changes stay in memory. When the domain cannot be read, the window says why, and Refresh tries again.

Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the window is closed.

## Paramètres

### -Server

Domain controller to read the domain from: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `GPOToolsDirectory` | Oui | Nommé | Aucune | Non |

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the language of the session, English when the module has no translation for it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | `[cultureinfo]::CurrentUICulture.Name` | Non |

## Exemples

### Exemple 1

```powershell
Show-UsersAndComputersAvalonia
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-UsersAndComputersAvalonia -Server dc.hardenbox.labo
```

### Exemple 3

```powershell
Show-UsersAndComputersAvalonia -Directory (Import-PSGPODirectory -Path ./contoso.json) -Language fr-FR
```

## Voir aussi

- [Get-PSGPOObject](get-psgpoobject.md)
- [Start-HGPM](start-hgpm.md)
- [Toutes les commandes](../commands.md)
