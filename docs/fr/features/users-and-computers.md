# Utilisateurs et ordinateurs

![La tuile Utilisateurs et ordinateurs](../assets/screenshots/150-tile-users-and-computers.fr.png){ align=right width="170" }

`Show-UsersAndComputersAvalonia` (ou la tuile **Utilisateurs et ordinateurs** de `Start-HGPM`) ouvre
la console des utilisateurs et des ordinateurs d'un domaine, comme Utilisateurs et ordinateurs
Active Directory (dsa.msc) : l'arborescence du domaine à gauche, les conteneurs et les objets du
conteneur sélectionné à droite. Elle fonctionne avec Samba AD et Active Directory, depuis Windows
et Linux, par LDAP.

```powershell
Show-UsersAndComputersAvalonia                                  # le domaine de l'ordinateur
Show-UsersAndComputersAvalonia -Server dc.hardenbox.labo        # Linux : un ticket Kerberos d'abord (kinit)
Show-UsersAndComputersAvalonia -Server dc.contoso.com -Credential (Get-Credential) -UseSsl
```

![La console des utilisateurs et des ordinateurs](../assets/screenshots/96-users-computers.fr.png)

Le domaine est lu avant l'ouverture de la fenêtre : `-Server`, sinon le domaine de l'ordinateur,
depuis son émulateur PDC. Quand il ne peut pas être lu, la fenêtre dit pourquoi, et **Actualiser**
réessaie. La barre d'état donne cet ordinateur, son domaine, le contrôleur de domaine lu et le
compte avec lequel il a été lu, et la version de HGPM.

## L'arborescence et la liste

- **L'arborescence** : le domaine, ses unités d'organisation et ses conteneurs (`CN=Users`,
  `CN=Computers`...), le domaine intégré (Builtin). Le conteneur sélectionné est listé à droite.
- **La liste** : les conteneurs et les objets du conteneur sélectionné, par nom : ses
  utilisateurs, groupes, ordinateurs, contacts et autres objets, leur type tel qu'Utilisateurs et
  ordinateurs Active Directory le nomme (*Groupe de sécurité - Global*...) et leur description ; un
  compte désactivé est grisé. Un double-clic ouvre un conteneur, ou les propriétés d'un objet.
- Les objets d'un conteneur sont lus quand il est sélectionné, sur un niveau, jamais tout le
  domaine d'un coup : un domaine de nombreux objets s'ouvre aussi vite qu'un petit.
- **Fonctionnalités avancées** affiche les conteneurs et les objets réservés à l'affichage avancé
  (`CN=System` et ce qu'il contient, `LostAndFound`...), et la page **Sécurité** des propriétés.
- Un **bouclier** sur l'icône d'un conteneur indique qu'il délègue ([plus bas](#ou-sont-les-delegations)) ;
  **OU déléguées** ne garde dans l'arborescence que les conteneurs qui délèguent et le chemin qui y
  mène.
- **Actualiser** (F5) relit le domaine, en gardant le conteneur sélectionné et l'affichage avancé.

## Rechercher { #rechercher }

Le texte au-dessus de la liste (Ctrl+F) recherche les utilisateurs, groupes, ordinateurs et
contacts du conteneur sélectionné et de ceux en dessous dont le nom commence par lui, comme
Rechercher d'Utilisateurs et ordinateurs Active Directory : le nom, le nom d'affichage, le prénom,
le nom de famille ou le compte ; « Alice Martin » trouve le prénom et le nom ensemble. La liste
des types la restreint. Entrée recherche, **Effacer** ou Échap revient au conteneur.

Les objets trouvés sont listés avec leur dossier, les 1000 premiers. **Ouvrir le dossier**, dans
le menu de la liste, ouvre le conteneur d'un objet trouvé, l'objet sélectionné.

![Rechercher](../assets/screenshots/97-users-computers-search.fr.png)

## Les propriétés { #proprietes }

Un double-clic sur un objet, ou **Propriétés** dans son menu, ouvre ses propriétés dans une
fenêtre à elles, à côté de la console, ses pages listées à gauche, comme les pages de propriétés
d'Utilisateurs et ordinateurs Active Directory pour son type : Général, Adresse, Compte (ses noms
d'ouverture de session et ses options), Profil, Téléphones, Organisation, Membre de (son groupe
principal indiqué dessous), Membres, Géré par, Système d'exploitation, Emplacement, [LAPS](#laps), Objet, et
[Sécurité](#securite) dans l'affichage avancé, et [Attributs](#attributs). Elles sont lues à
l'ouverture de la fenêtre ; plusieurs peuvent être ouvertes à la fois, et elles se ferment avec la
console.

![Les propriétés d'un utilisateur](../assets/screenshots/98-users-computers-properties.fr.png)

Les champs s'y modifient, comme dans Utilisateurs et ordinateurs Active Directory : les noms,
l'adresse, les noms d'ouverture de session (le nom de compte après le nom NetBIOS du domaine), les
options du compte (Le mot de passe n'expire jamais, Le compte est désactivé... les bits de
`userAccountControl` ; L'utilisateur doit changer le mot de passe à la prochaine ouverture de
session ; Déverrouiller le compte, quand il est verrouillé), **Le compte expire** (Jamais, ou une
date), le profil, les téléphones, l'organisation, et **Gestionnaire** et **Géré par**
(**Modifier...** choisit l'utilisateur ou le contact dans la fenêtre Sélectionner, **Effacer**).
**Appliquer** écrit ce qui a changé en une seule modification du domaine (les modules
complémentaires, puis le [journal d'audit](audit-log.md), `SetAttributes` : chaque attribut, ses
valeurs avant et après), **OK** écrit et ferme, **Annuler** l'oublie ; un refus du contrôleur de
domaine (un nom de compte déjà pris, un droit que le compte n'a pas) est dit sous les pages, les
champs gardés. Ce que le compte ne peut pas écrire (le contrôleur de domaine le dit :
`allowedAttributesEffective`), ce que garde le contrôleur de domaine (le GUID, le SID, les dates),
les noms (Renommer), les groupes (Membre de) et l'étendue d'un groupe restent en lecture seule.

![La page Général en cours de modification](../assets/screenshots/129-users-computers-edit.fr.png)

### Attributs { #attributs }

La page **Attributs**, comme l'Éditeur d'attributs d'Utilisateurs et ordinateurs Active Directory :
chaque attribut de l'objet, son nom tel que l'écrit le schéma, ses valeurs en mots (une date en heure
locale, `(jamais)`, les drapeaux de `userAccountControl` et de `groupType`) ; le texte au-dessus les
filtre, **Afficher uniquement les attributs qui ont des valeurs** décoché liste aussi ceux qu'il
peut avoir (`<non défini>`). Un double-clic ou **Modifier...** ouvre l'éditeur d'un attribut : une
valeur (Éditeur d'attributs de chaîne : **Effacer**) ou plusieurs (Éditeur de chaînes à valeurs
multiples : **Ajouter**, **Supprimer**), les valeurs vérifiées selon sa syntaxe (un nombre, TRUE ou
FALSE, un nom unique, une date au format généralisé) et écrites aussitôt. Un attribut en octets (un
SID, un descripteur de sécurité...) est affiché, pas modifié.

![La page Attributs](../assets/screenshots/130-users-computers-attributes.fr.png)

![L'éditeur d'un attribut](../assets/screenshots/131-users-computers-attribute-editor.fr.png)

Les pages **Membres** d'un groupe et **Membre de** d'un objet ont **Ajouter...** et
**Supprimer** : Ajouter choisit les objets, ou les groupes, dans la fenêtre Sélectionner (leur nom
commence par le texte, les 200 premiers, plusieurs à la fois) ; Supprimer retire les lignes
sélectionnées, après confirmation. La page est relue. Un groupe contient ce que son étendue lui
permet, et un compte n'est pas retiré de son groupe principal : la fenêtre dit pourquoi sous les
pages.

![Les membres d'un groupe](../assets/screenshots/99-users-computers-members.fr.png)

La page **Objet** indique si l'objet est protégé contre la suppression accidentelle : *Protéger
l'objet des suppressions accidentelles*, lu dans ses autorisations, comme dans la page Objet
d'Utilisateurs et ordinateurs Active Directory. La cocher protège l'objet, la décocher retire la
protection, aussitôt (dans le [journal d'audit](audit-log.md), `SetDeletionProtection`) ; un refus du
contrôleur de domaine la remet comme avant et est indiqué sous les pages. Pas pour le domaine ni
`Builtin`, pas dans un annuaire en lecture seule. Une nouvelle unité d'organisation est protégée par
défaut, et **Supprimer** un objet protégé demande s'il faut d'abord retirer sa protection.

![Protéger l'objet des suppressions accidentelles](../assets/screenshots/109-users-computers-protection.fr.png)

## LAPS { #laps }

Un ordinateur dont LAPS gère le mot de passe de l'administrateur local a une page **LAPS** dans ses
propriétés, comme l'onglet LAPS d'Utilisateurs et ordinateurs Active Directory ; **Mot de passe
LAPS...** dans le menu de l'ordinateur ouvre ses propriétés sur cette page. Elle indique le type de
LAPS (Windows LAPS, chiffré ou non, ou l'ancien LAPS de Microsoft) et quand le mot de passe expire.
Le mot de passe n'est pas lu à l'ouverture de la page : **Afficher le mot de passe** le lit (une
fois pour la fenêtre) et l'affiche, **Masquer le mot de passe** le cache à nouveau ; **Copier** le
met dans le presse-papiers sans l'afficher. Chaque lecture va dans le [journal d'audit](audit-log.md)
(`ReadLapsPassword`), jamais le mot de passe. La page indique alors le compte (l'ancien LAPS ne le
garde pas) et quand le mot de passe a été posé.

- Un mot de passe Windows LAPS chiffré est déchiffré quand le compte fait partie des lecteurs que
  nomme la stratégie de Windows LAPS : sous Windows par le système, sous Linux par HGPM avec la clé
  que donne le contrôleur de domaine
  ([`Get-PSGPOLapsPassword`](../reference/commands/get-psgpolapspassword.md) dit comment).
  **Historique des mots de passe** liste les mots de passe gardés avant lui, du plus récent au plus
  ancien.
- **Expirer maintenant** fixe l'expiration du mot de passe à maintenant : l'ordinateur en pose un
  nouveau à son prochain cycle de traitement (`SetLapsPasswordExpiration` dans le journal d'audit).
  Pas dans un annuaire en lecture seule.
- La raison pour laquelle un mot de passe n'est pas lu (le compte n'en a pas le droit, il n'est pas
  déchiffré) est indiquée sous les pages.

Les mots de passe ne figurent jamais parmi les attributs des propriétés, pas même dans la page
Attributs : seule la page LAPS les lit, pour que chaque lecture soit dans le journal d'audit.

![La page LAPS d'un ordinateur](../assets/screenshots/108-users-computers-laps.fr.png)

## Sécurité { #securite }

Dans l'affichage avancé (**Fonctionnalités avancées**), les propriétés d'un objet ont une page
**Sécurité**, comme l'onglet Sécurité et les Paramètres de sécurité avancés d'Utilisateurs et
ordinateurs Active Directory : son propriétaire, s'il hérite des autorisations de son conteneur, et
chaque entrée de ses autorisations en mots : autorisée ou refusée, le compte, l'accès (Contrôle
total, Lecture, Réinitialiser le mot de passe, Créer des objets Utilisateur...), le conteneur d'où
vient une entrée héritée, et ce à quoi elle s'applique (Cet objet uniquement, Objets Utilisateur
descendants...). Les noms des classes, attributs et droits étendus sont lus une fois dans le schéma
de la forêt ; les autorisations quand la page est affichée.

Un clic droit sur la liste ouvre son menu, avec ce que le compte peut y faire :

- **Ajouter...** et **Modifier...** ouvrent la fenêtre d'une entrée : le compte (tapé, ou choisi
  avec **Sélectionner...**), Autoriser ou Refuser, ce à quoi elle s'applique ; puis soit les
  autorisations générales (Contrôle total, Lecture, Écriture, les droits un par un), soit celles
  pour une classe (Créer, Supprimer), une propriété ou un jeu de propriétés (Lire, Écrire), un droit
  étendu ou une écriture validée, son nom proposé.
- **Supprimer**, après confirmation : les entrées posées sur l'objet. Une entrée héritée se modifie
  sur le conteneur d'où elle vient.
- **Changer le propriétaire...** : le nom du nouveau propriétaire.
- **Désactiver l'héritage** : les autorisations de son conteneur ne s'appliquent plus à lui,
  celles dont il hérite converties en autorisations à lui ou supprimées, comme le demande
  Utilisateurs et ordinateurs Active Directory ; **Activer l'héritage** les rétablit.

Chaque modification est d'abord soumise aux add-ons, puis écrite dans le [journal
d'audit](audit-log.md), l'entrée en SDDL. Un annuaire en lecture seule affiche la page sans son
menu.

![La page Sécurité](../assets/screenshots/110-users-computers-security.fr.png)

![La fenêtre d'une entrée](../assets/screenshots/111-users-computers-permission-entry.fr.png)

## Les actions

Les actions sont dans les menus de la console, comme dans Utilisateurs et ordinateurs Active
Directory : un clic droit sur un conteneur de l'arborescence, ou sur un objet de la liste, ouvre le
menu de ce qui a été cliqué, avec ce que le compte peut y faire. Une fois fait, le conteneur est
relisté, l'objet sélectionné, et la liste le dit dessous ; un refus y est dit aussi, et dans le
[journal technique](audit-log.md#le-journal-technique).

| Menu | De | Fait |
|---|---|---|
| **Déléguer un rôle** | une unité d'organisation, un conteneur, le domaine | les rôles du domaine : celui choisi coché dans la fenêtre Délégation de contrôle ([plus bas](#delegation-de-controle)) |
| **Délégation de contrôle...** | une unité d'organisation, un conteneur, le domaine | les utilisateurs ou groupes, les tâches ([plus bas](#delegation-de-controle)) |
| **Nouveau** | un conteneur de l'arborescence ; dans la liste, une unité d'organisation, sinon le conteneur listé | Utilisateur, Groupe, Ordinateur, Contact, Unité d'organisation : ceux que le compte peut y créer (aucun dans `Builtin`) |
| **Propriétés** | un objet, un conteneur | ses propriétés |
| **Ouvrir le dossier** | un objet trouvé | son conteneur, l'objet sélectionné |
| **Paramètres de mot de passe résultants...** | un utilisateur, un groupe | la stratégie de mot de passe qui s'applique à lui, et pourquoi ([plus bas](#parametres-de-mot-de-passe-resultants)) |
| **Mot de passe LAPS...** | un ordinateur avec LAPS | ses propriétés sur la page LAPS ([plus haut](#laps)) |
| **Activer le compte**, **Désactiver le compte** | un utilisateur, un ordinateur | celle dont le compte a besoin |
| **Réinitialiser le mot de passe...** | un utilisateur | la fenêtre Réinitialiser le mot de passe |
| **Ajouter à un groupe...** | les objets des lignes sélectionnées | les groupes choisis dans la fenêtre Sélectionner |
| **Déplacer...** | un objet, un conteneur | vers un conteneur choisi dans l'arborescence du domaine |
| **Supprimer** | un objet, un conteneur | après confirmation |
| **Renommer** | un objet, un conteneur | son nouveau nom |

### Nouveau { #nouveau }

**Nouveau** ouvre la fenêtre Nouvel objet, comme les assistants d'Utilisateurs et ordinateurs
Active Directory sur une page, pour le conteneur cliqué :

- **un utilisateur** : son prénom et son nom ; son nom complet, son nom d'ouverture de session et
  son nom antérieur à Windows 2000 en découlent tant qu'ils ne sont pas tapés. Son mot de passe est
  tapé deux fois, ou **généré** : au moins aussi long que la stratégie de mot de passe du domaine
  le demande, sans les noms du compte, **Copier** et **Afficher le mot de passe** pour le garder.
  Le compte est activé quand il a un mot de passe ; *L'utilisateur doit changer le mot de passe à
  la prochaine ouverture de session*, *Le mot de passe n'expire jamais*, *Le compte est
  désactivé*.
- **un groupe** : son nom, son nom antérieur à Windows 2000, son étendue (Domaine local, Global,
  Universel) et son type (Sécurité, Distribution).
- **un ordinateur** : son nom et son nom antérieur à Windows 2000, avant qu'il rejoigne le
  domaine.
- **un contact** : une personne sans compte : son prénom, son nom, son nom complet et son nom
  d'affichage.
- **une unité d'organisation** : son nom, *Protéger le conteneur contre une suppression
  accidentelle* coché par défaut.

Un nom déjà dans le conteneur, un nom de compte déjà utilisé ou un mot de passe que la stratégie
refuse est dit dans la fenêtre, qui reste ouverte ; rien n'est laissé à moitié créé.

![Un nouvel utilisateur](../assets/screenshots/100-users-computers-new-user.fr.png)

### Réinitialiser le mot de passe { #reinitialiser-le-mot-de-passe }

**Réinitialiser le mot de passe...** d'un utilisateur, comme dans Utilisateurs et ordinateurs
Active Directory : le nouveau mot de passe tapé deux fois, *L'utilisateur doit changer le mot de
passe à la prochaine ouverture de session*, *Déverrouiller le compte de l'utilisateur* avec l'état
de verrouillage lu sur le contrôleur de domaine. Au-dessus, la stratégie de l'utilisateur : sa
stratégie de mot de passe affinée (PSO) quand une s'applique, sinon celle du domaine ; la console
[Paramètres de mot de passe](password-policies.md) gère les PSO et dit pourquoi l'un s'applique.

**Générer** tire un mot de passe, ou une phrase de passe, comme la
[configuration](../reference/configuration.md#password) le demande, au moins aussi long que la
stratégie de l'utilisateur le demande et sans les noms du compte ; **Copier** le met dans le
presse-papiers, et **Afficher le mot de passe** l'affiche. Le contrôleur de domaine vérifie le mot
de passe : un refus est dit dans la fenêtre, qui reste ouverte.

![Réinitialiser le mot de passe](../assets/screenshots/101-users-computers-reset-password.fr.png)

### Paramètres de mot de passe résultants { #parametres-de-mot-de-passe-resultants }

**Paramètres de mot de passe résultants...** d'un utilisateur ou d'un groupe, comme *Afficher les
paramètres de mot de passe résultants* du Centre d'administration Active Directory, ouvre une
fenêtre à côté de la console : la stratégie de mot de passe affinée (PSO) qui s'applique au compte,
ou la stratégie de mot de passe du domaine, et d'où elle vient (pour un utilisateur, le contrôleur de
domaine a le dernier mot : `msDS-ResultantPSO`) ; chaque PSO qui le concerne par ordre de priorité,
la façon dont il l'atteint (directement, par quels groupes) et pourquoi il s'applique ou non ; les
paramètres qui s'appliquent. Pour un groupe : le PSO que ses membres reçoivent par lui. Elle ne fait
que lire, un annuaire en lecture seule l'affiche aussi ; les groupes du compte sont lus tels qu'ils
sont maintenant. La console [Paramètres de mot de passe](password-policies.md) gère les PSO, et
affiche la même chose.

![Paramètres de mot de passe résultants](../assets/screenshots/107-users-computers-resultant-password.fr.png)

### Délégation de contrôle { #delegation-de-controle }

**Délégation de contrôle...** d'une unité d'organisation, d'un conteneur ou du domaine (dans
l'arborescence, ou une ligne de la liste), comme l'Assistant Délégation de contrôle d'Utilisateurs
et ordinateurs Active Directory sur une page : les utilisateurs ou groupes (**Ajouter...** les
choisit dans la fenêtre Sélectionner), les [rôles du domaine](delegation-and-roles.md) à leur donner, et les
tâches à déléguer :

- celles de l'assistant de Windows : Créer, supprimer et gérer les comptes d'utilisateurs ;
  Réinitialiser les mots de passe utilisateur et forcer le changement de mot de passe à la
  prochaine ouverture de session ; Lire toutes les informations sur l'utilisateur ; Créer,
  supprimer et gérer des groupes ; Modifier l'appartenance à un groupe ; Gérer les liens de
  stratégie de groupe ; Générer le jeu de stratégie résultant (planification, journalisation) ; et
  celles d'inetOrgPerson ;
- Déverrouiller les comptes d'utilisateurs ; Créer, supprimer et gérer les comptes d'ordinateurs ;
- celles de LAPS, quand le schéma de la forêt a LAPS : Lire les mots de passe LAPS des ordinateurs,
  Faire expirer les mots de passe LAPS des ordinateurs, Laisser les ordinateurs écrire leur propre
  mot de passe LAPS (pour SELF, comme `Set-LapsADComputerSelfPermission`).

OK pose sur le conteneur les entrées de chaque rôle et de chaque tâche pour chaque compte, comme
l'assistant de Windows les pose, chacune soumise aux add-ons et écrite dans le journal d'audit ; la
page [Sécurité](#securite) les montre, et
[`Get-PSGPODelegation`](../reference/commands/get-psgpodelegation.md) indique quelles tâches un
conteneur délègue, et à qui (accordée, ou partielle quand certaines de ses entrées manquent). Un
rôle, ce sont des tâches et des autorisations propres sous un nom, défini une fois pour le domaine :
un administrateur du domaine crée, modifie et supprime les rôles par un clic droit sur leur liste ;
la console [Délégation et rôles](delegation-and-roles.md) indique qui détient quel rôle et où.

**Déléguer un rôle**, à côté dans les mêmes menus, liste les rôles du domaine (leur description en
info-bulle) : celui choisi ouvre la fenêtre avec ce rôle coché, il ne reste qu'à ajouter les
utilisateurs ou groupes. Quand le domaine n'a pas encore de rôle, il indique que la console
Délégation et rôles les définit.

![Délégation de contrôle](../assets/screenshots/112-users-computers-delegation.fr.png)

### Où sont les délégations { #ou-sont-les-delegations }

Une délégation ne se voit pas dans Utilisateurs et ordinateurs Active Directory : ce sont des
entrées dans les autorisations d'un conteneur. La console la montre :

- **Un bouclier** sur l'icône d'une unité d'organisation, d'un conteneur ou du domaine qui délègue,
  dans l'arborescence et dans la liste : **vert** quand ce qu'il donne est complet, **orange** quand
  c'est partiel : des entrées d'un rôle ou d'une tâche manquent (le rôle a été modifié après avoir
  été donné, ou une entrée a été retirée à la main). Son info-bulle dit à qui et quoi : *Délégué à :
  CORP\GG-Paris-Helpdesk : Helpdesk (rôle) ; Déverrouiller les comptes d'utilisateurs (partiel :
  1 manquante(s))*.
- Ce qu'un conteneur délègue est lu dans ses propres entrées (pas celles qu'il hérite) : les
  [rôles du domaine](delegation-and-roles.md), les tâches de l'Assistant Délégation de contrôle, et les
  **autres autorisations** posées à la main pour un compte (un utilisateur ou un groupe créé dans un
  domaine, dont le RID vaut 1000 ou plus), qu'aucun rôle ni aucune tâche ne nomme. Les entrées que
  chaque conteneur a par défaut (Admins du domaine, Opérateurs de compte, Utilisateurs authentifiés,
  SYSTEM...) ne sont pas des délégations.
- **OU déléguées**, dans l'en-tête, ne garde dans l'arborescence que les conteneurs qui délèguent
  et les conteneurs sur le chemin qui y mène.
- La page **Délégation** des propriétés d'une unité d'organisation, d'un conteneur ou du domaine
  liste ce qu'il délègue : le compte, le rôle, la tâche ou les autres autorisations, accordé ou
  partiel (et combien d'entrées manquent). Un clic droit sur la liste : **Attribuer de nouveau les
  entrées manquantes** (un rôle ou une tâche partiel), **Retirer...** après confirmation (ses
  entrées hors du conteneur), **Délégation de contrôle...** ; chaque modification est soumise aux
  add-ons, puis écrite dans le [journal d'audit](audit-log.md), et les boucliers sont relus.

Les conteneurs sont lus une fois à l'ouverture de la console, en une passe (leurs descripteurs de
sécurité, une recherche par conteneur parent), puis de nouveau après **Actualiser**, une
délégation, ou un conteneur qui délègue renommé, déplacé ou supprimé.

![OU déléguées : les boucliers des conteneurs qui délèguent](../assets/screenshots/132-users-computers-delegated.fr.png)

![La page Délégation d'une unité d'organisation](../assets/screenshots/133-users-computers-delegation-page.fr.png)

### Déplacer, supprimer, renommer { #deplacer-supprimer-renommer }

- **Déplacer...** choisit le conteneur dans l'arborescence du domaine ; pas un conteneur sous
  celui qui est déplacé.
- **Supprimer** demande confirmation ; pour un conteneur qui contient des objets, redemande : ils
  sont supprimés avec lui. Un objet **protégé contre la suppression accidentelle** n'est pas
  supprimé : la console demande s'il faut d'abord retirer sa protection.
- **Renommer** demande le nouveau nom de l'objet ou du conteneur.

Le contrôleur de domaine garde les liens : les groupes suivent un objet renommé ou déplacé. La
console relit le conteneur, en suivant celui qui a été renommé ou déplacé.

![Déplacer](../assets/screenshots/102-users-computers-move.fr.png)

### Ajouter à un groupe { #ajouter-a-un-groupe }

**Ajouter à un groupe...** ajoute les objets des lignes sélectionnées (plusieurs avec Ctrl ou Maj)
aux groupes choisis dans la fenêtre Sélectionner. Ceux qui sont déjà membres sont laissés.

![Sélectionner des groupes](../assets/screenshots/103-users-computers-select-groups.fr.png)

## Un annuaire en lecture seule, l'exemple { #lecture-seule }

- Un annuaire en lecture seule (`$Directory.IsReadOnly = $true`) n'affiche aucune action : ni
  Nouveau, ni action sur les comptes, ni Déplacer, Supprimer ou Renommer, ni Ajouter, Supprimer, la
  protection ou Expirer maintenant dans les propriétés, ni menu sur la page Sécurité (un mot de
  passe LAPS et les autorisations peuvent toujours être lus).
- Quand l'ordinateur n'est dans aucun domaine et qu'aucun `-Server` n'est donné, la console affiche
  **le domaine d'exemple de HGPM** (`corp.contoso.com`), en démonstration : un bandeau le dit. Ses
  modifications sont gardées en mémoire, jamais écrites dans un domaine. `-Directory` affiche un
  domaine déjà lu, ou un domaine lu depuis un fichier
  ([`Import-PSGPODirectory`](../reference/commands/import-psgpodirectory.md)).

```powershell
$sample = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HGPM).Path) 'Samples' 'UsersAndComputers.sample.json')
Show-UsersAndComputersAvalonia -Directory $sample -Language fr-FR
```

## Qui peut faire quoi

La console fait ce que le compte avec lequel elle lit le domaine peut faire : le contrôleur de
domaine décide. **Nouveau** ne liste que les objets que le compte peut créer dans le conteneur
(`allowedChildClassesEffective`) ; une modification que le contrôleur de domaine refuse (*droits
insuffisants*, un mot de passe trop court...) est dite avec sa raison. Un
[add-on](../technical/add-ons.md) peut refuser une modification avant qu'elle soit faite
(`BeforeChange`) : un ticket de changement exigé, par exemple.

### Ce que le compte gère { #ce-que-le-compte-gere }

Un compte qui n'est pas administrateur du domaine voit tout le domaine, comme dans Utilisateurs et
ordinateurs Active Directory, et ce qu'il gère ressort : ce qu'il ne gère pas est **grisé et en
lecture seule**, ses menus n'en proposent aucune modification (Déplacer, Supprimer, Renommer,
Délégation de contrôle, les actions sur un compte, Ajouter à un groupe) ; ses propriétés restent
lisibles. Le titre l'indique.

Ce qu'un compte gère est lu dans les autorisations, pour son SID et ceux de ses groupes
(`tokenGroups`) :

- un objet, quand une entrée de sa DACL qui s'applique à lui donne au compte un droit qui le
  modifie : supprimer, écrire, une écriture validée, un droit étendu (Réinitialiser le mot de
  passe, le mot de passe LAPS), les autorisations, le propriétaire, le contrôle total ;
- un conteneur, quand une de ses entrées donne un tel droit sur lui ou sur les objets en dessous
  (les utilisateurs d'une unité délégués à une assistance), ou celui d'y créer des objets.

Les entrées de Tout le monde et des Utilisateurs authentifiés ne comptent pas, ni Modifier le mot de
passe (chacun change le sien). Un administrateur du domaine gère tout.

De ce qu'il gère, les menus ne proposent que ce que ses droits donnent, comme le contrôleur de
domaine les décide (la première entrée de la DACL qui nomme un droit, une refusée avant une
autorisée) :

| Action | Le droit nécessaire |
|---|---|
| **Déléguer un rôle**, **Délégation de contrôle...** ; **Attribuer de nouveau les entrées manquantes** et **Retirer...** de la page Délégation | Modifier les autorisations sur le conteneur |
| **Supprimer**, **Déplacer** | Supprimer sur l'objet, ou Supprimer des objets enfants de sa classe sur son conteneur |
| **Renommer** | Écrire l'attribut `name` |

Un tiers 1 à qui seuls les liens de la stratégie de groupe d'une unité d'organisation sont délégués
la gère, mais ne peut ni la déléguer de nouveau, ni la déplacer, ni la supprimer, ni la renommer :
ces menus ne sont pas affichés. Le contrôleur de domaine refuse de toute façon ce que le compte ne
peut pas faire.

![Ce que gère l'assistance de Paris](../assets/screenshots/113-users-computers-managed.fr.png)

Avec **`View.ShowUnmanaged`** à `$false` dans la [configuration du
domaine](../reference/configuration.md#view), chaque compte ne voit que ce qu'il gère : les
conteneurs au-dessus de ce qu'il gère sont affichés grisés, comme le chemin qui y mène, les autres
non ; les objets qu'il ne gère pas ne sont pas listés.

Le compte peut faire de même lui-même : **Ce que je gère**, dans l'en-tête de la console, masque ce
qu'il ne gère pas au lieu de le griser, et est gardé pour son prochain démarrage. Pour les membres
des groupes de **`View.HideUnmanagedFor`** (le tiers 1, les groupes auxquels les rôles sont
délégués), ou chaque compte avec `View.ShowUnmanaged` à `$false`, le domaine l'impose : le bouton
est enfoncé et ne peut pas être relâché. La [fenêtre de la
configuration](configuration.md#fenetre-configuration) choisit ces groupes.

![Seulement ce qu'il gère](../assets/screenshots/114-users-computers-managed-only.fr.png)

## Le journal d'audit

Chaque modification que le domaine accepte va dans le [journal d'audit](audit-log.md) : qui,
quand, depuis quel ordinateur, sur quel objet, et ce qu'elle a fixé (les membres ajoutés, le
conteneur d'où vient un objet déplacé...). Les commandes font de même.

| Action | Affichée comme |
|---|---|
| `EnableAccount`, `DisableAccount`, `UnlockAccount` | Compte activé, Compte désactivé, Compte déverrouillé |
| `ResetPassword` | Mot de passe réinitialisé (jamais le mot de passe) |
| `NewUser`, `NewGroup`, `NewComputer`, `NewContact`, `NewOrganizationalUnit` | Utilisateur créé, Groupe créé... |
| `RenameObject`, `MoveObject`, `RemoveObject` | Objet renommé, Objet déplacé, Objet supprimé |
| `SetDeletionProtection` | Protection contre la suppression accidentelle modifiée |
| `AddGroupMember`, `RemoveGroupMember` | Membres ajoutés à un groupe, Membres retirés d'un groupe |
| `AddPermission`, `RemovePermission`, `SetOwner`, `SetInheritance` | Autorisation ajoutée, Autorisation supprimée, Propriétaire modifié, Héritage des autorisations modifié |
| `ReadLapsPassword`, `SetLapsPasswordExpiration` | Mot de passe LAPS lu (une lecture, jamais le mot de passe), Expiration du mot de passe LAPS modifiée |

## La même chose, en ligne de commande

Chaque action de la console est une commande, pour les scripts :

| Console | Commande |
|---|---|
| Les objets d'un conteneur, Rechercher | [`Get-PSGPOObject`](../reference/commands/get-psgpoobject.md), [`Find-PSGPOObject`](../reference/commands/find-psgpoobject.md) |
| Propriétés | [`Get-PSGPOObjectProperty`](../reference/commands/get-psgpoobjectproperty.md) |
| Nouveau | [`New-PSGPOUser`](../reference/commands/new-psgpouser.md), [`New-PSGPOGroup`](../reference/commands/new-psgpogroup.md), [`New-PSGPOComputer`](../reference/commands/new-psgpocomputer.md), [`New-PSGPOContact`](../reference/commands/new-psgpocontact.md), [`New-PSGPOOrganizationalUnit`](../reference/commands/new-psgpoorganizationalunit.md) |
| Activer, désactiver le compte ; déverrouiller | [`Enable-PSGPOAccount`](../reference/commands/enable-psgpoaccount.md), [`Disable-PSGPOAccount`](../reference/commands/disable-psgpoaccount.md), [`Unlock-PSGPOAccount`](../reference/commands/unlock-psgpoaccount.md) |
| Réinitialiser le mot de passe, Générer | [`Set-PSGPOAccountPassword`](../reference/commands/set-psgpoaccountpassword.md), [`New-PSGPOPassword`](../reference/commands/new-psgpopassword.md), [`Get-PSGPOResultantPasswordPolicy`](../reference/commands/get-psgporesultantpasswordpolicy.md) |
| Déplacer, supprimer, renommer, la protection | [`Move-PSGPOObject`](../reference/commands/move-psgpoobject.md), [`Remove-PSGPOObject`](../reference/commands/remove-psgpoobject.md), [`Rename-PSGPOObject`](../reference/commands/rename-psgpoobject.md), [`Set-PSGPOObject`](../reference/commands/set-psgpoobject.md) |
| Ajouter à un groupe, Membres, Membre de | [`Add-PSGPOGroupMember`](../reference/commands/add-psgpogroupmember.md), [`Remove-PSGPOGroupMember`](../reference/commands/remove-psgpogroupmember.md) |
| Délégation de contrôle | [`Get-PSGPODelegationTask`](../reference/commands/get-psgpodelegationtask.md), [`Grant-PSGPODelegation`](../reference/commands/grant-psgpodelegation.md), [`Revoke-PSGPODelegation`](../reference/commands/revoke-psgpodelegation.md), [`Get-PSGPODelegation`](../reference/commands/get-psgpodelegation.md), [`Get-PSGPODelegationRole`](../reference/commands/get-psgpodelegationrole.md), [`Get-PSGPORoleAssignment`](../reference/commands/get-psgporoleassignment.md) |
| Sécurité | [`Get-PSGPOObjectSecurity`](../reference/commands/get-psgpoobjectsecurity.md), [`Add-PSGPOObjectPermission`](../reference/commands/add-psgpoobjectpermission.md), [`Remove-PSGPOObjectPermission`](../reference/commands/remove-psgpoobjectpermission.md), [`Set-PSGPOObjectOwner`](../reference/commands/set-psgpoobjectowner.md), [`Disable-PSGPOObjectInheritance`](../reference/commands/disable-psgpoobjectinheritance.md), [`Enable-PSGPOObjectInheritance`](../reference/commands/enable-psgpoobjectinheritance.md) |
| LAPS : Afficher le mot de passe, Expirer maintenant | [`Get-PSGPOLapsPassword`](../reference/commands/get-psgpolapspassword.md), [`Set-PSGPOLapsPasswordExpiration`](../reference/commands/set-psgpolapspasswordexpiration.md) |

```powershell
$domain = Get-PSGPODirectory -Server dc.hardenbox.labo
Find-PSGPOObject -Directory $domain -Name 'martin' -Type User | Disable-PSGPOAccount -Directory $domain -WhatIf
Set-PSGPOAccountPassword -Directory $domain -Identity amartin -Generate -ChangePasswordAtLogon -Unlock
Add-PSGPOGroupMember -Directory $domain -Identity 'GL-Paris-Share-RW' -Members amartin, bdurand
```
