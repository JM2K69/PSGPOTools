# Get-GPResultantSetOfPolicy

Writes in a file the report of the policy a computer and a user applied (RSoP).

_The help of the command, as `Get-Help Get-GPResultantSetOfPolicy -Full` gives it._

## Syntax

```powershell
Get-GPResultantSetOfPolicy -Path <string> -ReportType <string> [-Computer <string>] [-User <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPResultantSetOfPolicy of the GroupPolicy module of Microsoft: with -Computer its computer part, with -User the part of this user, with both or with none of them the two parts. As with Microsoft's command it is what was logged, not a modeling.

On Windows the report is the one of gpresult. The part of a computer needs an administrator, and the firewall of another computer has to let RSoP through.

On Linux this computer only is read, by samba-gpupdate as root, and the user part needs -User. The XML has the elements of the one of gpresult for what samba-gpupdate says: the GPOs applied and their order, not the denied ones, nor the versions, the links, the groups and the extensions; the settings are in elements of HGPM. Html is a page of HGPM. Namespace is empty.

## Parameters

### -Computer

The computer: name, DNS name, DOMAIN\name or contoso.com\name; this one by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -User

The user: name or DOMAIN\name; the one of the session by default, on Windows.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Path

File to write the report in; it is overwritten.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

### -ReportType

Xml or Html.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | No |

## Examples

### Example 1

```powershell
Get-GPResultantSetOfPolicy -ReportType Html -Path ./rsop.html -Computer srv1.contoso.com
```

### Example 2

```powershell
Get-GPResultantSetOfPolicy -ReportType Xml -Path ./rsop.xml -User 'CONTOSO\anna'
```

Get-PSGPOResult -Path ./rsop.xml reads this file.

## Outputs

- `PSGPOGpoResult`

## Related

- [Get-PSGPOResult](get-psgporesult.md)
- [All the commands](../commands.md)
