# Délégation et rôles

`Show-DelegationAvalonia` (ou **Délégation** dans la [fenêtre HGPM](start-hgpm.md), `Start-HGPM`) ouvre la console de la
**délégation de contrôle** du domaine, son contrôle d'accès par rôles : les **rôles** du domaine, qui
les détient et où, les tâches déléguées, et la **dérive** de ce qui a été attribué. Pour les domaines
Windows et Samba AD, depuis Windows ou Linux.

```powershell
Show-DelegationAvalonia                                         # le domaine de l'ordinateur
Show-DelegationAvalonia -Server dc.hardenbox.labo               # Linux : un ticket Kerberos d'abord (kinit)
Show-DelegationAvalonia -View Assignments                       # s'ouvre sur Qui détient quoi
```

Un **rôle**, ce sont des tâches de l'Assistant Délégation de contrôle et des autorisations propres
sous un nom (Support : réinitialiser les mots de passe et déverrouiller les utilisateurs, lire et
écrire leurs numéros de téléphone). Il est défini une fois pour le domaine, dans sa configuration
(`Delegation.Roles` de [`Configuration.psd1`](../reference/configuration.md#delegation), la même pour
chaque console), puis attribué à des utilisateurs ou des groupes sur des unités d'organisation ou des
conteneurs. Attribuer un rôle pose sur le conteneur les entrées de ses tâches et de ses autorisations
pour le compte, comme le fait [Délégation de contrôle](users-and-computers.md#delegation-de-controle) pour
une tâche : rien d'autre ne le marque. Les rôles que donnent les conteneurs sont relus dans leurs
entrées : un rôle dont toutes les entrées sont là est **attribué** ; un rôle dont une partie
seulement est là est **partiel**.

## Rôles

La vue sur laquelle elle s'ouvre : les rôles du domaine, chacun avec ses tâches et ses autorisations
en bref et le nombre de fois où il est attribué (et combien de ces attributions sont partielles). Le
détail du rôle sélectionné : sa description, ses tâches, ses autorisations propres (en mots, comme
les dit la page [Sécurité](users-and-computers.md#securite)), et les comptes qui le **détiennent**,
sur quel conteneur, attribué ou partiel.

![Rôles](../assets/screenshots/115-delegation-roles.fr.png)

Un clic droit sur la liste ouvre son menu :

| Menu | Pour | Fait |
|---|---|---|
| **Nouveau rôle...** | un administrateur du domaine | un rôle défini dans la fenêtre d'un rôle |
| **Ajouter les rôles prédéfinis** | un administrateur du domaine, tant qu'il en manque | les rôles prédéfinis de HGPM que le domaine n'a pas encore, nommés dans la langue de l'interface |
| **Modifier le rôle...** (ou un double-clic) | un administrateur du domaine | le rôle cliqué modifié dans sa fenêtre |
| **Supprimer le rôle** | un administrateur du domaine | le rôle supprimé après confirmation ; les conteneurs sur lesquels il a été attribué gardent ses entrées |
| **Déléguer ce rôle...** | un compte qui peut modifier le domaine | l'unité d'organisation ou le conteneur choisi dans l'arborescence du domaine, puis la fenêtre Délégation de contrôle avec le rôle coché : les utilisateurs ou groupes auxquels le donner |

Les rôles sont écrits dans la configuration du domaine dans SYSVOL, que seuls ses administrateurs
modifient ; les autres comptes les voient, et les délèguent là où ils peuvent modifier les
autorisations.

Les rôles qu'[OADUC](../getting-started/from-oaduc.md) a laissés dans le domaine sont dans la liste, avec
*d'OADUC* sous leur nom : ils s'attribuent comme les autres. La première modification d'un rôle les copie
tous dans la configuration de HGPM.

![Les rôles d'OADUC dans la liste](../assets/screenshots/165-delegation-roles-oaduc.fr.png)

### Les rôles prédéfinis { #roles-predefinis }

Un domaine commence sans rôle. **Ajouter les rôles prédéfinis** (ou
`New-PSGPODelegationRole -Predefined`) écrit ceux de HGPM qu'il n'a pas encore, d'après leur nom ;
une fois ajoutés, ce sont des rôles comme les autres, modifiés ou supprimés selon les besoins du
domaine :

| Rôle | Tâches et autorisations |
|---|---|
| **Support** | réinitialiser les mots de passe des utilisateurs, les déverrouiller, lire leurs informations |
| **Gestion des comptes** | créer, supprimer et gérer les comptes d'utilisateurs, réinitialiser leurs mots de passe, les déverrouiller |
| **Gestion des groupes** | créer, supprimer et gérer les groupes, modifier leurs membres |
| **Membres des groupes** | modifier les membres des groupes |
| **Techniciens postes** | créer et gérer les ordinateurs, lire leurs mots de passe LAPS et les faire expirer |
| **Lecteurs LAPS** | lire les mots de passe LAPS des ordinateurs (absent quand le schéma n'a pas LAPS) |
| **Lecteurs** | lire toutes les informations des utilisateurs et des comptes inetOrgPerson |
| **Liens de stratégie de groupe** | gérer les liens de stratégie de groupe, le jeu de stratégie résultant (planification et journalisation) |
| **Annuaire** | lire et écrire le numéro de téléphone, le mobile et le bureau des utilisateurs |
| **Comptes utilisateurs** | créer, supprimer et gérer les comptes d'utilisateurs |
| **Groupes** | créer, supprimer et gérer les groupes |
| **Ordinateurs** | créer, supprimer et gérer les comptes d'ordinateurs |
| **Gestion des contacts** | créer, supprimer et gérer les contacts |
| **Jonction au domaine** | joindre des ordinateurs au domaine sur des comptes créés à l'avance : lire et écrire toutes les propriétés de l'unité et de tout ce qu'elle contient, les lister, lire leurs autorisations ; réinitialiser le mot de passe des ordinateurs |
| **Récupération BitLocker** | contrôle total des informations de récupération BitLocker des ordinateurs (absent quand le schéma n'a pas `msFVE-RecoveryInformation`) |
| **Expiration LAPS** | faire expirer les mots de passe LAPS des ordinateurs (absent quand le schéma n'a pas LAPS) |

Ils sont nommés dans la langue de l'interface (Helpdesk, Account managers... en anglais). Les sept
derniers sont ceux d'une [administration en tiers](#administration-en-tiers).

### Les rôles d'une administration en tiers { #administration-en-tiers }

Une administration en tiers sépare le Tier 0 (les contrôleurs de domaine et ce qui les contrôle), le
Tier 1 (les serveurs) et le Tier 2 (les postes de travail et leurs utilisateurs). Ses autorisations
suivent **AGDLP** : les comptes des administrateurs dans des groupes globaux, un par profil d'un
tier (Managers, Administrators, Operators) ; ces groupes globaux dans des groupes de domaine local,
un par fonction d'un tier ; les autorisations données aux seuls groupes de domaine local. Le modèle
de délégation de [HardenAD](https://github.com/LoicVeirman/HardenAD), de Loïc Veirman, est la
source de ces rôles (son `Configs/TasksSequence_HardenAD.xml`, lu au commit `19291d0`) : chaque rôle
prédéfini est l'une de ses fonctions, avec les entrées que HardenAD pose. Une fonction donne les
mêmes entrées dans chaque tier : le tier, c'est le groupe à qui le rôle est attribué et les unités
d'organisation où il l'est. Ci-dessous, une unité du Tier 1 ou du Tier 2 est celle de `Harden_T12`
et de `Harden_TL` (les ressources legacy), sauf mention contraire.

| Rôle | Groupe HardenAD de la fonction (`Tx` : `T1`, `T2`) | Unités de HardenAD où il est attribué |
|---|---|---|
| **Comptes utilisateurs** | `L-S-Tx-DELEG_User - Create and Delete` | Tier 1 : `Services` ; Tier 2 : `Users` ; les deux : `Provisioning\Users` |
| **Comptes utilisateurs** | `L-S-Tx-DELEG_User - Create and Delete (administration)` | `_Administration\UsersTx` et `UsersTxL` |
| **Groupes** | `L-S-T1-DELEG_Group - Create and Delete` | Tier 1 : `Groups` |
| **Groupes** | `L-S-Tx-DELEG_Group - Create and Delete (administration)` | `_Administration\GroupsTx` et `GroupsTxL` |
| **Membres des groupes** | `L-S-T2-DELEG_Group - Manage Membership` | Tier 2 : `Groups` |
| **Ordinateurs** | `L-S-Tx-DELEG_Computer - Create and Delete` | Tier 1 : `Servers` ; Tier 2 : `Workstations` ; les deux : `Provisioning\Computers` |
| **Gestion des contacts** | `L-S-T2-DELEG_Contact - Create and Delete` | Tier 2 : `Contacts` (de `Harden_T12` seulement) |
| **Récupération BitLocker** | `L-S-Tx-DELEG_Group - Manage BitlockerKey` | Tier 1 : `Servers` ; Tier 2 : `Workstations` (de `Harden_T12` seulement) |
| **Jonction au domaine** | `L-S-T0-DELEG_Computer - Join Domain`, `L-S-Tx-...` | Tier 0 : `Servers` et `Workstations` de `Harden_T0` ; Tier 1 : `Servers`, Tier 2 : `Workstations` (de `Harden_T12` seulement) ; les deux : `Provisioning\Computers` |
| **Lecteurs LAPS** | `L-S-Tx-DELEG_LAPS_PwdRead` | Tier 1 : `Servers` ; Tier 2 : `Workstations` |
| **Expiration LAPS** | `L-S-Tx-DELEG_LAPS_PwdReset` | les mêmes |

Les profils de chaque tier détiennent les rôles par les groupes de domaine local dont leur groupe
global est membre :

| Profil (groupe global) | Rôles |
|---|---|
| **Tier 0 Managers** (`G-S-T0_Managers`) | aucun : membres d'Administrateurs de l'entreprise (et de Protected Users), ils contrôlent toute la forêt |
| **Tier 0 Operators** (`G-S-T0_Operators`) | Jonction au domaine sur les serveurs et postes du Tier 0 ; administrateurs locaux des serveurs du Tier 0, par stratégie de groupe |
| **Tier 1 et Tier 2 Operators** | Jonction au domaine, Lecteurs LAPS, Expiration LAPS sur les serveurs (Tier 1) ou les postes (Tier 2) ; leurs administrateurs locaux, par stratégie de groupe |
| **Tier 1 Administrators** | Comptes utilisateurs (les comptes de service), Groupes, Ordinateurs (les serveurs), Récupération BitLocker |
| **Tier 2 Administrators** | Comptes utilisateurs, Membres des groupes, Ordinateurs (les postes), Gestion des contacts, Récupération BitLocker |
| **Tier 1 et Tier 2 Managers** | les rôles des Administrators de leur tier, et Comptes utilisateurs et Groupes sur les unités de leur tier dans `_Administration` |
| **Tier 1 et Tier 2 Legacy Operators** | aucun : administrateurs locaux des serveurs ou postes legacy, par stratégie de groupe |

![Les rôles d'une administration en tiers](../assets/screenshots/143-delegation-tiered-roles.fr.png)

Sur un domaine où HardenAD a été appliqué, les rôles prédéfinis ajoutés, **Qui détient quoi** montre
chacun de ses groupes de délégation détenant son rôle, accordé, sur les unités du tableau ci-dessus :
chaque entrée de ces groupes est celle d'un rôle.

- Les Operators ne créent pas d'ordinateurs : Jonction au domaine n'a pas de création. Ils joignent
  un ordinateur sur le compte qu'un Administrator a créé (HardenAD met `ms-DS-MachineAccountQuota`
  à 0).
- Jonction au domaine donne Lire et Écrire toutes les propriétés sur l'unité et sur tout ce qu'elle
  contient, comme HardenAD : attribuez-le sur des unités d'ordinateurs seulement. HardenAD écrit
  aussi trois entrées de contrôle d'accès pour les écritures validées du nom d'hôte DNS et du nom
  principal de service et pour le jeu de propriétés Restrictions de compte : elles ne donnent rien
  (une écriture validée se donne par son propre droit, pas par le contrôle d'accès) et Écrire toutes
  les propriétés donne déjà ce qu'elles nomment ; le rôle les laisse donc de côté. Une unité que
  HardenAD a déléguée montre Jonction au domaine accordé.
- HardenAD délègue le LAPS legacy (`ms-Mcs-AdmPwd`) ; les rôles LAPS de HGPM donnent Windows LAPS et
  le LAPS legacy, ceux que le schéma a. Si le schéma n'a que Windows LAPS, HardenAD ne donne aucune
  entrée à ses groupes `L-S-Tx-DELEG_LAPS_PwdRead` et `L-S-Tx-DELEG_LAPS_PwdReset` : attribuez-leur
  **Lecteurs LAPS** et **Expiration LAPS** avec HGPM.
- HGPM définit les rôles ; il ne crée ni les groupes ni les unités : attribuez chaque rôle au groupe
  de domaine local de son tier sur ses unités (**Déléguer ce rôle...**, ou `Grant-PSGPODelegation`).

```powershell
New-PSGPODelegationRole -Predefined
$Tier12 = 'OU=Harden_T12,DC=corp,DC=contoso,DC=com'
Grant-PSGPODelegation -Identity "OU=Workstations,$Tier12" -Principal 'L-S-T2-DELEG_Computer - Join Domain' -Role 'Jonction au domaine'
Grant-PSGPODelegation -Identity "OU=Workstations,$Tier12" -Principal 'L-S-T2-DELEG_LAPS_PwdRead' -Role 'Lecteurs LAPS'
Get-PSGPORoleAssignment -SearchBase $Tier12 | Format-Table Role, Principal, State, DistinguishedName
```

## La fenêtre d'un rôle

Son nom, sa description, les tâches qu'il donne (celles de l'assistant de Windows, Déverrouiller les
comptes d'utilisateurs, Créer, supprimer et gérer les comptes d'ordinateurs, et celles de LAPS), et
ses autorisations propres : un clic droit sur leur liste en ajoute, en modifie ou en supprime une
dans la fenêtre d'une entrée, sans son compte (le compte est celui auquel le rôle est attribué). OK
vérifie le rôle (un nom, qui n'est pas celui d'un autre rôle ; une tâche ou une autorisation au
moins), puis écrit les rôles du domaine.

![La fenêtre d'un rôle](../assets/screenshots/117-delegation-role-editor.fr.png)

Les rôles s'attribuent aussi depuis la fenêtre **Délégation de contrôle** des
[utilisateurs et ordinateurs](users-and-computers.md#delegation-de-controle) : ils y sont listés au-dessus
des tâches, et un administrateur du domaine les crée, les modifie et les supprime là par un clic
droit.

## Qui détient quoi { #qui-detient-quoi }

Chaque rôle et chaque tâche que donnent les conteneurs du domaine : le conteneur, le compte, le rôle
ou la tâche, et son état : **Attribué**, ou **Partiel** et combien de ses entrées manquent. Une tâche
d'un rôle attribué au même compte sur le même conteneur est dite par le rôle. Le texte tapé au-dessus
de la liste la filtre par compte, conteneur, rôle ou tâche. Les tâches du DNS que donnent les zones et
les conteneurs des zones y sont aussi, leur dossier un chemin du DNS
(`corp.contoso.com/DomainDnsZones/MicrosoftDNS/corp.contoso.com` ; [DNS](dns.md#delegation)).

![Qui détient quoi](../assets/screenshots/116-delegation-assignments.fr.png)

Sur un domaine Windows Server : les ordinateurs de `CN=Computers` écrivent leur propre mot de passe
LAPS (la tâche pour SELF, attribuée par HGPM), et les administrateurs de chaque tier gèrent les
liens de stratégie de groupe de leur unité d'organisation.

Un rôle partiel, c'est la **dérive** par rapport au rôle : il a été modifié depuis qu'il a été
attribué (une tâche ajoutée), ou une entrée a été supprimée à la main. Ce sont les entrées qui sont
lues, pas un historique : un conteneur qui délègue par l'assistant certaines tâches d'un rôle, et pas
les autres, montre lui aussi le rôle partiel. Les boucliers des [utilisateurs et
ordinateurs](users-and-computers.md) disent plutôt ces tâches : là où un rôle n'est partiel que par
des tâches attribuées en entier (Gérer les liens de stratégie de groupe délégué à un tiers 1 par
l'assistant, le rôle prédéfini Liens de stratégie de groupe défini), le bouclier est vert et nomme
les tâches ; cette console montre toujours le rôle partiel, sa dérive.

Quand des rôles partagent des entrées, les entrées d'un compte sur un conteneur sont dites par le rôle
qui les explique le mieux : un rôle compris dans un rôle plus large attribué là (Support dans Gestion
des comptes) n'est pas listé à part ; des rôles partiels, seul celui qui a le plus d'entrées là, ou
autant mais moins de manquantes.

Un clic droit sur une ligne ouvre son menu, pour un conteneur dont le compte peut modifier les
autorisations :

| Menu | Fait |
|---|---|
| **Attribuer de nouveau les entrées manquantes** | pour un rôle ou une tâche partiels : les entrées qui lui manquent posées sur le conteneur (les autres sont laissées) |
| **Retirer...** | après confirmation, les entrées du rôle ou de la tâche pour le compte supprimées du conteneur |
| **Délégation de contrôle...** | la fenêtre Délégation de contrôle du conteneur de la ligne (ailleurs : d'un conteneur choisi dans l'arborescence) |

Pour un compte qui n'est pas administrateur du domaine, les lignes des conteneurs qu'il ne gère pas
sont grisées, sans ces actions, comme dans les
[utilisateurs et ordinateurs](users-and-computers.md#qui-peut-faire-quoi). Chaque modification est écrite
sur le contrôleur de domaine depuis lequel le domaine est lu, soumise d'abord aux add-ons, puis
écrite dans le journal d'audit (`AddPermission`, `RemovePermission`). **Actualiser** (F5) relit le
domaine, et sa configuration avec lui.

## Commandes

| Quoi | Commandes |
|---|---|
| Les rôles | [`Get-PSGPODelegationRole`](../reference/commands/get-psgpodelegationrole.md), [`New-PSGPODelegationRole`](../reference/commands/new-psgpodelegationrole.md), [`Set-PSGPODelegationRole`](../reference/commands/set-psgpodelegationrole.md), [`Remove-PSGPODelegationRole`](../reference/commands/remove-psgpodelegationrole.md) |
| Attribuer, retirer | [`Grant-PSGPODelegation -Role`](../reference/commands/grant-psgpodelegation.md), [`Revoke-PSGPODelegation -Role`](../reference/commands/revoke-psgpodelegation.md) |
| Qui détient quoi | [`Get-PSGPORoleAssignment`](../reference/commands/get-psgporoleassignment.md) (les rôles), [`Get-PSGPODelegation`](../reference/commands/get-psgpodelegation.md) (les tâches d'un conteneur) |

```powershell
New-PSGPODelegationRole -Name 'Support' -Description 'Mots de passe et déverrouillage' -Task ResetUserPasswords, UnlockUsers `
    -Permission @{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }
Grant-PSGPODelegation -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Role 'Support'
Get-PSGPORoleAssignment -Role 'Support' | Where-Object State -EQ 'Partial'    # la dérive
New-PSGPODelegationRole -Predefined -PassThru | Format-Table Name, Description    # les rôles prédéfinis
```
