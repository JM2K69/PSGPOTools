# Set-ADOrganizationalUnit

Changes an organizational unit, as the command of the same name of the ActiveDirectory module.

_The help of the command, as `Get-Help Set-ADOrganizationalUnit -Full` gives it._

## Syntax

```powershell
Set-ADOrganizationalUnit [-Identity] <Object> [-City <string>] [-Country <string>] [-Description <string>] [-DisplayName <string>] [-ManagedBy <Object>] [-PostalCode <string>] [-ProtectedFromAccidentalDeletion <bool>] [-State <string>] [-StreetAddress <string>] [-Add <hashtable>] [-Remove <hashtable>] [-Replace <hashtable>] [-Clear <string[]>] [-PassThru] [-Partition <string>] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
Set-ADOrganizationalUnit -Instance <Object> [-PassThru] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Changes the properties of an organizational unit, and its protection from accidental deletion.

What has a parameter is changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its attribute.

-Instance takes an object a Get-AD command returned whose properties were changed, and writes only those: a property that was not read is not on the object, and cannot be set there. The change is written to the audit log of HGPM.

## Parameters

### -Identity

The organizational unit: a distinguished name or a GUID, or an object another command returned.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | 1 | None | Yes |

### -Instance

An object Get-ADOrganizationalUnit returned, with its properties changed: those changed are written.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | Yes | Named | None | No |

### -City

City (l).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Country

Country, by its two letters (c).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Description

Description (description).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -DisplayName

Display name (displayName).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ManagedBy

User or group that manages the object: a distinguished name, a GUID, a SID, an account name or an object.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Object` | No | Named | None | No |

### -PostalCode

Postal code (postalCode).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -ProtectedFromAccidentalDeletion

Protects the object from accidental deletion, or no longer with $false.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Nullable`1` | No | Named | None | No |

### -State

State or province (st).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -StreetAddress

Street address (streetAddress for a user, street for an organizational unit).

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

### -Add

Values to add to attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -Remove

Values to remove from attributes, by their LDAP names.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -Replace

Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone = '01', '02' }. An empty value is an error: use -Clear.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `Hashtable` | No | Named | None | No |

### -Clear

LDAP names of the attributes to empty.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String[]` | No | Named | None | No |

### -PassThru

Returns the object. By default the command returns nothing.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `SwitchParameter` | No | Named | None | No |

### -Partition

Distinguished name of the naming context where -Identity is looked for when it is not a distinguished name. By default, the domain.

| Type | Required | Position | Default value | Accepts pipeline input |
|---|---|---|---|---|
| `String` | No | Named | None | No |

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
Set-ADOrganizationalUnit -Identity 'OU=Paris,OU=Sites,DC=example,DC=com' -ProtectedFromAccidentalDeletion $false
```

Lets an organizational unit be deleted.

### Example 2

```powershell
Get-ADOrganizationalUnit -Filter 'City -eq "Paris"' | Set-ADOrganizationalUnit -Country FR
```

Writes the country of the organizational units of a city.

## Outputs

- `Microsoft.ActiveDirectory.Management.ADOrganizationalUnit`

## Related

- [Set-PSGPOObject](set-psgpoobject.md)
- [Get-ADOrganizationalUnit](get-adorganizationalunit.md)
- [All the commands](../commands.md)
