# Show-PSOManagerAvalonia

Opens the console of the fine-grained password policies (PSO) of a domain, as the Active Directory Administrative Center manages them, on Windows and Linux.

_L'aide de la commande, telle que `Get-Help Show-PSOManagerAvalonia -Full` la donne (en anglais)._

## Syntaxe

```powershell
Show-PSOManagerAvalonia [[-Server] <string>] [[-Credential] <pscredential>] [[-View] <string>] [[-Language] <string>] [-UseSsl] [-Identity <string>] [<CommonParameters>]
Show-PSOManagerAvalonia [[-View] <string>] [[-Language] <string>] -Directory <GPOToolsDirectory> [-Identity <string>] [<CommonParameters>]
```

## Description

Two views, as the Administrative Center:

- Password Settings: the PSOs of the domain by order of priority (the lowest precedence
first), each with its settings in short, the number of users and groups it directly
applies to, and a padlock when it is protected from accidental deletion; the details of
the selected one; the password policy of the domain under them. A right-click on the list
opens its menu: New Password Settings, Properties (or a double-click), Delete (once
confirmed; a PSO protected from accidental deletion is kept). The window of a PSO has the
fields of "Create Password Settings": its name and precedence, the password and lockout
settings, the protection, the description, the users and groups it directly applies to.
- Resultant Password Settings: a user or a group searched, every PSO that concerns it by
order of priority, how it reaches the account (directly, through which groups), the one
that applies and why the others do not; for a user, the domain controller has the last
word (msDS-ResultantPSO).

Refresh (F5) reads the domain again. Each change is written to the domain controller the domain is read from, then to the audit log; an add-on may refuse it. Windows and Samba AD (4.9 and later) domains alike; by default, only the administrators of the domain read and change the PSOs. When the computer is in no domain and no -Server is given, sample policies are shown (Samples/PasswordPolicy.sample.json), as a demonstration: their changes stay in memory.

Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the window is closed.

## Paramètres

### -Server

Domain controller to read the domain from and write to: its DNS name. By default, the domain of the computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Non |

### -Credential

Account to read the domain with, instead of the current identity (Kerberos).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | 2 | Aucune | Non |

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

### -View

The view it opens on: Policies (Password Settings, by default) or Resultant (Resultant Password Settings).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 3 | `Policies` | Non |

### -Identity

A user or a group whose resultant password settings are shown: an account name, a name or a distinguished name. The window opens on the Resultant Password Settings view.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Language

Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the language of the session, English when the module has no translation for it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 4 | `[cultureinfo]::CurrentUICulture.Name` | Non |

## Exemples

### Exemple 1

```powershell
Show-PSOManagerAvalonia
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-PSOManagerAvalonia -Server dc.hardenbox.labo
```

### Exemple 3

```powershell
# What applies to an account, and why
Show-PSOManagerAvalonia -Identity adm-t0-amartin -Language fr-FR
```

## Voir aussi

- [Get-PSGPOFineGrainedPasswordPolicy](get-psgpofinegrainedpasswordpolicy.md)
- [Get-PSGPOResultantPasswordPolicy](get-psgporesultantpasswordpolicy.md)
- [Start-HGPM](start-hgpm.md)
- [Toutes les commandes](../commands.md)
