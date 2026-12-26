# Get-GPInheritance

Gets the GPO links of the domain or of an organizational unit, and what it inherits.

_The help of the command, as `Get-Help Get-GPInheritance -Full` gives it._

## Syntax

```powershell
Get-GPInheritance [-Target] <string> [-Domain <string>] [-Server <string>] [<CommonParameters>]
```

## Description

Same name, parameters and output as Get-GPInheritance of the GroupPolicy module of Microsoft: Name, ContainerType, Path, GpoInheritanceBlocked, GpoLinks (the links of the target, by link order) and InheritedGpoLinks (all the enabled links that apply there, its own ones too, the highest precedence first). As with Microsoft's command, Order is the link order of a GPO where it is linked, not its precedence, and the links of the sites are not in it. GpoInheritanceBlocked, and Enabled and Enforced of a link, may be set: the domain is changed.

What differs: a site is accepted too, with its own links.

## Parameters

### -Target

Distinguished name of the domain or of the organizational unit; a site by its name or its distinguished name.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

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
Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com'
```

### Example 2

```powershell
(Get-GPInheritance -Target 'OU=Servers,DC=contoso,DC=com').InheritedGpoLinks | Format-Table DisplayName, Enforced, Target, Order
```

The GPOs that apply to an organizational unit, the one that wins first.

## Outputs

- `PSGPOSom`

## Related

- [Get-PSGPOInheritance](get-psgpoinheritance.md)
- [All the commands](../commands.md)
