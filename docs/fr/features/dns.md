# Gestionnaire DNS

`Show-DnsManagerAvalonia` (ou **DNS** dans la [fenêtre HGPM](start-hgpm.md), `Start-HGPM`) ouvre la console du
**DNS** du domaine, comme le *Gestionnaire DNS* de Windows (dnsmgmt.msc) : les zones intégrées à
Active Directory et leurs enregistrements, lus et écrits en LDAP, pour les domaines Windows et Samba
AD de la même façon, depuis Windows ou Linux.

```powershell
Show-DnsManagerAvalonia                                          # le domaine de l'ordinateur
Show-DnsManagerAvalonia -Server dc.hardenbox.labo -Zone hardenbox.labo   # Linux : un ticket Kerberos d'abord (kinit)
```

Une zone intégrée à Active Directory est un objet `dnsZone` de l'annuaire, à l'un de trois
endroits : la partition d'application **DomainDnsZones** (répliquée vers tous les serveurs DNS du
domaine), **ForestDnsZones** (de la forêt : `_msdcs` y est), ou `CN=MicrosoftDNS,CN=System` du
domaine (tous les contrôleurs de domaine du domaine, comme Windows 2000 les gardait). Chaque
enregistrement est une valeur de l'attribut `dnsRecord` d'un objet `dnsNode` de la zone, ses
propriétés celles de `dNSProperty` ([MS-DNSP]). Le serveur DNS des contrôleurs de domaine les sert
depuis là : celui de Samba AD lit l'annuaire à chaque requête ; celui de Windows le relit
régulièrement, toutes les 3 minutes par défaut.

HGPM écrit les enregistrements et les propriétés des zones dans l'annuaire seulement, jamais par le
RPC du serveur DNS (deux opérations sur un domaine Windows font exception :
[où une zone est stockée](#stockage)) : une modification est servie aussitôt par Samba AD, et par
Windows une fois qu'il a relu l'annuaire. La console, ses fenêtres et
les commandes le disent sur un domaine Windows. Sur le labo Windows, une nouvelle zone a été servie
après 81 secondes, une modification de son SOA après 3 minutes, une zone supprimée n'était plus
servie après 6 minutes ; le serveur DNS de Windows incrémente lui-même le numéro de série d'une zone
quand il la charge.

## L'arborescence et la liste

L'arborescence : le domaine, ses **zones de recherche directe** et **zones de recherche inversée**,
et les dossiers d'une zone, lus quand la zone est sélectionnée. Un enregistrement dont le nom a
plusieurs étiquettes (`_ldap._tcp.Default-First-Site-Name._sites`) apparaît, comme dans le
Gestionnaire DNS, dans des dossiers en partant de la droite (`_sites`, `Default-First-Site-Name`,
`_tcp`) sous sa première étiquette (`_ldap`) ; un nom qui en a d'autres en dessous est un dossier,
ses propres enregistrements y apparaissent *(identique au dossier parent)*. Une zone inverse a aussi
ses dossiers : les enregistrements de `101.1` de `0.10.in-addr.arpa` sont dans le dossier `1`.

![Le Gestionnaire DNS](../assets/screenshots/121-dns-manager.fr.png)

La liste : les zones du domaine ou d'un groupe (leur type, vers quels serveurs elles sont
répliquées), ou les dossiers et enregistrements d'une zone ou d'un dossier :

| Colonne | |
|---|---|
| Nom | la première étiquette de l'enregistrement, ou *(identique au dossier parent)* |
| Type | Source de nom (SOA), Serveur de noms (NS), Hôte (A), Hôte IPv6 (AAAA), Alias (CNAME), Serveur de messagerie (MX), Emplacement du service (SRV), Pointeur (PTR), Texte (TXT) |
| Données | comme les montre le Gestionnaire DNS : `10.0.0.10`, `fs01.corp.contoso.com.`, `[10] mail.contoso.com.`, `[0][100][389] dc01.corp.contoso.com.`, `[214], dc01.corp.contoso.com., hostmaster.corp.contoso.com.` (le numéro de série de la zone, son serveur principal, sa boîte aux lettres) |
| Horodateur | la dernière fois que l'ordinateur qui a inscrit l'enregistrement l'a actualisé (le vieillissement de la zone), ou *statique* |

La ligne sous le nom d'une zone indique son type, vers quels serveurs DNS elle est répliquée, ses
mises à jour dynamiques (aucune, non sécurisées et sécurisées, sécurisées uniquement) et le
vieillissement de ses enregistrements (les intervalles de non-actualisation et d'actualisation). Un
double-clic sur une zone ou un dossier de la liste l'ouvre ; **Actualiser** (F5) relit le domaine,
la zone et le dossier affichés gardés.

![Un dossier de la zone de la forêt](../assets/screenshots/122-dns-manager-folder.fr.png)

La même chose sur un domaine Samba AD, lu depuis Linux avec un ticket Kerberos :

![Le Gestionnaire DNS sur un domaine Samba AD](../assets/screenshots/124-dns-manager-samba.fr.png)

## Enregistrements

Un clic droit donne ce qui peut se faire là où l'on clique, comme dans le Gestionnaire DNS : sur une
zone ou un dossier, dans l'arborescence ou à côté des enregistrements de la liste, **Nouvel hôte (A
ou AAAA)...** (**Nouveau pointeur (PTR)...** dans une zone inversée), **Nouvel alias (CNAME)...**,
**Nouveau serveur de messagerie (MX)...** et **Nouveaux autres enregistrements...** (le type choisi :
NS, PTR, SRV, TXT aussi) ; sur les enregistrements cliqués, **Supprimer** et **Propriétés**.

![Nouvel hôte](../assets/screenshots/125-dns-new-host.fr.png)

La fenêtre d'un enregistrement demande ce que son type exige : le nom sous la zone ou le dossier (le
nom complet affiché à mesure qu'il est tapé ; vide, la zone ou le dossier lui-même), l'adresse d'un
hôte, l'hôte d'un alias, un serveur de messagerie et sa priorité, un service (`_ldap._tcp`) avec sa
priorité, son poids et son port, un texte de plusieurs chaînes (une par ligne), sa durée de vie
(TTL), et **Supprimer cet enregistrement lorsqu'il devient obsolète** (l'enregistrement reçoit un
horodatage, le vieillissement de la zone le supprime une fois obsolète ; sinon il est statique).
**Créer un pointeur d'enregistrement PTR associé** ajoute le pointeur d'un hôte à la zone inversée de
son adresse dans le domaine (la plus précise) ; dans les propriétés, **Mettre à jour
l'enregistrement de pointeur (PTR) associé** le déplace avec l'adresse. Le nom d'un enregistrement ne
change plus une fois créé, comme dans le Gestionnaire DNS.

Un enregistrement est écrit comme le serveur DNS de Windows l'écrit ([MS-DNSP] 2.3.2.2) : une valeur
de `dnsRecord` ajoutée au nœud de son nom (le nœud créé, ou ramené s'il avait été supprimé),
remplacée d'un coup quand il change, retirée quand il est supprimé, le nœud de son dernier
enregistrement marqué supprimé (`dNSTombstoned`, un enregistrement de type 0 avec l'heure de la
suppression) pour que la suppression se réplique. Chaque modification incrémente d'abord le numéro
de série de la zone (son SOA), et l'enregistrement le porte. Un enregistrement que le nœud a déjà est
refusé, de même qu'un alias (CNAME) qui partagerait son nom avec un autre enregistrement, ou un
enregistrement sur un alias ; un enregistrement modifié par quelqu'un d'autre entre-temps aussi
(**Actualiser**). Supprimer demande confirmation, pour un hôte s'il faut supprimer aussi son
pointeur ; la source de nom (SOA) n'est pas supprimée : c'est la zone elle-même, ses **Propriétés**
sont celles de la zone.

## Zones

**Nouvelle zone...** sur le domaine ou sur ses zones de recherche directe ou inversée : une zone
principale stockée dans Active Directory, directe (son nom) ou inversée (son ID réseau,
`10.0.2.0/24`, ou un préfixe IPv6 : son nom affiché), l'étendue de sa réplication (vers les serveurs
DNS de la forêt, du domaine, ou vers tous les contrôleurs de domaine du domaine comme Windows 2000
les gardait), ses mises à jour dynamiques (sécurisées uniquement par défaut). Elle est créée avec sa
source de nom (SOA : le contrôleur de domaine comme serveur principal, `hostmaster.<zone>` comme
responsable, le numéro de série 1) et son serveur de noms (NS).

![Les propriétés d'une zone](../assets/screenshots/126-dns-zone-properties.fr.png)

**Propriétés** d'une zone : son type et l'étendue de sa réplication, ses mises à jour dynamiques,
**Nettoyer les enregistrements de ressources obsolètes** et les intervalles de non-actualisation et
d'actualisation de son vieillissement, et sa source de nom (le serveur principal, le responsable, les
intervalles d'actualisation, de nouvelle tentative, d'expiration et la durée de vie minimale : seul
ce qui a changé est écrit, le numéro de série incrémenté) ; ses serveurs de noms sont ses
enregistrements NS. Les autres propriétés de la zone (`dNSProperty`) sont gardées telles quelles.
**Supprimer** une zone la supprime avec ses enregistrements, après confirmation ; la zone du domaine
et `_msdcs` de la forêt sont nécessaires au fonctionnement du domaine : la console les garde, seul
`Remove-PSGPODnsZone -Force` les supprime.

## Où une zone est stockée { #stockage }

**Modifier l'étendue de réplication...** dans le menu d'une zone (ou **Modifier...** à côté de sa
réplication, dans ses propriétés) la déplace entre les trois partitions : vers tous les serveurs DNS
de la forêt (`ForestDnsZones`), du domaine (`DomainDnsZones`), ou vers tous les contrôleurs de
domaine du domaine (`CN=MicrosoftDNS,CN=System`, comme Windows 2000). Les enregistrements, les
propriétés et les autorisations de la zone la suivent. La console reste utilisable pendant ce temps.

![Modifier l'étendue de réplication d'une zone](../assets/screenshots/167-dns-replication-scope.fr.png)

**Modifier le type de la zone...** (ou **Modifier...** à côté du type) sort une zone principale
d'Active Directory, vers un fichier d'un seul serveur DNS, ou la remet dans la partition choisie. Les
zones qu'un serveur DNS de Windows garde dans des fichiers sont affichées dans l'arborescence à côté
des autres ; leurs enregistrements ne le sont pas, et la seule action d'une zone principale est
**Modifier le type de la zone...**.

Ce qui fait le travail dépend du contrôleur de domaine auquel la console est connectée :

| | Contrôleur de domaine Windows | Contrôleur de domaine Samba |
|---|---|---|
| Déplacer vers une autre partition | son serveur DNS, sollicité par `Set-DnsServerPrimaryZone -ReplicationScope` depuis Windows, par la même opération de son RPC depuis Linux | HGPM, en LDAP |
| Convertir vers un fichier, ou l'inverse | son serveur DNS, sollicité par `ConvertTo-DnsServerPrimaryZone` depuis Windows, par la même opération de son RPC depuis Linux | impossible : le serveur DNS de Samba garde toutes les zones principales dans Active Directory. HGPM le dit et ne modifie rien |
| Demande | le module `DnsServer` sous Windows (avec `-Credential`, WinRM aussi : TCP 5985), `python3-samba` sous Linux ; les ports TCP 135 et 49152-65535 du contrôleur de domaine ouverts | `python3-samba` sous Linux ; les ports TCP 135, 49152-65535 et 389 (636 avec `-UseSsl`) de chaque contrôleur de domaine ouverts |

Sous Samba, HGPM prend d'abord les dernières modifications des autres contrôleurs de domaine, copie
la zone dans sa nouvelle partition, compare la copie à la zone, la fait répliquer par les autres
contrôleurs de domaine, et alors seulement la met à la place de l'ancienne, qu'il supprime ; les
contrôleurs de domaine répliquent cela aussi. Si l'un d'eux n'envoie pas ses modifications ou ne
reçoit pas la copie (il est arrêté, sa réplication échoue), la zone n'est pas déplacée et la copie est
supprimée. `Move-PSGPODnsZone -IgnoreReplicationError` la déplace quand même : ce contrôleur de domaine
peut ne pas répondre aux noms de la zone jusqu'à sa réplication, et l'ancienne copie est gardée sous
un autre nom quand il a peut-être des modifications que la nouvelle n'a pas. Sur deux contrôleurs de
domaine Samba 4.25, une zone de 1500 noms a été déplacée en 18 secondes, ses noms sans réponse
pendant moins d'un dixième de seconde.

Sous Windows, la zone est recréée sur les autres serveurs DNS une fois la réplication faite : ils
[perdent les réglages de ses transferts de zone](https://learn.microsoft.com/troubleshoot/windows-server/networking/dns-zone-transfer-options-reset)
(les serveurs autorisés, les serveurs secondaires). Notez-les d'abord si un serveur secondaire s'en
sert.

Une zone sortie d'Active Directory n'est que sur un serveur DNS : les autres contrôleurs de domaine
n'y répondent plus, et ses mises à jour dynamiques sécurisées et les autorisations de ses
enregistrements sont perdues. Le serveur DNS de Windows règle les mises à jour d'une telle zone sur
*Non sécurisées et sécurisées*, ce qui laisse n'importe qui modifier ses noms : HGPM les désactive.
Une fois la zone revenue dans Active Directory, choisissez à nouveau *Sécurisées uniquement* dans ses
propriétés. La zone du domaine et `_msdcs` de la forêt sont nécessaires au fonctionnement du domaine :
les fenêtres demandent d'abord de cocher une case, les commandes exigent `-Force`.

Le serveur DNS de Windows découvre une zone créée en LDAP, comme le font HGPM et les autres
contrôleurs de domaine, quand il relit l'annuaire (toutes les 3 minutes par défaut) : d'ici là il ne
peut ni la déplacer ni la convertir, et HGPM le dit.

!!! note "Remarque"
    Testé depuis Windows sur un contrôleur de domaine Windows Server 2025, le seul de son domaine :
    une zone de 155 enregistrements déplacée dans les trois partitions, vers un fichier et retour,
    ses noms toujours résolus. Testé sur un contrôleur de domaine Windows Server 2022 dans un domaine
    créé par Samba : depuis Linux, et depuis Windows sur le contrôleur de domaine lui-même. Pas encore
    testé : depuis un autre ordinateur Windows, ou avec `-Credential`, et avec plusieurs contrôleurs de
    domaine Windows.

```powershell
Move-PSGPODnsZone -Zone apps.corp.contoso.com -Partition Forest
Get-PSGPODnsZone | Where-Object Partition -EQ Legacy | Move-PSGPODnsZone -Partition Domain -WhatIf

# Un contrôleur de domaine Windows seulement : vers un fichier, les zones dans des fichiers, retour dans Active Directory
Convert-PSGPODnsZone -Zone apps.corp.contoso.com -ZoneFile apps.corp.contoso.com.dns -Server dc01.corp.contoso.com
Get-PSGPODnsZone -FileBacked -Server dc01.corp.contoso.com
Convert-PSGPODnsZone -Zone apps.corp.contoso.com -Partition Domain -Server dc01.corp.contoso.com
```

### Un domaine créé par Samba, avec un contrôleur de domaine Windows { #reference-domain }

Samba n'écrit pas un réglage des partitions `DomainDnsZones` et `ForestDnsZones` quand il crée un
domaine : le domaine auquel se réfèrent leurs autorisations (`msDS-SDReferenceDomain`). Il s'en passe ;
un contrôleur de domaine Windows ajouté ensuite, non. Son serveur DNS refuse alors les nouveaux noms
dans les zones de ces partitions, et d'y déplacer ou d'y convertir une zone, quel que soit l'outil qui
le demande. `dcdiag /test:CheckSDRefDom` le signale.

[`Repair-PSGPODnsPartition`](../reference/commands/repair-psgpodnspartition.md) écrit le réglage là où
il manque, sur le maître d'attribution de noms de domaine de la forêt : les autres contrôleurs de domaine
Windows ne le modifient pas, et l'ont une fois la réplication faite. Il le faut une fois pour le domaine,
avec un administrateur de l'entreprise ; la commande ne modifie ni les zones ni leurs enregistrements, et
laisse tel quel un réglage présent :

```powershell
Repair-PSGPODnsPartition -WhatIf    # dit ce qui manque, et n'écrit rien
Repair-PSGPODnsPartition
Sync-PSGPOReplication               # les autres contrôleurs de domaine l'ont aussitôt
```

`Start-HGPM` la recommande dans un bandeau quand le réglage manque et que le compte peut l'écrire. Elle
est facultative : un domaine qui n'a que des contrôleurs de domaine Samba s'en passe, et le bandeau peut
être fermé pour cette fois, ou pour de bon.

Sans ce réglage, HGPM crée quand même les zones et les enregistrements, en LDAP, avec les autorisations
par défaut de leur classe. Connecté à un contrôleur de domaine Windows, dont le serveur DNS déplace et
convertit les zones, il vérifie d'abord le réglage : s'il manque, il ne modifie rien et nomme la commande.
Connecté à un contrôleur de domaine Samba, il déplace une zone sans ce réglage.

La commande a été lancée là où un contrôleur de domaine Samba est le maître d'attribution de noms de
domaine, pas un contrôleur Windows.

### Ce que le serveur DNS de Windows peut refuser

- **Une zone créée à l'instant** : il relit l'annuaire toutes les 3 minutes par défaut, et ne peut ni
  déplacer ni convertir une zone avant. HGPM le dit : réessayez un peu plus tard.
- **Un fichier qui existe déjà** : une zone remise dans Active Directory laisse son fichier sur le
  serveur DNS (`%windir%\System32\dns`), et la conversion suivante vers un fichier de ce nom est
  refusée. Donnez un autre nom, ou supprimez le fichier si rien ne l'utilise.
- **Une zone supprimée** : les serveurs DNS de Windows répondent encore quelques minutes à ses noms, le
  temps de relire l'annuaire.

## Sécurité

Les propriétés d'une zone, et celles d'un enregistrement, ont une page **Sécurité**, comme dans le
Gestionnaire DNS : la page des propriétés d'un objet de la console des utilisateurs et ordinateurs
(son propriétaire, son héritage, ses entrées en mots, et le menu d'un clic droit sur la liste :
Ajouter..., Modifier..., Supprimer, Changer le propriétaire..., l'héritage), pour la zone, ou pour le
nœud de l'enregistrement (les autorisations de tous les enregistrements de son nom). Les entrées dont
une zone hérite viennent de sa partition (`DomainDnsZones`, `ForestDnsZones`) : une partition du DNS
n'hérite de rien du domaine. Les commandes des autorisations prennent une zone ou un nœud par son DN :

![La page Sécurité d'une zone](../assets/screenshots/127-dns-zone-security.fr.png)

```powershell
$zone = 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com'
Get-PSGPOObjectPermission -Identity $zone | Format-Table Principal, Access, AppliesTo, InheritedFrom
Add-PSGPOObjectPermission -Identity $zone -Principal 'GG-DNS-Operators' -Rights GenericAll -AppliesTo Descendants -InheritedObjectType dnsNode
```

## Délégation { #delegation }

**Délégation de contrôle...** dans le menu d'une zone, et du domaine (les zones répliquées dans le
domaine : `CN=MicrosoftDNS` de `DomainDnsZones`), ouvre la fenêtre de la délégation de la console des
utilisateurs et ordinateurs avec les seules tâches du DNS, sans les rôles du domaine (ceux de ses
conteneurs) :

| Tâche | Où | Entrées |
|---|---|---|
| Créer, supprimer et gérer les enregistrements de la zone DNS (`ManageDnsRecords`) | une zone | Créer et supprimer des objets `dnsNode` sur la zone, Contrôle total de ses objets `dnsNode` |
| Gérer la zone DNS : ses propriétés et ses enregistrements (`ManageDnsZone`) | une zone | Lecture, Écriture, Créer et supprimer des objets enfants, Supprimer, sur la zone et en dessous (pas ses autorisations) |
| Créer, supprimer et gérer des zones DNS (`ManageDnsZones`) | `CN=MicrosoftDNS` d'une partition | Créer et supprimer des objets `dnsZone`, Contrôle total de ses zones et de leurs nœuds |

![Délégation de contrôle d'une zone](../assets/screenshots/128-dns-delegation.fr.png)

Une tâche du DNS se délègue là où elle agit : les commandes la refusent sur une unité
d'organisation, et une tâche du domaine sur une zone. La console **Délégation et rôles** montre aussi
qui détient quoi sur les zones ([Qui détient quoi](delegation-and-roles.md#qui-detient-quoi)). Vérifié sur le
labo Samba avec un compte du Tier 1 : refusé pour un enregistrement de la zone de test avant la
délégation ; les enregistrements de la zone délégués, il en ajoute, en modifie et en supprime un (le
serveur DNS y répond), et reste refusé pour les propriétés de la zone. Sur le labo Windows, Windows
lit sur la zone les entrées posées par la tâche.

```powershell
Get-PSGPODnsZone -Name corp.contoso.com | Grant-PSGPODelegation -Principal 'GG-DNS-Operators' -Task ManageDnsRecords
Grant-PSGPODelegation -Identity 'CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com' -Principal 'GG-DNS-Admins' -Task ManageDnsZones
Get-PSGPODelegationTask -Target DnsZone
```

Chaque modification est d'abord soumise aux modules complémentaires, puis écrite dans le journal
d'audit : `AddDnsRecord`, `SetDnsRecord`, `RemoveDnsRecord`, `NewDnsZone`, `SetDnsZone`,
`RemoveDnsZone`, `MoveDnsZone`, `ConvertDnsZone`, `RepairDnsPartition` (ID d'événement
1161-1169).

## Commandes

| Quoi | Commandes |
|---|---|
| Les zones | [`Get-PSGPODnsZone`](../reference/commands/get-psgpodnszone.md), [`New-PSGPODnsZone`](../reference/commands/new-psgpodnszone.md), [`Set-PSGPODnsZone`](../reference/commands/set-psgpodnszone.md), [`Remove-PSGPODnsZone`](../reference/commands/remove-psgpodnszone.md), [`Move-PSGPODnsZone`](../reference/commands/move-psgpodnszone.md), [`Convert-PSGPODnsZone`](../reference/commands/convert-psgpodnszone.md) |
| Les partitions du DNS | [`Repair-PSGPODnsPartition`](../reference/commands/repair-psgpodnspartition.md) |
| Les enregistrements d'une zone | [`Get-PSGPODnsRecord`](../reference/commands/get-psgpodnsrecord.md), [`Add-PSGPODnsRecord`](../reference/commands/add-psgpodnsrecord.md), [`Set-PSGPODnsRecord`](../reference/commands/set-psgpodnsrecord.md), [`Remove-PSGPODnsRecord`](../reference/commands/remove-psgpodnsrecord.md) |

```powershell
Get-PSGPODnsZone | Format-Table Name, Kind, Partition, DynamicUpdate, AgingEnabled
Get-PSGPODnsZone -Name '_msdcs.*' | Get-PSGPODnsRecord -Type SRV | Format-Table HostName, Data

# Un hôte et son pointeur, puis son adresse modifiée, puis supprimé avec son pointeur
Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.1.80 -TimeToLive 600 -CreatePtr
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www | Set-PSGPODnsRecord -Data 10.0.1.81 -UpdatePtr
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www | Remove-PSGPODnsRecord -RemovePtr -Confirm:$false

# Un alias, un serveur de messagerie, un emplacement de service, un texte
Add-PSGPODnsRecord -Zone corp.contoso.com -Name intranet -Type CNAME -Data fs01.corp.contoso.com
Add-PSGPODnsRecord -Zone corp.contoso.com -Name '@' -Type MX -Data mail.corp.contoso.com -Preference 10
Add-PSGPODnsRecord -Zone corp.contoso.com -Name _sip._tcp -Type SRV -Data sip.corp.contoso.com -Port 5060
Add-PSGPODnsRecord -Zone corp.contoso.com -Name '@' -Type TXT -Data 'v=spf1 mx -all'

# Une zone inversée, son vieillissement, puis supprimée
New-PSGPODnsZone -NetworkId 10.0.2.0/24
Set-PSGPODnsZone -Zone 2.0.10.in-addr.arpa -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
Remove-PSGPODnsZone -Zone 2.0.10.in-addr.arpa -Confirm:$false
```
