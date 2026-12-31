# Compatibilité avec le module ActiveDirectory

HMAD a des commandes qui portent les noms du module `ActiveDirectory` de Microsoft. Un script écrit
pour ce module fonctionne avec HMAD quand il utilise les commandes ci-dessous, sous Windows et sous Linux,
sur un domaine Samba ou Windows. Cette page dit, pour chacune des 151 commandes du module, si HMAD l'a,
quelle commande de HMAD fait le travail, et ce qui change.

HMAD en a 78. Les 73 autres sont dans [Commandes qui ne sont pas écrites](#commandes-qui-ne-sont-pas-ecrites),
chacune avec sa raison.

## Ce qui vaut pour toutes les commandes

- Elles lisent et écrivent en LDAP. Les services web Active Directory (ADWS) ne servent pas : un
  contrôleur de domaine Samba répond donc comme un contrôleur Windows.
- Les paramètres ont les noms, les alias, les positions et les valeurs de ceux de Microsoft, d'après sa
  documentation pour Windows Server 2025. Un test de HMAD les compare. Un paramètre que HMAD accepte
  mais ne peut pas appliquer est une erreur, pas un oubli silencieux.
- Les objets renvoyés ont les noms des propriétés et des types de Microsoft. Ce ne sont pas des
  instances de ses classes .NET : un script qui teste `-is [Microsoft.ActiveDirectory.Management.ADUser]`
  ne marche pas, `$user['mail']` ne donne rien (écrivez `$user.mail`), et `PropertyNames` n'existe pas.
- Un compte est nommé par son sAMAccountName entier : `PC1$` pour un ordinateur. Les commandes des
  ordinateurs et des comptes de service prennent aussi `PC1`.
- Un objet introuvable est une erreur que `catch` reçoit par le nom de celle de Microsoft,
  `[Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException]`. Avec
  `-ErrorAction SilentlyContinue`, la commande ne renvoie rien.
- `-Filter` a le langage du module : `-eq`, `-like`, `-and`, les variables du script. Il est traduit en
  filtre LDAP. Un texte vide après `-eq` est une erreur, pour que la cellule vide d'un fichier CSV ne
  trouve pas tous les comptes sans valeur : `-eq $null` les trouve. Un `-SearchBase` vide est une erreur,
  sauf sur un catalogue global.
- Une date écrite en texte dans un filtre (`whenCreated -gt "01/01/2020"`) est lue comme une date, le mois
  d'abord. Le module de Microsoft ne trouve rien avec elle : donnez une date dans une variable dans un
  script qui doit faire la même chose avec les deux.
- `-Replace`, `-Add` et `-OtherAttributes` refusent les attributs d'un mot de passe (`unicodePwd`,
  `userPassword`), dont les valeurs seraient dans le journal d'audit : `Set-ADAccountPassword` définit un
  mot de passe. Quand un paramètre et `-Replace` nomment le même attribut, c'est le paramètre qui est écrit.
- Il n'y a ni lecteur `AD:`, ni instance AD LDS.
- Hors de Windows, `-Credential` et `-AuthType Basic` passent par LDAPS. Sans eux, le ticket Kerberos de
  la session sert.
- Chaque modification demande confirmation comme celle de Microsoft (`-WhatIf`, `-Confirm`), et s'inscrit
  au journal d'audit de HMAD. Un script lancé avec `-WhatIf`, ou qui définit `$WhatIfPreference` ou
  `$ConfirmPreference`, est respecté.
- Quand le module de Microsoft est chargé dans la même session, les commandes de HMAD passent d'abord,
  quel que soit l'ordre. Écrivez `HMAD\Get-ADUser` ou `ActiveDirectory\Get-ADUser` pour choisir.
- Avec `ForEach-Object -Parallel` ou `Start-ThreadJob`, importez HMAD d'abord dans la session, puis dans
  le bloc.

## Commandes de HMAD

### Utilisateurs, groupes et ordinateurs

| Commande | Commande de HMAD derrière | Différences |
| --- | --- | --- |
| `Get-ADUser` | `Get-PSGPOObject` | Ne renvoie jamais les ordinateurs. Dans un filtre, `LockedOut` est lu dans lockoutTime, qui reste jusqu'à la prochaine ouverture de session : `Search-ADAccount -LockedOut` donne les comptes verrouillés maintenant. `AccountExpirationDate -notlike "*"` trouve les comptes qui n'expirent jamais ; le module de Microsoft peut n'en trouver aucun. |
| `New-ADUser` | `New-PSGPOUser` | Quand un attribut ou le mot de passe est refusé, il ne reste rien ; le module de Microsoft laisse un utilisateur désactivé. Un utilisateur activé sans mot de passe est refusé, sauf avec `-PasswordNotRequired $true`. |
| `Set-ADUser` | `Set-PSGPOObject` | Une valeur vide d'un paramètre vide son attribut. |
| `Remove-ADUser` | `Remove-PSGPOObject` | Aucune connue. |
| `Get-ADGroup` | `Get-PSGPOObject` | `-ShowMemberTimeToLive` est une erreur : les membres temporaires ne sont pas lus. |
| `New-ADGroup` | `New-PSGPOGroup` | Quand un attribut est refusé, le groupe est supprimé. |
| `Set-ADGroup` | `Set-PSGPOObject` | Une valeur vide d'un paramètre vide son attribut. |
| `Remove-ADGroup` | `Remove-PSGPOObject` | Aucune connue. |
| `Get-ADComputer` | `Get-PSGPOObject` | Le mot de passe LAPS n'est pas renvoyé : `Get-PSGPOLapsPassword` le lit et l'inscrit au journal d'audit. Les adresses viennent du DNS de cet ordinateur. |
| `New-ADComputer` | `New-PSGPOComputer` | Quand un attribut est refusé, le compte est supprimé. |
| `Set-ADComputer` | `Set-PSGPOObject` | Une valeur vide d'un paramètre vide son attribut. |
| `Remove-ADComputer` | `Remove-PSGPOObject` | Un ordinateur qui contient d'autres objets est refusé : `Remove-ADObject -Recursive` les supprime avec lui. |
| `Add-ADGroupMember` | `Add-PSGPOGroupMember` | `-MemberTimeToLive` est une erreur : un membre temporaire n'est pas écrit. Quand un membre est introuvable, aucun n'est ajouté. |
| `Remove-ADGroupMember` | `Remove-PSGPOGroupMember` | Quand un membre est introuvable, aucun n'est retiré. |
| `Get-ADGroupMember` | `Get-PSGPOObjectProperty` | Un membre d'un autre domaine n'est pas renvoyé. Une identité connue (`Utilisateurs authentifiés`) est renvoyée comme son objet du domaine, nommé par son SID. `-Recursive` donne aussi les comptes dont le groupe principal est un groupe imbriqué : avec le module de Microsoft, `Users`, qui contient `Domain Users`, n'en a aucun. |
| `Get-ADPrincipalGroupMembership` | `Get-PSGPOObjectProperty` | Les groupes du domaine seulement. |
| `Add-ADPrincipalGroupMembership` | `Add-PSGPOGroupMember` | Quand un groupe est introuvable, le compte n'est ajouté à aucun. |
| `Remove-ADPrincipalGroupMembership` | `Remove-PSGPOGroupMember` | Quand un groupe est introuvable, le compte n'est retiré d'aucun. |
| `Get-ADAccountAuthorizationGroup` | `Get-PSGPOObject` | Un groupe d'un autre domaine, ou une identité connue qui n'est pas un objet du domaine (`Tout le monde`, `Utilisateurs authentifiés`), n'est pas renvoyé, ni un groupe dont le compte est membre par elle. |

### Comptes

| Commande | Commande de HMAD derrière | Différences |
| --- | --- | --- |
| `Enable-ADAccount` | `Enable-PSGPOAccount` | Aucune connue. |
| `Disable-ADAccount` | `Disable-PSGPOAccount` | Aucune connue. |
| `Unlock-ADAccount` | `Unlock-PSGPOAccount` | Aucune connue. |
| `Search-ADAccount` | `Find-PSGPOObject` | `-PasswordExpired` donne les comptes dont la propriété `PasswordExpired` est vraie, y compris ceux qui doivent changer leur mot de passe à la prochaine ouverture de session. Le module de Microsoft peut n'en renvoyer aucun, alors que son `Get-ADUser` les dit expirés : vérifiez ce qu'un script fait d'eux. Un compte qui n'a jamais ouvert de session est inactif. Sans `-DateTime` ni `-TimeSpan` : 10 jours à venir pour `-AccountExpiring`, 15 jours passés pour `-AccountInactive`. |
| `Set-ADAccountPassword` | `Set-PSGPOAccountPassword` | Ne demande jamais de mot de passe : sans `-NewPassword`, ou sans `-Reset` ni `-OldPassword`, c'est une erreur. Le mot de passe ne passe que par une connexion chiffrée. |
| `Set-ADAccountControl` | `Set-PSGPOObject` | Aucune connue. |
| `Set-ADAccountExpiration` | `Set-PSGPOObject` | Aucune connue. |
| `Clear-ADAccountExpiration` | `Set-PSGPOObject` | Aucune connue. |

### Objets et unités d'organisation

| Commande | Commande de HMAD derrière | Différences |
| --- | --- | --- |
| `Get-ADObject` | `Get-PSGPODirectoryEntry` | `-IncludeDeletedObjects` trouve les objets supprimés ; HMAD ne les restaure pas. |
| `New-ADObject` | `New-PSGPOContact`, `New-PSGPOUser`, `New-PSGPOGroup`… | Un utilisateur, un groupe et un ordinateur reçoivent les valeurs par défaut de `New-ADUser`, `New-ADGroup` et `New-ADComputer`. |
| `Set-ADObject` | `Set-PSGPOObject` | Les noms, les mots de passe et le schéma sont refusés. |
| `Remove-ADObject` | `Remove-PSGPOObject` | `-IncludeDeletedObjects` est une erreur : un objet déjà supprimé n'est pas effacé pour de bon. |
| `Rename-ADObject` | `Rename-PSGPOObject` | Aucune connue. |
| `Move-ADObject` | `Move-PSGPOObject` | `-TargetServer` est une erreur : un objet reste dans son domaine. |
| `Get-ADOrganizationalUnit` | `Get-PSGPODirectory` | Aucune connue. |
| `New-ADOrganizationalUnit` | `New-PSGPOOrganizationalUnit` | Protégée contre la suppression accidentelle par défaut, comme avec le module de Microsoft. Quand un attribut est refusé, l'unité est supprimée. |
| `Set-ADOrganizationalUnit` | `Set-PSGPOObject` | Une valeur vide d'un paramètre vide son attribut. |
| `Remove-ADOrganizationalUnit` | `Remove-PSGPOObject` | Aucune connue. |

### Domaine, forêt et contrôleurs de domaine

| Commande | Commande de HMAD derrière | Différences |
| --- | --- | --- |
| `Get-ADRootDSE` | `Get-PSGPODirectory` | Les niveaux fonctionnels sont des textes. `supportedControl` et `supportedCapabilities` ont les OID sans leur nom. |
| `Get-ADDomain` | `Get-PSGPODirectory` | `-Current` donne le domaine avec lequel HMAD travaille, pour l'ordinateur comme pour l'utilisateur. `DomainMode` est un texte. |
| `Get-ADForest` | `Get-PSGPOReplicationSite` | Idem pour `-Current`. `ForestMode` est un texte. `CrossForestReferences` est toujours vide. |
| `Get-ADDomainController` | `Get-PSGPOReplicationServer` | `-Discover` choisit parmi les contrôleurs de domaine de l'annuaire sans leur demander s'ils répondent ; `-Service ADWS` n'est pas vérifié. `-Server` et `-Credential` sont acceptés aussi avec `-Discover`. |
| `Move-ADDirectoryServer` | `Move-PSGPOReplicationServer` | Ne fait rien quand le serveur est déjà dans le site. |
| `Get-ADDomainControllerPasswordReplicationPolicy` | `Get-PSGPOObject` | Un contrôleur de domaine en écriture est une erreur. `-Allowed` est le choix par défaut. |
| `Get-ADOptionalFeature` | `Get-PSGPOObject` | Aucune connue. |
| `Get-ADTrust` | `Get-PSGPOObject` | Lecture dans l'annuaire ; la relation d'approbation n'est pas testée. |
| `Get-ADServiceAccount` | `Get-PSGPOObject` | Jamais le mot de passe d'un compte de service administré de groupe. |
| `Get-ADComputerServiceAccount` | `Get-PSGPOObject` | Les comptes autonomes, liés à l'ordinateur. Ceux de groupe ne sont pas liés à un ordinateur. |

### Stratégies de mot de passe

| Commande | Commande de HMAD derrière | Différences |
| --- | --- | --- |
| `Get-ADDefaultDomainPasswordPolicy` | `Get-PSGPODefaultPasswordPolicy` | Lecture à la tête du domaine. `-Current` donne le domaine avec lequel HMAD travaille. |
| `Set-ADDefaultDomainPasswordPolicy` | `Set-PSGPOObject` | Les paramètres sont d'abord vérifiés ensemble. Voir [plus bas](#la-strategie-de-mot-de-passe-du-domaine) ce qu'une stratégie de groupe en fait. |
| `Get-ADFineGrainedPasswordPolicy` | `Get-PSGPOFineGrainedPasswordPolicy` | Un compte qui n'a pas le droit de lire les stratégies n'obtient rien, et pas d'erreur. |
| `New-ADFineGrainedPasswordPolicy` | `New-PSGPOFineGrainedPasswordPolicy` | `ReversibleEncryptionEnabled` vaut faux quand il n'est pas donné ; donnez-le dans un script qui doit faire la même chose avec les deux modules. Les paramètres sont d'abord vérifiés ensemble. |
| `Set-ADFineGrainedPasswordPolicy` | `Set-PSGPOFineGrainedPasswordPolicy` | Les paramètres sont d'abord vérifiés ensemble. |
| `Remove-ADFineGrainedPasswordPolicy` | `Remove-PSGPOFineGrainedPasswordPolicy` | Aucune connue. |
| `Get-ADFineGrainedPasswordPolicySubject` | `Get-PSGPOFineGrainedPasswordPolicy` | Aucune connue. |
| `Add-ADFineGrainedPasswordPolicySubject` | `Add-PSGPOFineGrainedPasswordPolicySubject` | Un ordinateur est refusé. HMAD avertit pour un groupe dont les membres ne reçoivent pas la stratégie. |
| `Remove-ADFineGrainedPasswordPolicySubject` | `Remove-PSGPOFineGrainedPasswordPolicySubject` | Aucune connue. |
| `Get-ADUserResultantPasswordPolicy` | `Get-PSGPOResultantPasswordPolicy` | Aucune connue. |

### Sites et réplication

| Commande | Commande de HMAD derrière | Différences |
| --- | --- | --- |
| `Get-ADReplicationSite` | `Get-PSGPOReplicationSite` | Sans paramètre, le site du sous-réseau de cet ordinateur, sinon celui du contrôleur de domaine. Hors de Windows, le planning est celui d'HMAD. |
| `New-ADReplicationSite` | `New-PSGPOReplicationSite` | Quand une étape est refusée, les précédentes sont annulées. |
| `Set-ADReplicationSite` | `Set-PSGPOReplicationSite` | Le KCC de Samba ne lit qu'une partie des options. Quand une étape est refusée, les précédentes sont annulées. |
| `Remove-ADReplicationSite` | `Remove-PSGPOReplicationSite` | Un site qui a des contrôleurs de domaine est refusé, tout comme le dernier. Le site est d'abord retiré de ses liens de sites et de ses sous-réseaux. |
| `Get-ADReplicationSubnet` | `Get-PSGPOReplicationSubnet` | Aucune connue. |
| `New-ADReplicationSubnet` | `New-PSGPOReplicationSubnet` | Une adresse qui n'est pas celle de son réseau est refusée avant l'envoi. |
| `Set-ADReplicationSubnet` | `Set-PSGPOReplicationSubnet` | Aucune connue. |
| `Remove-ADReplicationSubnet` | `Remove-PSGPOReplicationSubnet` | Aucune connue. |
| `Get-ADReplicationSiteLink` | `Get-PSGPOReplicationSiteLink` | Hors de Windows, le planning est celui d'HMAD. |
| `New-ADReplicationSiteLink` | `New-PSGPOReplicationSiteLink` | Un lien d'un seul site est accepté ; un lien sans site est refusé. |
| `Set-ADReplicationSiteLink` | `Set-PSGPOReplicationSiteLink` | Un lien d'un seul site est accepté ; un lien sans site est refusé. |
| `Remove-ADReplicationSiteLink` | `Remove-PSGPOReplicationSiteLink` | Le lien est d'abord retiré de ses ponts. |
| `Get-ADReplicationSiteLinkBridge` | `Get-PSGPOReplicationSiteLinkBridge` | Aucune connue. |
| `New-ADReplicationSiteLinkBridge` | `New-PSGPOReplicationSiteLinkBridge` | Aucune connue. |
| `Set-ADReplicationSiteLinkBridge` | `Set-PSGPOReplicationSiteLinkBridge` | Aucune connue. |
| `Remove-ADReplicationSiteLinkBridge` | `Remove-PSGPOReplicationSiteLinkBridge` | Aucune connue. |
| `Get-ADReplicationConnection` | `Get-PSGPOReplicationConnection` | Hors de Windows, le planning est celui d'HMAD. |
| `Set-ADReplicationConnection` | `Set-PSGPOReplicationConnection` | Une connexion du KCC devient une connexion faite à la main. Microsoft n'a pas de commande pour en créer ou en supprimer une : `New-PSGPOReplicationConnection` et `Remove-PSGPOReplicationConnection` le font. |
| `Get-ADReplicationPartnerMetadata` | `Get-PSGPOReplicationConnection` | Lecture dans les attributs repsFrom et repsTo de chaque contrôleur de domaine, avec les droits d'un administrateur. `IntersiteTransport` n'est pas donné, et `Writable` vaut faux sur un contrôleur de domaine Samba. |
| `Get-ADReplicationUpToDatenessVectorTable` | `Get-PSGPOReplicationServer` | Lecture dans l'attribut replUpToDateVector, avec les droits d'un administrateur. Les anciens contrôleurs de domaine y figurent, sans partenaire. |
| `Sync-ADObject` | `Sync-PSGPOReplication` | Un contrôleur de domaine Samba réplique tout le contexte de nommage de l'objet, pas l'objet seul. `-PasswordOnly` y est une erreur, et Linux a besoin de python3-samba pour le solliciter. |

## La stratégie de mot de passe du domaine

`Set-ADDefaultDomainPasswordPolicy` écrit les attributs de la tête du domaine, comme la commande de
Microsoft. La suite n'est pas la même partout.

- Sur un domaine Windows, une stratégie de groupe fixe les mêmes valeurs, en général Default Domain
  Policy. L'émulateur PDC l'applique de nouveau et remet ses valeurs. Changez aussi la stratégie de
  groupe ; HMAD le rappelle par un avertissement.
- Sur un domaine Samba, c'est la tête du domaine qui compte, et `samba-tool domain passwordsettings`
  écrit les mêmes attributs. Une stratégie de groupe ne les change que si les contrôleurs de domaine
  appliquent les stratégies de groupe (`apply group policies = yes` dans `smb.conf`).

## Commandes qui ne sont pas écrites

*Impossible* veut dire que LDAP ne le permet pas. *Pas écrite* veut dire que rien dans HMAD ne le fait, ou
qu'une autre commande le fait ; elle est donnée quand il y en a une. Dans ces commandes, `<DN>` est un nom
unique (distinguished name), et `…` la fin du nom de votre domaine.

### Comptes de service

| Commande | À utiliser à la place | Raison |
| --- | --- | --- |
| `New-ADServiceAccount` | Hors de HMAD, sous Samba : `samba-tool service-account create`. | Pas écrite : HMAD ne fait ni la liste de ceux qui peuvent lire le mot de passe, ni la clé de la forêt dont il est dérivé. |
| `Set-ADServiceAccount` | `Set-ADObject`, avec ce que `Get-ADServiceAccount` renvoie | Pas écrite : les attributs ordinaires se changent avec `Set-ADObject` ; pas ceux qui peuvent lire le mot de passe. |
| `Remove-ADServiceAccount` | `Remove-ADObject`, avec ce que `Get-ADServiceAccount` renvoie | Pas écrite : la commande ci-contre le fait. |
| `Add-ADComputerServiceAccount` | `Set-ADObject <DN> -Add @{ 'msDS-HostServiceAccount' = <DN> }` | Pas écrite : la commande ci-contre le fait, avec les noms uniques de l'ordinateur et du compte. |
| `Remove-ADComputerServiceAccount` | `Set-ADObject <DN> -Remove @{ 'msDS-HostServiceAccount' = <DN> }` | Pas écrite : la commande ci-contre le fait. |
| `Install-ADServiceAccount` | Aucune. | Impossible : elle agit sur l'ordinateur Windows local (sa LSA), pas sur l'annuaire. |
| `Uninstall-ADServiceAccount` | Aucune. | Impossible : même raison. |
| `Test-ADServiceAccount` | Aucune. | Impossible : elle demande à l'ordinateur Windows local s'il peut utiliser le compte. |
| `Reset-ADServiceAccountPassword` | Aucune. | Impossible : elle s'exécute sur l'ordinateur Windows où le compte est installé. |
| `Start-ADServiceAccountMigration` | Aucune. | Pas écrite : la migration vers un compte de service administré délégué demande des contrôleurs de domaine Windows Server 2025, et HMAD n'a rien pour elle. |
| `Complete-ADServiceAccountMigration` | Aucune. | Pas écrite : la migration vers un compte de service administré délégué demande des contrôleurs de domaine Windows Server 2025, et HMAD n'a rien pour elle. |
| `Undo-ADServiceAccountMigration` | Aucune. | Pas écrite : la migration vers un compte de service administré délégué demande des contrôleurs de domaine Windows Server 2025, et HMAD n'a rien pour elle. |
| `Reset-ADServiceAccountMigration` | Aucune. | Pas écrite : la migration vers un compte de service administré délégué demande des contrôleurs de domaine Windows Server 2025, et HMAD n'a rien pour elle. |

### Domaine, forêt et contrôleurs de domaine (pas écrites)

| Commande | À utiliser à la place | Raison |
| --- | --- | --- |
| `Set-ADDomain` | `Set-ADObject <DN>` | Pas écrite : les attributs sont ceux de la tête du domaine (`managedBy`, `msDS-AllowedDNSSuffixes`), que la commande ci-contre change. |
| `Set-ADForest` | `Set-ADObject (Get-ADForest).PartitionsContainer -Add @{ uPNSuffixes = … }` | Pas écrite : les suffixes UPN se changent avec la commande ci-contre. |
| `Set-ADDomainMode` | Hors de HMAD, sous Samba : `samba-tool domain level raise`. | Pas écrite : le niveau ne se redescend pas toujours, et HMAD ne vérifie pas d'abord les contrôleurs de domaine. |
| `Set-ADForestMode` | Hors de HMAD, sous Samba : `samba-tool domain level raise`. | Pas écrite : même raison. |
| `Move-ADDirectoryServerOperationMasterRole` | Hors de HMAD, sous Samba : `samba-tool fsmo transfer`. | Pas écrite : HMAD montre les rôles mais ne les déplace pas. `Get-ADDomain` et `Get-ADForest` disent qui les a. |
| `Enable-ADOptionalFeature` | Aucune. | Pas écrite : c'est sans retour pour la corbeille, et HMAD n'a rien pour elle. `Get-ADOptionalFeature` dit ce qui est activé. |
| `Disable-ADOptionalFeature` | Aucune. | Pas écrite : même raison. |
| `Restore-ADObject` | Aucune. | Pas écrite : HMAD ne restaure pas un objet supprimé. `Get-ADObject -IncludeDeletedObjects` le trouve. |
| `Add-ADDomainControllerPasswordReplicationPolicy` | `Set-ADObject <DN> -Add @{ 'msDS-RevealOnDemandGroup' = <DN> }` | Pas écrite : la commande ci-contre le fait sur le compte d'ordinateur du contrôleur de domaine en lecture seule (`msDS-NeverRevealGroup` pour les refusés). |
| `Remove-ADDomainControllerPasswordReplicationPolicy` | `Set-ADObject <DN> -Remove @{ 'msDS-RevealOnDemandGroup' = <DN> }` | Pas écrite : même raison. |
| `Get-ADDomainControllerPasswordReplicationPolicyUsage` | Aucune. | Pas écrite : HMAD ne lit pas quels mots de passe un contrôleur de domaine en lecture seule conserve. |
| `Get-ADAccountResultantPasswordReplicationPolicy` | Aucune. | Pas écrite : HMAD ne calcule pas ce qu'un contrôleur de domaine en lecture seule décide pour un compte. |
| `Get-ADDCCloningExcludedApplicationList` | Aucune. | Impossible : elle examine les programmes et services du contrôleur de domaine Windows local. |
| `New-ADDCCloneConfigFile` | Aucune. | Impossible : elle écrit un fichier sur le contrôleur de domaine Windows local, pour cloner sa machine virtuelle. |

### Réplication

| Commande | À utiliser à la place | Raison |
| --- | --- | --- |
| `Get-ADReplicationFailure` | `Get-ADReplicationPartnerMetadata` | Pas écrite : l'annuaire ne garde pas en LDAP l'heure du premier échec. La commande ci-contre donne le nombre d'échecs de suite et la dernière erreur. |
| `Get-ADReplicationQueueOperation` | Aucune. | Pas écrite : la file est dans la mémoire du contrôleur de domaine, et Samba ne la donne pas en LDAP. |
| `Get-ADReplicationAttributeMetadata` | Aucune. | Pas écrite : HMAD ne lit pas replPropertyMetaData. |

### Stratégies et silos d'authentification

| Commande | À utiliser à la place | Raison |
| --- | --- | --- |
| `Get-ADAuthenticationPolicy` | `Get-ADObject -SearchBase 'CN=AuthN Policy Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-AuthNPolicy)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADAuthenticationPolicySilo` | `Get-ADObject -SearchBase 'CN=AuthN Policy Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-AuthNPolicySilo)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `New-ADAuthenticationPolicy` | Hors de HMAD, sous Samba : `samba-tool domain auth policy`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADAuthenticationPolicy` | Hors de HMAD, sous Samba : `samba-tool domain auth policy`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADAuthenticationPolicy` | Hors de HMAD, sous Samba : `samba-tool domain auth policy`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `New-ADAuthenticationPolicySilo` | Hors de HMAD, sous Samba : `samba-tool domain auth silo`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADAuthenticationPolicySilo` | Hors de HMAD, sous Samba : `samba-tool domain auth silo`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADAuthenticationPolicySilo` | Hors de HMAD, sous Samba : `samba-tool domain auth silo`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Grant-ADAuthenticationPolicySiloAccess` | Hors de HMAD, sous Samba : `samba-tool domain auth silo`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Revoke-ADAuthenticationPolicySiloAccess` | Hors de HMAD, sous Samba : `samba-tool domain auth silo`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADAccountAuthenticationPolicySilo` | `Set-ADUser -AuthenticationPolicy … -AuthenticationPolicySilo …` | Pas écrite : les paramètres de `Set-ADUser` et `Set-ADComputer` le font. |
| `Show-ADAuthenticationPolicyExpression` | Aucune. | Impossible : elle ouvre une fenêtre de Windows pour éditer les conditions. |

### Revendications et accès central

| Commande | À utiliser à la place | Raison |
| --- | --- | --- |
| `Get-ADClaimType` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ClaimType)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADClaimTransformPolicy` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ClaimsTransformationPolicyType)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADResourceProperty` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ResourceProperty)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADResourcePropertyList` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ResourcePropertyList)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADResourcePropertyValueType` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ValueType)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADCentralAccessPolicy` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msAuthz-CentralAccessPolicy)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `Get-ADCentralAccessRule` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msAuthz-CentralAccessRule)' -Properties *` | Pas écrite : la commande ci-contre lit les objets, avec les noms de leurs attributs LDAP. |
| `New-ADClaimType` | Hors de HMAD, sous Samba : `samba-tool domain claim claim-type`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADClaimType` | Hors de HMAD, sous Samba : `samba-tool domain claim claim-type`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADClaimType` | Hors de HMAD, sous Samba : `samba-tool domain claim claim-type`. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `New-ADClaimTransformPolicy` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADClaimTransformPolicy` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADClaimTransformPolicy` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADClaimTransformLink` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Clear-ADClaimTransformLink` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `New-ADResourceProperty` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADResourceProperty` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADResourceProperty` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `New-ADResourcePropertyList` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADResourcePropertyList` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADResourcePropertyList` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Add-ADResourcePropertyListMember` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADResourcePropertyListMember` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `New-ADCentralAccessPolicy` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADCentralAccessPolicy` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADCentralAccessPolicy` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Add-ADCentralAccessPolicyMember` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADCentralAccessPolicyMember` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `New-ADCentralAccessRule` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Set-ADCentralAccessRule` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
| `Remove-ADCentralAccessRule` | Aucune. | Pas écrite : HMAD ne connaît pas les règles de ces objets (conditions, liens, valeurs par défaut), et une erreur ouvre ou ferme des accès. |
