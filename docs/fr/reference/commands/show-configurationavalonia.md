# Show-ConfigurationAvalonia

Opens the window of the configuration of HGPM for the domain: its settings, changed and saved in SYSVOL, on Windows and Linux.

_L'aide de la commande, telle que `Get-Help Show-ConfigurationAvalonia -Full` la donne (en anglais)._

## Syntaxe

```powershell
Show-ConfigurationAvalonia [-Server <string>] [-Credential <pscredential>] [-UseSsl] [-Language <string>] [<CommonParameters>]
Show-ConfigurationAvalonia -Directory <GPOToolsDirectory> [-Language <string>] [<CommonParameters>]
```

## Description

The configuration of the domain (Configuration.psd1 in SYSVOL\<domain>\HGPM, read by every console of the domain) in a window, as Get-PSGPOConfiguration gives it:

- The list: each setting (NewGpo, Backup, Workflow, Audit, Log, Password, View, Console)
with its value, its default and where the value comes from: Set for the domain, or
Default; the search finds a setting by its name, its value or its description.
- The setting selected: its description, its default and its value. Add groups... chooses
groups of the domain for a setting that holds names of groups (the approvers and the
creators of the workflow, the groups of the tiers of the audit log,
View.HideUnmanagedFor: the groups whose members see only what they manage).
- Set the value keeps the value once the whole configuration is checked; Remove takes the
setting out of the configuration of the domain, its default applies; Save writes it.
Closing with changes not saved asks once more.

It is the window the Settings button of Show-GPOManagerAvalonia opens.

Only the administrators of the domain write its configuration; the other accounts see it. The roles of the delegation and the DHCP servers are not listed (Show-DelegationAvalonia and Show-DhcpManagerAvalonia define them) and are kept as they are, as the settings of the add-ons. The consoles open take the configuration saved when they read the domain again (Refresh).

The domain is read before the window opens (-Server, else the domain of the computer, from its PDC emulator); -Directory gives one already read. When the computer is in no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration: its changes stay in memory.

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
Show-ConfigurationAvalonia
```

### Exemple 2

```powershell
# Linux, Samba AD: a Kerberos ticket of an administrator of the domain first
kinit administrator@HARDENBOX.LABO
Show-ConfigurationAvalonia -Server dc.hardenbox.labo
```

## Voir aussi

- [Get-PSGPOConfiguration](get-psgpoconfiguration.md)
- [Start-HGPM](start-hgpm.md)
- [Toutes les commandes](../commands.md)
