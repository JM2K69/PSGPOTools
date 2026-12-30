# Sync-ADObject

Replicates one object to a domain controller now, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Sync-ADObject -Full` la donne (en anglais)._

## Syntaxe

```powershell
Sync-ADObject [-Object] <Object> [[-Source] <string>] [-Destination] <string> [-PassThru] [-PasswordOnly] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Asks the domain controller of -Destination to take an object from the one of -Source at once, instead of waiting for the replication: a password just reset, an account just created. The command ends once the object is there.

A domain controller of Windows replicates the object alone. One of Samba has no such operation: it replicates the whole naming context the object is in, and the object with it. To replicate everything, between any domain controllers, use Sync-PSGPOReplication. The replication is written to the audit log of HGPM.

## Paramètres

### -Object

The object: a distinguished name or a GUID, or an object another command returned. It may not be on the destination yet; give then its distinguished name, or -Source.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Source

Domain controller the object is taken from: its name or its DNS name. By default, the first partner of the destination that has the naming context of the object.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 2 | Aucune | Non |

### -Destination

Domain controller that takes the object, by its DNS name (dc2.example.com).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 3 | Aucune | Non |

### -PassThru

Returns the object, read on the destination. By default the command returns nothing.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -PasswordOnly

Only the passwords of the object, to a read-only domain controller of Windows, which then keeps them. An error with a domain controller of Samba.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Credential

Account to connect with. By default, the one of the session (Kerberos). Outside Windows its password goes over LDAPS, which this parameter turns on.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | Nommé | Aucune | Non |

### -AuthType

Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential, over LDAPS).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Sync-ADObject -Object 'CN=John Doe,OU=Users,DC=example,DC=com' -Source dc1.example.com -Destination dc2.example.com
```

Replicates a user from dc1 to dc2.

### Exemple 2

```powershell
Get-ADUser -Identity jdoe -Server dc1.example.com | Sync-ADObject -Destination dc2.example.com -PassThru
```

Replicates a user to dc2 from one of its partners, and returns it as dc2 has it.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADObject`

## Voir aussi

- [Sync-PSGPOReplication](sync-psgporeplication.md)
- [Get-ADReplicationPartnerMetadata](get-adreplicationpartnermetadata.md)
- [Toutes les commandes](../commands.md)
