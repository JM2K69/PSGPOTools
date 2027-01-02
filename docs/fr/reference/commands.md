# Commandes

Chaque commande a sa page, son aide avec ses paramètres et ses exemples (en anglais) : cliquez sur
son nom. `Get-Help <commande> -Full` donne la même aide dans PowerShell, et `Get-Help <commande> -Online`
ouvre sa page. Les commandes qui modifient le domaine acceptent `-WhatIf` et `-Confirm`. Les paramètres qui
prennent un compte (`-ApplyTo`, `-DenyTo`, `-Account`) complètent les [comptes bien connus](well-known-accounts.md)
avec Tab.

## Le domaine

| Commande | Fait |
|---|---|
| [`Get-PSGPODirectory`](commands/get-psgpodirectory.md) `[-Server] [-Credential] [-UseSsl] [-Port]` | lit le domaine en LDAP : ses OU, GPO, liens, les droits du compte, la configuration du domaine et son workflow d'approbation |
| [`Import-PSGPODirectory`](commands/import-psgpodirectory.md) `-Path` | lit un domaine depuis une description JSON (hors ligne, démonstrations, tests) |
| [`Show-GPOManagerAvalonia`](commands/show-gpomanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-NoDirectory] [-PolicyDefinitions] [-UICulture] [-Language]` | ouvre la console |
| [`Get-PSGPOConfiguration`](commands/get-psgpoconfiguration.md) `[-Directory] [-Server]` | la configuration utilisée, et d'où elle vient |
| [`Show-ConfigurationAvalonia`](commands/show-configurationavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Language]` | ouvre la fenêtre de la configuration du domaine : chaque paramètre, sa valeur et sa valeur par défaut, modifiés et enregistrés dans SYSVOL par un administrateur du domaine |
| [`Test-PSGPOHealth`](commands/test-psgpohealth.md) `[-Name] [-Directory] [-Server] [-DomainController]` | vérifie les GPO comme GPMC et gpotool : leur dossier et leurs versions dans SYSVOL, leurs extensions côté client, les dossiers sans GPO, les liaisons, et leur réplication sur chaque contrôleur de domaine |
| [`Test-PSGPOSecurityPosture`](commands/test-psgposecurityposture.md) `[-Directory] [-Server] [-SystemLog]` | vérifie qui peut créer, modifier et lier des GPO hors du Tier 0 et du workflow, et à qui sont les dossiers de SYSVOL que lisent les ordinateurs et les consoles ; les constats High dans le journal du système |
| [`Get-PSGPOReplicationStatus`](commands/get-psgporeplicationstatus.md) `[-Name] [-Directory] [-Server] [-DomainController]` | compare les GPO de chaque contrôleur de domaine, dans son annuaire et son SYSVOL, à la référence, comme l'onglet État de GPMC |

## Les GPO

| Commande | Fait |
|---|---|
| [`Find-PSGPO`](commands/find-psgpo.md) `[-Name] [-Id] [-LinkedTo] [-Linked\|-NotLinked] [-WmiFilter] [-Account [-Permission]] [-Extension] [-Setting] [-Status] [-ApprovalState] [-Comment]` | recherche des GPO, comme la recherche de GPMC |
| [`New-PSGPO`](commands/new-psgpo.md) `-Name [-Template\|-StarterGpo] [-Status Enabled\|ComputerOnly\|UserOnly] [-Comment]` | crée une GPO, vide, à partir d'un modèle ou d'un objet GPO Starter |
| [`Copy-PSGPO`](commands/copy-psgpo.md) `-Name -TargetName [-CopyAcl]` | copie une GPO dans une nouvelle GPO de son domaine, comme Copier et Coller de GPMC : ses paramètres, son état, son filtre WMI et son commentaire, pas ses liens |
| [`Get-PSGPOStarterGpo`](commands/get-psgpostartergpo.md) `[-Name]` | les objets GPO Starter du domaine, Système et Personnalisés |
| [`New-PSGPOStarterGpo`](commands/new-psgpostartergpo.md) `-Name [-Description] [-FromGpo]` | crée un objet GPO Starter, vide ou avec les modèles d'administration d'une GPO |
| [`Remove-PSGPOStarterGpo`](commands/remove-psgpostartergpo.md) `-Name` | supprime des objets GPO Starter personnalisés |
| [`Get-PSGPOModeling`](commands/get-psgpomodeling.md) `[-Computer] [-ComputerGroup] [-User] [-UserGroup] [-Site] [-Loopback] [-FalseWmiFilter]` | les GPO qu'un ordinateur et un utilisateur appliqueraient, d'après l'annuaire, comme la modélisation de GPMC |
| [`Get-PSGPOResult`](commands/get-psgporesult.md) `[-ComputerName] [-User] [-Scope] [-Path]` | ce qu'un ordinateur et un utilisateur ont appliqué, comme les résultats de stratégie de groupe (gpresult, samba-gpupdate --rsop) |
| [`Invoke-PSGPOUpdate`](commands/invoke-psgpoupdate.md) `[-ComputerName] [-Target] [-User] [-Force]` | fait appliquer leurs GPO aux ordinateurs tout de suite (gpupdate, Invoke-GPUpdate, samba-gpupdate) |
| [`Remove-PSGPO`](commands/remove-psgpo.md) `-Name [-BackupPath] [-NoBackup]` | supprime des GPO et leurs liens, sauvegardées d'abord |
| [`Approve-PSGPO`](commands/approve-psgpo.md) `-Name [-CreatorRights ReadOnly\|EditSettings] [-ApplyTo] [-DenyTo] [-CreateFilteringGroups] [-GroupContainer] [-BackupPath]` | approuve des GPO en attente d'approbation, avec leur filtrage de sécurité (et ses groupes) |
| [`Initialize-PSGPOWorkflow`](commands/initialize-psgpoworkflow.md) `[-Apply]` | vérifie, et avec `-Apply` pose, la délégation de la création de GPO aux créateurs, une fois le magasin central créé |
| [`New-PSGPOLink`](commands/new-psgpolink.md) `-Name -Target [-Enforced] [-Disabled]` | lie des GPO au domaine ou à une OU, avec la plus faible priorité |
| [`Set-PSGPOLink`](commands/set-psgpolink.md) `-Name -Target [-Enabled] [-Enforced] [-Order]` | active, désactive, applique (Enforced) ou déplace des liens |
| [`Remove-PSGPOLink`](commands/remove-psgpolink.md) `-Name -Target` | supprime des liens, les GPO restent |
| [`Set-PSGPOInheritance`](commands/set-psgpoinheritance.md) `-Target -Blocked` | bloque l'héritage du domaine ou d'une OU, ou non |
| [`Get-PSGPOInheritance`](commands/get-psgpoinheritance.md) `-Target` | les liens du domaine ou d'une OU par ordre de lien, et les GPO qui s'y appliquent par priorité, comme les onglets de GPMC |
| [`Set-PSGPO`](commands/set-psgpo.md) `-Name [-NewName] [-Status Enabled\|ComputerOnly\|UserOnly\|Disabled] [-WmiFilter] [-NoWmiFilter] [-Comment]` | renomme une GPO, règle le statut, le filtre WMI et le commentaire de GPO |
| [`Get-PSGPOPermission`](commands/get-psgpopermission.md) `-Name` | les autorisations de GPO, comme l'onglet Délégation de GPMC : chaque compte et son niveau |
| [`Get-PSGPOReport`](commands/get-psgporeport.md) `-Name`, `-All` `[-ReportType Object\|Xml\|Html] [-Path]` | le rapport de GPO, comme Get-GPOReport de GPMC : détails, liens, délégation, paramètres, et ce que HMAD n'interprète pas |
| [`Set-PSGPOPermission`](commands/set-psgpopermission.md) `-Name -Account [-Permission GpoRead\|GpoApply\|GpoEdit\|GpoEditDeleteModifySecurity\|None] [-SecurityFiltering Add\|Remove]` | donne un niveau à un compte sur des GPO, ou change leur filtrage de sécurité, dans l'annuaire et dans SYSVOL |
| [`Get-PSGPOWmiFilter`](commands/get-psgpowmifilter.md) `[-Name]` | les filtres WMI du domaine, leurs requêtes et leurs GPO |
| [`New-PSGPOWmiFilter`](commands/new-psgpowmifilter.md) `-Name -Query [-Namespace] [-Description]` | crée un filtre WMI |
| [`Set-PSGPOWmiFilter`](commands/set-psgpowmifilter.md) `-Name [-NewName] [-Description] [-Query] [-Namespace]` | modifie le nom, la description ou les requêtes d'un filtre WMI |
| [`Remove-PSGPOWmiFilter`](commands/remove-psgpowmifilter.md) `-Name` | supprime des filtres WMI qu'aucune GPO n'utilise |
| [`Export-PSGPOWmiFilter`](commands/export-psgpowmifilter.md) `-Name -Path [-Force]`, `-InputObject -Path [-Domain]` | exporte des filtres WMI en fichiers `.mof`, comme GPMC ; avec `-InputObject`, des filtres écrits sans domaine |
| [`Import-PSGPOWmiFilter`](commands/import-psgpowmifilter.md) `-Path [-Name]` | crée des filtres WMI à partir de fichiers `.mof` de GPMC ou de HMAD |
| [`Get-PSGPOWmiFilterPermission`](commands/get-psgpowmifilterpermission.md) `[-Name]` | qui crée des filtres WMI (sans `-Name`), qui modifie chaque filtre, comme les onglets Délégation de GPMC |
| [`Show-WmiFilterCreatorAvalonia`](commands/show-wmifiltercreatoravalonia.md) `[-Path] [-Server] [-Credential] [-UseSsl] [-Language]` | ouvre le créateur de filtres WMI : requêtes prêtes à l'emploi, générateur de requête, vérification, test, export `.mof`, création dans le domaine |
| [`Get-PSGPOWmiQueryTemplate`](commands/get-psgpowmiquerytemplate.md) `[-Id] [-Category] [-Value]` | les requêtes WQL prêtes à l'emploi du créateur, leurs paramètres remplis |
| [`Test-PSGPOWmiFilter`](commands/test-psgpowmifilter.md) `-Query [-Namespace]`, `-InputObject`, `-Path` `[-ComputerName] [-Credential]` | teste un filtre WMI sur un ordinateur, comme Windows l'évalue (Windows) |
| [`Set-PSGPOWmiFilterPermission`](commands/set-psgpowmifilterpermission.md) `[-Name] -Account -Permission WmiCreate\|WmiEdit\|WmiFullControl\|None` | délègue la création des filtres WMI, ou la modification d'un filtre, avec les ACE de GPMC |

Un nom donné avec `-Name` est le nom de la GPO, crochets compris (`Servers [Lyon]`) ; avec `*` ou `?`, c'est un motif. Deux GPO de même nom sont prises chacune.

`-Directory` (venant de `Get-PSGPODirectory`) ou `-Server` donne le domaine à chacune ; sans eux,
le domaine de l'ordinateur est lu.

```powershell
$Directory = Get-PSGPODirectory -Server dc.hardenbox.labo
New-PSGPO -Directory $Directory -Name 'T1 - Servers - Proxy' -Status ComputerOnly
Approve-PSGPO -Directory $Directory -Name 'T1 - Servers - Proxy' -ApplyTo 'APPLY_T1 - Servers - Proxy'
```

## Les sauvegardes

| Commande | Fait |
|---|---|
| [`Backup-PSGPO`](commands/backup-psgpo.md) `-Path [-Name] [-Comment] [-Label] [-Approve] [-Force]` | sauvegarde les GPO qui ont changé depuis leur dernière sauvegarde |
| [`Get-PSGPOBackup`](commands/get-psgpobackup.md) `-Path [-Name] [-Id] [-Label] [-Approved] [-Template] [-Deleted]` | liste les sauvegardes, la plus récente d'abord ; `-Deleted` : la corbeille |
| [`Compare-PSGPOBackup`](commands/compare-psgpobackup.md) `-ReferenceBackup -DifferenceBackup` | ce qui a changé entre deux sauvegardes, paramètre par paramètre |
| [`Restore-PSGPO`](commands/restore-psgpo.md) `-Backup [-NoBackup] [-RestoreLink]` | remet une GPO comme une sauvegarde la contient, ou recrée une GPO supprimée |
| [`Remove-PSGPOBackup`](commands/remove-psgpobackup.md) `-Backup` | supprime définitivement une GPO de la corbeille : toutes ses sauvegardes |
| [`Set-PSGPOBackup`](commands/set-psgpobackup.md) `-Backup [-Comment] [-AddLabel] [-RemoveLabel] [-Approve] [-Unapprove]` | modifie les notes d'une sauvegarde |
| [`Get-PSGPODrift`](commands/get-psgpodrift.md) `-Path [-Name] [-Label]` | compare chaque GPO à sa version approuvée : `InSync`, `Drifted`, `NotApproved` |
| [`Get-PSGPOGpmcBackup`](commands/get-psgpogpmcbackup.md) `-Path [-Name]` | les sauvegardes de GPMC (`Backup-GPO`) d'un dossier |
| [`Import-PSGPO`](commands/import-psgpo.md) `-Path -TargetName [-SourceName] [-BackupId] [-MigrationTable] [-Exclusive] [-CreateIfNeeded] [-BackupPath] [-NoBackup]` | importe les paramètres d'une sauvegarde (GPMC ou HMAD) dans une GPO, avec une table de migration |
| [`Get-PSGPOMigrationEntry`](commands/get-psgpomigrationentry.md) `-Path [-Name] [-IncludePermission]` | les comptes et chemins UNC que référencent les paramètres de sauvegardes |
| [`New-PSGPOMigrationTable`](commands/new-psgpomigrationtable.md) `-Path -BackupPath [-Name] [-IncludePermission] [-MapByRelativeName] [-Force]` | écrit une table de migration (`.migtable`) pour des sauvegardes, comme GPMC l'écrit |
| [`Get-PSGPOMigrationTable`](commands/get-psgpomigrationtable.md) `-Path` | lit une table de migration de GPMC, vérifiée |
| [`Get-PSGPOAuditLog`](commands/get-psgpoauditlog.md) `[-Path] [-Domain] [-Name] [-Action] [-Account] [-After] [-Before]` | ce que les consoles et les commandes ont modifié dans le domaine, le plus récent d'abord |
| [`Show-AuditLogAvalonia`](commands/show-auditlogavalonia.md) `[-Path] [-Directory \| -Server] [-Language]` | ouvre le journal d'audit dans une fenêtre : filtré par période, domaine, action et une recherche, les détails d'une modification, les modifications affichées exportées en CSV |
| [`Initialize-PSGPOAuditShare`](commands/initialize-psgpoauditshare.md) `[-Path] [-Directory \| -Server]` | prépare le partage du journal d'audit central : un dossier par tier, les droits des rôles |
| [`Initialize-PSGPOBackupShare`](commands/initialize-psgpobackupshare.md) `[-Path] [-Directory \| -Server]` | prépare le partage des sauvegardes centrales : pour le Tier 0 seulement |
| [`Import-PSGPOAuditLog`](commands/import-psgpoauditlog.md) `-Path [-Destination] [-Remove]` | déplace le journal d'une console dans le journal central, chaque modification dans le dossier du tier de son compte |
| [`Invoke-PSGPOAuditRetention`](commands/invoke-psgpoauditretention.md) `[-Path] [-RetentionMonths] [-Directory \| -Server]` | archive les mois du journal d'audit plus anciens que sa rétention, puis supprime leurs fichiers |
| [`Register-PSGPOEventSource`](commands/register-psgpoeventsource.md) | enregistre la source d'événements HMAD du journal des événements Windows, une fois par ordinateur |

```powershell
Backup-PSGPO -Path /srv/gpo-backups -Comment 'Chaque nuit'
Get-PSGPODrift -Path /srv/gpo-backups | Where-Object State -EQ 'Drifted' | ForEach-Object Changes
```

## Policy Analyzer

| Commande | Fait |
|---|---|
| [`Show-PolicyAnalyzerAvalonia`](commands/show-policyanalyzeravalonia.md) `[-Path] [-Directory \| -Server] [-PolicyDefinitions] [-Language]` | ouvre Policy Analyzer : des jeux de règles comparés dans une fenêtre, comme le fait Policy Analyzer |
| [`Get-PSGPOPolicyRuleSet`](commands/get-psgpopolicyruleset.md) `-Path \| -Name \| -Backup \| -GpmcBackupPath [-SetName]` | lit des fichiers `.PolicyRules` (les baselines de sécurité de Microsoft), ou fait un jeu de règles de GPO du domaine, de sauvegardes HMAD ou GPMC |
| [`Compare-PSGPOPolicyRuleSet`](commands/compare-psgpopolicyruleset.md) `-RuleSet [-DifferenceOnly] [-ConflictOnly]` | compare des jeux de règles paramètre par paramètre, une colonne par jeu, comme Policy Analyzer |
| [`Export-PSGPOPolicyRuleSet`](commands/export-psgpopolicyruleset.md) `-RuleSet -Path [-Force]` | enregistre des jeux de règles dans un fichier `.PolicyRules`, que Policy Analyzer et `LGPO.exe /p` lisent |
| [`Export-PSGPOPolicyRuleComparison`](commands/export-psgpopolicyrulecomparison.md) `-InputObject -Path [-All] [-Force]` | enregistre une comparaison dans un classeur Excel, avec les couleurs de Policy Analyzer |
| [`Import-PSGPOPolicyRuleSet`](commands/import-psgpopolicyruleset.md) `-RuleSet -TargetName [-PolicyName] [-Replace] [-CreateIfNeeded] [-BackupPath] [-NoBackup]` | écrit les paramètres d'un jeu de règles dans une GPO du domaine, comme `LGPO.exe /p` l'applique à un ordinateur |

```powershell
$baseline = Get-PSGPOPolicyRuleSet -Path .\MSFT-Win11-v25H2.PolicyRules
$domaine = Get-PSGPOPolicyRuleSet -Name 'Postes - *' -SetName 'Domaine'
Compare-PSGPOPolicyRuleSet -RuleSet $baseline, $domaine -DifferenceOnly | Export-PSGPOPolicyRuleComparison -Path ./Differences.xlsx
```

## Modèles d'administration

| Commande | Fait |
|---|---|
| [`Initialize-PSGPOAdmx`](commands/initialize-psgpoadmx.md) `-Path [-UICulture]` | charge les fichiers ADMX et ADML d'un dossier (PolicyDefinitions local ou magasin central) |
| [`Install-PSGPOAdmx`](commands/install-psgpoadmx.md) `[-UICulture] [-AllLanguages] [-Path] [-CentralStore] [-MsiPath] [-Force]` | installe les fichiers ADMX de Windows depuis le paquet de Microsoft (vérifiés), dans un dossier ou le magasin central du domaine |
| [`Install-PSGPOProductAdmx`](commands/install-psgpoproductadmx.md) `-Name\|-SourcePath [-UICulture] [-AllLanguages] [-Path] [-CentralStore] [-PackagePath] [-Force]` | installe les fichiers ADMX d'autres produits (Office, Firefox, Adobe, Edge, Chrome, Google Update) depuis leurs éditeurs (vérifiés), ou de tout produit depuis un dossier, dans un dossier ou le magasin central du domaine |
| [`Get-PSGPOProductAdmx`](commands/get-psgpoproductadmx.md) `[-Name]` | les produits dont elle installe les fichiers ADMX, la version épinglée et ses langues |
| [`Get-PSGPOPolicy`](commands/get-psgpopolicy.md) `[-Scope Machine\|User]` | les stratégies chargées |
| [`Get-PSGPOCategory`](commands/get-psgpocategory.md) | leurs catégories |
| [`Get-PSGPOSupportedOn`](commands/get-psgposupportedon.md) | les plateformes qu'elles prennent en charge |

```powershell
Initialize-PSGPOAdmx -Path C:\Windows\PolicyDefinitions -UICulture fr-FR
Get-PSGPOPolicy -Scope Machine | Where-Object DisplayName -Like '*biom*' | Select-Object DisplayName, Registry
```

## Le module

| Commande | Fait |
|---|---|
| [`Start-HMAD`](commands/start-hmad.md) `[-View] [-Server] [-Credential] [-UseSsl] [-Language] [-FormPath] [-FormCommand]` | ouvre [la fenêtre HMAD](../features/start-hmad.md) : tous les outils du module, sur le même domaine |
| [`Test-PSGPOUpdate`](commands/test-psgpoupdate.md) `[-Prerelease] [-Quiet] [-Repository]` | dit si une version plus récente de HMAD, ou de ses add-ons, est sur la PowerShell Gallery, et la commande qui l'installe |
| [`Register-PSGPOAddOn`](commands/register-psgpoaddon.md) `-Name -Contract [-Version] [-Edition] [-WindowLogo] [-ReportHtml]` | pour un add-on ([add-ons](../technical/add-ons.md)) : l'enregistre quand il est importé, avec ses points d'accroche |
| [`Get-PSGPOAddOnConfiguration`](commands/get-psgpoaddonconfiguration.md) `-Name [-Directory]` | pour un add-on : une copie de ses réglages pour le domaine (`AddOns.<nom>`) |
| [`Save-PSGPOAddOnConfiguration`](commands/save-psgpoaddonconfiguration.md) `-Directory -Name -Settings` | pour un add-on : écrit ses réglages pour le domaine, les autres tels quels (un administrateur du domaine) |
| [`Get-PSGPOInterfaceLanguage`](commands/get-psgpointerfacelanguage.md) `[-ListAvailable]` | la langue de l'interface des consoles, pour les textes d'un add-on |

## Les formulaires du domaine

| Commande | Fait |
|---|---|
| [`Get-PSGPOForm`](commands/get-psgpoform.md) `[-Name] [-Directory\|-Path]` | les formulaires que [Forms.json](../features/forms.md) peut modifier, et leurs champs |
| [`Export-PSGPOForm`](commands/export-psgpoform.md) `-Path -Name\|-Directory [-Force]` | écrit un Forms.json de départ, ou celui du domaine |
| [`Test-PSGPOForm`](commands/test-psgpoform.md) `-Path [-Directory]` | vérifie un Forms.json, ses attributs avec le schéma de la forêt aussi |
| [`Import-PSGPOForm`](commands/import-psgpoform.md) `-Path -Directory` | donne les formulaires d'un fichier au domaine |
| [`Remove-PSGPOForm`](commands/remove-psgpoform.md) `-Directory` | supprime les formulaires du domaine : ils sont de nouveau ceux de HMAD |

## Utilisateurs et ordinateurs

| Commande | Fait |
|---|---|
| [`Show-UsersAndComputersAvalonia`](commands/show-usersandcomputersavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Language]` | ouvre la console des utilisateurs et des ordinateurs, comme Utilisateurs et ordinateurs Active Directory : l'arborescence du domaine, les conteneurs et les objets du conteneur sélectionné, les fonctionnalités avancées, Actualiser |
| [`Get-PSGPOObject`](commands/get-psgpoobject.md) `[-Container] [-Type] [-Advanced] [-Directory] [-Server] [-Credential] [-UseSsl]` | donne les objets d'un conteneur, comme la liste d'Utilisateurs et ordinateurs Active Directory : ses utilisateurs, groupes, ordinateurs, contacts et autres objets, sur un niveau, lus quand la commande s'exécute |
| [`Find-PSGPOObject`](commands/find-psgpoobject.md) `[[-Name]] [-SearchBase] [-Type] [-Advanced] [-First] [-Directory] [-Server] [-Credential] [-UseSsl]` | recherche les utilisateurs, groupes, ordinateurs et contacts d'un conteneur et en dessous dont le nom commence par le texte, comme Rechercher d'Utilisateurs et ordinateurs Active Directory (résolution de nom ambiguë), les 1000 premiers par défaut |
| [`Get-PSGPOObjectProperty`](commands/get-psgpoobjectproperty.md) `[-DistinguishedName] [-Advanced] [-Directory] [-Server] [-Credential] [-UseSsl]` | donne les propriétés d'un objet, comme ses pages de propriétés dans Utilisateurs et ordinateurs Active Directory : Général, Compte, Membre de, Membres, Objet... selon son type, et avec `-Advanced` tous ses attributs |

Sans `-Server`, le domaine est lu sur son émulateur PDC, là où la configuration du domaine est
écrite. Sous Linux, prenez d'abord un ticket Kerberos (`kinit`).

```powershell
$Directory = Get-PSGPODirectory -Server dc.hardenbox.labo -SkipGpo
$Directory.GetRootContainer().Children | Format-Table Name, Kind, DistinguishedName
Get-PSGPOObject -Directory $Directory -Container "CN=Users,$($Directory.Domain.DistinguishedName)"
$Directory.GetContainers() | Get-PSGPOObject -Directory $Directory -Type Computer | Format-Table Name, OperatingSystem, IsDisabled
```

## Nouveaux objets

Les objets que Nouveau d'Utilisateurs et ordinateurs Active Directory crée, dans un conteneur
(`-Path`, son nom unique), écrits sur le contrôleur de domaine d'où le domaine est lu, puis dans le
journal d'audit ; un add-on peut les refuser. Un nom déjà présent, un nom de compte déjà utilisé, un
caractère qu'un nom de compte ne peut pas contenir sont refusés avant toute écriture.

| Commande | Fait |
|---|---|
| [`New-PSGPOUser`](commands/new-psgpouser.md) `-Name -Path [-GivenName] [-Surname] [-DisplayName] [-SamAccountName] [-UserPrincipalName] [-AccountPassword \| -GeneratePassword [-Kind]] [-ChangePasswordAtLogon] [-PasswordNeverExpires] [-Disabled]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | crée un utilisateur : ses noms d'ouverture de session faits de ses noms par défaut, son mot de passe tapé ou généré (donné une fois), activé quand il en a un ; un mot de passe que la stratégie refuse ne laisse rien |
| [`New-PSGPOGroup`](commands/new-psgpogroup.md) `-Name -Path [-SamAccountName] [-GroupScope] [-GroupCategory]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | crée un groupe : Global et Sécurité par défaut |
| [`New-PSGPOComputer`](commands/new-psgpocomputer.md) `-Name -Path [-SamAccountName]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | crée le compte d'un ordinateur avant qu'il rejoigne le domaine |
| [`New-PSGPOContact`](commands/new-psgpocontact.md) `-Name -Path [-GivenName] [-Surname] [-DisplayName] [-EmailAddress]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | crée un contact : une personne sans compte |
| [`New-PSGPOOrganizationalUnit`](commands/new-psgpoorganizationalunit.md) `-Name -Path [-Description] [-ProtectedFromAccidentalDeletion]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | crée une unité d'organisation, protégée contre la suppression accidentelle par défaut |

```powershell
$users = "OU=Users,OU=Paris,$($Directory.Domain.DistinguishedName)"
New-PSGPOUser -Directory $Directory -Path $users -Name 'Zoe Martin' -GivenName Zoe -Surname Martin -SamAccountName zmartin -GeneratePassword -ChangePasswordAtLogon
New-PSGPOGroup -Directory $Directory -Path $users -Name 'GL-Paris-Print' -GroupScope DomainLocal
```

## Renommer, déplacer, supprimer

Renommer, Déplacer et Supprimer d'Utilisateurs et ordinateurs Active Directory, pour un objet ou un
conteneur (`-Identity` : un nom unique, un nom de compte ou un nom, ou les objets du pipeline),
écrits sur le contrôleur de domaine d'où le domaine est lu, puis dans le journal d'audit ; un add-on
peut les refuser. Le contrôleur de domaine garde les liens : les groupes suivent un objet renommé ou
déplacé.

| Commande | Fait |
|---|---|
| [`Rename-PSGPOObject`](commands/rename-psgpoobject.md) `-Identity -NewName [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | renomme un objet ou un conteneur (son CN ou son OU) |
| [`Move-PSGPOObject`](commands/move-psgpoobject.md) `-Identity -TargetPath [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | déplace un objet ou un conteneur vers un conteneur de l'arborescence, pas un conteneur sous lui-même |
| [`Remove-PSGPOObject`](commands/remove-psgpoobject.md) `-Identity [-Recursive]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | supprime un objet ou un conteneur (avec ce qu'il contient : `-Recursive`) ; un objet protégé contre la suppression accidentelle est refusé ; demande confirmation |
| [`Set-PSGPOObject`](commands/set-psgpoobject.md) `-Identity [-Replace] [-Add] [-Remove] [-Clear] [-ProtectedFromAccidentalDeletion] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | modifie les attributs d'un objet (valeurs remplacées, ajoutées, retirées, effacées), comme ses propriétés et l'Éditeur d'attributs ; le protège contre la suppression accidentelle, ou plus |

```powershell
Move-PSGPOObject -Directory $Directory -Identity amartin -TargetPath "OU=Disabled Objects,$($Directory.Domain.DistinguishedName)"
Set-PSGPOObject -Directory $Directory -Identity "OU=Staging,$($Directory.Domain.DistinguishedName)" -ProtectedFromAccidentalDeletion $false
Set-PSGPOObject -Directory $Directory -Identity amartin -Replace @{ title = 'Comptable'; department = 'Finance' } -Add @{ otherTelephone = '05 49 00 00 02' } -Clear pager
Remove-PSGPOObject -Directory $Directory -Identity "OU=Staging,$($Directory.Domain.DistinguishedName)" -Recursive
```

## Les membres des groupes

Les membres d'un groupe, comme Ajouter à un groupe et les pages Membres et Membre de d'Utilisateurs
et ordinateurs Active Directory les modifient ; les membres (`-Members`) par nom unique, nom de
compte ou nom. Un groupe contient ce que son étendue lui permet : un groupe global des utilisateurs,
des ordinateurs et des groupes globaux ; un groupe universel aussi des groupes globaux et universels ;
un groupe de domaine local tous. Ceux déjà membres, ou plus membres, sont laissés ; un compte n'est
pas retiré de son groupe principal.

| Commande | Fait |
|---|---|
| [`Add-PSGPOGroupMember`](commands/add-psgpogroupmember.md) `-Identity -Members [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | ajoute des utilisateurs, groupes, ordinateurs ou contacts à un groupe |
| [`Remove-PSGPOGroupMember`](commands/remove-psgpogroupmember.md) `-Identity -Members [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | retire des membres d'un groupe ; demande confirmation |

```powershell
Add-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members amartin, bdurand
Remove-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members bdurand -Confirm:$false
```

## Les comptes

Les actions d'Utilisateurs et ordinateurs Active Directory sur un compte, écrites sur le contrôleur
de domaine d'où le domaine est lu, puis dans le journal d'audit ; un add-on peut les refuser.
`-Identity` est un nom unique, un nom de compte (`DOMAINE\nom` aussi), un nom d'utilisateur principal
ou un nom, ou les objets de `Get-PSGPOObject` et `Find-PSGPOObject`, par le pipeline.

| Commande | Fait |
|---|---|
| [`Disable-PSGPOAccount`](commands/disable-psgpoaccount.md) `-Identity [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | désactive un utilisateur ou un ordinateur, comme Désactiver le compte |
| [`Enable-PSGPOAccount`](commands/enable-psgpoaccount.md) `-Identity [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | active un utilisateur ou un ordinateur, comme Activer le compte |
| [`Unlock-PSGPOAccount`](commands/unlock-psgpoaccount.md) `-Identity [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | déverrouille un utilisateur verrouillé par ses échecs d'ouverture de session |
| [`Set-PSGPOAccountPassword`](commands/set-psgpoaccountpassword.md) `-Identity -NewPassword \| -Generate [-Kind] [-ChangePasswordAtLogon] [-Unlock] [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | réinitialise le mot de passe d'un utilisateur, comme Réinitialiser le mot de passe : tapé, ou généré aussi long que sa stratégie (son PSO) le demande et donné une fois ; à changer à la prochaine ouverture de session, le compte déverrouillé |

```powershell
Disable-PSGPOAccount -Directory $Directory -Identity amartin
Set-PSGPOAccountPassword -Directory $Directory -Identity amartin -Generate -ChangePasswordAtLogon -Unlock
```

## Les mots de passe

| Commande | Fait |
|---|---|
| [`New-PSGPOPassword`](commands/new-psgpopassword.md) `[-Kind] [-Length] [-WordCount] [-NoSymbol] [-AccountName] [-Language] [-Count] [-AsSecureString] [-Directory]` | génère un mot de passe de caractères aléatoires ou une phrase de passe de mots (anglais ou français), qui respecte la complexité d'un domaine et la longueur minimale de sa stratégie de mot de passe, sans les noms du compte |
| [`Get-PSGPODefaultPasswordPolicy`](commands/get-psgpodefaultpasswordpolicy.md) `[-Directory] [-Server] [-Credential] [-UseSsl]` | la stratégie de mot de passe du domaine (son objet domaine) : ce qui s'applique aux comptes auxquels aucun PSO ne s'applique |
| [`Get-PSGPOResultantPasswordPolicy`](commands/get-psgporesultantpasswordpolicy.md) `-Identity [-Directory] [-Server] [-Credential] [-UseSsl]` | quel PSO s'applique à un utilisateur, et pourquoi pas les autres, comme « Afficher les paramètres de mot de passe résultants » du Centre d'administration Active Directory ; le contrôleur de domaine a le dernier mot (msDS-ResultantPSO) |

Avec `-Identity`, `New-PSGPOPassword` donne un mot de passe au moins aussi long que le PSO du compte
le demande : le générateur de la console fait de même pour une réinitialisation ou un nouveau compte.

```powershell
Get-PSGPOResultantPasswordPolicy -Directory $Directory -Identity amartin
New-PSGPOPassword -Directory $Directory -Identity amartin
```

## Les stratégies de mot de passe affinées

Les objets de paramètres de mot de passe (PSO) du domaine, comme le Centre d'administration Active
Directory les gère : des objets msDS-PasswordSettings de `CN=Password Settings Container,CN=System`,
sur des contrôleurs de domaine Windows comme Samba AD (4.9 et ultérieur). Une modification est écrite
sur le contrôleur de domaine depuis lequel le domaine est lu, puis dans le journal d'audit ; un
add-on peut la refuser. Une valeur n'est modifiée que si le domaine a toujours celle qui a été lue :
un PSO qu'une autre console a modifié entre-temps est refusé. Par défaut, seuls les administrateurs
du domaine lisent et modifient les PSO.

| Commande | Fait |
|---|---|
| [`Show-PSOManagerAvalonia`](commands/show-psomanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-View] [-Identity] [-Language]` | ouvre la console des PSO, comme le Centre d'administration Active Directory : Paramètres de mot de passe (les PSO, Nouveau, Propriétés, Supprimer dans le menu d'un clic droit) et Paramètres de mot de passe résultants |
| [`Get-PSGPOFineGrainedPasswordPolicy`](commands/get-psgpofinegrainedpasswordpolicy.md) `[[-Name]] [-Directory] [-Server] [-Credential] [-UseSsl]` | les PSO, par ordre de priorité, avec leurs paramètres et les utilisateurs et groupes auxquels ils s'appliquent directement |
| [`New-PSGPOFineGrainedPasswordPolicy`](commands/new-psgpofinegrainedpasswordpolicy.md) `-Name -Precedence [-MinPasswordLength] [-PasswordHistoryCount] [-ComplexityEnabled] [-ReversibleEncryptionEnabled] [-MinPasswordAge] [-MaxPasswordAge] [-LockoutThreshold] [-LockoutDuration] [-LockoutObservationWindow] [-Description] [-ProtectedFromAccidentalDeletion] [-AppliesTo]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | crée un PSO, avec les paramètres du Centre d'administration par défaut (protégé contre la suppression accidentelle) |
| [`Set-PSGPOFineGrainedPasswordPolicy`](commands/set-psgpofinegrainedpasswordpolicy.md) `-Name [-NewName] [-Precedence] [-MinPasswordLength] [-PasswordHistoryCount] [-ComplexityEnabled] [-ReversibleEncryptionEnabled] [-MinPasswordAge] [-MaxPasswordAge] [-LockoutThreshold] [-LockoutDuration] [-LockoutObservationWindow] [-Description] [-ProtectedFromAccidentalDeletion]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | modifie, renomme, protège un PSO : seulement les paramètres donnés |
| [`Remove-PSGPOFineGrainedPasswordPolicy`](commands/remove-psgpofinegrainedpasswordpolicy.md) `-Name` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | supprime un PSO ; un PSO protégé contre la suppression accidentelle est gardé ; demande confirmation |
| [`Add-PSGPOFineGrainedPasswordPolicySubject`](commands/add-psgpofinegrainedpasswordpolicysubject.md) `-Name -Subject` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | applique un PSO à des utilisateurs et des groupes (S'applique directement à) |
| [`Remove-PSGPOFineGrainedPasswordPolicySubject`](commands/remove-psgpofinegrainedpasswordpolicysubject.md) `-Name -Subject` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | cesse de l'appliquer |

Une durée est un `TimeSpan` (`180.00:00:00` vaut 180 jours) ; un `MaxPasswordAge` de zéro signifie
que les mots de passe n'expirent jamais, un `LockoutDuration` de zéro que le compte reste verrouillé
jusqu'à ce qu'un administrateur le déverrouille.

```powershell
New-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 1 Admins' -Precedence 20 -MinPasswordLength 16 -MaxPasswordAge 180.00:00:00 -LockoutThreshold 10 -AppliesTo 'GG-Tier1-Admins'
Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 1 Admins' -MinPasswordLength 18
Add-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - Tier 1 Admins' -Subject 'adm-t1-bdurand'
```

## LAPS

Le mot de passe de l'administrateur local des ordinateurs, tel que LAPS le garde dans l'annuaire :
Windows LAPS (`msLAPS-Password`, chiffré dans `msLAPS-EncryptedPassword`) et l'ancien LAPS de
Microsoft (`ms-Mcs-AdmPwd`). Les mots de passe sont des attributs confidentiels : seuls les comptes
qui en ont le droit les lisent, et chaque lecture qui donne un mot de passe va dans le journal
d'audit, jamais le mot de passe. L'expiration d'un ordinateur est lue avec lui (`LapsKind`,
`LapsExpirationTime` de `Get-PSGPOObject`).

Un mot de passe chiffré est déchiffré quand le compte fait partie des lecteurs que nomme la stratégie
de Windows LAPS : sous Windows par le système, sous Linux par HMAD avec la clé que donne le contrôleur
de domaine (le service de distribution des clés de groupe, appelé avec les bindings Python de Samba,
`python3-samba`, et le ticket Kerberos de la session). Seuls les contrôleurs de domaine Windows
servent cette clé : un domaine Samba AD n'a pas de mot de passe chiffré.

| Commande | Fait |
|---|---|
| [`Get-PSGPOLapsPassword`](commands/get-psgpolapspassword.md) `-Identity [-AsPlainText] [-IncludeHistory]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | le mot de passe LAPS d'ordinateurs : son compte, quand il a été posé, quand il expire, le mot de passe en SecureString (un texte avec `-AsPlainText`), un mot de passe chiffré déchiffré (ou une erreur qui dit pourquoi il ne l'est pas) ; avec `-IncludeHistory` les mots de passe gardés avant lui aussi (Windows LAPS chiffré) |
| [`Set-PSGPOLapsPasswordExpiration`](commands/set-psgpolapspasswordexpiration.md) `-Identity [-WhenEffective] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | quand le mot de passe LAPS d'ordinateurs expire : maintenant par défaut, pour que l'ordinateur en pose un nouveau à son prochain cycle |

```powershell
Get-PSGPOLapsPassword -Directory $Directory -Identity PAR-WS-001 -AsPlainText
Set-PSGPOLapsPasswordExpiration -Directory $Directory -Identity PAR-WS-001
```

## Les autorisations

Qui peut faire quoi sur un objet, comme l'onglet Sécurité d'Utilisateurs et ordinateurs Active
Directory le montre (Paramètres de sécurité avancés) : son propriétaire, s'il hérite des
autorisations de son conteneur, et chaque entrée de sa DACL en mots. Les noms des classes,
attributs, jeux de propriétés, droits étendus et écritures validées sont lus une fois dans le schéma
et les droits étendus de la forêt, comme Utilisateurs et ordinateurs Active Directory les nomme ;
une entrée héritée indique le conteneur d'où elle vient.

Les modifications sont celles des Paramètres de sécurité avancés : une entrée posée sur l'objet
(celles qui refusent d'abord, le contrôleur de domaine recalculant celles dont ses descendants
héritent), un autre propriétaire, l'héritage des autorisations de son conteneur désactivé ou
réactivé. Chacune est d'abord soumise aux add-ons, puis écrite dans le journal d'audit (ID
d'événement 1151-1154), l'entrée en SDDL.

| Commande | Fait |
|---|---|
| [`Get-PSGPOObjectSecurity`](commands/get-psgpoobjectsecurity.md) `-Identity` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les autorisations d'objets : leur propriétaire, s'ils héritent, leurs entrées (`Permissions`) : le compte, Autoriser ou Refuser, l'accès (Contrôle total, Lecture, Réinitialiser le mot de passe, Créer des objets Utilisateur...), ce à quoi elle s'applique, d'où vient une entrée héritée |
| [`Get-PSGPOObjectPermission`](commands/get-psgpoobjectpermission.md) `-Identity [-Principal] [-Explicit]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les entrées des autorisations d'objets : celles de certains comptes (`-Principal`, caractères génériques), celles posées sur l'objet lui-même (`-Explicit`) |
| [`Add-PSGPOObjectPermission`](commands/add-psgpoobjectpermission.md) `-Identity -Principal -Rights [-Type] [-ObjectType] [-AppliesTo] [-InheritedObjectType] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | une entrée posée sur des objets : un compte autorisé ou refusé des droits, pour une classe, un attribut, un jeu de propriétés, un droit étendu ou une écriture validée, sur l'objet, ses descendants ou ceux d'une classe |
| [`Remove-PSGPOObjectPermission`](commands/remove-psgpoobjectpermission.md) `-InputObject` ou `-Identity -Principal [-Rights] [-Type] [-ObjectType] [-AppliesTo] [-InheritedObjectType]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | des entrées posées sur des objets supprimées : celles passées par `Get-PSGPOObjectPermission`, ou celles d'un compte qui correspondent ; jamais une entrée héritée |
| [`Set-PSGPOObjectOwner`](commands/set-psgpoobjectowner.md) `-Identity -Owner [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | un autre propriétaire pour des objets |
| [`Disable-PSGPOObjectInheritance`](commands/disable-psgpoobjectinheritance.md) `-Identity [-KeepInherited]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | les autorisations de leur conteneur ne s'appliquent plus à des objets : celles dont ils héritent gardées comme les leurs (`-KeepInherited`) ou supprimées |
| [`Enable-PSGPOObjectInheritance`](commands/enable-psgpoobjectinheritance.md) `-Identity` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | les autorisations de leur conteneur s'appliquent de nouveau à des objets |

```powershell
(Get-PSGPOObjectSecurity -Directory $Directory -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com').Permissions |
    Format-Table Type, Principal, Access, AppliesTo, InheritedFrom
Get-PSGPOObjectPermission -Directory $Directory -Identity amartin -Principal 'GG-Paris-Helpdesk'
Add-PSGPOObjectPermission -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
    -Rights ControlAccess -ObjectType 'Reset Password' -AppliesTo Descendants -InheritedObjectType user
Get-PSGPOObjectPermission -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Explicit |
    Remove-PSGPOObjectPermission -Directory $Directory -WhatIf
```

## La délégation de contrôle

Le contrôle d'un conteneur délégué à des utilisateurs ou groupes pour des tâches courantes, comme
l'Assistant Délégation de contrôle d'Utilisateurs et ordinateurs Active Directory : chaque tâche
pose sur le conteneur les entrées que pose l'assistant de Windows ; les tâches de LAPS celles des
attributs de LAPS que le schéma a.

| Commande | Fait |
|---|---|
| [`Get-PSGPODelegationTask`](commands/get-psgpodelegationtask.md) | les tâches : leur nom pour les commandes, leur texte, si elles sont de LAPS ou pour SELF |
| [`Grant-PSGPODelegation`](commands/grant-psgpodelegation.md) `-Identity -Principal [-Task] [-Role] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | le contrôle de conteneurs délégué à des comptes pour des tâches ou des rôles |
| [`Revoke-PSGPODelegation`](commands/revoke-psgpodelegation.md) `-Identity -Principal [-Task] [-Role]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | les entrées de tâches ou de rôles reprises à des comptes |
| [`Get-PSGPODelegation`](commands/get-psgpodelegation.md) `-Identity [-Principal]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les tâches qu'un conteneur délègue, et à qui : accordées, ou partielles |
| [`Show-DelegationAvalonia`](commands/show-delegationavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-View] [-Language]` | ouvre la console de la délégation : les rôles du domaine (Nouveau rôle, Modifier le rôle, Supprimer le rôle, Déléguer ce rôle) et qui détient quoi (Attribuer de nouveau les entrées manquantes, Retirer, Délégation de contrôle) |

```powershell
Grant-PSGPODelegation -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Task ResetUserPasswords, UnlockUsers
Get-PSGPODelegation -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com'
```

### Les rôles

Un rôle, ce sont des tâches de l'assistant et des autorisations propres sous un nom, défini une fois
pour le domaine dans sa configuration (`Delegation.Roles`, la même pour chaque console), puis
attribué à des comptes sur des conteneurs. Les rôles que donnent les conteneurs sont relus dans
leurs entrées : un rôle dont toutes les entrées sont là est attribué ; un rôle dont une partie
seulement est là est partiel, c'est la dérive par rapport au rôle (modifié depuis qu'il a été
attribué, ou une entrée supprimée à la main).

| Commande | Fait |
|---|---|
| [`Get-PSGPODelegationRole`](commands/get-psgpodelegationrole.md) `[-Name]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les rôles du domaine : leur nom, leur description, leurs tâches et leurs autorisations propres |
| [`New-PSGPODelegationRole`](commands/new-psgpodelegationrole.md) `-Name [-Description] [-Task] [-Permission] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | un rôle défini dans la configuration du domaine |
| [`Set-PSGPODelegationRole`](commands/set-psgpodelegationrole.md) `-Name [-NewName] [-Description] [-Task] [-Permission] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | un rôle modifié ou renommé |
| [`Remove-PSGPODelegationRole`](commands/remove-psgpodelegationrole.md) `-Name` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | un rôle supprimé de la configuration ; les conteneurs gardent ses entrées |
| [`Get-PSGPORoleAssignment`](commands/get-psgporoleassignment.md) `[-Role] [-Principal] [-SearchBase]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | qui détient quel rôle, sur quel conteneur : attribué, ou partiel et combien d'entrées manquent |

```powershell
New-PSGPODelegationRole -Name 'Support' -Description 'Mots de passe et déverrouillage' -Task ResetUserPasswords, UnlockUsers
Grant-PSGPODelegation -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Role 'Support'
Get-PSGPORoleAssignment | Where-Object State -EQ 'Partial'
```

## DNS

Les zones intégrées à Active Directory et leurs enregistrements, lus en LDAP pour les domaines
Windows et Samba AD de la même façon : les zones des partitions DomainDnsZones et ForestDnsZones et
de `CN=MicrosoftDNS,CN=System`, les valeurs de `dnsRecord` de leurs nœuds ([MS-DNSP]). Écrits en LDAP
comme le serveur DNS les écrit : le numéro de série de la zone incrémenté à chaque changement, le nœud
d'un dernier enregistrement supprimé marqué supprimé (tombstone). Le serveur DNS de Samba AD répond
aussitôt ; celui de Windows quand il relit l'annuaire (toutes les 3 minutes par défaut) : un
avertissement le dit.

| Commande | Fait |
|---|---|
| [`Get-PSGPODnsZone`](commands/get-psgpodnszone.md) `[-Name] [-All] [-FileBacked]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les zones : directes et inverses, où elles sont, leur type, leurs mises à jour dynamiques, le vieillissement de leurs enregistrements ; les indications de racine et les points d'approbation avec `-All` ; celles qu'un serveur DNS de Windows garde dans des fichiers avec `-FileBacked` |
| [`Get-PSGPODnsRecord`](commands/get-psgpodnsrecord.md) `-Zone [-Name] [-Type]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les enregistrements d'une zone : leur nom, leur type, leurs données comme les montre la console DNS, leur TTL, leur horodatage (aucun : statique) |
| [`Add-PSGPODnsRecord`](commands/add-psgpodnsrecord.md) `-Zone -Name -Type -Data [-Preference] [-Priority] [-Weight] [-Port] [-TimeToLive] [-AgeRecord] [-CreatePtr] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | ajoute un enregistrement : hôte (A, AAAA) et son pointeur, alias (CNAME), serveur de messagerie (MX), emplacement de service (SRV), texte (TXT), pointeur (PTR), serveur de noms (NS) ; un enregistrement déjà là, ou un alias qui partagerait son nom, refusé |
| [`Set-PSGPODnsRecord`](commands/set-psgpodnsrecord.md) `-Record [-Data] [-Preference] [-Priority] [-Weight] [-Port] [-TimeToLive] [-AgeRecord] [-UpdatePtr] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | modifie un enregistrement d'un coup : seul ce qui est donné change ; le pointeur d'un hôte suit son adresse |
| [`Remove-PSGPODnsRecord`](commands/remove-psgpodnsrecord.md) `-Record [-RemovePtr]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | supprime un enregistrement, et le pointeur d'un hôte |
| [`New-PSGPODnsZone`](commands/new-psgpodnszone.md) `[-Name] [-NetworkId] [-Partition] [-DynamicUpdate] [-PrimaryServer] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | crée une zone principale intégrée à Active Directory, directe ou inverse (par son réseau), avec son SOA et son NS |
| [`Set-PSGPODnsZone`](commands/set-psgpodnszone.md) `-Zone [-DynamicUpdate] [-AgingEnabled] [-NoRefreshInterval] [-RefreshInterval] [-PrimaryServer] [-ResponsiblePerson] [-Refresh] [-Retry] [-Expire] [-MinimumTimeToLive] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | modifie les propriétés d'une zone : ses mises à jour dynamiques, le vieillissement de ses enregistrements, son SOA |
| [`Remove-PSGPODnsZone`](commands/remove-psgpodnszone.md) `-Zone [-Force]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | supprime une zone avec ses enregistrements ; la zone du domaine et `_msdcs` seulement avec `-Force` |
| [`Move-PSGPODnsZone`](commands/move-psgpodnszone.md) `-Zone -Partition [-Force] [-IgnoreReplicationError] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | déplace une zone stockée dans Active Directory vers une autre partition (DomainDnsZones, ForestDnsZones, System) avec ses enregistrements et ses autorisations ; sous Windows et Samba AD |
| [`Convert-PSGPODnsZone`](commands/convert-psgpodnszone.md) `-Zone [-ZoneFile] [-Partition] [-Force] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | sort une zone principale d'Active Directory vers un fichier du serveur DNS, ou l'y remet ; un serveur DNS de Windows seulement |
| [`Repair-PSGPODnsPartition`](commands/repair-psgpodnspartition.md) `[-Directory] [-Server] [-Credential] [-UseSsl]` | définit le domaine de référence des partitions DomainDnsZones et ForestDnsZones, que Samba n'écrit pas quand il crée un domaine, et sans lequel un contrôleur de domaine Windows y refuse les nouveaux noms |
| [`Show-DnsManagerAvalonia`](commands/show-dnsmanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Zone] [-Language]` | ouvre la console du DNS, comme le Gestionnaire DNS : l'arborescence des zones et de leurs dossiers, les enregistrements du nœud sélectionné |

```powershell
Get-PSGPODnsZone | Format-Table Name, Kind, Partition, DynamicUpdate, AgingEnabled
Get-PSGPODnsRecord -Zone corp.contoso.com -Type A, AAAA | Format-Table HostName, Data, TimeStamp
Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.1.80 -CreatePtr
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www | Set-PSGPODnsRecord -Data 10.0.1.81 -UpdatePtr
New-PSGPODnsZone -NetworkId 10.0.2.0/24
Set-PSGPODnsZone -Zone corp.contoso.com -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
```

## Sites et services

La topologie de la réplication de la forêt, comme Sites et services Active Directory la montre, lue
en LDAP dans `CN=Sites` de la partition de configuration, pour les forêts Windows et Samba AD de la
même façon : les sites et leurs sous-réseaux, les transports intersites, les liens de sites et leurs
ponts, les serveurs des sites avec leurs NTDS Settings, et les connexions des contrôleurs de domaine.
Les plannings sont en UTC, comme l'annuaire les garde.

| Commande | Fait |
|---|---|
| [`Get-PSGPOReplicationSite`](commands/get-psgporeplicationsite.md) `[-Name]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les sites : leur description et leur emplacement, leurs sous-réseaux, serveurs et liens de sites, la mise en cache des groupes universels de leurs NTDS Site Settings |
| [`Get-PSGPOReplicationSubnet`](commands/get-psgporeplicationsubnet.md) `[-Name] [-Site]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les sous-réseaux et leur site, IPv4 d'abord, par adresse |
| [`Get-PSGPOReplicationTransport`](commands/get-psgporeplicationtransport.md) `[-Name]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les transports intersites IP et SMTP : s'ils relient tous leurs liens de sites, s'ils ignorent les plannings |
| [`Get-PSGPOReplicationSiteLink`](commands/get-psgporeplicationsitelink.md) `[-Name] [-Site] [-Transport]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les liens de sites : leurs sites, coût, intervalle de réplication, planning (UTC), notification des modifications |
| [`Get-PSGPOReplicationSiteLinkBridge`](commands/get-psgporeplicationsitelinkbridge.md) `[-Name] [-Transport]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les ponts de liens de sites et leurs liens |
| [`Get-PSGPOReplicationServer`](commands/get-psgporeplicationserver.md) `[-Name] [-Site]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les serveurs des sites : leur ordinateur, s'ils sont contrôleurs de domaine, catalogues globaux, en lecture seule, serveurs têtes de pont préférés |
| [`Get-PSGPOReplicationConnection`](commands/get-psgporeplicationconnection.md) `[-Name] [-ReplicatingServer] [-FromServer]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les connexions des contrôleurs de domaine : depuis lequel chacun réplique, son transport, créée par le KCC ou à la main, activée, son planning |
| [`Show-SitesAndServicesAvalonia`](commands/show-sitesandservicesavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Site] [-Language]` | ouvre la console des sites, comme Sites et services Active Directory : l'arbre des sites, transports, sous-réseaux et serveurs, ce que contient le nœud sélectionné |
| [`New-PSGPOReplicationSite`](commands/new-psgporeplicationsite.md) `-Name [-SiteLink] [-Description] [-Location]` | crée un site avec ses NTDS Site Settings et son conteneur Servers, dans les liens de sites donnés |
| [`Set-PSGPOReplicationSite`](commands/set-psgporeplicationsite.md) `-Identity [-NewName] [-Description] [-Location] [-UniversalGroupCaching] [-PassThru]` | modifie un site ; renommé, ses sous-réseaux, liens de sites et serveurs le suivent |
| [`Remove-PSGPOReplicationSite`](commands/remove-psgporeplicationsite.md) `-Identity` | supprime un site, retiré de ses liens de sites, ses sous-réseaux dans aucun site ; refusé tant qu'il a des contrôleurs de domaine |
| [`New-PSGPOReplicationSubnet`](commands/new-psgporeplicationsubnet.md) `-Name [-Site] [-Description] [-Location]` | crée un sous-réseau (IPv4 ou IPv6), dans un site ou dans aucun |
| [`Set-PSGPOReplicationSubnet`](commands/set-psgporeplicationsubnet.md) `-Identity [-Site] [-Description] [-Location] [-PassThru]` | modifie le site, la description, l'emplacement d'un sous-réseau |
| [`Remove-PSGPOReplicationSubnet`](commands/remove-psgporeplicationsubnet.md) `-Identity` | supprime un sous-réseau |
| [`New-PSGPOReplicationSiteLink`](commands/new-psgporeplicationsitelink.md) `-Name -Site [-Transport] [-Cost] [-ReplicationInterval] [-ChangeNotification] [-Schedule] [-Description]` | crée un lien entre deux sites au moins, son planning en UTC |
| [`Set-PSGPOReplicationSiteLink`](commands/set-psgporeplicationsitelink.md) `-Identity [-NewName] [-Site] [-Cost] [-ReplicationInterval] [-ChangeNotification] [-Schedule] [-Description] [-PassThru]` | modifie un lien de sites : ses sites, son coût, son intervalle, son planning, sa notification, son nom |
| [`Remove-PSGPOReplicationSiteLink`](commands/remove-psgporeplicationsitelink.md) `-Identity` | supprime un lien de sites, retiré de ses ponts |
| [`New-PSGPOReplicationSiteLinkBridge`](commands/new-psgporeplicationsitelinkbridge.md) `-Name -SiteLink [-Transport] [-Description]` | crée un pont entre deux liens de sites d'un transport au moins |
| [`Set-PSGPOReplicationSiteLinkBridge`](commands/set-psgporeplicationsitelinkbridge.md) `-Identity [-NewName] [-SiteLink] [-Description] [-PassThru]` | modifie les liens de sites, la description, le nom d'un pont |
| [`Remove-PSGPOReplicationSiteLinkBridge`](commands/remove-psgporeplicationsitelinkbridge.md) `-Identity` | supprime un pont, ses liens de sites gardés |
| [`Set-PSGPOReplicationTransport`](commands/set-psgporeplicationtransport.md) `-Identity [-BridgeAllSiteLinks] [-IgnoreSchedules] [-PassThru]` | indique si un transport relie tous ses liens de sites, s'il ignore leurs plannings |
| [`Set-PSGPOReplicationServer`](commands/set-psgporeplicationserver.md) `-Identity [-Description] [-GlobalCatalog] [-BridgeheadTransport] [-PassThru]` | fait d'un contrôleur de domaine un catalogue global ou non, un serveur tête de pont préféré |
| [`Move-PSGPOReplicationServer`](commands/move-psgporeplicationserver.md) `-Identity -Site [-PassThru]` | déplace un serveur vers un autre site, avec ses NTDS Settings et ses connexions |
| [`New-PSGPOReplicationConnection`](commands/new-psgporeplicationconnection.md) `-ReplicatingServer -FromServer [-Name] [-Enabled] [-Schedule] [-Description]` | crée une connexion à la main : un contrôleur de domaine réplique depuis un autre |
| [`Set-PSGPOReplicationConnection`](commands/set-psgporeplicationconnection.md) `-Identity [-ReplicatingServer] [-NewName] [-FromServer] [-Enabled] [-Schedule] [-Description] [-PassThru]` | modifie une connexion ; une connexion du KCC devient une connexion créée à la main |
| [`Remove-PSGPOReplicationConnection`](commands/remove-psgporeplicationconnection.md) `-Identity [-ReplicatingServer]` | supprime une connexion |
| [`Sync-PSGPOReplication`](commands/sync-psgporeplication.md) `[-DomainController] [-Source] [-Partition]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | force la réplication maintenant : chaque contrôleur de domaine depuis tous ses partenaires, ou ceux donnés ; un résultat par réplication |

```powershell
Get-PSGPOReplicationSite | Format-Table Name, Description, Subnets, Servers, SiteLinks
Get-PSGPOReplicationSubnet -Site Paris
Get-PSGPOReplicationSiteLink | Format-Table Name, Sites, Cost, ReplicationInterval, Schedule
Get-PSGPOReplicationConnection | Format-Table Server, FromServer, FromSite, Transport, IsGenerated
```

Les modifications sont d'abord soumises aux modules complémentaires, puis écrites dans le journal
d'audit (ID d'événement 1201-1219), et atteignent les autres contrôleurs de domaine par la
réplication de la partition de configuration :

```powershell
New-PSGPOReplicationSite -Name Marseille -SiteLink DEFAULTIPSITELINK
New-PSGPOReplicationSubnet -Name 10.0.4.0/24 -Site Marseille
New-PSGPOReplicationSiteLink -Name Lyon-Marseille -Site Lyon, Marseille -Cost 200 -ReplicationInterval 60 `
    -Schedule @{ hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }   # pas pendant les heures de travail (UTC)
Set-PSGPOReplicationServer -Identity DC02 -GlobalCatalog $true
```

## Éditeur de l'annuaire

Chaque entrée de la forêt, dans chaque contexte de nommage, comme ADSI Edit (adsiedit.msc) les
montre, en LDAP, pour les forêts Windows et Samba AD de la même façon : le domaine, Configuration,
Schéma et les partitions d'application (DomainDnsZones, ForestDnsZones). La console s'ouvre en
lecture seule ; Autoriser les modifications, dans son en-tête, la déverrouille pour la session, et le
schéma n'est jamais écrit.

| Commande | Fait |
|---|---|
| [`Get-PSGPODirectoryEntry`](commands/get-psgpodirectoryentry.md) `-SearchBase [-Scope] [-Filter] [-Property]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | recherche les entrées de n'importe quel contexte de nommage (Default, Configuration, Schema, ou un DN) : leur nom, leur classe et leurs attributs, les octets en tableaux d'octets |
| [`Show-DirectoryEditorAvalonia`](commands/show-directoryeditoravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Path] [-Language]` | ouvre l'Éditeur de l'annuaire, comme ADSI Edit : l'arborescence des contextes de nommage, les enfants de l'entrée sélectionnée, l'Éditeur d'attributs et la Sécurité d'une entrée |

```powershell
Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
Show-DirectoryEditorAvalonia -Path 'CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
```

## DHCP

Les serveurs DHCP du domaine et de son réseau, comme la console DHCP de Windows les montre : leurs
étendues, la plage et les exclusions de chacune, ses réservations, ses baux, et les options du
serveur, d'une étendue, d'une réservation. Trois serveurs : le serveur DHCP de Windows Server par son
propre RPC ([MS-DHCPM] : dhcpsapi.dll sous Windows, le client RPC de Samba sous Linux, avec
l'identité de l'utilisateur), Kea par l'API REST de son agent de contrôle, ISC dhcpd par OMAPI et ses
fichiers (ses étendues et options lues dans `dhcpd.conf`, jamais écrit). Les serveurs Windows sont
ceux autorisés dans le domaine ; Kea et ISC dhcpd ceux que sa configuration nomme (`Dhcp.Servers`),
sans leurs secrets. Chaque changement est demandé aux add-ons du domaine et écrit dans son journal
d'audit.

| Commande | Fait |
|---|---|
| [`Get-PSGPODhcpServer`](commands/get-psgpodhcpserver.md) `[-Name] [-ComputerName] [-KeaUri] [-KeaCredential] [-OmapiHost] [-OmapiPort] [-OmapiKey] [-ConfigurationPath] [-LeasesPath]` `[-Domain] [-Directory] [-Credential] [-UseSsl]` | les serveurs DHCP du domaine, ou un serveur par son adresse : Windows Server, Kea, ISC dhcpd |
| [`Get-PSGPODhcpScope`](commands/get-psgpodhcpscope.md) `-DhcpServer [-ScopeId]` | les étendues d'un serveur : réseau, masque, nom, état, plage, exclusions, durée du bail |
| [`New-PSGPODhcpScope`](commands/new-psgpodhcpscope.md) `-DhcpServer -ScopeId -SubnetMask -PrefixLength -StartRange -EndRange [-Name] [-Description] [-Exclusion] [-LeaseDuration] [-Inactive]` | crée une étendue, vérifiée d'abord (sa plage dans son réseau, ses exclusions dans sa plage) |
| [`Set-PSGPODhcpScope`](commands/set-psgpodhcpscope.md) `-Scope [-Name] [-Description] [-State] [-StartRange] [-EndRange] [-Exclusion] [-LeaseDuration] [-PassThru]` | modifie une étendue : seul ce qui est donné change ; son réseau et son masque restent |
| [`Remove-PSGPODhcpScope`](commands/remove-psgpodhcpscope.md) `-Scope` | supprime une étendue avec ses réservations, baux et options |
| [`Get-PSGPODhcpReservation`](commands/get-psgpodhcpreservation.md) `-Scope [-IPAddress]` | les réservations d'une étendue : adresse, adresse MAC, nom, description |
| [`Add-PSGPODhcpReservation`](commands/add-psgpodhcpreservation.md) `-Scope -IPAddress -ClientId -Lease [-Name] [-Description] [-Type]` | réserve une adresse pour un client, ou fait d'un bail une réservation |
| [`Set-PSGPODhcpReservation`](commands/set-psgpodhcpreservation.md) `-Reservation [-IPAddress] [-ClientId] [-Name] [-Description] [-Type] [-PassThru]` | modifie une réservation |
| [`Remove-PSGPODhcpReservation`](commands/remove-psgpodhcpreservation.md) `-Reservation` | supprime une réservation |
| [`Get-PSGPODhcpLease`](commands/get-psgpodhcplease.md) `-Scope [-State]` | les baux d'une étendue : adresse, client, état, fin ; les réservations qu'aucun client ne tient |
| [`Remove-PSGPODhcpLease`](commands/remove-psgpodhcplease.md) `-Lease` | supprime un bail : son adresse peut aller à un autre client |
| [`Get-PSGPODhcpOption`](commands/get-psgpodhcpoption.md) `-DhcpServer -Scope -Reservation -Policy [-OptionId] [-PolicyName] [-VendorClass] [-UserClass]` | les options du serveur, d'une étendue, d'une réservation ou d'une stratégie ; celles d'une classe utilisateur ou fournisseur (Windows) |
| [`Set-PSGPODhcpOption`](commands/set-psgpodhcpoption.md) `-DhcpServer -Scope -Reservation -Policy -OptionId -Value [-VendorClass] [-UserClass] [-PassThru]` | définit une option, ses valeurs vérifiées comme sa définition les veut ; d'une stratégie, d'une classe utilisateur ou fournisseur (Windows) |
| [`Remove-PSGPODhcpOption`](commands/remove-psgpodhcpoption.md) `-Option` | supprime une option : les clients la reçoivent du niveau au-dessus |
| [`Get-PSGPODhcpOptionDefinition`](commands/get-psgpodhcpoptiondefinition.md) `-DhcpServer [-OptionId] [-VendorClass] [-Custom]` | les définitions des options d'un serveur : les standard, celles de son administrateur, celles de ses classes fournisseur |
| [`Add-PSGPODhcpOptionDefinition`](commands/add-psgpodhcpoptiondefinition.md) `-DhcpServer -OptionId -Name -Type [-Multiple] [-Description] [-VendorClass] [-RecordType] [-DefaultValue] [-PassThru]` | définit une option, comme Définir les options prédéfinies de la console DHCP de Windows ou `option-def` de Kea |
| [`Set-PSGPODhcpOptionDefinition`](commands/set-psgpodhcpoptiondefinition.md) `-Definition [-Name] [-Description] [-DefaultValue] [-PassThru]` | modifie le nom, la description et la valeur par défaut d'une définition ; son code et son type restent |
| [`Remove-PSGPODhcpOptionDefinition`](commands/remove-psgpodhcpoptiondefinition.md) `-Definition` | supprime la définition d'une option avec ses valeurs ; pas celle d'une option standard |
| [`Get-PSGPODhcpClass`](commands/get-psgpodhcpclass.md) `-DhcpServer [-Name] [-Type]` | les classes utilisateur et fournisseur d'un serveur DHCP de Windows |
| [`Add-PSGPODhcpClass`](commands/add-psgpodhcpclass.md) `-DhcpServer -Name -Type [-Data] [-DataHex] [-Description] [-PassThru]` | ajoute une classe utilisateur ou fournisseur : ce que ses clients envoient (option 77, option 60) |
| [`Set-PSGPODhcpClass`](commands/set-psgpodhcpclass.md) `-Class [-Description] [-Data] [-DataHex] [-PassThru]` | modifie la description et les données d'une classe |
| [`Remove-PSGPODhcpClass`](commands/remove-psgpodhcpclass.md) `-Class` | supprime une classe, pas une que nomme une stratégie |
| [`Get-PSGPODhcpPolicy`](commands/get-psgpodhcppolicy.md) `-DhcpServer -Scope [-Name]` | les stratégies d'un serveur ou d'une étendue par leur rang ; les classes de clients de Kea, les classes d'ISC dhcpd |
| [`New-PSGPODhcpPolicy`](commands/new-psgpodhcppolicy.md) `-DhcpServer -Scope -Name [-Condition] [-VendorClass] [-UserClass] [-MacAddress] [-ClientId] [-Fqdn] [-RelayAgent] [-CircuitId] [-RemoteId] [-SubscriberId] [-Description] [-Disabled] [-ProcessingOrder] [-Range] [-LeaseDuration] [-PassThru]` | crée une stratégie : ses conditions, ses plages dans son étendue, sa durée de bail |
| [`Set-PSGPODhcpPolicy`](commands/set-psgpodhcppolicy.md) `-Policy [-NewName] [-Description] [-Enabled] [-ProcessingOrder] [-Condition] [-VendorClass] [-UserClass] [-MacAddress] [-ClientId] [-Fqdn] [-RelayAgent] [-CircuitId] [-RemoteId] [-SubscriberId] [-Range] [-LeaseDuration] [-PassThru]` | modifie une stratégie : une condition donnée remplace celle de son type |
| [`Remove-PSGPODhcpPolicy`](commands/remove-psgpodhcppolicy.md) `-Policy` | supprime une stratégie avec ses options |
| [`Get-PSGPODhcpAuthorizedServer`](commands/get-psgpodhcpauthorizedserver.md) `[-DnsName]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | les serveurs DHCP autorisés dans le domaine (`CN=NetServices` de la configuration de la forêt) |
| [`Add-PSGPODhcpAuthorizedServer`](commands/add-psgpodhcpauthorizedserver.md) `-DnsName -IPAddress [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | autorise un serveur DHCP, comme `Add-DhcpServerInDC` |
| [`Remove-PSGPODhcpAuthorizedServer`](commands/remove-psgpodhcpauthorizedserver.md) `-AuthorizedServer [-DnsName] [-IPAddress]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | retire l'autorisation d'un serveur DHCP |
| [`Register-PSGPODhcpServer`](commands/register-psgpodhcpserver.md) `-Name -KeaUri [-UserName] -OmapiHost [-OmapiPort] [-KeyName] -ConfigurationPath [-LeasesPath]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | ajoute un serveur Kea ou ISC dhcpd à la configuration du domaine, pour chaque console |
| [`Unregister-PSGPODhcpServer`](commands/unregister-psgpodhcpserver.md) `-Name` `[-Directory] [-Server] [-Credential] [-UseSsl]` | l'en retire |
| [`Show-DhcpManagerAvalonia`](commands/show-dhcpmanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-DhcpServer] [-Language]` | ouvre la console du DHCP, comme la console DHCP de Windows : l'arborescence des serveurs, de leurs étendues et de leurs dossiers, ce que contient le nœud sélectionné |

```powershell
$dhcp = Get-PSGPODhcpServer -ComputerName dhcp1.corp.contoso.com
$scope = $dhcp | New-PSGPODhcpScope -ScopeId 10.0.4.0 -PrefixLength 24 -StartRange 10.0.4.50 -EndRange 10.0.4.250 -Name 'Lyon - Postes'
$scope | Set-PSGPODhcpOption -OptionId 3 -Value 10.0.4.1
$scope | Get-PSGPODhcpLease | Where-Object HostName -Like 'lyo-prn-*' | Add-PSGPODhcpReservation
Get-PSGPODhcpServer -KeaUri http://kea01.corp.contoso.com:8000/ -KeaCredential (Get-Credential kea-api) | Get-PSGPODhcpScope
```

## Les noms de GroupPolicy et ActiveDirectory

Les commandes qui ont les noms, les paramètres et les objets des modules de Microsoft, pour les
scripts écrits pour eux, sous Windows et sous Linux, avec Active Directory et Samba AD. Ce que chacune
fait comme celle de Microsoft, et en quoi elle diffère : [GroupPolicy](compatibility-grouppolicy.md),
[ActiveDirectory](compatibility-activedirectory.md).

HMAD importé, `Get-ADUser` ou `New-GPO` est sa propre commande, même là où les modules de Microsoft
sont installés. Le nom du module devant la commande choisit : `ActiveDirectory\Get-ADUser`,
`GroupPolicy\New-GPO`, `HMAD\New-GPO`.

<!-- The names of Microsoft: written by CI/Update-CommandReference.ps1 -->

| Objet | Module de Microsoft | Commandes |
|---|---|---|
| `GPInheritance` | GroupPolicy | [`Get-GPInheritance`](commands/get-gpinheritance.md), [`Set-GPInheritance`](commands/set-gpinheritance.md) |
| `GPLink` | GroupPolicy | [`New-GPLink`](commands/new-gplink.md), [`Remove-GPLink`](commands/remove-gplink.md), [`Set-GPLink`](commands/set-gplink.md) |
| `GPO` | GroupPolicy | [`Backup-GPO`](commands/backup-gpo.md), [`Copy-GPO`](commands/copy-gpo.md), [`Get-GPO`](commands/get-gpo.md), [`Import-GPO`](commands/import-gpo.md), [`New-GPO`](commands/new-gpo.md), [`Remove-GPO`](commands/remove-gpo.md), [`Rename-GPO`](commands/rename-gpo.md), [`Restore-GPO`](commands/restore-gpo.md) |
| `GPOManagerAvalonia` | GroupPolicy | [`Show-GPOManagerAvalonia`](commands/show-gpomanageravalonia.md) |
| `GPOReport` | GroupPolicy | [`Get-GPOReport`](commands/get-gporeport.md) |
| `GPPermission` | GroupPolicy | [`Get-GPPermission`](commands/get-gppermission.md), [`Set-GPPermission`](commands/set-gppermission.md) |
| `GPPrefRegistryValue` | GroupPolicy | [`Get-GPPrefRegistryValue`](commands/get-gpprefregistryvalue.md), [`Remove-GPPrefRegistryValue`](commands/remove-gpprefregistryvalue.md), [`Set-GPPrefRegistryValue`](commands/set-gpprefregistryvalue.md) |
| `GPRegistryValue` | GroupPolicy | [`Get-GPRegistryValue`](commands/get-gpregistryvalue.md), [`Remove-GPRegistryValue`](commands/remove-gpregistryvalue.md), [`Set-GPRegistryValue`](commands/set-gpregistryvalue.md) |
| `GPResultantSetOfPolicy` | GroupPolicy | [`Get-GPResultantSetOfPolicy`](commands/get-gpresultantsetofpolicy.md) |
| `GPStarterGPO` | GroupPolicy | [`Get-GPStarterGPO`](commands/get-gpstartergpo.md), [`New-GPStarterGPO`](commands/new-gpstartergpo.md) |
| `GPUpdate` | GroupPolicy | [`Invoke-GPUpdate`](commands/invoke-gpupdate.md) |
| `ADAccount` | ActiveDirectory | [`Disable-ADAccount`](commands/disable-adaccount.md), [`Enable-ADAccount`](commands/enable-adaccount.md), [`Search-ADAccount`](commands/search-adaccount.md), [`Unlock-ADAccount`](commands/unlock-adaccount.md) |
| `ADAccountAuthorizationGroup` | ActiveDirectory | [`Get-ADAccountAuthorizationGroup`](commands/get-adaccountauthorizationgroup.md) |
| `ADAccountControl` | ActiveDirectory | [`Set-ADAccountControl`](commands/set-adaccountcontrol.md) |
| `ADAccountExpiration` | ActiveDirectory | [`Clear-ADAccountExpiration`](commands/clear-adaccountexpiration.md), [`Set-ADAccountExpiration`](commands/set-adaccountexpiration.md) |
| `ADAccountPassword` | ActiveDirectory | [`Set-ADAccountPassword`](commands/set-adaccountpassword.md) |
| `ADComputer` | ActiveDirectory | [`Get-ADComputer`](commands/get-adcomputer.md), [`New-ADComputer`](commands/new-adcomputer.md), [`Remove-ADComputer`](commands/remove-adcomputer.md), [`Set-ADComputer`](commands/set-adcomputer.md) |
| `ADComputerServiceAccount` | ActiveDirectory | [`Get-ADComputerServiceAccount`](commands/get-adcomputerserviceaccount.md) |
| `ADDefaultDomainPasswordPolicy` | ActiveDirectory | [`Get-ADDefaultDomainPasswordPolicy`](commands/get-addefaultdomainpasswordpolicy.md), [`Set-ADDefaultDomainPasswordPolicy`](commands/set-addefaultdomainpasswordpolicy.md) |
| `ADDirectoryServer` | ActiveDirectory | [`Move-ADDirectoryServer`](commands/move-addirectoryserver.md) |
| `ADDomain` | ActiveDirectory | [`Get-ADDomain`](commands/get-addomain.md) |
| `ADDomainController` | ActiveDirectory | [`Get-ADDomainController`](commands/get-addomaincontroller.md) |
| `ADDomainControllerPasswordReplicationPolicy` | ActiveDirectory | [`Get-ADDomainControllerPasswordReplicationPolicy`](commands/get-addomaincontrollerpasswordreplicationpolicy.md) |
| `ADFineGrainedPasswordPolicy` | ActiveDirectory | [`Get-ADFineGrainedPasswordPolicy`](commands/get-adfinegrainedpasswordpolicy.md), [`New-ADFineGrainedPasswordPolicy`](commands/new-adfinegrainedpasswordpolicy.md), [`Remove-ADFineGrainedPasswordPolicy`](commands/remove-adfinegrainedpasswordpolicy.md), [`Set-ADFineGrainedPasswordPolicy`](commands/set-adfinegrainedpasswordpolicy.md) |
| `ADFineGrainedPasswordPolicySubject` | ActiveDirectory | [`Add-ADFineGrainedPasswordPolicySubject`](commands/add-adfinegrainedpasswordpolicysubject.md), [`Get-ADFineGrainedPasswordPolicySubject`](commands/get-adfinegrainedpasswordpolicysubject.md), [`Remove-ADFineGrainedPasswordPolicySubject`](commands/remove-adfinegrainedpasswordpolicysubject.md) |
| `ADForest` | ActiveDirectory | [`Get-ADForest`](commands/get-adforest.md) |
| `ADGroup` | ActiveDirectory | [`Get-ADGroup`](commands/get-adgroup.md), [`New-ADGroup`](commands/new-adgroup.md), [`Remove-ADGroup`](commands/remove-adgroup.md), [`Set-ADGroup`](commands/set-adgroup.md) |
| `ADGroupMember` | ActiveDirectory | [`Add-ADGroupMember`](commands/add-adgroupmember.md), [`Get-ADGroupMember`](commands/get-adgroupmember.md), [`Remove-ADGroupMember`](commands/remove-adgroupmember.md) |
| `ADObject` | ActiveDirectory | [`Get-ADObject`](commands/get-adobject.md), [`Move-ADObject`](commands/move-adobject.md), [`New-ADObject`](commands/new-adobject.md), [`Remove-ADObject`](commands/remove-adobject.md), [`Rename-ADObject`](commands/rename-adobject.md), [`Set-ADObject`](commands/set-adobject.md), [`Sync-ADObject`](commands/sync-adobject.md) |
| `ADOptionalFeature` | ActiveDirectory | [`Get-ADOptionalFeature`](commands/get-adoptionalfeature.md) |
| `ADOrganizationalUnit` | ActiveDirectory | [`Get-ADOrganizationalUnit`](commands/get-adorganizationalunit.md), [`New-ADOrganizationalUnit`](commands/new-adorganizationalunit.md), [`Remove-ADOrganizationalUnit`](commands/remove-adorganizationalunit.md), [`Set-ADOrganizationalUnit`](commands/set-adorganizationalunit.md) |
| `ADPrincipalGroupMembership` | ActiveDirectory | [`Add-ADPrincipalGroupMembership`](commands/add-adprincipalgroupmembership.md), [`Get-ADPrincipalGroupMembership`](commands/get-adprincipalgroupmembership.md), [`Remove-ADPrincipalGroupMembership`](commands/remove-adprincipalgroupmembership.md) |
| `ADReplicationConnection` | ActiveDirectory | [`Get-ADReplicationConnection`](commands/get-adreplicationconnection.md), [`Set-ADReplicationConnection`](commands/set-adreplicationconnection.md) |
| `ADReplicationPartnerMetadata` | ActiveDirectory | [`Get-ADReplicationPartnerMetadata`](commands/get-adreplicationpartnermetadata.md) |
| `ADReplicationSite` | ActiveDirectory | [`Get-ADReplicationSite`](commands/get-adreplicationsite.md), [`New-ADReplicationSite`](commands/new-adreplicationsite.md), [`Remove-ADReplicationSite`](commands/remove-adreplicationsite.md), [`Set-ADReplicationSite`](commands/set-adreplicationsite.md) |
| `ADReplicationSiteLink` | ActiveDirectory | [`Get-ADReplicationSiteLink`](commands/get-adreplicationsitelink.md), [`New-ADReplicationSiteLink`](commands/new-adreplicationsitelink.md), [`Remove-ADReplicationSiteLink`](commands/remove-adreplicationsitelink.md), [`Set-ADReplicationSiteLink`](commands/set-adreplicationsitelink.md) |
| `ADReplicationSiteLinkBridge` | ActiveDirectory | [`Get-ADReplicationSiteLinkBridge`](commands/get-adreplicationsitelinkbridge.md), [`New-ADReplicationSiteLinkBridge`](commands/new-adreplicationsitelinkbridge.md), [`Remove-ADReplicationSiteLinkBridge`](commands/remove-adreplicationsitelinkbridge.md), [`Set-ADReplicationSiteLinkBridge`](commands/set-adreplicationsitelinkbridge.md) |
| `ADReplicationSubnet` | ActiveDirectory | [`Get-ADReplicationSubnet`](commands/get-adreplicationsubnet.md), [`New-ADReplicationSubnet`](commands/new-adreplicationsubnet.md), [`Remove-ADReplicationSubnet`](commands/remove-adreplicationsubnet.md), [`Set-ADReplicationSubnet`](commands/set-adreplicationsubnet.md) |
| `ADReplicationUpToDatenessVectorTable` | ActiveDirectory | [`Get-ADReplicationUpToDatenessVectorTable`](commands/get-adreplicationuptodatenessvectortable.md) |
| `ADRootDSE` | ActiveDirectory | [`Get-ADRootDSE`](commands/get-adrootdse.md) |
| `ADServiceAccount` | ActiveDirectory | [`Get-ADServiceAccount`](commands/get-adserviceaccount.md) |
| `ADTrust` | ActiveDirectory | [`Get-ADTrust`](commands/get-adtrust.md) |
| `ADUser` | ActiveDirectory | [`Get-ADUser`](commands/get-aduser.md), [`New-ADUser`](commands/new-aduser.md), [`Remove-ADUser`](commands/remove-aduser.md), [`Set-ADUser`](commands/set-aduser.md) |
| `ADUserResultantPasswordPolicy` | ActiveDirectory | [`Get-ADUserResultantPasswordPolicy`](commands/get-aduserresultantpasswordpolicy.md) |

<!-- End of the names of Microsoft -->

## Ce qu'elles renvoient

| Type | Venant de | Propriétés principales |
|---|---|---|
| `GPOToolsDirectory` | `Get-PSGPODirectory`, `Import-PSGPODirectory` | `DomainName`, `Domain`, `Gpos`, `Account`, `CanCreateGpo`, `Workflow` |
| `GPOToolsGpo` | `.Gpos`, `New-PSGPO` | `DisplayName`, `Id`, `Version`, `Flags`, `SecurityFiltering`, `DeniedTo`, `CanEdit`, `Owner`, `ApprovalState`, `RemovedAtApproval`, `WmiFilterId` |
| `PSGPOTools.GpoReport` | `Get-PSGPOReport` | `DisplayName`, `Id`, `Status`, `Links`, `Permissions`, `Extensions`, `Computer`, `User`, `NotInterpreted` |
| `PSGPOTools.Permission` | `Get-PSGPOPermission`, `Set-PSGPOPermission` | `GpoName`, `GpoId`, `Trustee`, `Sid`, `Permission`, `Inherited`, `Denied` |
| `PSGPOTools.Backup` | `Backup-PSGPO`, `Get-PSGPOBackup` | `Path`, `Id`, `DisplayName`, `BackedUp`, `BackedUpBy`, `Modified`, `Comment`, `Labels`, `Files` |
| `PSGPOTools.SettingChange` | `Compare-PSGPOBackup`, `Get-PSGPODrift` | `Change`, `Scope`, `Path`, `Name`, `Before`, `After` |
| `GPOToolsPolicyRuleSet` | `Get-PSGPOPolicyRuleSet` | `Name`, `Path`, `Rules`, `Extensions`, `GetPolicyNames()` |
| `PSGPOTools.PolicyRuleComparison` | `Compare-PSGPOPolicyRuleSet` | `Scope`, `Path`, `Name`, `Option`, une propriété par jeu, `Conflict`, `Difference`, `PolicyType`, `Group`, `Setting`, `Explain`, `Cells` |
| `PSGPOTools.Drift` | `Get-PSGPODrift` | `DisplayName`, `State`, `Approved`, `ApprovedBy`, `Changes` |
| `PSGPOTools.HealthFinding` | `Test-PSGPOHealth` | `Severity`, `Check`, `Target`, `Id`, `DomainController`, `Detail` |
| `PSGPOTools.PostureFinding` | `Test-PSGPOSecurityPosture` | `Severity`, `Check`, `Target`, `Principal`, `Detail` |
| `PSGPOTools.GpoInheritance` | `Get-PSGPOInheritance` | `Name`, `ContainerType`, `Path`, `GpoInheritanceBlocked`, `GpoLinks`, `InheritedGpoLinks` |
| `PSGPOTools.ReplicationStatus` | `Get-PSGPOReplicationStatus` | `DomainController`, `IsBaseline`, `DisplayName`, `Id`, `State`, `DirectoryVersion`, `SysvolVersion`, `BaselineVersion`, `Detail` |
| `PSGPOTools.Restore` | `Restore-PSGPO` | `DisplayName`, `Id`, `Version`, `BackupBefore`, `CreatedAgain`, `Linked`, `Problems` |
| `PSGPOTools.RemovedBackup` | `Remove-PSGPOBackup` | `DisplayName`, `Id`, `Backups`, `Templates`, `Path` |
| `PSGPOTools.Link` | `New-PSGPOLink`, `Set-PSGPOLink` | `DisplayName`, `Target`, `Order`, `Enabled`, `Enforced` |
| `PSGPOTools.AuditEntry` | `Get-PSGPOAuditLog` | `Time`, `Account`, `Computer`, `Server`, `Action`, `Target`, `GpoName`, `GpoId`, `Module`, `Details` |
| `PSGPOTools.WmiFilter` | `Get-PSGPOWmiFilter`, `New-PSGPOWmiFilter`, `Set-PSGPOWmiFilter` | `Name`, `Id`, `Description`, `Queries`, `Gpos`, `DistinguishedName` |
| `PSGPOTools.Approval` | `Approve-PSGPO` | `DisplayName`, `Owner`, `CreatedBy`, `CreatorRights`, `AppliedBy`, `DeniedTo`, `GroupsCreated`, `RemovedPermissions`, `Backup` |
| `GPOToolsLdapDirectory` | `Get-PSGPODirectory` | celles de `GPOToolsDirectory`, et `Server`, `ServerType`, `ServerVersion`, `PdcEmulator` |
| `GPOToolsContainer` | `.GetRootContainer()`, `.Children` | `Name`, `DistinguishedName`, `Kind`, `Description`, `IsAdvanced`, `CreatableClasses`, `Children`, `Parent` |
| `GPOToolsObject` | `Get-PSGPOObject`, `.GetObjects()` | `Name`, `DistinguishedName`, `ObjectClass`, `Description`, `ObjectGuid`, `ObjectSid`, `WhenCreated`, `WhenChanged`, `IsAdvanced` |
| `GPOToolsUser` | `Get-PSGPOObject` | celles de `GPOToolsObject`, et `SamAccountName`, `UserPrincipalName`, `DisplayName`, `GivenName`, `Surname`, `Mail`, `IsDisabled`, `PasswordNeverExpires`, `LockoutTime`, `LastLogon`, `PasswordLastSet`, `AccountExpires`, `MemberOf` |
| `GPOToolsGroup` | `Get-PSGPOObject` | celles de `GPOToolsObject`, et `SamAccountName`, `Scope` (`DomainLocal`, `Global`, `Universal`), `IsSecurity`, `IsBuiltin`, `Mail`, `ManagedBy`, `MemberOf` |
| `GPOToolsComputer` | `Get-PSGPOObject` | celles de `GPOToolsObject`, et `SamAccountName`, `DnsHostName`, `OperatingSystem`, `OperatingSystemVersion`, `IsDisabled`, `IsDomainController`, `IsReadOnlyDomainController`, `LastLogon`, `MemberOf` |
| `GPOToolsContact` | `Get-PSGPOObject` | celles de `GPOToolsObject`, et `DisplayName`, `GivenName`, `Surname`, `Mail`, `MemberOf` |
| `PSGPOTools.AuditShareFolder` | `Initialize-PSGPOAuditShare` | `Path`, `Writers`, `Readers`, `Sddl` |
| `PSGPOTools.AuditImport` | `Import-PSGPOAuditLog` | `File`, `Tier`, `Account`, `Computer`, `Changes` |
| `PSGPOTools.AuditRetention` | `Invoke-PSGPOAuditRetention` | `Module`, `Month`, `Files`, `Archive` |
| `PSGPOTools.AddOn` | `Register-PSGPOAddOn` | `Name`, `Edition`, `Version`, `Contract`, `State`, `Reason`, `Path` |
| `PSGPOTools.Update` | `Test-PSGPOUpdate` | `Name`, `InstalledVersion`, `LatestVersion`, `UpdateAvailable`, `Published`, `UpdateCommand`, `AddOns`, `Package` |
| `PSGPOTools.EventSource` | `Register-PSGPOEventSource` | `Source`, `Log`, `Created` |
| `GPOToolsDnsZone` | `Get-PSGPODnsZone` | `Name`, `DistinguishedName`, `Partition` (`Domain`, `Forest`, `Legacy`), `Kind` (`Forward`, `Reverse`, `RootHints`, `TrustAnchors`), `ZoneType`, `DynamicUpdate`, `AgingEnabled`, `NoRefreshInterval`, `RefreshInterval`, `ScavengingServers` |
| `GPOToolsDnsRecord` | `Get-PSGPODnsRecord` | `Zone`, `Name`, `HostName`, `Type`, `Data`, `TimeToLive`, `TimeStamp`, `Address`, `Target`, `Preference`, `Priority`, `Weight`, `Port`, `Text`, et pour le SOA `SerialNumber`, `PrimaryServer`, `ResponsiblePerson`, `Refresh`, `Retry`, `Expire`, `MinimumTimeToLive` |
| `GPOToolsDelegationRole` | `Get-PSGPODelegationRole` | `Name`, `Description`, `Tasks`, `Permissions`, `Source` |
| `GPOToolsRoleAssignment` | `Get-PSGPORoleAssignment`, `Grant-PSGPODelegation -Role -PassThru` | `Role`, `Principal`, `Sid`, `DistinguishedName`, `State` (`Granted`, `Partial`), `Missing` |
| `PSCustomObject` | `Get-PSGPOConfiguration` | `DefaultPath`, `Domain`, `DomainPath`, `DomainFileExists`, `Problem`, `Configuration` |
