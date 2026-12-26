# New-ADOrganizationalUnit

Makes an organizational unit, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help New-ADOrganizationalUnit -Full` gives it._

## Syntax

```powershell
New-ADOrganizationalUnit [-Name] <string> [-City <string>] [-Country <string>] [-Description <string>] [-DisplayName <string>] [-Instance <Object>] [-ManagedBy <Object>] [-OtherAttributes <hashtable>] [-PassThru] [-Path <string>] [-PostalCode <string>] [-ProtectedFromAccidentalDeletion <bool>] [-State <string>] [-StreetAddress <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Makes an organizational unit in -Path, by default at the root of the domain. As with Microsoft's module it is protected from accidental deletion unless -ProtectedFromAccidentalDeletion $false.

The object is made in one go: when one of its attributes is refused, it is deleted again and the command fails. The change is written to the audit log of HGPM.

## Parameters

### -Name

Name of the organizational unit (its ou), 64 characters at most.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | Yes | 1 | None | Yes |

### -City

City (l).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Country

Country, by its two letters (c).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Description

Description (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -DisplayName

Display name (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Instance

An object whose properties are taken for the new one (a template): an organizational unit Get-ADOrganizationalUnit returned. -Name and the other parameters come before it. The names of the template are not taken.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | Yes |

### -OtherAttributes

Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Path

Distinguished name of the container of the organizational unit. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -PostalCode

Postal code (postalCode).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -ProtectedFromAccidentalDeletion

Protects it from accidental deletion: the default. $false does not.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | Yes |

### -State

State or province (st).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -StreetAddress

Street address (streetAddress for a user, street for an organizational unit).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | Yes |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `PSCredential` | No | Named | None | No |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -WhatIf

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Confirm

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

## Examples

### Example 1

```powershell
New-ADOrganizationalUnit -Name Paris -Path 'OU=Sites,DC=example,DC=com' -City Paris -Country FR
```

Makes a protected organizational unit.

### Example 2

```powershell
New-ADOrganizationalUnit -Name Test -ProtectedFromAccidentalDeletion $false
```

Makes one at the root of the domain that can be deleted at once.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADOrganizationalUnit`

## Related

- [New-PSGPOOrganizationalUnit](new-psgpoorganizationalunit.md)
- [Remove-ADOrganizationalUnit](remove-adorganizationalunit.md)
- [All the commands](../commands.md)
