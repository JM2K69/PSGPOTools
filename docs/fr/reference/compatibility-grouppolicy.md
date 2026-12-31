# Compatibilité avec le module GroupPolicy

HMAD a les 26 commandes et les 2 alias du module `GroupPolicy` de Microsoft, avec leurs paramètres. Un
script écrit pour ce module fonctionne avec HMAD, sous Windows et sous Linux, sur un domaine Samba ou
Windows. Cette page dit, pour chaque commande, quelle commande de HMAD fait le même travail, et ce qui
diffère.

## Ce qui vaut pour toutes les commandes

- Elles lisent et écrivent l'annuaire en LDAP et SYSVOL en SMB.
- Créer et supprimer une GPO demande un outil du système, comme dans HMAD : les outils de gestion des
  stratégies de groupe de RSAT sous Windows, `samba-tool` sous Linux. Les autres commandes n'ont pas
  besoin de RSAT.
- Les paramètres ont les noms, les alias, les positions et l'entrée par le pipeline de ceux de Microsoft,
  d'après sa documentation pour Windows Server 2025. Un test de HMAD les compare.
- `-Name` est le nom d'affichage exact d'une GPO, sans tenir compte de la casse. Ce n'est pas une
  recherche : `Find-PSGPO` en fait une.
- Une GPO qui n'existe pas est une erreur qui n'arrête pas le script. Avec
  `-ErrorAction SilentlyContinue`, la commande ne renvoie rien : un script peut donc tester si une GPO
  existe.
- Aucune commande ne demande de confirmation sans `-Confirm`, et `-WhatIf` ne change rien.
- Les objets renvoyés ont les noms de propriétés de ceux de Microsoft. Ce ne sont pas des instances de ses
  classes .NET : un paramètre de type `[Microsoft.GroupPolicy.Gpo]` les refuse.
- Aucune commande ne fait de sauvegarde préalable, comme avec le module de Microsoft. `Import-PSGPO` et
  `Remove-PSGPO` en font une.
- Les GPO du domaine sont gardées en mémoire cinq minutes. Chaque commande demande au contrôleur de
  domaine si quelque chose a changé, et relit ce qui a changé.
- Chaque modification est écrite dans le journal d'audit de HMAD. Avec le circuit d'approbation, une
  nouvelle GPO attend son approbation comme une GPO créée dans la console.
- Quand le module de Microsoft est chargé dans la même session, PowerShell 7 le charge par Windows
  PowerShell, et le dernier module importé prend les noms. Écrivez `HMAD\Get-GPO` ou
  `GroupPolicy\Get-GPO` pour choisir.

## Les GPO

| Commande | Commande de HMAD | Différences |
| --- | --- | --- |
| `Get-GPO` | `Get-PSGPODirectory`, `Find-PSGPO` | Les méthodes `Import`, `CopyTo` et `SetSecurityInfo` n'existent pas : utilisez `Import-GPO`, `Copy-GPO` et `Set-GPPermission`. `SysvolVersion` vaut 65535 quand le dossier est illisible. Lue en hiver avec `-All`, une heure de l'été peut avoir une heure d'écart avec le module de Microsoft, pas avec HMAD. |
| `New-GPO` | `New-PSGPO` | Aucune connue. |
| `Remove-GPO` | `Remove-PSGPO` | Les liens aux sites sont supprimés aussi, quand le compte le peut. Default Domain Policy et Default Domain Controllers Policy ne sont jamais supprimées. |
| `Rename-GPO` | `Set-PSGPO -NewName` | Un nom que porte une autre GPO est refusé. |
| `Copy-GPO` | `Copy-PSGPO` | Entre deux domaines, le filtre WMI et les permissions des comptes que la cible n'a pas sont laissés de côté, avec un avertissement. |
| `Import-GPO` | `Import-PSGPO -NoBackup` | Lit aussi les sauvegardes de HMAD. Le commentaire de la GPO reste quand la sauvegarde n'en a pas. Un avertissement nomme les comptes gardés que le domaine n'a pas. |
| `Backup-GPO` | `Backup-PSGPO` | Écrit le format de GPMC. Les paquets de l'installation de logiciels ne sont pas sauvegardés, avec un avertissement. |
| `Restore-GPO` | `Restore-PSGPO` | Le propriétaire n'est pas restauré. Avec le circuit d'approbation, les permissions ne le sont pas non plus. Un avertissement le dit. |
| `Get-GPOReport` | `Get-PSGPOReport` | Voir [plus bas](#les-rapports). |
| `Get-GPStarterGPO` | `Get-PSGPOStarterGpo` | L'objet n'a pas de méthode. |
| `New-GPStarterGPO` | `New-PSGPOStarterGpo` | Aucune connue. |

## Les liens et les permissions

| Commande | Commande de HMAD | Différences |
| --- | --- | --- |
| `New-GPLink` | `New-PSGPOLink` | Une GPO est liée dans son propre domaine, au domaine ou à une unité d'organisation. Un site est une erreur. |
| `Set-GPLink` | `Set-PSGPOLink` | Comme `New-GPLink`. |
| `Remove-GPLink` | `Remove-PSGPOLink` | Comme `New-GPLink`. |
| `Get-GPInheritance` | `Get-PSGPOInheritance` | Un site est accepté aussi. `GpoInheritanceBlocked` vaut vrai ou faux. Comme avec le module de Microsoft, `InheritedGpoLinks` est trié par priorité, et `Order` est l'ordre du lien de chaque GPO là où elle est liée : `Get-PSGPOInheritance` donne la priorité. |
| `Set-GPInheritance` | `Set-PSGPOInheritance` | Aucune connue. |
| `Get-GPPermission` | `Get-PSGPOPermission` | Un compte d'un autre domaine se donne par son SID. `Trustee.Sid` est un texte qui a une propriété `Value`. `Denied` est vrai pour un compte à qui la GPO est refusée ; le module de Microsoft dit faux, et `GpoCustom` comme HMAD. |
| `Set-GPPermission` | `Set-PSGPOPermission` | Un compte d'un autre domaine se donne par son SID. Un compte aux droits personnalisés ou refusés ne change qu'avec `-Replace`. HMAD avertit quand les ordinateurs ne peuvent plus lire la GPO. |

`Get-GPPermissions` et `Set-GPPermissions` sont des alias des deux dernières, comme dans le module de
Microsoft.

## Les valeurs de registre

| Commande | Ce qu'elle lit ou écrit | Différences |
| --- | --- | --- |
| `Get-GPRegistryValue` | Registry.pol | L'entrée qui vide d'abord une clé est renvoyée aussi, sans nom de valeur. |
| `Set-GPRegistryValue` | Registry.pol | Un `-ValueName` qui vaut `$null` est refusé, car il désignerait toute la clé. |
| `Remove-GPRegistryValue` | Registry.pol | Une sous-clé reçue par le pipeline est refusée. |
| `Get-GPPrefRegistryValue` | Preferences\Registry\Registry.xml | Aucune connue. |
| `Set-GPPrefRegistryValue` | Preferences\Registry\Registry.xml | `-Type` et `-Value` peuvent être omis avec `-Action Delete`. |
| `Remove-GPPrefRegistryValue` | Preferences\Registry\Registry.xml | Un élément reçu par le pipeline est supprimé seul, sans les autres éléments de sa valeur. |

HMAD n'a pas de commande pour ces valeurs : il les modifie dans l'éditeur de stratégies de la console.

## Les ordinateurs

| Commande | Commande de HMAD | Différences |
| --- | --- | --- |
| `Get-GPResultantSetOfPolicy` | `Get-PSGPOResult` | Sous Windows, le rapport de `gpresult`. Sous Linux, cet ordinateur seulement, en root, et seulement ce que dit `samba-gpupdate`. |
| `Invoke-GPUpdate` | `Invoke-PSGPOUpdate` | Les GPO s'appliquent tout de suite. `-RandomDelayInMinutes`, `-Boot`, `-LogOff` et `-Sync` ne font rien, avec un avertissement. Sous Linux, cet ordinateur seulement, en root, pour sa partie ordinateur. |

## Les rapports

Le rapport XML de `Get-GPOReport` a les éléments et les espaces de noms de GPMC. Les extensions écrites
comme le fait GPMC sont les modèles d'administration, les paramètres de sécurité, la stratégie d'audit
avancée, les scripts et les préférences.

- Le pare-feu Windows, AppLocker, les certificats et la stratégie de résolution de noms y figurent comme
  des valeurs de registre.
- L'installation de logiciels, la redirection de dossiers et les stratégies sans fil n'y figurent pas.
- Le rapport HTML est celui de HMAD.

## Les scripts à adapter

- **HMAD demande PowerShell 7.4 ou plus récent.** `Get-WmiObject` n'y existe pas : utilisez
  `Get-CimInstance`.
- **`Start-Job` démarre une session sans le module.** Importez HMAD dans le bloc de script, ou
  installez-le dans un dossier de `$env:PSModulePath`.
- **`ForEach-Object -Parallel` et `Start-ThreadJob` : importez HMAD d'abord dans la session, puis dans
  le bloc.** Une GPO lue dans le bloc y lit son état, son commentaire et son filtre WMI : prenez ce
  qu'il vous faut dans le bloc (`Select-Object DisplayName, GpoStatus`), pas sur la GPO qu'il renvoie.
- **Sous Linux, `[ADSI]` et `[System.Security.Principal.NTAccount]` ne fonctionnent pas.** Les commandes
  aux noms de celles d'`ActiveDirectory` font le même travail : voir
  [Compatibilité avec le module ActiveDirectory](compatibility-activedirectory.md).
- **`mofcomp.exe` n'existe pas sous Linux.** `Import-PSGPOWmiFilter` lit les mêmes fichiers .mof.

## Ce qui n'a pas été testé

Ces commandes ont été testées sur un domaine Samba, depuis Linux, et comparées à celles de Microsoft sur un
domaine Windows : les GPO, les liens, les permissions et les rapports lus par les deux, et une GPO créée,
modifiée, liée, renommée et supprimée par HMAD. Les rapports de `gpresult` et la lecture des sauvegardes de
HMAD par GPMC n'ont pas été testés sous Windows.
