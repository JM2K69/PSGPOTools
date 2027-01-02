# La fenêtre HMAD

`Start-HMAD` ouvre HMAD : une seule fenêtre avec tous les outils du module, ceux des stratégies de
groupe et ceux de l'annuaire. La barre de navigation, à gauche, affiche un outil ; l'en-tête donne le
domaine, la langue et le thème, communs à tous ; la barre d'état, en bas, est celle de l'outil
affiché.

```powershell
Import-Module HMAD
Start-HMAD
Start-HMAD -View Users                          # sur les utilisateurs et ordinateurs
Start-HMAD -Server dc.hardenbox.labo -Language en-US
```

![La fenêtre HMAD, sur les stratégies de groupe](../assets/screenshots/158-window.fr.png)

## Les outils

| Touches | Outil | `-View` | Ce qu'il fait |
|---|---|---|---|
| Ctrl+1 | Stratégies de groupe | `Gpo` | trois pages, affichées par les boutons au-dessus de l'outil : [Gestion de stratégie de groupe](console.md), les GPO du domaine, leurs liens, paramètres, délégation et sauvegardes, comme GPMC ; [Créateur de filtres WMI](wmi-filter-creator.md) ; [Policy Analyzer](policy-analyzer.md) |
| Ctrl+2 | [Utilisateurs et ordinateurs](users-and-computers.md) | `Users` | les utilisateurs, groupes, ordinateurs et unités d'organisation, leurs propriétés, LAPS |
| Ctrl+3 | [Mots de passe](password-policies.md) | `Passwords` | les stratégies de mot de passe affinées (PSO), et celle que reçoit un utilisateur ou un groupe |
| Ctrl+4 | [Délégation](delegation-and-roles.md) | `Delegation` | les rôles du domaine, qui les détient et où, les tâches déléguées et leur dérive |
| Ctrl+5 | [DNS](dns.md) | `Dns` | les zones DNS du domaine et leurs enregistrements |
| Ctrl+6 | [DHCP](dhcp.md) | `Dhcp` | les serveurs DHCP, leurs étendues, réservations, options et baux |
| Ctrl+7 | [Sites et services](sites-and-services.md) | `Sites` | les sites de la forêt, leurs sous-réseaux, leurs liens et la réplication entre eux |
| Ctrl+8 | [Éditeur AD](directory-editor.md) | `Editor` | tous les objets et attributs de l'annuaire, comme les montre ADSI Edit |
| Ctrl+9 | [Journal d'audit](audit-log.md) | `Audit` | ce que les consoles et les commandes ont modifié dans le domaine : qui, quand, d'où |
| Ctrl+0 | [Configuration](configuration.md#fenetre-configuration) | `Configuration` | les paramètres de HMAD pour le domaine, gardés dans son SYSVOL |

![La fenêtre HMAD, sur les utilisateurs et ordinateurs](../assets/screenshots/159-window-users.fr.png)

- **Le bouton au-dessus des outils** masque leurs noms et garde leurs icônes, ce qui donne leur place à
  l'outil affiché ; le nom est alors dans l'infobulle de l'icône. Le même bouton réaffiche les noms. Le
  choix est gardé pour la fois suivante.

  ![La fenêtre avec les seules icônes des outils](../assets/screenshots/163-window-icons.fr.png)

- **Un outil s'ouvre la première fois qu'il est choisi**, et dit pendant ce temps qu'il lit le
  domaine. Il reste ensuite comme vous l'avez laissé quand un autre est affiché : la sélection, une
  recherche, ce qui est saisi et pas enregistré.
- **Un outil qui ne s'ouvre pas** dit pourquoi dans sa page, avec **Réessayer** ; les autres
  continuent.
- **Le champ d'un add-on** (un ticket de changement, par exemple), quand un add-on installé en donne un,
  est dans l'en-tête, après le domaine : ce qui y est saisi, envoyé avec Entrée ou quand le champ est
  quitté, vaut pour tous les outils
  ([add-ons](../technical/add-ons.md#une-valeur-de-la-console-avant-chaque-modification)).
- F5 relit le domaine dans **Gestion de stratégie de groupe** et dans les outils de l'annuaire, sauf
  **Journal d'audit** et **Configuration** ; Ctrl+F cherche dans **Gestion de stratégie de groupe** et
  dans **Utilisateurs et ordinateurs**.
- Fermer la fenêtre ferme tous les outils. Des modifications de la **Configuration** non enregistrées
  la gardent ouverte une première fois et le disent ; un magasin central en cours d'écriture la garde
  ouverte jusqu'à la fin. Ce qui est saisi et pas enregistré dans les autres outils est perdu.

Certaines captures de cette documentation datent d'avant la 0.4.1 : elles montrent une console dans sa
propre fenêtre. Son contenu est le même dans la fenêtre unique.

## Le domaine

Tous les outils travaillent sur le même domaine, par défaut celui de l'ordinateur ; l'en-tête le
nomme. `-Server` (un contrôleur de domaine, ou un domaine), `-Credential` et `-UseSsl` en choisissent
un autre, pour tous les outils. Quand l'ordinateur n'est dans aucun domaine, les outils montrent un
annuaire d'exemple, dont les modifications restent en mémoire.

Quand le domaine n'a pas de magasin central et que votre compte l'administre, l'outil Stratégies de
groupe propose de le créer : voir
[le magasin central](../getting-started/installation.md#central-store-proposed).

Quand il manque un réglage des partitions DNS (`msDS-SDReferenceDomain`, que Samba n'écrit pas quand il
crée un domaine) et que votre compte peut l'écrire, un bandeau recommande la commande
[`Repair-PSGPODnsPartition`](dns.md#reference-domain) : sans ce réglage, un contrôleur de domaine
Windows refuse les nouveaux noms DNS. Elle est facultative, et HMAD n'écrit rien de lui-même. **Copier
la commande** la prend pour la lancer dans une autre fenêtre PowerShell, **Plus tard** ferme le bandeau
jusqu'au prochain démarrage, et **Ne plus recommander** le ferme pour de bon pour ce domaine.

![Le bandeau qui recommande la réparation des partitions DNS](../assets/screenshots/169-window-dns-banner.fr.png)

## Les formulaires

Les champs des formulaires peuvent être ceux du domaine : d'autres libellés, des champs obligatoires, en lecture seule ou
masqués, des attributs ajoutés, des listes et des valeurs calculées par une commande PowerShell. Un fichier de SYSVOL
le dit à chaque HMAD : voir [Formulaires du domaine](forms.md). `-FormPath` essaie d'abord un fichier de cet
ordinateur, et `-FormCommand` dit si les commandes des formulaires s'exécutent.

## La commande d'un outil

Chaque outil a aussi sa commande, qui ouvre cette même fenêtre sur lui, les autres outils à côté. La
commande a les paramètres que `Start-HMAD` n'a pas : un dossier de fichiers ADMX, un fichier à ouvrir,
une zone, un site...

| Commande | Outil |
|---|---|
| `Show-GPOManagerAvalonia` | [Gestion de stratégie de groupe](console.md) |
| `Show-WmiFilterCreatorAvalonia` | [Créateur de filtres WMI](wmi-filter-creator.md) |
| `Show-PolicyAnalyzerAvalonia` | [Policy Analyzer](policy-analyzer.md) |
| `Show-UsersAndComputersAvalonia` | [Utilisateurs et ordinateurs](users-and-computers.md) |
| `Show-PSOManagerAvalonia` | [Mots de passe](password-policies.md) |
| `Show-DelegationAvalonia` | [Délégation](delegation-and-roles.md) |
| `Show-DnsManagerAvalonia` | [DNS](dns.md) |
| `Show-DhcpManagerAvalonia` | [DHCP](dhcp.md) |
| `Show-SitesAndServicesAvalonia` | [Sites et services](sites-and-services.md) |
| `Show-DirectoryEditorAvalonia` | [Éditeur AD](directory-editor.md) |
| `Show-AuditLogAvalonia` | [Journal d'audit](audit-log.md) |
| `Show-ConfigurationAvalonia` | [Configuration](configuration.md#fenetre-configuration) |

Une telle commande, comme `Start-HMAD`, rend la main une fois la fenêtre fermée. Une session
PowerShell a une seule fenêtre HMAD ; une autre session peut en ouvrir une autre.

## Langue et thème

- **La liste des langues** (English, Français) change la langue de tous les outils. La fenêtre est
  refaite sur l'outil affiché, et les outils ouverts sont relus : HMAD demande d'abord, car ce qui est
  saisi et n'est pas enregistré est perdu. **Au prochain démarrage** laisse la fenêtre telle quelle et
  enregistre seulement le choix. Il est gardé dans les paramètres de l'utilisateur, `Start-HMAD`
  démarre dessus la fois suivante ; `-Language` en choisit une autre.
- **Mode sombre / Mode clair** change le thème de tous les outils et des fenêtres qu'ils ouvrent. Le
  choix est aussi gardé dans les paramètres de l'utilisateur, et les fenêtres de HMAD ouvertes dans
  d'autres sessions PowerShell le suivent en une seconde.

![La fenêtre HMAD en mode sombre](../assets/screenshots/160-window-dark.fr.png)

## À propos { #a-propos }

**À propos**, à droite de l'en-tête, dit de quel HMAD il s'agit : la version du module et le dossier
d'où il tourne, les [add-ons](../technical/add-ons.md) qui ne sont pas chargés et pourquoi, la version
de PowerShell et le système. Il mène à la documentation, dans la langue de la fenêtre, au code source
et à [hardenad.net](https://hardenad.net/) : HMAD est un produit de la communauté Hardenad. Les liens
s'ouvrent dans le navigateur du système ; **Fermer**, ou Échap, revient à l'outil.

![À propos dans la fenêtre HMAD](../assets/screenshots/162-window-about.fr.png)
