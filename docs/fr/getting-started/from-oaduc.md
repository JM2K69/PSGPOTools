# Venir d'OADUC

OADUC (Open Active Directory Users and Computers) était un module à part, dérivé de HGPM pour les objets
d'un domaine. Il fait maintenant partie de HGPM : ses consoles sont dans
[la fenêtre HGPM](../features/start-hgpm.md), ses commandes à côté de celles des GPO. OADUC n'est plus développé
à part.

## Installer HGPM

```powershell
Install-PSResource -Name HGPM
Import-Module HGPM
Start-HGPM
```

Les deux modules peuvent être installés ensemble, leurs commandes n'ont pas les mêmes noms. Une fois que
vous avez dans HGPM ce qu'il vous faut : `Uninstall-PSResource -Name OADUC`.

## Les commandes

Une commande garde son verbe et ses paramètres : `OADUC` devient `PSGPO` dans son nom. `Get-OADUCObject`
est [`Get-PSGPOObject`](../reference/commands/get-psgpoobject.md), `New-OADUCUser` est
[`New-PSGPOUser`](../reference/commands/new-psgpouser.md). Les consoles ont leurs propres noms :

| OADUC | HGPM |
|---|---|
| `Start-OADUC` | [`Start-HGPM`](../reference/commands/start-hgpm.md) |
| `Show-OADUCUsersAndComputers` | [`Show-UsersAndComputersAvalonia`](../reference/commands/show-usersandcomputersavalonia.md) |
| `Show-OADUCPasswordSettings` | [`Show-PSOManagerAvalonia`](../reference/commands/show-psomanageravalonia.md) |
| `Show-OADUCDelegation` | [`Show-DelegationAvalonia`](../reference/commands/show-delegationavalonia.md) |
| `Show-OADUCDnsManager` | [`Show-DnsManagerAvalonia`](../reference/commands/show-dnsmanageravalonia.md) |
| `Show-OADUCDhcpManager` | [`Show-DhcpManagerAvalonia`](../reference/commands/show-dhcpmanageravalonia.md) |
| `Show-OADUCSitesAndServices` | [`Show-SitesAndServicesAvalonia`](../reference/commands/show-sitesandservicesavalonia.md) |
| `Show-OADUCDirectoryEditor` | [`Show-DirectoryEditorAvalonia`](../reference/commands/show-directoryeditoravalonia.md) |
| `Show-OADUCAuditLog` | [`Show-AuditLogAvalonia`](../reference/commands/show-auditlogavalonia.md) |
| `Show-OADUCConfiguration` | [`Show-ConfigurationAvalonia`](../reference/commands/show-configurationavalonia.md) |

## La configuration du domaine

HGPM retrouve les rôles de la délégation et les serveurs DHCP qu'OADUC a écrits dans le domaine, dans
`SYSVOL\<domaine>\OADUC\Configuration.psd1`, et les utilise avec ceux de sa propre configuration,
`SYSVOL\<domaine>\PSGPOTools\Configuration.psd1` : il n'y a rien à recopier.

- **Le même nom dans les deux** : le rôle, ou le serveur, de HGPM est celui utilisé (`-Verbose` nomme
  celui d'OADUC laissé de côté).
- **La première modification d'un rôle ou d'un serveur DHCP** dans HGPM, par un administrateur du domaine,
  copie tous les rôles et tous les serveurs d'OADUC dans la configuration de HGPM, qui ne lit plus ceux
  d'OADUC (`Oaduc.Read` vaut alors `$false`) : un rôle supprimé ne revient pas. `-WhatIf` le dit avant.
- **HGPM n'écrit jamais la configuration d'OADUC** : OADUC la retrouve, s'il sert encore quelque part.
- **Une configuration d'OADUC illisible**, ou qui contient une valeur fausse, est laissée de côté en
  entier : un avertissement, et les consoles, disent pourquoi ; ceux de HGPM servent comme avant.

```powershell
(Get-PSGPOConfiguration).Oaduc                             # ce que HGPM a trouvé, ou pourquoi il ne le lit pas
Get-PSGPODelegationRole | Format-Table Name, Source        # Source : HGPM ou OADUC
```

Les rôles déjà accordés dans le domaine ne demandent rien : ce sont des autorisations de l'annuaire, HGPM
retrouve qui les a. Les mots de passe de Kea et les clés d'ISC dhcpd ne sont dans aucune des deux
configurations : ils sont redemandés.

Les autres paramètres d'OADUC (son journal d'audit, ses tiers, ce qu'une console masque) ne sont pas lus :
ils se règlent dans [la fenêtre de la configuration](../features/configuration.md).

## Le journal d'audit et les add-ons

- Les modifications écrites par OADUC sont affichées avec celles de HGPM, par [la fenêtre du journal
  d'audit](../features/audit-log.md#les-modifications-doaduc) et par
  [`Get-PSGPOAuditLog`](../reference/commands/get-psgpoauditlog.md) : **Module** dit lequel des deux a
  écrit une modification. HGPM les lit sur un partage commun aux deux, et dans le dossier d'OADUC quand il
  a le sien.
- [La rétention](../features/audit-log.md#retention-et-archives) de HGPM archive aussi les anciens mois
  d'OADUC, dans des archives à part.
- Un add-on d'OADUC n'est pas chargé par HGPM : il est fait pour l'un des deux.
