# Sites et services

`Show-SitesAndServicesAvalonia` (ou **Sites et services** dans la [fenêtre HGPM](start-hgpm.md), `Start-HGPM`) ouvre la console de
la **topologie de la réplication** de la forêt, comme *Sites et services Active Directory* de Windows
(dssite.msc) : les sites et leurs sous-réseaux, les transports intersites, les liens de sites et leurs
ponts, les serveurs des sites avec leurs NTDS Settings, et les connexions des contrôleurs de domaine.
Lue et écrite en LDAP dans `CN=Sites` de la partition de configuration, pour les forêts Windows et
Samba AD de la même façon, depuis Windows ou Linux.

```powershell
Show-SitesAndServicesAvalonia                                         # la forêt de l'ordinateur
Show-SitesAndServicesAvalonia -Server dc.hardenbox.labo -Site Lyon    # Linux : un ticket Kerberos d'abord (kinit)
```

La partition de configuration est répliquée sur chaque contrôleur de domaine de la forêt : une
modification faite ici atteint les autres par la réplication, comme une faite par dssite.msc. Le
vérificateur de cohérence des connaissances (KCC) de chaque contrôleur de domaine refait ensuite les
connexions dont il a besoin. Les plannings sont en UTC, comme l'annuaire les garde.

## L'arborescence et la liste

L'arborescence : la forêt, **Sites**, ses **Transports intersites** (IP, SMTP), ses **Sous-réseaux**,
et chaque site avec ses **Serveurs** (chaque contrôleur de domaine et ses **NTDS Settings**) et ses
**NTDS Site Settings**. La liste montre ce que contient le nœud sélectionné, ses colonnes celles de sa sorte :

| Nœud | Colonnes |
|---|---|
| Sites | Nom, Type, Emplacement, Description |
| Sous-réseaux | Nom, Site, Emplacement, Description (un sous-réseau sans site grisé) |
| Un transport | ses liens de sites et ses ponts : leurs sites, leur coût, leur intervalle de réplication |
| Serveurs | Nom, Type (contrôleur de domaine, catalogue global, en lecture seule), nom DNS, serveur tête de pont préféré |
| NTDS Settings | les connexions : depuis quel serveur, son site, son transport, faite par le KCC ou à la main (une désactivée grisée) |

La ligne sous le nom d'un nœud dit ce qu'il est : la description et l'emplacement d'un site, ses
sous-réseaux et liens de sites ; si un transport relie tous ses liens de sites et ignore les
plannings ; le générateur de topologie intersite d'un site et la mise en cache de l'appartenance aux
groupes universels. Un double-clic ouvre un dossier, les propriétés des autres ; **Actualiser** (F5)
relit la forêt, le nœud affiché gardé.

![Sites et services](../assets/screenshots/144-sites-and-services.fr.png)

## Modifications

Un clic droit donne ce qui peut être fait là où il est fait, comme dans dssite.msc : **Nouveau
site...**, **Nouveau sous-réseau...**, **Nouveau lien de sites...** et **Nouveau pont entre liens de
sites...** (sur un transport), **Nouvelle connexion de services de domaine Active Directory...**
(sur les NTDS Settings d'un serveur), **Déplacer...** (un serveur vers un autre site), **Renommer**,
**Supprimer** et **Propriétés**.

La fenêtre d'un objet a sa page **Général** (ce que sa sorte a : les liens de sites d'un nouveau site,
le site d'un sous-réseau, les sites, le coût, l'intervalle de réplication et le planning d'un lien de
sites, les liens de sites d'un pont, le serveur depuis lequel une connexion réplique) et sa page
**Sécurité**, comme les propriétés d'un objet. **Modifier le planning...** ouvre la semaine du lien de
sites ou de la connexion, 7 jours et 24 heures en UTC : une case, un jour, une heure ou toute la
semaine peints de la valeur choisie (un lien de sites : disponible ou non ; une connexion : aucune,
une, deux ou quatre fois par heure).

![Les propriétés d'un lien de sites](../assets/screenshots/145-sites-site-link.fr.png)

![Le planning d'un lien de sites](../assets/screenshots/146-sites-schedule.fr.png)

L'annuaire refuse ce que dssite.msc refuse, et HGPM le dit avant :

- un nom de site est une étiquette DNS (lettres, chiffres, traits d'union, 63 caractères au plus) ;
  un sous-réseau est l'adresse de son réseau (`10.0.4.0/24`, `fd00:10::/64`) ;
- un lien de sites relie deux sites au moins, son coût de 1 à 32767, son intervalle de 15 à 10080
  minutes par 15 ; les liens de sites et les ponts d'un transport partagent leurs noms ;
- un site qui a des contrôleurs de domaine, ou le dernier site, n'est pas supprimé ; un site supprimé
  est retiré de ses liens de sites, ses sous-réseaux laissés sans site ;
- un lien de sites supprimé est retiré de ses ponts ; une connexion que le KCC a faite devient une
  connexion faite à la main une fois modifiée, pour que le KCC la laisse telle quelle.

Chaque modification est un plan de modifications d'entrées, écrit d'un coup : en LDAP celles faites
sont défaites quand l'une est refusée, en mémoire tout ou rien. Elle est d'abord soumise aux modules
complémentaires, puis écrite dans le journal d'audit (ID d'événement 1201-1218).

## Répliquer maintenant { #repliquer-maintenant }

La réplication se force depuis le menu d'un clic droit, comme **Répliquer maintenant** de dssite.msc :

| Où | Ce qui réplique |
|---|---|
| Une connexion | le contrôleur de domaine de la connexion, depuis celui qu'elle nomme |
| Un contrôleur de domaine, ou ses NTDS Settings | lui, depuis tous ses partenaires |
| Un site, ou ses Serveurs | chaque contrôleur de domaine du site, depuis tous ses partenaires |
| La forêt, ou Sites | chaque contrôleur de domaine de la forêt, depuis tous ses partenaires |

Une fenêtre liste chaque réplication (le contrôleur de domaine qui prend les modifications, celui qui
les envoie, le contexte de nommage) et son résultat, au fur et à mesure ; **Arrêter** ne demande pas
les suivantes. Un échec n'arrête pas les autres : sa ligne donne l'erreur en mots. Le schéma et la
configuration passent d'abord, puis le domaine, puis les partitions du DNS.

![Répliquer maintenant](../assets/screenshots/168-sites-replicate-now.fr.png)

Les contrôleurs de domaine sont sollicités par leur RPC ([MS-DRSR] `DsReplicaSync`), comme le font
repadmin et `samba-tool drs replicate`, pour Windows et Samba AD de la même façon : depuis Linux avec
`python3-samba`, depuis Windows avec `ntdsapi.dll`, que chaque Windows possède. Le compte a besoin du
droit Synchronisation de la réplication sur les contextes de nommage (les administrateurs du domaine
l'ont), et les ports TCP 135 et 49152-65535 de chaque contrôleur de domaine doivent être ouverts. Une
modification qui traverse plusieurs sites avance d'un saut à chaque fois.

[`Sync-PSGPOReplication`](../reference/commands/sync-psgporeplication.md) fait la même chose depuis
PowerShell ; `Sync-ADObject`, du nom de la commande de Microsoft, réplique un seul objet. Chaque
contrôleur de domaine sollicité est une ligne du journal d'audit (`SyncReplication`, ID d'événement
1219).

```powershell
Sync-PSGPOReplication | Format-Table Destination, Source, Partition, Status, Message
Sync-PSGPOReplication -DomainController DC02 -Source DC01 -Partition 'DC=corp,DC=contoso,DC=com'
Sync-ADObject -Object 'CN=John Doe,OU=Users,DC=corp,DC=contoso,DC=com' -Source dc01.corp.contoso.com -Destination dc02.corp.contoso.com
```

!!! note "Remarque"
    La réplication a été testée entre des contrôleurs de domaine Samba, et entre des contrôleurs de
    domaine Samba et Windows Server 2022, dans les deux sens : depuis Linux, et depuis Windows sur le
    contrôleur de domaine lui-même. Elle ne l'a pas été depuis un autre ordinateur Windows, ni entre deux
    contrôleurs de domaine Windows.

## Commandes

La même chose depuis PowerShell : `Get-PSGPOReplicationSite`, `-Subnet`, `-Transport`, `-SiteLink`,
`-SiteLinkBridge`, `-Server`, `-Connection` lisent la topologie ; `New-`, `Set-` et `Remove-`
modifient les sites, sous-réseaux, liens de sites, ponts et connexions,
`Set-PSGPOReplicationTransport`, `Set-PSGPOReplicationServer` (catalogue global, tête de pont
préférée) et `Move-PSGPOReplicationServer`, avec `-WhatIf` (voir [les commandes](../reference/commands.md#sites-et-services)).

```powershell
New-PSGPOReplicationSite -Name Marseille -SiteLink DEFAULTIPSITELINK
New-PSGPOReplicationSubnet -Name 10.0.4.0/24 -Site Marseille
Set-PSGPOReplicationSiteLink -Identity DEFAULTIPSITELINK -Cost 50 -ReplicationInterval 60
```
