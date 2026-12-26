# Invoke-GPUpdate

Makes a computer apply its GPOs now.

_L'aide de la commande, telle que `Get-Help Invoke-GPUpdate -Full` la donne (en anglais)._

## Syntaxe

```powershell
Invoke-GPUpdate [[-Computer] <string>] [[-RandomDelayInMinutes] <int>] [-Force] [-Target <string>] [-AsJob] [-Boot] [-LogOff] [-WhatIf] [-Confirm] [<CommonParameters>]
Invoke-GPUpdate [[-Computer] <string>] [[-RandomDelayInMinutes] <int>] [-Target <string>] [-AsJob] [-Boot] [-LogOff] [-Sync] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Same name and parameters as Invoke-GPUpdate of the GroupPolicy module of Microsoft.

What differs: the GPOs are applied at once, the command waits for the end, and says so when it failed; nothing is scheduled. On Windows, gpupdate on this computer; on another one, the command of Microsoft when RSAT is there, which schedules it with no delay, else gpupdate through PowerShell remoting. On Linux, samba-gpupdate as root, on this computer only, for the computer part: Invoke-PSGPOUpdate -User applies the one of a user.

-RandomDelayInMinutes, -Boot, -LogOff and -Sync are accepted and do nothing, with a warning.

## Paramètres

### -Computer

The computer: name, DNS name, DOMAIN\name or contoso.com\name; this one by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Oui |

### -RandomDelayInMinutes

Not honoured: the GPOs are applied at once, as with 0.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | 2 | `0` | Non |

### -Force

Applies all the settings again, not only those that changed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Target

User or Computer: this part only; the two of them by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

### -AsJob

Gives a job for each computer, and does not wait: Receive-Job says what failed.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Boot

Not honoured: the computer is not restarted.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -LogOff

Not honoured: the user is not logged off.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Sync

Not honoured: the next startup and logon apply the GPOs as they do.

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
Invoke-GPUpdate -Force
```

### Exemple 2

```powershell
'srv1.contoso.com', 'srv2.contoso.com' | Invoke-GPUpdate -Target Computer -RandomDelayInMinutes 0
```

### Exemple 3

```powershell
Get-ADComputer -Filter "Name -like 'SRV*'" | Invoke-GPUpdate -AsJob | Wait-Job | Receive-Job
```

## Sorties

- `System.Void`
- `System.Management.Automation.Job`

## Voir aussi

- [Invoke-PSGPOUpdate](invoke-psgpoupdate.md)
- [Toutes les commandes](../commands.md)
