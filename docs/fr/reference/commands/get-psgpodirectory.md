# Get-PSGPODirectory

Reads the domain from Active Directory over LDAP: its OUs, GPOs and GPO links, and its objects.

_L'aide de la commande, telle que `Get-Help Get-PSGPODirectory -Full` la donne (en anglais)._

## Syntaxe

```powershell
Get-PSGPODirectory [[-Server] <string>] [[-Credential] <pscredential>] [[-Port] <int>] [-UseSsl] [-SkipGpo] [<CommonParameters>]
```

## Description

Reads the domain as GPMC shows it: the domain and its organizational units with their GPO links (gPLink, by link order, enforced and disabled links) and blocked inheritance (gPOptions), and the group policy containers (GPOs); and the sites of the forest with their links, read only (CN=Sites of the configuration: their links are changed with GPMC). Works with Windows and Samba domain controllers, from Windows and Linux, through System.DirectoryServices.Protocols.

The configuration of HGPM for the domain (Get-PSGPOConfiguration: SYSVOL\<domain>\ PSGPOTools\Configuration.psd1) is read with it, and used from then on.

As GPMC, the domain is read from its PDC emulator (the fSMORoleOwner of the domain), where the changes go, unless -Server gives another domain controller: a warning then says it, as the other domain controllers replicate the GPOs from the PDC emulator (and Samba does not replicate SYSVOL).

The other objects of the domain (users, groups, computers, contacts and their containers, DNS zones, DHCP servers, sites, delegation) are read when a console or a command asks for them: the same directory serves Show-UsersAndComputersAvalonia, Show-DnsManagerAvalonia, Get-PSGPOObject... With -SkipGpo, the GPOs, their links and the WMI filters are not read, for the consoles and the commands that do not need them.

Its changes are written to the domain: NewGpo creates a GPO with New-GPO of RSAT on Windows (the GroupPolicy module), with samba-tool on Linux (Kerberos), NewLink links a GPO to the domain or an OU over LDAP. Pass it to Show-GPOManagerAvalonia -Directory to manage it in the window.

Authentication:
- Windows: the identity of the session (Kerberos), or -Credential.
- Linux: a Kerberos ticket (kinit user@REALM), which needs the SASL GSSAPI module
(Debian/Ubuntu: libsasl2-modules-gssapi-mit); or -Credential with -UseSsl.
A password is never sent over plain LDAP.

## Paramètres

### -Server

Domain controller to read from: its DNS name (Kerberos needs the name, not the IP address). By default, the PDC emulator of the domain, found by the computer itself when it is a domain controller, else by a domain controller of the domain of the computer (Windows locates one); the domain controller found when the PDC emulator cannot be reached.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | Aucune | Non |

### -Credential

Account to read the directory with, instead of the current identity.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `PSCredential` | Non | 2 | Aucune | Non |

### -UseSsl

LDAPS (port 636). The certificate of the server must be trusted by the system.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Port

LDAP port, when not 389 (636 with -UseSsl).

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `Int32` | Non | 3 | `0` | Non |

### -SkipGpo

Does not read the GPOs, their links, the WMI filters, the links of the sites and the approval workflow: the domain and its objects only, as the consoles of the users, the DNS, the DHCP, the sites and the delegation read it.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

## Exemples

### Exemple 1

```powershell
Show-GPOManagerAvalonia -Directory (Get-PSGPODirectory)
```

### Exemple 2

```powershell
$Directory = Get-PSGPODirectory -SkipGpo
Get-PSGPOObject -Directory $Directory -Identity 'Alice Martin'
```

### Exemple 3

```powershell
# Linux, Samba AD: Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Get-PSGPODirectory -Server dc.hardenbox.labo
```

### Exemple 4

```powershell
Get-PSGPODirectory -Server dc.contoso.com -Credential (Get-Credential) -UseSsl
```

## Sorties

- `GPOToolsDirectory`

## Voir aussi

- [Toutes les commandes](../commands.md)
