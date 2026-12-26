# DHCP

`Show-DhcpManagerAvalonia` (ou **DHCP** dans la [fenêtre HGPM](start-hgpm.md), `Start-HGPM`) ouvre la console des **serveurs
DHCP** du domaine, comme la console *DHCP* de Windows (dhcpmgmt.msc) : leurs étendues, le pool
d'adresses, les baux, les réservations et les options de chacune, leurs stratégies, les définitions
de leurs options et leurs classes, pour trois sortes de serveurs, depuis Windows ou Linux.

```powershell
Show-DhcpManagerAvalonia                                         # le domaine de l'ordinateur
Show-DhcpManagerAvalonia -Server dc.hardenbox.labo               # Linux : un ticket Kerberos d'abord (kinit)
Show-DhcpManagerAvalonia -DhcpServer (Get-PSGPODhcpServer -KeaUri http://kea1:8000/ -KeaCredential (Get-Credential kea-api))
```

## Les serveurs

| Serveur | Lesquels | Comment |
|---|---|---|
| Serveur DHCP de Windows Server | ceux autorisés dans le domaine (`CN=NetServices` de la configuration de la forêt) | son propre RPC ([MS-DHCPM]), avec l'identité de l'utilisateur : `dhcpsapi.dll` sous Windows ; sous Linux le client RPC de Samba (`python3-samba`) avec le ticket Kerberos de l'utilisateur, le port du serveur demandé à son mappeur de points de terminaison (TCP 135), la connexion chiffrée. Ses administrateurs (*Administrateurs DHCP*) le modifient, ses utilisateurs (*Utilisateurs DHCP*) le lisent. |
| Kea | ceux de `Dhcp.Servers` de la [configuration du domaine](../reference/configuration.md#dhcp) | l'API REST de son agent de contrôle : sa configuration lue (`config-get`), un changement vérifié (`config-test`), appliqué (`config-set`) et écrit dans son fichier (`config-write`) ; un changement fait entre-temps par quelqu'un d'autre refusé (l'empreinte de sa configuration). Ses baux avec le hook `lease_cmds`. |
| ISC dhcpd | ceux de `Dhcp.Servers` | ses étendues et options lues dans `dhcpd.conf`, ses baux dans `dhcpd.leases` (sur un partage que les consoles lisent) ; ses réservations ajoutées et supprimées et ses baux libérés par OMAPI (TCP 7911) avec sa clé (HMAC-MD5). `dhcpd.conf` n'est jamais écrit : ses étendues et options se modifient dans le fichier. |

Les secrets ne sont jamais écrits dans la configuration : le mot de passe de l'API de Kea et le
secret de la clé OMAPI sont demandés par la console (**Informations d'identification...** dans le
menu du serveur), gardés pour la session seulement.

Les serveurs Kea et ISC dhcpd qu'[OADUC](../getting-started/from-oaduc.md) a laissés dans sa configuration
du domaine y sont aussi, jusqu'à ce que la première modification d'un serveur ou d'un rôle les copie dans
celle de HGPM.

## L'arborescence et la liste

L'arborescence : les serveurs, leurs étendues, les **Options de serveur**, les **Stratégies**, les
**Définitions d'options** et, sur un serveur de Windows, les **Classes utilisateur et de
fournisseur** ; une étendue son **Pool d'adresses**, ses **Baux d'adresses**, ses **Réservations**
(chacune avec ses options), ses **Options d'étendue** et ses **Stratégies** (chacune avec ses
options). Un serveur est lu quand il est sélectionné ; ce qui l'empêche d'être lu est dit au-dessus
de la liste.

![La console DHCP](../assets/screenshots/135-dhcp-console.fr.png)

La liste : ce que contient le nœud sélectionné, ses colonnes celles de son type :

| Nœud | Colonnes |
|---|---|
| Le domaine | les serveurs : leur nom, leur type, leur version, d'où ils sont lus |
| Un serveur | ses étendues : leur nom (`Étendue [10.0.1.0] Paris - Workstations`), leur état (une étendue inactive grisée), leur plage d'adresses, leur description ; et ses dossiers |
| Une étendue | ses dossiers, et sur la ligne sous son nom son réseau, la durée de ses baux et son état |
| Pool d'adresses | la plage de l'étendue et ses plages d'exclusion |
| Baux d'adresses | l'adresse, le nom, la fin du bail et l'ID unique (l'adresse MAC) de chaque client ; une réservation qu'aucun client ne tient (*Réservation (inactive)*) ; un bail expiré et une adresse refusée (*BAD_ADDRESS*) grisés |
| Réservations | l'adresse, le nom, l'ID unique et la description de chaque réservation |
| Options | les options du serveur, d'une étendue, d'une réservation ou d'une stratégie : `003 Routeur`, leur classe de fournisseur (*Standard* pour les options standard), leurs valeurs, la classe utilisateur et la stratégie auxquelles elles sont données |
| Stratégies | les stratégies du serveur ou d'une étendue par leur ordre de traitement : leur état (une stratégie désactivée grisée), leurs conditions (`Classe utilisateur = IP Phones ET Adresse MAC <> 00-15-5d*`), leur description |
| Définitions d'options | les options que le serveur connaît : leur type, leur classe de fournisseur, standard ou personnalisée, leur description |
| Classes utilisateur et de fournisseur | les classes d'un serveur de Windows : utilisateur ou de fournisseur, ce qu'envoient leurs clients, leur description |

Un double-clic sur un serveur, une étendue, un dossier, une réservation ou une stratégie de la liste
l'ouvre, sur une définition ou une classe ses propriétés ; **Actualiser** (F5) relit les serveurs, le
nœud affiché gardé.

![Les baux d'une étendue](../assets/screenshots/136-dhcp-leases.fr.png)

## Étendues

Un clic droit donne ce qui peut se faire là où l'on clique. Sur un serveur, **Nouvelle étendue...** :
son nom et sa description, sa plage (son réseau d'après l'adresse de début et la longueur du
masque), ses plages d'exclusion (une par ligne), la durée de ses baux, et si elle distribue des
adresses tout de suite. La plage doit être dans le réseau, les exclusions dans la plage ; le réseau
est celui de l'étendue une fois créée.

![Nouvelle étendue](../assets/screenshots/138-dhcp-new-scope.fr.png)

Sur une étendue : **Propriétés** (la même fenêtre, son réseau gardé), **Activer** et **Désactiver**
(une étendue de Windows : une étendue inactive ne distribue pas d'adresse), **Nouvelle
réservation...** et **Supprimer** (l'étendue avec ses réservations, baux et options, après
confirmation). Sur le pool d'adresses, **Nouvelle plage d'exclusion...** : son adresse de début et de
fin (la même adresse pour une seule) ; une plage d'exclusion sélectionnée se supprime, ses adresses
de nouveau distribuées.

## Réservations et baux

**Nouvelle réservation...** sur une étendue ou ses réservations : le nom, l'adresse (dans l'étendue),
l'adresse MAC du client, une description, et sous Windows les clients auxquels elle répond (DHCP,
BOOTP ou les deux). **Ajouter à la réservation** sur un bail en fait une réservation, son adresse, son
nom et son adresse MAC remplis. Sur une réservation : **Configurer les options...**, **Propriétés** et
**Supprimer**. Sur un bail, **Supprimer** : son adresse peut aller à un autre client.

![Un bail devenu réservation](../assets/screenshots/137-dhcp-reservation.fr.png)

## Options

**Configurer les options...** sur les options de serveur, les options d'étendue, une réservation ou
une stratégie : l'option choisie dans la liste des options que le serveur définit (`003 Routeur`,
`006 Serveurs DNS`, `015 Nom de domaine DNS`, `042 Serveurs NTP`, `066 Nom d'hôte du serveur de
démarrage`... et celles de son administrateur), le type de sa valeur dit (une adresse, un nombre, un
texte, un ou plusieurs), ses valeurs une par ligne, vérifiées comme sa définition les veut. Sur un
serveur de Windows, la classe de fournisseur choisit parmi les options qu'elle définit (*Microsoft
Windows 2000 Options*...), la classe utilisateur donne l'option à ses seuls clients : dans une
étendue, Windows la garde comme une stratégie au nom de la classe, dont la condition est cette classe
(comme le fait `Set-DhcpServerv4OptionValue -UserClass`), listée avec les autres stratégies. L'option d'une
réservation prend la place de celle de son étendue, celle d'une étendue celle du serveur. Sur une
option, **Propriétés** et **Supprimer** : les clients la reçoivent du niveau au-dessus.

![Configurer les options](../assets/screenshots/139-dhcp-options.fr.png)

## Stratégies

Une stratégie donne ses options, dans une étendue les adresses de ses plages aussi, aux clients que
ses conditions choisissent. **Nouvelle stratégie...** sur les stratégies du serveur ou d'une étendue :
son nom, sa description, si elle est activée, et ses conditions : pour chaque chose que le client
envoie (sa classe de fournisseur, sa classe utilisateur, son adresse MAC, son identificateur, son nom
de domaine complet, ce qu'ajoute son agent de relais : les informations, l'ID de circuit, l'ID
distant, l'ID d'abonné), si elle est égale à l'une des valeurs ou à aucune ; toutes les conditions
vraies (ET) ou l'une d'elles (OU). Une valeur finissant par `*` vaut pour ce qui commence ainsi, un nom
commençant par `*` pour ce qui finit ainsi ; les classes de Windows se donnent par leur nom. Une
stratégie d'étendue a ses plages d'adresses (dans la plage de l'étendue, sans chevaucher celles d'une
autre stratégie), et peut donner à ses clients une durée de bail à elle.

![Les stratégies d'une étendue](../assets/screenshots/140-dhcp-policies.fr.png)

Sur une stratégie : **Configurer les options...** (les options que reçoivent ses clients),
**Activer** ou **Désactiver**, **Monter** et **Descendre** (la première stratégie dont les
conditions sont vraies donne ses options d'abord ; celles du serveur viennent après celles de
l'étendue), **Propriétés** et **Supprimer** (avec ses options, après confirmation).

| Serveur | Ses stratégies |
|---|---|
| Windows | celles du serveur et de chaque étendue (Windows Server 2012 et suivants) |
| Kea | ses classes de clients : une stratégie s'écrit comme une classe de clients (son test, ses options, sa durée de bail ; ses plages comme des pools gardés pour elle), que son sous-réseau demande ; une classe de clients qu'HGPM n'a pas écrite est affichée, son test gardé |
| ISC dhcpd | ses classes, lues dans `dhcpd.conf` |

![Une stratégie](../assets/screenshots/141-dhcp-policy.fr.png)

## Définitions d'options et classes

Les **Définitions d'options** d'un serveur : les options standard qu'il connaît, et celles que son
administrateur a définies (*Personnalisée*), comme **Définir les options prédéfinies** de la console
DHCP de Windows ou `option-def` de Kea. **Nouvelle définition d'option...** : sa classe de
fournisseur (Windows), son code (224 à 254 pour une option du site), son nom, le type de ses valeurs,
si elle en prend une liste (*Tableau*), sa description, sa valeur par défaut (Windows), les champs
d'un enregistrement (Kea). Sur une définition, **Propriétés** (son nom, sa description et sa valeur
par défaut ; son code et son type restent) et **Supprimer** (pas une standard ; ses valeurs avec
elle). ISC dhcpd : les instructions `option ... code ...` de `dhcpd.conf`, en lecture seule.

![Les définitions d'options d'un serveur](../assets/screenshots/142-dhcp-definitions.fr.png)

Les **Classes utilisateur et de fournisseur** d'un serveur de Windows : ce qu'un client envoie comme
classe utilisateur (option 77) ou classe de fournisseur (option 60), nommé. **Nouvelle classe...** :
son nom, son type, sa description, son ID en texte ou en hexadécimal ; sur une classe, **Propriétés**
(sa description et son ID) et **Supprimer** (pas une que nomme une stratégie). Les stratégies nomment
les classes dans leurs conditions ; **Configurer les options...** donne une option aux clients d'une
classe utilisateur.

## Autorisation

Un serveur DHCP de Windows distribue des adresses dans un domaine une fois autorisé dans son Active
Directory : une entrée de `dhcpServers` de `CN=DhcpRoot` et son objet `dHCPClass`, dans
`CN=NetServices,CN=Services` de la configuration de la forêt, que seuls les administrateurs de la
forêt (*Administrateurs de l'entreprise*) écrivent. **Autoriser un serveur DHCP...** sur le domaine
demande son nom DNS et son adresse ; **Annuler l'autorisation** sur un serveur de Windows le retire,
après confirmation.

Chaque changement est d'abord demandé aux add-ons du domaine, puis écrit dans son journal d'audit :
`NewDhcpScope`, `SetDhcpScope`, `RemoveDhcpScope`, `AddDhcpReservation`, `SetDhcpReservation`,
`RemoveDhcpReservation`, `RemoveDhcpLease`, `SetDhcpOption`, `RemoveDhcpOption`,
`AuthorizeDhcpServer`, `UnauthorizeDhcpServer`, `AddDhcpOptionDefinition`, `SetDhcpOptionDefinition`,
`RemoveDhcpOptionDefinition`, `AddDhcpClass`, `SetDhcpClass`, `RemoveDhcpClass`, `NewDhcpPolicy`,
`SetDhcpPolicy`, `RemoveDhcpPolicy` (ID d'événement 1171-1190). Un serveur hors d'un
domaine (`-DhcpServer`) n'a pas de journal d'audit : ses changements sont écrits dans le journal
de HGPM seulement.

## Commandes

| Quoi | Commandes |
|---|---|
| Les serveurs | [`Get-PSGPODhcpServer`](../reference/commands/get-psgpodhcpserver.md), [`Register-PSGPODhcpServer`](../reference/commands/register-psgpodhcpserver.md), [`Unregister-PSGPODhcpServer`](../reference/commands/unregister-psgpodhcpserver.md) |
| L'autorisation | [`Get-PSGPODhcpAuthorizedServer`](../reference/commands/get-psgpodhcpauthorizedserver.md), [`Add-PSGPODhcpAuthorizedServer`](../reference/commands/add-psgpodhcpauthorizedserver.md), [`Remove-PSGPODhcpAuthorizedServer`](../reference/commands/remove-psgpodhcpauthorizedserver.md) |
| Les étendues | [`Get-PSGPODhcpScope`](../reference/commands/get-psgpodhcpscope.md), [`New-PSGPODhcpScope`](../reference/commands/new-psgpodhcpscope.md), [`Set-PSGPODhcpScope`](../reference/commands/set-psgpodhcpscope.md), [`Remove-PSGPODhcpScope`](../reference/commands/remove-psgpodhcpscope.md) |
| Les réservations et les baux | [`Get-PSGPODhcpReservation`](../reference/commands/get-psgpodhcpreservation.md), [`Add-PSGPODhcpReservation`](../reference/commands/add-psgpodhcpreservation.md), [`Set-PSGPODhcpReservation`](../reference/commands/set-psgpodhcpreservation.md), [`Remove-PSGPODhcpReservation`](../reference/commands/remove-psgpodhcpreservation.md), [`Get-PSGPODhcpLease`](../reference/commands/get-psgpodhcplease.md), [`Remove-PSGPODhcpLease`](../reference/commands/remove-psgpodhcplease.md) |
| Les options | [`Get-PSGPODhcpOption`](../reference/commands/get-psgpodhcpoption.md), [`Set-PSGPODhcpOption`](../reference/commands/set-psgpodhcpoption.md), [`Remove-PSGPODhcpOption`](../reference/commands/remove-psgpodhcpoption.md) |
| Les définitions d'options | [`Get-PSGPODhcpOptionDefinition`](../reference/commands/get-psgpodhcpoptiondefinition.md), [`Add-PSGPODhcpOptionDefinition`](../reference/commands/add-psgpodhcpoptiondefinition.md), [`Set-PSGPODhcpOptionDefinition`](../reference/commands/set-psgpodhcpoptiondefinition.md), [`Remove-PSGPODhcpOptionDefinition`](../reference/commands/remove-psgpodhcpoptiondefinition.md) |
| Les classes | [`Get-PSGPODhcpClass`](../reference/commands/get-psgpodhcpclass.md), [`Add-PSGPODhcpClass`](../reference/commands/add-psgpodhcpclass.md), [`Set-PSGPODhcpClass`](../reference/commands/set-psgpodhcpclass.md), [`Remove-PSGPODhcpClass`](../reference/commands/remove-psgpodhcpclass.md) |
| Les stratégies | [`Get-PSGPODhcpPolicy`](../reference/commands/get-psgpodhcppolicy.md), [`New-PSGPODhcpPolicy`](../reference/commands/new-psgpodhcppolicy.md), [`Set-PSGPODhcpPolicy`](../reference/commands/set-psgpodhcppolicy.md), [`Remove-PSGPODhcpPolicy`](../reference/commands/remove-psgpodhcppolicy.md) |

```powershell
# Les étendues des serveurs DHCP du domaine
Get-PSGPODhcpServer | Get-PSGPODhcpScope | Format-Table ScopeId, Name, State, StartRange, EndRange

# Une étendue, son routeur, puis les baux de ses imprimantes devenus réservations
$dhcp = Get-PSGPODhcpServer -ComputerName dhcp1.corp.contoso.com
$scope = $dhcp | New-PSGPODhcpScope -ScopeId 10.0.4.0 -PrefixLength 24 -StartRange 10.0.4.50 -EndRange 10.0.4.250 -Name 'Lyon - Workstations'
$scope | Set-PSGPODhcpOption -OptionId 3 -Value 10.0.4.1
$scope | Get-PSGPODhcpLease | Where-Object HostName -Like 'lyo-prn-*' | Add-PSGPODhcpReservation

# Une classe de téléphones, leur stratégie dans l'étendue : leur propre plage et serveur de démarrage
$dhcp | Add-PSGPODhcpClass -Name 'IP Phones' -Type User -Data PHONE
$phones = $scope | New-PSGPODhcpPolicy -Name Phones -UserClass EQ, 'IP Phones' -Range 10.0.4.220-10.0.4.239 -PassThru
$phones | Set-PSGPODhcpOption -OptionId 66 -Value tftp.corp.contoso.com

# Kea et ISC dhcpd dans la configuration du domaine, sans leurs secrets
Register-PSGPODhcpServer -Name 'Kea Lyon' -KeaUri http://kea1.corp.contoso.com:8000/ -UserName kea-api
Register-PSGPODhcpServer -Name 'ISC Lille' -OmapiHost isc1.corp.contoso.com -KeyName omapi_key -ConfigurationPath '\\isc1\dhcp\dhcpd.conf' -LeasesPath '\\isc1\dhcp\dhcpd.leases'
```
