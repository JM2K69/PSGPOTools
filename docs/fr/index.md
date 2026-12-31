# HMAD

**HMAD** (Harden Box for Samba AD - Management Tools) gère les stratégies de groupe et les objets d'un domaine, dans l'esprit de GPMC et
d'Utilisateurs et ordinateurs Active Directory, écrit en PowerShell 7 avec une interface
[Avalonia](https://avaloniaui.net/) : les GPO, les utilisateurs et ordinateurs, la délégation, les
stratégies de mot de passe, le DNS, le DHCP et les sites. Il fonctionne sous **Windows et Linux**,
aussi bien avec les domaines **Samba AD** qu'avec ceux d'**Active Directory**. Il s'appelait HGPM
jusqu'à la 0.5.2 : `Start-HGPM` l'ouvre toujours, et un domaine en service n'a rien à changer.

!!! info "Un produit de la communauté Hardenad"
    HMAD est un produit de la communauté [Hardenad](https://hardenad.net/). **À propos**, dans la
    [fenêtre HMAD](features/start-hmad.md#a-propos), donne la version du module installée
    et mène à [hardenad.net](https://hardenad.net/).

=== "Samba AD (Linux)"

    ![La vue Group Policy Management sur un domaine Samba AD](assets/screenshots/01-console-domain.fr.png)

=== "Active Directory (Windows)"

    ![La vue Group Policy Management sur un domaine Active Directory](assets/screenshots/65-console-active-directory.fr.png)

## Ce qu'il fait

<div class="grid cards" markdown>

- **Une seule fenêtre**

    `Start-HMAD` : tous les outils du module dans une fenêtre, dans la même langue, le même thème et
    sur le même domaine.
    [La fenêtre HMAD](features/start-hmad.md)

- **Les commandes de Microsoft**

    `Get-GPO`, `New-GPO`, `Get-ADUser`, `New-ADUser`... : les commandes des modules GroupPolicy et
    ActiveDirectory, avec leurs noms et leurs paramètres, pour Samba AD et Active Directory, depuis
    Windows et Linux.
    [GroupPolicy](reference/compatibility-grouppolicy.md), [ActiveDirectory](reference/compatibility-activedirectory.md)

- **Vue Group Policy Management**

    Le domaine, ses OU et leurs liens de GPO, les Group Policy Objects, comme GPMC les montre :
    créer, lier, supprimer et restaurer des GPO, appliquer (Enforced), désactiver et ordonner leurs liens, bloquer l'héritage, régler leur statut et leur filtrage de sécurité.
    [La console](features/console.md)

- **Utilisateurs et ordinateurs**

    L'arborescence du domaine, ses objets et leurs propriétés, comme Utilisateurs et ordinateurs
    Active Directory : créer, déplacer, renommer, supprimer, les comptes et leurs mots de passe, les
    membres des groupes, LAPS, les autorisations, la délégation de contrôle.
    [Utilisateurs et ordinateurs](features/users-and-computers.md)

- **Délégation et rôles**

    Les rôles du domaine (des tâches et des autorisations sous un nom), qui les détient et où, et la
    dérive de ce qui a été attribué ; des rôles prédéfinis, dont ceux d'une administration en tiers.
    [Délégation et rôles](features/delegation-and-roles.md)

- **DNS et DHCP**

    Les zones intégrées à Active Directory et leurs enregistrements, en LDAP ; les serveurs DHCP de
    Windows, Kea et ISC dhcpd : étendues, baux, réservations, options, classes et stratégies.
    [DNS](features/dns.md) et [DHCP](features/dhcp.md)

- **Sites et services, Éditeur de l'annuaire**

    Les sites, les sous-réseaux, les liens de sites et la réplication de la forêt ; chaque entrée de
    chaque contexte de nommage et ses attributs, comme ADSI Edit.
    [Sites et services](features/sites-and-services.md) et
    [Éditeur de l'annuaire](features/directory-editor.md)

- **Éditeur de stratégies**

    Les modèles d'administration (ADMX/ADML), les paramètres de sécurité (GptTmpl.inf) et les
    préférences de stratégie de groupe d'une GPO, lus dans SYSVOL et enregistrés là.
    [L'éditeur de stratégies](features/policy-editor.md)

- **Historique et approbation**

    Des sauvegardes avec commentaires et étiquettes, la frise de chaque GPO, les différences entre
    deux versions, la restauration, l'écart avec la version approuvée, et un workflow
    d'approbation Tier 0 / Tier 1.
    [Sauvegardes et historique](features/backup-history.md)

- **Les droits du domaine**

    La console propose ce que le compte gère (ses délégations) et montre le reste en lecture, la configuration est celle du
    domaine (SYSVOL), et le workflow ne repose que sur les ACL de l'annuaire et de SYSVOL.
    [Délégation](features/delegation.md)

- **Stratégies de mot de passe (PSO)**

    Une console à elles, `Show-PSOManagerAvalonia`, pour les stratégies de mot de passe affinées,
    comme le Centre d'administration Active Directory : les créer, les appliquer, et voir celle qui
    s'applique à un utilisateur ou à un groupe, et pourquoi.
    [Stratégies de mot de passe](features/password-policies.md)

- **Créateur de filtres WMI**

    Des filtres WMI construits à partir de requêtes prêtes à l'emploi ou d'un générateur, vérifiés
    à la saisie, testés sur l'ordinateur, exportés en `.mof` ou créés dans le domaine.
    [Créateur de filtres WMI](features/wmi-filter-creator.md)

- **Policy Analyzer**

    Les GPO, les sauvegardes et les baselines de sécurité de Microsoft comparées paramètre par
    paramètre, avec les fichiers `.PolicyRules` du Security Compliance Toolkit ; une baseline
    écrite dans une GPO.
    [Policy Analyzer](features/policy-analyzer.md)

- **Journal d'audit**

    Ce que les consoles et les commandes ont modifié dans le domaine, activé par défaut : qui,
    quand, d'où, sur quelle GPO ou quel objet, filtré et exporté en CSV.
    [Journal d'audit](features/audit-log.md)

</div>

## En bref

| | |
|---|---|
| **Fonctionne sous** | Windows 10/11 et Server, Linux (Debian, Ubuntu, RHEL…), avec PowerShell 7.4 ou plus |
| **Domaines** | Samba AD (4.x) et Active Directory (contrôleurs de domaine Windows Server) |
| **Annuaire** | LDAP (System.DirectoryServices.Protocols), Kerberos ; LDAPS avec un mot de passe |
| **SYSVOL** | le chemin UNC sous Windows ; `smbclient` et les bindings Python de Samba sous Linux |
| **DNS, DHCP** | les zones en LDAP ; le RPC du serveur DHCP de Windows, l'API REST de Kea, OMAPI et les fichiers d'ISC dhcpd |
| **Création et suppression de GPO** | RSAT (`New-GPO`, `Remove-GPO`) sous Windows ; `samba-tool` sous Linux |
| **Interface** | Avalonia 11, installé à la première ouverture de la fenêtre |

## Par où commencer

1. [Installer le module](getting-started/installation.md) et ce qu'il demande sur votre plateforme.
2. [Ouvrir HMAD](getting-started/first-steps.md) sur votre domaine.
3. Suivre un [workflow](workflows/index.md) : créer et lier une GPO, la sauvegarder et la
   restaurer, faire approuver les GPO des techniciens Tier 1.

Les captures de cette documentation viennent du [labo](getting-started/lab.md) : un domaine Samba
AD `hardenbox.labo` et un domaine Windows `powershell.labo`.
