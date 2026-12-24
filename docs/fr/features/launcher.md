# Le lanceur

`Start-HGPM` ouvre le lanceur de HGPM : ses outils par groupe, une ligne pour chacun. Un clic sur un
outil l'ouvre, dans la langue du lanceur, dans un processus PowerShell à lui : plusieurs outils
peuvent être ouverts à la fois, un outil en erreur ne ferme pas les autres, et ils restent ouverts
une fois le lanceur fermé. La ligne d'un outil ouvert est grisée jusqu'à la fermeture de sa fenêtre ;
son infobulle dit ce que fait l'outil, et sa commande.

```powershell
Import-Module HGPM
Start-HGPM
Start-HGPM -Language en-US      # le lanceur et les outils en anglais
```

![Le lanceur](../assets/screenshots/56-launcher.fr.png)

## Les outils

| Groupe | Outil | Commande | Ce qu'il fait |
|---|---|---|---|
| **Stratégies de groupe** | [Gestion de stratégie de groupe](console.md) | `Show-GPOManagerAvalonia` | Les GPO du domaine, leurs liens, paramètres, délégation et sauvegardes, comme GPMC |
|  | [Policy Analyzer](policy-analyzer.md) | `Show-PolicyAnalyzerAvalonia` | Les GPO et les baselines de sécurité de Microsoft comparées paramètre par paramètre |
|  | [Créateur de filtres WMI](wmi-filter-creator.md) | `Show-WmiFilterCreatorAvalonia` | Des filtres WMI construits à partir de requêtes prêtes à l'emploi, vérifiés, testés, exportés en `.mof` |
| **Annuaire** | [Utilisateurs et ordinateurs](users-and-computers.md) | `Show-UsersAndComputersAvalonia` | Les utilisateurs, groupes, ordinateurs et unités d'organisation du domaine, leurs propriétés et leurs mots de passe LAPS, comme Utilisateurs et ordinateurs Active Directory |
|  | [Délégation et rôles](delegation-and-roles.md) | `Show-DelegationAvalonia` | Les rôles du domaine, qui les détient et où, les tâches déléguées et leur dérive |
|  | [Paramètres de mot de passe](password-policies.md) | `Show-PSOManagerAvalonia` | Les stratégies de mot de passe affinées (PSO), et celle que reçoit un utilisateur ou un groupe |
|  | [Éditeur de l'annuaire](directory-editor.md) | `Show-DirectoryEditorAvalonia` | Chaque entrée de la forêt et ses attributs, dans chaque contexte de nommage, comme ADSI Edit |
| **Réseau** | [Gestionnaire DNS](dns.md) | `Show-DnsManagerAvalonia` | Les zones DNS du domaine intégrées à Active Directory et leurs enregistrements, comme le Gestionnaire DNS |
|  | [DHCP](dhcp.md) | `Show-DhcpManagerAvalonia` | Les serveurs DHCP de Windows, Kea et ISC dhcpd : leurs étendues, baux, réservations, options et stratégies, comme la console DHCP |
|  | [Sites et services](sites-and-services.md) | `Show-SitesAndServicesAvalonia` | Les sites de la forêt, leurs sous-réseaux, les liens de sites et la réplication des contrôleurs de domaine, comme Sites et services Active Directory |
| **Suivi et réglages** | [Journal d'audit](audit-log.md) | `Show-AuditLogAvalonia` | Ce que les consoles et les commandes ont modifié dans le domaine : qui, quand, d'où, sur quelle GPO ou quel objet |
|  | [Configuration](configuration.md#fenetre-configuration) | `Show-ConfigurationAvalonia` | Les paramètres de HGPM pour le domaine : les nouvelles GPO, le workflow d'approbation, les sauvegardes, le journal d'audit, les mots de passe |

Le lanceur ouvre un outil avec ses paramètres par défaut : le domaine de l'ordinateur, les fichiers
ADMX choisis la dernière fois. Pour donner des paramètres à un outil (`-Server`, `-Credential`,
`-PolicyDefinitions`...), lancez plutôt sa commande. Quand un outil ne s'ouvre pas, le lanceur dit
pourquoi en bas de sa fenêtre.

## Recherche

Le lanceur s'ouvre prêt à la frappe : les outils dont le nom, le sigle ou la description contient les
mots tapés restent, sans tenir compte des majuscules ni des accents. `pso` trouve Paramètres de mot de
passe, `laps` Utilisateurs et ordinateurs, `adsi` l'Éditeur de l'annuaire, `baux` le DHCP. **Entrée**
ouvre l'outil surligné, celui que la recherche désigne le mieux ; **Échap** efface la recherche.

![La recherche du lanceur](../assets/screenshots/157-launcher-search.fr.png)

## Langue et thème

- **EN / FR**, le bouton des langues (English, Français), change aussitôt la langue du lanceur, et celle des
  outils ouverts ensuite. Le choix est gardé dans les paramètres de l'utilisateur : `Start-HGPM`
  démarre dessus la fois suivante ; `Start-HGPM -Language` en choisit toujours une autre.
- **Mode sombre / Mode clair**, la lune ou le soleil, change le thème de toutes les fenêtres de HGPM : le lanceur, les
  outils ouverts et ceux ouverts ensuite, et les fenêtres qu'ils ouvrent (fichiers ADMX,
  configuration...). Le choix est aussi gardé dans les paramètres de l'utilisateur : les outils
  ouverts dans leurs propres processus le suivent en une seconde, et le démarrage suivant part de
  lui.

## À propos { #a-propos }

**À propos**, le dernier bouton de l'en-tête, dit de quel HGPM il s'agit : la version du module installée
et le dossier d'où il tourne, la version de PowerShell et le système. Il mène à la documentation
(dans la langue du lanceur), au code source et à [hardenad.net](https://hardenad.net/) : HGPM est
un produit de la communauté Hardenad. Les liens s'ouvrent dans le navigateur du système ;
**Fermer**, ou Échap, revient aux outils.

![À propos dans le lanceur](../assets/screenshots/89-launcher-about.fr.png)
