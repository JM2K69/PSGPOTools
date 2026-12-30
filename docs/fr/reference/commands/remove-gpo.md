# Remove-GPO

Deletes a GPO of the domain, and its links.

_L'aide de la commande, telle que `Get-Help Remove-GPO -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-GPO -Guid <guid> [-Domain <string>] [-Server <string>] [-KeepLinks] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPO [[-Name] <string>] [-Domain <string>] [-Server <string>] [-KeepLinks] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name and parameters as Remove-GPO of the GroupPolicy module of Microsoft: the links of the GPO in its domain are deleted, then its container in the directory and its folder in SYSVOL. A link the account has no right to delete remains, with a warning, and the GPO is deleted all the same.

As with Microsoft's command the GPO is not backed up first: Remove-PSGPO does it, and lets the GPO be created again.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: the links of the GPO to the sites of the forest are deleted too, when the account can; those in the other domains remain, as with Microsoft's command. The Default Domain Policy and the Default Domain Controllers Policy are never deleted.

## Paramètres

### -Guid

GUID of the GPO, with or without braces.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Guid` | Oui | Nommé | Aucune | Oui |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -KeepLinks

Deletes the GPO only: its links remain, to a GPO that does not exist anymore.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -WhatIf

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Confirm

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Remove-GPO -Name 'Test'
```

### Exemple 2

```powershell
Get-GPO -All | Where-Object DisplayName -Like 'Test *' | Remove-GPO -WhatIf
```

Says which GPOs would be deleted.

## Sorties

- `System.Void`

## Voir aussi

- [Remove-PSGPO](remove-psgpo.md)
- [Toutes les commandes](../commands.md)
