# Get-ADDomainControllerPasswordReplicationPolicy

Gets the password replication policy of a read-only domain controller, as the command of the same name of the ActiveDirectory module.

_L'aide de la commande, telle que `Get-Help Get-ADDomainControllerPasswordReplicationPolicy -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-ADDomainControllerPasswordReplicationPolicy [-Identity] <Object> [-Allowed] [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
Get-ADDomainControllerPasswordReplicationPolicy [-Identity] <Object> -Denied [-Server <string>] [-Credential <pscredential>] [-AuthType <string>] [<CommonParameters>]
```

## Description

Gets the users, the computers and the groups whose passwords a read-only domain controller may keep (-Allowed, the default: msDS-RevealOnDemandGroup) or never keeps (-Denied: msDS-NeverRevealGroup). A writable domain controller has no such policy: it is an error. HGPM reads the directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers as a Windows one.

## Paramètres

### -Identity

The read-only domain controller: its name, its DNS name, a distinguished name, a GUID, or what Get-ADDomainController returned.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Object` | Oui | 1 | Aucune | Oui |

### -Allowed

Those whose passwords it may keep. The default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Denied

Those whose passwords it never keeps.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Oui | Nommé | Aucune | Non |

### -Server

Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or the name of its domain. By default, the domain controller HGPM finds for this computer.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | Nommé | Aucune | Non |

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
Get-ADDomainControllerPasswordReplicationPolicy -Identity RODC1 -Allowed
```

Whose passwords a read-only domain controller may keep.

### Exemple 2

```powershell
Get-ADDomainController -Filter 'IsReadOnly -eq $true' | Get-ADDomainControllerPasswordReplicationPolicy -Denied
```

Whose passwords the read-only domain controllers never keep.

## Sorties

- `Microsoft.ActiveDirectory.Management.ADPrincipal`

## Voir aussi

- [Get-PSGPOObject](get-psgpoobject.md)
- [Get-ADDomainController](get-addomaincontroller.md)
- [Toutes les commandes](../commands.md)
