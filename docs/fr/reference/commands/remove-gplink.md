# Remove-GPLink

Deletes a link of a GPO; the GPO itself is kept.

_L'aide de la commande, telle que `Get-Help Remove-GPLink -Full` la donne (en anglais)._

## Syntaxe

```powershell
Remove-GPLink -Guid <guid> -Target <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Remove-GPLink [[-Name] <string>] -Target <string> [-Domain <string>] [-Server <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name, parameters and output (the GPO) as Remove-GPLink of the GroupPolicy module of Microsoft.

No confirmation is asked, as with Microsoft's command: use -WhatIf or -Confirm.

What differs: the links of the sites are read, not deleted, by HGPM.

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

### -Target

Distinguished name of the domain or of the organizational unit the GPO is linked to.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | Nommé | Aucune | Oui |

### -Domain

DNS name of the domain of the GPO; the one of the computer by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Oui |

### -Server

Domain controller to work on; the PDC emulator of the domain by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Remove-GPLink -Name 'Servers - Baseline' -Target 'OU=Servers,DC=contoso,DC=com'
```

### Exemple 2

```powershell
(Get-GPInheritance -Target 'OU=Old,DC=contoso,DC=com').GpoLinks | Remove-GPLink -WhatIf
```

Says which links of an organizational unit would be deleted.

## Sorties

- `PSGPOGpo`

## Voir aussi

- [Remove-PSGPOLink](remove-psgpolink.md)
- [Toutes les commandes](../commands.md)
