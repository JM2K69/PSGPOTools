# Get-GPOReport

Makes the report of a GPO, or of every GPO of the domain, in XML or in HTML.

_L'aide de la commande, telle que `Get-Help Get-GPOReport -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPOReport [-Guid] <guid> [-ReportType] <string> [[-Path] <string>] [[-Domain] <string>] [[-Server] <string>] [<CommonParameters>]
Get-GPOReport [[-Name] <string>] [-ReportType] <string> [[-Path] <string>] [[-Domain] <string>] [[-Server] <string>] [<CommonParameters>]
Get-GPOReport [-ReportType] <string> [[-Path] <string>] [[-Domain] <string>] [[-Server] <string>] [-All] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPOReport of the GroupPolicy module of Microsoft: the text of the report, or a file with -Path and no output.

The XML report follows the schema of GPMC: GPO.Name, GPO.Identifier, GPO.LinksTo.SOMPath, GPO.Computer.Enabled, GPO.Computer.ExtensionData, GPO.SecurityDescriptor, GPO.FilterName... With -All, the GPOs are the elements GPO of the root element report. The Administrative Templates are named by the ADMX files the console loads, once in the session (the central store of the domain first; Initialize-PSGPOAdmx loads others); without them, they are registry values.

What differs: the extensions of the report are the Administrative Templates, the security settings, the advanced audit policy, the scripts and the preferences. The other ones are not written as GPMC does: the Windows Firewall, AppLocker, the certificates and the name resolution policy are registry values of the extension Registry; the software installation, the folder redirection and the wireless policies are left out. The HTML report is the one of HGPM.

## Paramètres

### -Guid

GUID of the GPO, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | 1 | Aucune | Oui |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -ReportType

Xml or Html.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 2 | Aucune | Non |

### -Path

File to write the report in; the text is returned without it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 3 | Aucune | Non |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 4 | Aucune | Oui |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 5 | Aucune | Non |

### -All

One report for every GPO of the domain.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | 6 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-GPOReport -Name 'Workstations' -ReportType Html -Path ./workstations.html
```

### Exemple 2

```powershell
([xml](Get-GPOReport -Name 'Workstations' -ReportType Xml)).GPO.LinksTo.SOMPath
```

Where a GPO is linked.

### Exemple 3

```powershell
Get-GPO -All | Where-Object { -not ([xml]$($_.GenerateReport('Xml'))).GPO.LinksTo }
```

The GPOs linked nowhere.

## Sorties

- `System.String`

## Voir aussi

- [Get-PSGPOReport](get-psgporeport.md)
- [Toutes les commandes](../commands.md)
