# Get-GPResultantSetOfPolicy

Writes in a file the report of the policy a computer and a user applied (RSoP).

_L'aide de la commande, telle que `Get-Help Get-GPResultantSetOfPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-GPResultantSetOfPolicy -Path <string> -ReportType <string> [-Computer <string>] [-User <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPResultantSetOfPolicy of the GroupPolicy module of Microsoft: with -Computer its computer part, with -User the part of this user, with both or with none of them the two parts. As with Microsoft's command it is what was logged, not a modeling.

On Windows the report is the one of gpresult. The part of a computer needs an administrator, and the firewall of another computer has to let RSoP through.

On Linux this computer only is read, by samba-gpupdate as root, and the user part needs -User. The XML has the elements of the one of gpresult for what samba-gpupdate says: the GPOs applied and their order, not the denied ones, nor the versions, the links, the groups and the extensions; the settings are in elements of HGPM. Html is a page of HGPM. Namespace is empty.

## Paramètres

### -Computer

The computer: name, DNS name, DOMAIN\name or contoso.com\name; this one by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -User

The user: name or DOMAIN\name; the one of the session by default, on Windows.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -Path

File to write the report in; it is overwritten.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

### -ReportType

Xml or Html.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Get-GPResultantSetOfPolicy -ReportType Html -Path ./rsop.html -Computer srv1.contoso.com
```

### Exemple 2

```powershell
Get-GPResultantSetOfPolicy -ReportType Xml -Path ./rsop.xml -User 'CONTOSO\anna'
```

Get-PSGPOResult -Path ./rsop.xml reads this file.

## Sorties

- `PSGPOGpoResult`

## Voir aussi

- [Get-PSGPOResult](get-psgporesult.md)
- [Toutes les commandes](../commands.md)
