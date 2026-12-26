# Get-GPRegistryValue

Gets the registry values a GPO sets or deletes (its administrative templates).

_The help of the command, as `Get-Help Get-GPRegistryValue -Full` gives it._

## Syntax

```powershell
Get-GPRegistryValue -Guid <guid> -Key <string> [-ValueName <string>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
Get-GPRegistryValue [[-Name] <string>] -Key <string> [-ValueName <string>] [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPRegistryValue of the GroupPolicy module of Microsoft, from the Registry.pol of the GPO: HKLM\... is its computer configuration, HKCU\... its user configuration. With -ValueName, this value. Without it, all the values of the key, then its subkeys that have something, or under which something has: they have no value, and one can go down with them. PolicyState is Set, or Delete for a value the GPO deletes from the clients.

What differs: the entry that deletes all the values of the key first, which a list writes, is given too, without a value name and with the state Delete.

## Parameters

### -Guid

GUID of the GPO, with or without braces.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Guid` | Yes | Named | None | Yes |

### -Name

Exact display name of the GPO, whatever its case.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | 1 | None | Yes |

### -Key

The registry key: HKLM\..., HKEY_LOCAL_MACHINE\..., HKCU\... or HKEY_CURRENT_USER\... . HKLM or HKCU alone gives the first subkeys.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | Named | None | Yes |

### -ValueName

The value; '' or (default) for the default value of the key.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Domain

DNS name of the domain; the one of the computer by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to read; the PDC emulator of the domain by default.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

## Examples

### Example 1

```powershell
Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies\Microsoft\Windows NT\DNSClient' -ValueName EnableMulticast
```

### Example 2

```powershell
Get-GPRegistryValue -Name 'Workstations' -Key 'HKLM\Software\Policies' | Get-GPRegistryValue -Name 'Workstations'
```

What the GPO has two levels under a key: the subkeys go through the pipeline.

## Outputs

- `PSGPOPolicyRegistrySetting`

## Related

- [Get-PSGPOPolicyRuleSet](get-psgpopolicyruleset.md)
- [All the commands](../commands.md)
