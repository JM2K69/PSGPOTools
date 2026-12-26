# Show-DelegationAvalonia

Opens the console of the delegation of control of a domain, its role-based access: the roles of the domain, who holds them and where, the tasks delegated, and their drift.

_The help of the command, as `Get-Help Show-DelegationAvalonia -Full` gives it._

## Syntax

```powershell
Show-DelegationAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-View <string>] [-Language <string>] [<CommonParameters>]
Show-DelegationAvalonia -Directory <GPOToolsDirectory> [-View <string>] [-Language <string>] [<CommonParameters>]
```

## Description

Two views:

- Roles: the roles of the domain (Delegation.Roles of its configuration, the same for every
console), each with its tasks and permissions in short and how often it is granted; the
details of the selected one: its tasks (those of the Delegation of Control Wizard), its
own permissions, and the accounts that hold it, on which container. A right-click on the
list opens its menu: New role, Add the predefined roles (those of HGPM the domain has not
yet: New-PSGPODelegationRole -Predefined), Edit role (or a double-click), Delete role, for
an administrator of the domain; Delegate this role, on a container chosen in the tree of
the domain, in the window Delegation of Control.
- Who holds what: each role and each task the containers of the domain give, to which
account, where, and whether all its entries are there; partial when some are missing (a
role changed since it was granted, an entry removed by hand: the drift). A task of a role
granted to the same account there is said by the role. A right-click on a row: Grant the
missing entries again, Take back (once confirmed), Delegate Control; what the account
does not manage is greyed, without these actions. The text typed above filters the rows.

Refresh (F5) reads the domain again. Each change is written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration: its changes stay in memory.

Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the window is closed.

## Parameters

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -UseSsl

LDAPS (port 636): the certificate of the server must be trusted by the system.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Directory

The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `GPOToolsDirectory` | Yes | Named | None | No |

### -View

The view it opens on: Roles (by default) or Assignments (Who holds what).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `Roles` | No |

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the language of the session, English when the module has no translation for it.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | `[cultureinfo]::CurrentUICulture.Name` | No |

## Examples

### Example 1

```powershell
Show-DelegationAvalonia
```

### Example 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-DelegationAvalonia -Server dc.hardenbox.labo -View Assignments
```

## Related

- [Get-PSGPODelegationRole](get-psgpodelegationrole.md)
- [Get-PSGPORoleAssignment](get-psgporoleassignment.md)
- [Grant-PSGPODelegation](grant-psgpodelegation.md)
- [Start-HGPM](start-hgpm.md)
- [All the commands](../commands.md)
