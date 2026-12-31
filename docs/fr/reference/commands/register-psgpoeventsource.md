# Register-PSGPOEventSource

Registers the event source HMAD in the Windows event log of this computer, once.

_L'aide de la commande, telle que `Get-Help Register-PSGPOEventSource -Full` la donne (en anglais)._

## Syntaxe

```powershell
Register-PSGPOEventSource [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

The consoles send each change of the audit log and each error of their technical log to the log of the system (Log.SystemLog of the configuration), for a SIEM: on Windows, the Application event log, source HMAD, an event ID per action. Only an administrator creates an event source: run Register-PSGPOEventSource once per computer, in PowerShell run as an administrator (a deployment script, a GPO startup script). Until then, the consoles of the computer write nothing to the event log, and say so in their technical log.

A computer where only the source of the module up to 0.5.2 is registered (HGPM, the name of HMAD then) goes on writing with it, so that nothing is lost: its events go to the source HMAD once this command has registered it. The source HGPM can then be removed, as an administrator: [System.Diagnostics.EventLog]::DeleteEventSource('HGPM').

On Linux there is nothing to register: the consoles send their events to syslog/journald with logger (tag hmad), as any account may.

## Paramètres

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
Register-PSGPOEventSource
```

### Exemple 2

```powershell
# The events of HMAD, newest first
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'HMAD' } -MaxEvents 20
```

## Sorties

- `PSGPOTools.EventSource`

## Voir aussi

- [Invoke-PSGPOAuditRetention](invoke-psgpoauditretention.md)
- [Toutes les commandes](../commands.md)
