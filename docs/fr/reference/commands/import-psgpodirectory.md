# Import-PSGPODirectory

Reads a domain, its OUs, GPOs, GPO links and objects from a JSON description.

_L'aide de la commande, telle que `Get-Help Import-PSGPODirectory -Full` la donne (en anglais)._

## Syntaxe

```powershell
Import-PSGPODirectory [-Path] <string> [<CommonParameters>]
```

## Description

The directory is described in a JSON file instead of being read from Active Directory: for the tests, a demonstration of the consoles, a domain not reachable. The changes made in the consoles (new GPOs, new links, new objects) stay in memory.

JSON format:
domain               DNS name of the domain (required)
netBiosName          NetBIOS name of the domain (CORP)
domainSid            SID of the domain: the SIDs of the objects given by their rid
description          description of the domain
gpos                 [ { name (required), id, userVersion, computerVersion,
userEnabled, computerEnabled } ]
links                links of the domain, by link order (1 first): either the GPO name
or { gpo, enabled, enforced }
containers           containers below the domain: [ { name (required), kind
(Container, the default, or Builtin), description, advanced,
objects } ]
organizationalUnits  [ { name (required), description, blockInheritance, links,
organizationalUnits, objects } ]
objects              the objects of a container: [ { class (required: user, group,
computer or contact), name (required), description, rid or sid,
advanced, and by class:
user: samAccountName, userPrincipalName, displayName, givenName,
surname, mail, disabled, locked, passwordNeverExpires, memberOf;
group: samAccountName, scope (Global, DomainLocal, Universal),
security (true by default), builtin, mail, managedBy, memberOf;
computer: samAccountName, dnsHostName, operatingSystem,
operatingSystemVersion, disabled, domainController, memberOf,
laps: { kind (Windows, the default, or Legacy), account,
password, updated, expiration (ISO 8601 times), encrypted,
history (the passwords kept before: [ { password, updated } ]) };
contact: displayName, givenName, surname, mail, memberOf } ]
passwordPolicy       the password policy of the domain: { minPasswordLength,
passwordHistoryCount, complexityEnabled,
reversibleEncryptionEnabled, minPasswordAgeDays,
maxPasswordAgeDays, lockoutThreshold, lockoutDurationMinutes,
lockoutObservationWindowMinutes }; those of a new domain by default
passwordPolicies     the fine-grained password policies (PSO): [ { name (required),
precedence (required), id, the settings of passwordPolicy,
description, protectedFromAccidentalDeletion, appliesTo (account
names or distinguished names of users and groups) } ]
lapsSchema           the LAPS the schema has: [ Windows, Legacy ]; none by default
dns                  the DNS zones integrated in Active Directory: { zones: [ { name,
partition (Domain, the default, Forest or Legacy), dynamicUpdate
(None, NonsecureAndSecure, Secure: the default), aging { enabled,
noRefreshHours, refreshHours }, records: [ { name (@ for the
zone), type (A, AAAA, CNAME, MX, NS, PTR, SRV, TXT, SOA...), data
(the address or the host), ttl, timestamp (ISO 8601: a dynamic
record; static without), preference (MX), priority, weight, port
(SRV), text (TXT), and for the SOA serial, primaryServer,
responsiblePerson, refresh, retry, expire, minimumTtl } ] } ] }
sites                the topology of the replication, as Active Directory Sites and
Services shows it: { sites: [ { name, description, location,
universalGroupCaching, servers: [ { name, computer (the name of its
computer object), dnsHostName, description, domainController (true
by default), globalCatalog, readOnly, bridgehead (IP, SMTP),
connections: [ { name, from (a server), generated, enabled (true
by default), description, schedule } ] } ] } ], subnets: [ { name
(10.1.0.0/16), site, description, location } ], transports: { IP:
{ bridgeAllSiteLinks, ignoreSchedules }, SMTP: {...} }, siteLinks:
[ { name, transport (IP, the default, or SMTP), sites, cost (100),
replicationInterval (minutes: 180), changeNotification,
description, schedule } ], siteLinkBridges: [ { name, transport,
siteLinks, description } ] }; a schedule is { default (the
quarters of each hour it replicates in, 0 to 15: 15), hours: [ {
days (0 Sunday to 6 Saturday), from, to (hours UTC), value } ] }.
Without it, one site, Default-First-Site-Name, with the domain
controllers, in the site link DEFAULTIPSITELINK. A site takes
links as well, as those of the domain: read only. The sites
alone are a list: [ { name (required), links } ]
owner, permissions, inheritanceDisabled
the permissions of the domain (at the top), of a container, an
organizational unit or an object (in its entry): its owner (an
account; Domain Admins by default), whether it does not inherit
those of its container, and its own entries: [ { principal (an
account name, DOMAIN\name, a well-known name or a SID), type
(Allow, the default, or Deny), rights (GenericAll, GenericRead,
GenericWrite, CreateChild, DeleteChild, ListChildren, Self,
ReadProperty, WriteProperty, DeleteTree, ListObject,
ControlAccess, Delete, ReadControl, WriteDacl, WriteOwner),
objectType (a class, attribute, property set, extended right or
validated write: its name or GUID), appliesTo (This, the
default, ThisAndDescendants, Descendants, Children,
ThisAndChildren), inheritedObjectType (the class of the
descendants it applies to) } ]; the entries of the containers
above are inherited as a domain controller does

Three samples are shipped with the module, in Samples: Directory.sample.json (the GPOs), UsersAndComputers.sample.json (the objects, the DNS, the DHCP, the sites) and PasswordPolicy.sample.json (the password policies).

## Paramètres

### -Path

Path of the JSON file.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Oui | 1 | Aucune | Non |

## Exemples

### Exemple 1

```powershell
$Directory = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HGPM).Path) 'Samples' 'Directory.sample.json')
Show-GPOManagerAvalonia -Directory $Directory
```

### Exemple 2

```powershell
$Directory = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HGPM).Path) 'Samples' 'UsersAndComputers.sample.json')
Show-UsersAndComputersAvalonia -Directory $Directory
```

## Sorties

- `GPOToolsDirectory`

## Voir aussi

- [Toutes les commandes](../commands.md)
