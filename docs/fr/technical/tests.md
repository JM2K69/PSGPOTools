# Tests

Les tests sont des tests [Pester](https://pester.dev) 5, dans `CI/tests`, lancés sur le module
construit.

```powershell
pwsh -File CI/03_Build.ps1
pwsh -File CI/Get-AdmxSource.ps1      # une fois : les fichiers ADMX de Windows que lisent les tests
$Config = New-PesterConfiguration
$Config.Run.Path = 'CI/tests'
$Config.Output.Verbosity = 'Detailed'
Invoke-Pester -Configuration $Config
```

`CI/Invoke-Tests.ps1` construit le module et les lance avec des paramètres, des journaux et des
sauvegardes à eux, pas ceux de l'utilisateur : `-Path` prend des fichiers, `-Name` des tests
(`-Name 'DHCP window*'`), `-Suite Windows` les fichiers qui ouvrent les fenêtres, `-Suite Commands`
tous les autres.

| Fichier | Couvre |
|---|---|
| `PSGPOTools.Model.tests.ps1`, `GPOToolsUtility.tests.ps1` | ADMX, ADML, catégories, stratégies |
| `PSGPOTools.RegistryPol.tests.ps1`, `PSGPOTools.Setting.tests.ps1` | Registry.pol, l'état de chaque stratégie du jeu ADMX, rapports de paramètres |
| `PSGPOTools.AccessControl.tests.ps1` | descripteurs de sécurité, filtrage de sécurité, ACL SYSVOL |
| `PSGPOTools.Backup.tests.ps1` | sauvegardes, comparaison, restauration, notes, écart, corbeille, modèles |
| `PSGPOTools.Configuration.tests.ps1` | la configuration du domaine |
| `PSGPOTools.Hardening.tests.ps1` | ce que pourrait faire un fichier, un attribut, un outil ou un domaine hostile ([durcissement](hardening.md)) |
| `PSGPOTools.Workflow.tests.ps1` | le workflow d'approbation |
| `PSGPOTools.Delegation.tests.ps1` | les droits lus dans l'annuaire |
| `PSGPOTools.Ldap.tests.ps1` | LDAP, gPLink, samba-tool, RSAT (simulés), et face à un contrôleur de domaine |
| `PSGPOTools.GpoAccountName.tests.ps1`, `GpoDeletedLink` | les comptes des paramètres affichés par leur nom, ceux d'une sauvegarde que le domaine n'a pas ; une GPO supprimée avec ses liens, relus dans le domaine |
| `PSGPOTools.PasswordPolicy.tests.ps1` | les stratégies de mot de passe affinées : les valeurs de l'annuaire, les vérifications, le PSO qui s'applique et pourquoi, les commandes |
| `PSGPOTools.Gui.tests.ps1` | la fenêtre HMAD sur les stratégies de groupe, les stratégies de mot de passe et le journal d'audit (`-OnShown`), une erreur qu'aucun gestionnaire n'a traitée |
| `PSGPOTools.Object.tests.ps1`, `ObjectChange`, `NewObject`, `Property`, `Account`, `Password`, `GroupMember` | les utilisateurs, groupes, ordinateurs et conteneurs : lus, créés, modifiés, déplacés, supprimés, leurs comptes, mots de passe et membres |
| `PSGPOTools.Permission.tests.ps1`, `ObjectPermission`, `Laps` | les autorisations d'un objet, les délégations et les rôles, les mots de passe LAPS |
| `PSGPOTools.Dns.tests.ps1`, `Dhcp`, `ReplicationSite`, `DirectoryEditor` | les zones et enregistrements DNS, les serveurs DHCP, les sites de la forêt, les entrées des contextes de nommage |
| `PSGPOTools.DnsServer.tests.ps1` | ce que HMAD demande à un serveur DNS de Windows, sur un vrai seulement : les zones qu'il garde dans des fichiers, une zone convertie, les erreurs lues quand il n'a pas d'annuaire, `ntdsapi.dll` |
| `PSGPOTools.Replication.tests.ps1` | la réplication forcée, un objet répliqué, une zone DNS déplacée vers chaque partition, les deux répondant à ses noms : entre deux contrôleurs de domaine d'un domaine jetable seulement (`CI/Start-SambaReplicationLab.sh`) |
| `PSGPOTools.GuiConsole.tests.ps1` | les vraies fenêtres des autres consoles : utilisateurs et ordinateurs, délégation, DNS, DHCP, sites, éditeur de l'annuaire, configuration |
| `PSGPOTools.LdapObject.tests.ps1` | les objets, le DNS et les sites en LDAP, et face à un contrôleur de domaine |
| `PSGPOTools.GuiMain.tests.ps1` | la fenêtre unique (`Start-HMAD`) : chaque outil avec ses propres variables, laissé comme il était, un outil qui ne s'ouvre pas, le thème et la langue de tous les outils, la commande de chaque outil, À propos |
| `PSGPOTools.CentralStore.tests.ps1` | le magasin central : quand la console le propose, sa fenêtre, un produit en échec, le menu du domaine |
| `PSGPOTools.GroupPolicy.tests.ps1`, `GroupPolicyLink`, `GroupPolicyRegistry`, `GroupPolicyResult`, `GroupPolicyModule` | les commandes du module GroupPolicy : leurs paramètres, leurs objets, ce qu'elles font sur un annuaire en mémoire, leurs sauvegardes lues par GPMC |
| `PSGPOTools.ActiveDirectory.tests.ps1`, `ActiveDirectoryFilter`, `ActiveDirectoryPolicy`, `ActiveDirectorySite` | les commandes du module ActiveDirectory : le langage de `-Filter`, leurs paramètres comparés à ceux de Microsoft, leurs objets, les requêtes envoyées à un contrôleur de domaine |
| `PSGPOTools.GroupPolicyLdap.tests.ps1` | les commandes des deux modules, appelées comme les appellent les scripts écrits pour eux, contre un contrôleur de domaine seulement |
| `PSGPOTools.WindowCode.tests.ps1` | le code de la console GPO lu comme arbre syntaxique : chaque variable lue est affectée ou un contrôle de son XAML |
| `PSGPOTools.Health.tests.ps1` | la santé des GPO et leur réplication entre contrôleurs de domaine (trois simulés) |
| `PSGPOTools.Posture.tests.ps1` | la posture de sécurité : les droits trop larges dans l'annuaire et dans SYSVOL, le Tier 0 et ses groupes, les constats dans le journal du système |
| `PSGPOTools.Inheritance.tests.ps1` | les liens d'un domaine ou d'une OU par ordre de lien, et les GPO qui s'y appliquent par priorité (`Get-PSGPOInheritance`) |
| `PSGPOTools.AvaloniaInstall.tests.ps1` | le runtime Avalonia : ses paquets et fichiers épinglés, d'où ils viennent, les vérifications avant son chargement |
| `PSGPOTools.WellKnownSid.tests.ps1` | les comptes bien connus : leur table, les noms saisis en anglais ou en français, les suggestions pendant la frappe et la complétion des commandes |
| `PSGPOTools.Release.tests.ps1` | la construction reproductible, le paquet d'une release (SHA256SUMS, signature, catalogue), les règles des workflows |
| `PSGPOTools.Public.tests.ps1` | les commandes exportées |
| `PSGPOTools.Update.tests.ps1` | les versions de HMAD et `Test-PSGPOUpdate` (la Gallery simulée) |

## Face à un contrôleur de domaine

Les tests d'intégration tournent quand on leur donne un contrôleur de domaine, avec un ticket
Kerberos d'un administrateur du domaine :

```bash
kinit administrator@HARDENBOX.LABO
export PSGPOTOOLS_TEST_LDAP_SERVER=dc.hardenbox.labo   # lit le domaine
export PSGPOTOOLS_TEST_LDAP_WRITE=1                    # crée, lie, écrit et supprime aussi
pwsh -c 'Invoke-Pester CI/tests'
```

Avec `PSGPOTOOLS_TEST_LDAP_WRITE=1`, ils créent une OU et des GPO nommées `PSGPOTools test ...`, les
lient, écrivent leurs paramètres, en suppriment et en restaurent une, et suppriment tout ce qu'ils
ont créé à la fin, quoi qui ait échoué. Pour les stratégies de mot de passe (Linux, `samba-tool`),
ils créent un utilisateur, un groupe de sécurité global et un local de domaine, et des PSO nommés
`PSO test ...` : protégés contre la suppression accidentelle, renommés, appliqués directement et
par les groupes, une modification faite entre-temps refusée, le PSO trouvé par la console comparé à
`msDS-ResultantPSO` ; puis ils les suppriment.

Avec aussi `PSGPOTOOLS_TEST_LAB_SCRIPTS=1` (Linux), ils lancent les scripts Linux du
[labo](../getting-started/lab.md), `New-PSGPOTierLab.ps1` et `Grant-PSGPOTierDelegation.ps1`, deux fois
chacun : les OU, groupes et comptes des tiers, le mot de passe du labo (un ticket Kerberos de
`tiers1`), la délégation des liens et de la création de GPO (le workflow activé pour le test). Ils changent le domaine pour de
bon : le job `test-samba` de la CI le définit, sur son domaine jetable seulement.

Les écritures d'une approbation (`PSGPOTools.Hardening.tests.ps1`) sont testées avec des mocks :
leur ordre (SYSVOL, les objets que contient la GPO, puis la GPO), la GPO laissée en attente quand
SYSVOL échoue, les permissions retirées et signalées. Le circuit complet, avec ses deux comptes,
tourne aussi contre le contrôleur de domaine (*Approval written to a domain controller*), après les
scripts du lab :

- `tiers1`, dans un processus à lui avec son ticket Kerberos, crée une GPO : elle attend, personne
  ne l'applique ; `tiers1` y ajoute une permission à lui (Domain Users, contrôle total) ;
- l'administrateur l'approuve : Domain Admins est propriétaire de la GPO et de son dossier SYSVOL,
  la permission ajoutée par `tiers1` et ses propres droits ont disparu (et sont signalés),
  Authenticated Users l'applique ;
- `tiers1` ne peut plus l'écrire ;
- une GPO que `tiers1` modifie après son examen n'est pas approuvée, et reste en attente.

La configuration du domaine est gardée et réécrite octet pour octet. Sur un lab à vous,
`PSGPOTOOLS_TEST_TIER1_CCACHE` donne le ticket d'un créateur (`FILE:/tmp/krb5cc_tiers1`) à la place
du mot de passe du lab.

Les tests des objets (`PSGPOTools.LdapObject.tests.ps1`) n'ont besoin que du serveur. Ils écrivent dans
une seule unité d'organisation, `OU=OADUC Tests` du domaine, qui doit exister,
dans des zones DNS et un site à eux nommés `oaduc-test-...`, et suppriment ce qu'ils ont créé.
Les tests du DHCP ont chacun besoin d'un serveur : `PSGPOTOOLS_TEST_DHCP_WINDOWS` (Windows),
`PSGPOTOOLS_TEST_KEA_URI` et `PSGPOTOOLS_TEST_KEA_PASSWORD_FILE` (Kea), `PSGPOTOOLS_TEST_ISC_HOST`,
`PSGPOTOOLS_TEST_ISC_KEY_FILE`, `PSGPOTOOLS_TEST_ISC_CONFIGURATION` et `PSGPOTOOLS_TEST_ISC_LEASES`
(ISC dhcpd) ; ils n'écrivent que dans l'étendue 192.168.250.0 d'un labo.

Deux fichiers demandent leurs propres serveurs. `PSGPOTOOLS_TEST_REPLICATION_SERVERS` donne les deux
contrôleurs d'un domaine jetable, séparés par une virgule, à `PSGPOTools.Replication.tests.ps1` :
`CI/Start-SambaReplicationLab.sh` en crée un (en root). `PSGPOTOOLS_TEST_WINDOWS_DNS_SERVER` donne un
serveur DNS de Windows à `PSGPOTools.DnsServer.tests.ps1`, qui crée et supprime des zones nommées
`oaduc-*.test` ; depuis Linux, `PSGPOTOOLS_TEST_WINDOWS_DNS_USER` et
`PSGPOTOOLS_TEST_WINDOWS_DNS_PASSWORD` nomment un administrateur de ce serveur.

### Ce qu'un job doit lancer

`CI/Invoke-Tests.ps1 -RequireRun` nomme les blocs (`Describe`, `Context`, jokers) pour lesquels un
lancement existe : un de leurs tests sauté avec son bloc (un runtime d'Avalonia manquant, une
variable du domaine mal nommée) ou non lancé, ou aucun de leurs tests, fait échouer le lancement. Un
test qui se saute lui-même pour une autre plateforme (`-Skip:$IsWindows`) non. Chaque lancement écrit
un tableau de ses fichiers (réussis, échoués, sautés, non lancés) dans le résumé de son job sur
GitHub (`GITHUB_STEP_SUMMARY`).

## CI

`.github/workflows/ci.yml` lance sept jobs à chaque push sur `master` et `main`, et à chaque pull
request (avec le seul droit de lire le dépôt ; les actions épinglées à un commit, Pester,
PSScriptAnalyzer et le générateur du site à une version) :

| Job | Lance |
|---|---|
| `build` | construit le module une fois (`CI/03_Build.ps1`), vérifie que son manifeste est celui du dépôt, et le donne aux autres jobs (l'artefact `module`) : ils testent celui-là, et la release le publie |
| `test` | reconstruit le module sous Windows et vérifie qu'il a les mêmes octets (la construction est reproductible), PSScriptAnalyzer sur `Code/` (`PSScriptAnalyzerSettings.psd1` : aucune erreur, aucun avertissement), puis tous les tests sur `windows-latest`, ceux des fenêtres et tous les autres en même temps ; les fenêtres doivent tourner (`-RequireRun`) |
| `test-linux` | tous les tests sur `ubuntu-latest` (Avalonia sur Xvfb) ; les fenêtres doivent tourner |
| `test-samba` | les tests qui écrivent dans un domaine, contre un contrôleur Samba AD provisionné sur la machine de la CI (`CI.TEST`), avec un ticket Kerberos de son administrateur ; la lecture du domaine, les scripts du lab, l'approbation, les modifications, les stratégies de mot de passe, les objets et les commandes de GroupPolicy et d'ActiveDirectory doivent tourner |
| `test-replication` | `PSGPOTools.Replication.tests.ps1` entre deux contrôleurs de domaine Samba AD sur la machine de la CI (Ubuntu 26.04), chacun dans ses propres espaces de noms (réseau et montages) |
| `test-windows-dns` | `PSGPOTools.DnsServer.tests.ps1` sur le serveur DNS de Windows installé sur la machine de la CI, qui n'est pas un contrôleur de domaine : une zone déplacée entre les partitions, ou placée dans Active Directory, n'y est pas testée |
| `test-dhcp` | les tests contre des serveurs DHCP installés sur la machine de la CI : Kea par l'API REST de son agent de contrôle, ISC dhcpd par OMAPI et ses fichiers ; les deux doivent tourner (le serveur DHCP de Windows n'est vérifié que sur les labos) |
| `test-debian` | les paquets Debian (`CI/06_Debian.ps1`) et leur dépôt APT, signé avec une clé du job (`CI/07_AptRepository.ps1`) ; puis, dans un conteneur neuf de Debian 12 et 13 et d'Ubuntu 24.04 et 26.04, `CI/Test-DebianPackage.sh` : `apt` refuse un index modifié, installe HMAD, la commande `hmad` ouvre la fenêtre, une purge ne laisse rien |

La page de chaque commande publique (`docs/<langue>/reference/commands/`, et son entrée dans le menu) est
écrite à partir de son aide par `CI/Update-CommandReference.ps1`, après `CI/03_Build.ps1` ; le premier
`.LINK` de l'aide d'une commande est sa page, que `Get-Help <commande> -Online` ouvre. Un test vérifie que
les pages sont celles de l'aide.

Le dépôt ne garde aucun fichier de Microsoft. Les tests lisent les fichiers ADMX de Windows dans
`sources/PolicyDefinitions`, qui n'est pas dans Git : `CI/Get-AdmxSource.ps1` les y installe avec
`Install-PSGPOAdmx -AllLanguages`, depuis le paquet de Microsoft qu'épingle le module, gardé dans
`sources/package` (la CI le met en cache). `Install-PSGPOAdmx` n'installe que le paquet qu'épingle
`HMAD/Resources/PolicyDefinitions.json` (son adresse, sa taille et son SHA-256), et de lui que les
fichiers épinglés (chaque ensemble, les `.admx` et chaque langue : son nombre de fichiers et un
SHA-256, la casse des noms mise à part). Pour un nouveau paquet de Microsoft,
`CI/Update-AdmxCatalog.ps1 -MsiPath` réécrit le catalogue ; un test le vérifie.

`.github/workflows/release.yml` publie le module sur la PowerShell Gallery pour un tag de version
(`v1.0.0`, `v1.1.0-preview1`) seulement, jamais pour un commit. Il lance les jobs de la CI sur le commit
tagué, puis, chaque job avec les droits dont il a besoin et ceux-là seulement, sous Windows :

1. `CI/04_Publish.ps1` vérifie la version (le tag est la version du manifeste, une préversion est un
   libellé et un chiffre au plus, `CHANGELOG.md` a sa section, la galerie ne l'a pas encore) ;
2. `CI/05_Package.ps1` fait le paquet à partir du module que les tests ont exécuté (l'artefact `module`,
   jamais une construction à lui) : signé avec Authenticode, avec son catalogue `HMAD.cat`, quand les
   secrets `CODE_SIGNING_PFX` (le PFX en Base64) et `CODE_SIGNING_PASSWORD` sont donnés ; son archive,
   les [archives hors ligne](../getting-started/offline.md) avec le runtime Avalonia de chaque
   plateforme, et `SHA256SUMS` ;
3. `actions/attest` atteste chaque fichier de `SHA256SUMS` (`gh attestation verify`) ;
4. `CI/04_Publish.ps1` publie le paquet avec le secret `PSGALLERY_API_KEY`, et la release GitHub est
   créée avec les notes de la version, les archives et `SHA256SUMS` ;

puis sous Linux :

5. `CI/06_Debian.ps1` fait les paquets Debian à partir des archives `linux-x64` et `linux-arm64` de la
   release ; `actions/attest` les atteste, et ils sont ajoutés à la release avec `SHA256SUMS`, qui a
   aussi leurs lignes ;
6. le workflow Documentation est lancé : le site, et le dépôt APT avec les nouveaux paquets.

Les secrets sont ceux de l'environnement `psgallery`, dont les règles de protection s'appliquent avant
qu'ils soient donnés : `CI/Set-GalleryApiKey.ps1` le réserve aux tags `v*` et lui donne une nouvelle clé
d'API de la Gallery (une clé expire au bout d'un an au plus).

Le **dépôt APT** (`<site>/apt`) est refait à chaque publication du site, par le job `apt` de
`.github/workflows/docs.yml`, à partir des releases de GitHub : les cinq dernières versions et les cinq
dernières préversions. Un paquet n'est pris qu'avec l'attestation du workflow Release pour le tag de sa
release. `CI/07_AptRepository.ps1` fait les suites `stable` (sans les préversions) et `preview`, et les
signe. La clé privée est le secret `APT_SIGNING_KEY` de l'environnement `apt`, qui ne sert que la branche
`master` ; la clé publique est `CI/debian/hmad-archive-keyring.asc`, et aucune autre clé ne peut signer.
`CI/New-AptSigningKey.ps1` fait les deux, une fois, et écrit l'empreinte dans les pages Installation.
Sans la clé publique dans le dépôt, il n'y a pas de dépôt APT ; avec elle, un site qui ne peut pas être
signé n'est pas publié.

La documentation est construite et publiée par `.github/workflows/docs.yml` : construite pour chaque pull
request qui la modifie (une page ou une configuration cassée la fait échouer), publiée sur GitHub Pages
depuis la branche seulement, et de nouveau par chaque release. Il fait la page Historique des versions à partir de `CHANGELOG.md`, et met la
version du module (`ModuleVersion` de son manifeste) et le commit à partir duquel le site est construit en
pied de chaque page. Il récupère tout l'historique de git : chaque page dit ses auteurs (`git-authors`,
Zensical 0.1.5) et les dates de sa dernière modification et de sa création
(`git-revision-date-localized`).
