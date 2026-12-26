# Référence de la configuration

Chaque réglage, avec sa valeur par défaut. La [configuration du domaine](../features/configuration.md)
ne contient que ceux qu'elle change.

## NewGpo

Ce que la fenêtre propose pour une nouvelle GPO.

| Réglage | Par défaut | |
|---|---|---|
| `NewGpo.DefaultName` | `New Group Policy Object` | nom proposé |
| `NewGpo.Status` | `Enabled` | `Enabled`, `ComputerOnly` (paramètres utilisateur désactivés), `UserOnly` (paramètres ordinateur désactivés) |
| `NewGpo.SecurityFilteringGroups.Create` | `$false` | *Create the security filtering groups* coché à l'ouverture du formulaire |
| `NewGpo.SecurityFilteringGroups.Container` | vide | où créer les groupes : un nom distinctif, ou un chemin sous le domaine (`OU=GPO,OU=Groups`) ; vide : le conteneur des utilisateurs |
| `NewGpo.SecurityFilteringGroups.ApplyPrefix` | `APPLY_` | préfixe du groupe dont seuls les membres appliquent la GPO |
| `NewGpo.SecurityFilteringGroups.DenyPrefix` | `DENY_` | préfixe du groupe dont les membres ne l'appliquent jamais |
| `NewGpo.SecurityFilteringGroups.Scope` | `Global` | `Global`, `DomainLocal`, `Universal` |
| `NewGpo.SecurityFilteringGroups.ApplyDescription` | `Members apply the GPO {0}` | description ; `{0}` est le nom de la GPO |
| `NewGpo.SecurityFilteringGroups.DenyDescription` | `Members do not apply the GPO {0}` | description |

Les préfixes ne peuvent être ni vides, ni contenir un caractère interdit dans un nom de groupe
(`" / \ [ ] : ; | = , + * ? < > @`), ni être identiques.

## Backup

| Réglage | Par défaut | |
|---|---|---|
| `Backup.Path` | vide | les [sauvegardes centrales](../features/backup-history.md#les-sauvegardes-centrales-pour-le-tier-0), les mêmes pour toutes les consoles : un partage d'un serveur de fichiers (`\\serveur\gpo-backups`), pas SYSVOL, préparé par `Initialize-PSGPOBackupShare`, pour le Tier 0 seulement ; vide : le dossier de l'onglet Historique de chaque compte |
| `Backup.ApprovedLabel` | `Approved` | étiquette des versions approuvées : la sauvegarde la plus récente qui la porte est la référence de l'écart |
| `Backup.TemplateLabel` | `Template` | étiquette des modèles de nouvelles GPO |

Une étiquette fait au plus 64 caractères, sans virgule, tabulation ni saut de ligne ; les deux
étiquettes sont différentes.

## Audit

| Réglage | Défaut | |
|---|---|---|
| `Audit.Enabled` | `$true` | les modifications sont écrites dans le [journal d'audit](../features/audit-log.md) ; `$false` : elles ne le sont pas (les modifications sont toujours faites) |
| `Audit.Path` | vide | le [journal d'audit central](../features/audit-log.md#le-journal-central-un-dossier-par-tier), le même pour toutes les consoles : un partage d'un serveur de fichiers (`\\serveur\gpo-audit`), pas SYSVOL, préparé par `Initialize-PSGPOAuditShare` ; vide : le dossier `Audit` des sauvegardes du compte |
| `Audit.Tiers.Tier1` | vide | groupes du Tier 1, séparés par des virgules : ils écrivent dans le dossier `Tier1` du journal central et lisent les modifications de leur tier |
| `Audit.Tiers.Tier2` | vide | groupes du Tier 2 : le dossier `Tier2` |
| `Audit.Readers` | vide | groupes qui lisent tous les tiers sans écrire (auditeurs) |
| `Audit.TierReaders.Tier1`, `Audit.TierReaders.Tier2` | vide | groupes qui lisent le dossier d'un tier seulement, sans écrire, jamais celui du Tier 0 : un auditeur d'un tier, le compte d'un service qui envoie les modifications hors du Tier 0 |
| `Audit.Purgers` | vide | groupes qui lancent la rétention (`Invoke-PSGPOAuditRetention`) : ils lisent tous les tiers, suppriment les fichiers des anciens mois et écrivent les archives, sans être administrateurs du domaine (le groupe d'un gMSA) |
| `Audit.RetentionMonths` | `13` | mois que garde le journal central : `Invoke-PSGPOAuditRetention` archive les plus anciens dans `Archive`, puis supprime leurs fichiers ; `0` garde tout |

## Log

| Réglage | Par défaut | |
|---|---|---|
| `Log.Level` | `Warning` | ce que garde le [journal technique](../features/audit-log.md#le-journal-technique) de chaque console : `Error`, `Warning`, `Information` (les commandes qui échouent), `Verbose` (chaque commande) |
| `Log.RetentionDays` | `30` | jours pendant lesquels les fichiers du journal technique sont gardés |
| `Log.SystemLog` | `$true` | les modifications du journal d'audit et les erreurs envoyées au [journal du système](../features/audit-log.md#le-journal-du-systeme-pour-un-siem) : le journal des événements Windows (source HGPM) ou syslog/journald |

## Console

| Réglage | Par défaut | |
|---|---|---|
| `Console.MinimumVersion` | vide | version de HGPM dont une console a besoin au minimum (`0.1.14`) : une console plus ancienne n'utilise pas la configuration, et les comptes qui ne sont pas administrateurs du domaine n'y créent aucune GPO ([durcissement](../technical/hardening.md#configuration-fails-closed)) ; vide : toutes les versions |

Un réglage qu'une console ne connaît pas (ajouté par une version plus récente de HGPM) est ignoré
avec un avertissement, les autres sont utilisés, et la console le garde quand elle enregistre la
configuration. Mettez d'abord toutes les consoles à jour, puis réglez `Console.MinimumVersion` : les
consoles antérieures à 0.1.14 ne le connaissent pas, et ignorent toute la configuration.

## View

| Réglage | Par défaut | |
|---|---|---|
| `View.ShowUnmanaged` | `$true` | chaque compte voit tout le domaine, comme GPMC : ce qu'il ne gère pas est grisé, en lecture seule ; `$false` : il ne voit que ce qu'il gère, et un compte sans délégation ne voit rien ([délégation](../features/delegation.md)) |
| `View.HideUnmanagedFor` | vide | groupes dont les membres ne voient que ce qu'ils gèrent, le reste du domaine masqué, même quand les autres comptes le voient grisé (tiers 1, les groupes auxquels les rôles sont délégués), séparés par des virgules |

La console des utilisateurs et des ordinateurs les lit pour un compte qui n'est pas administrateur
du domaine : ce qu'il gère est lu dans les autorisations (voir
[Ce que le compte gère](../features/users-and-computers.md#ce-que-le-compte-gere)). Le contrôleur
de domaine refuse de toute façon ce que le compte ne peut pas modifier. Un compte qui voit le reste
grisé peut le masquer lui-même, avec **Ce que je gère** dans l'en-tête de la console ; pour un
membre d'un groupe de `View.HideUnmanagedFor`, ou chaque compte avec `View.ShowUnmanaged = $false`,
il est enfoncé et ne peut pas être relâché. Les groupes sont des noms du domaine, comme ceux du
journal d'audit ; un groupe que le domaine ne connaît pas est ignoré. Un administrateur du domaine
voit toujours tout.

```powershell
View = @{
    HideUnmanagedFor = 'AD-Tier1-Admins, GG-Paris-Helpdesk'
}
```

## Workflow

Le [workflow d'approbation](../workflows/approval.md).

| Réglage | Par défaut | |
|---|---|---|
| `Workflow.Enabled` | `$false` | le workflow est utilisé |
| `Workflow.Approvers` | `Domain Admins` | groupes des approbateurs (Tier 0), séparés par des virgules |
| `Workflow.Creators` | vide | groupes des créateurs (Tier 1), séparés par des virgules ; obligatoire quand le workflow est activé |
| `Workflow.ApprovedOwner` | `Domain Admins` | propriétaire des GPO approuvées : un groupe des approbateurs |
| `Workflow.CreatorRights` | `ReadOnly` | ce que l'approbation propose pour les créateurs : `ReadOnly` ou `EditSettings` |

Les groupes sont des noms du domaine (`sAMAccountName`, avec ou sans `DOMAINE\`), ou des SID. Un
nom inconnu du domaine bloque la création de GPO, plutôt que de donner de mauvais droits.

## Password

Les mots de passe que HGPM génère : `New-PSGPOPassword`, ainsi que la réinitialisation d'un mot de
passe et les nouveaux comptes de la console. Chacun respecte la complexité d'un domaine et a au
moins la longueur minimale de sa stratégie de mot de passe, quels que soient ces paramètres.

| Paramètre | Défaut | |
|---|---|---|
| `Password.Kind` | `Password` | ce qui est généré : `Password`, des caractères aléatoires, ou `Passphrase`, des mots de la langue de l'interface (anglais ou français) avec une majuscule, séparés par des tirets, suivis d'un chiffre |
| `Password.Length` | `16` | caractères d'un mot de passe, de 8 à 256 ; la longueur minimale du domaine quand elle est plus grande |
| `Password.Words` | `6` | mots d'une phrase de passe, de 3 à 20, chacun pris dans une liste de 2048 (11 bits par mot) |
| `Password.Symbols` | `$true` | un mot de passe contient des symboles (`!#%&*+-=?@_`), pas seulement des lettres et des chiffres |
| `Password.ExcludeAmbiguous` | `$true` | les caractères qui se ressemblent sont exclus : `0` et `O`, `1`, `l` et `I` |

## Delegation

| Réglage | Par défaut | |
|---|---|---|
| `Delegation.Roles` | `@()` | les rôles du domaine : une table pour chacun, son `Name`, sa `Description`, ses `Tasks` (les noms de `Get-PSGPODelegationTask`) et ses `Permissions` (comme `Add-PSGPOObjectPermission` les décrit, sans `principal` : le compte est celui auquel le rôle est attribué) |

La console [Délégation et rôles](../features/delegation-and-roles.md) et `New-`, `Set-` et
`Remove-PSGPODelegationRole` les écrivent (un administrateur du domaine), les autres réglages tels
qu'ils sont, avec ceux [d'OADUC](#oaduc) la première fois ; `Grant-PSGPODelegation -Role` les attribue. Un rôle a un nom qu'aucun autre rôle n'a,
une tâche ou une autorisation au moins.

```powershell
Delegation = @{
    Roles = @(
        @{ Name = 'Support'; Description = 'Mots de passe et déverrouillage'; Tasks = @('ResetUserPasswords', 'UnlockUsers')
           Permissions = @(@{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'telephoneNumber'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }) }
        @{ Name = 'Techniciens postes'; Tasks = @('ManageComputers', 'ReadLapsPasswords', 'ExpireLapsPasswords') }
    )
}
```

## Dhcp

| Paramètre | Par défaut | |
|---|---|---|
| `Dhcp.Servers` | `@()` | les serveurs DHCP Kea et ISC dhcpd du domaine, une table pour chacun : son `Name` (affiché par les consoles) et son `Kind`, `Kea` (son `Uri`, l'adresse de l'API REST de son agent de contrôle, et son `UserName` quand l'API en demande un) ou `Isc` (son `Host` et son `Port` pour OMAPI, 7911 par défaut, le `KeyName` de sa clé OMAPI, le `ConfigurationPath` de son `dhcpd.conf` et le `LeasesPath` de son `dhcpd.leases`, sur un partage que les consoles lisent) |

Les serveurs DHCP de Windows n'y sont pas : ce sont ceux autorisés dans le domaine. Les secrets n'y
sont jamais : la console du [DHCP](../features/dhcp.md) demande le mot de passe de l'API de Kea et le
secret de la clé OMAPI, `Get-PSGPODhcpServer` les prend (`-KeaCredential`, `-OmapiKey`), gardés pour
la session seulement ; un paramètre que HGPM ne connaît pas est refusé. `Register-PSGPODhcpServer` et
`Unregister-PSGPODhcpServer` les écrivent (un administrateur du domaine), les autres paramètres tels
qu'ils sont.

```powershell
Dhcp = @{
    Servers = @(
        @{ Name = 'Kea Lyon'; Kind = 'Kea'; Uri = 'http://kea1.corp.contoso.com:8000/'; UserName = 'kea-api' }
        @{ Name = 'ISC Lille'; Kind = 'Isc'; Host = 'isc1.corp.contoso.com'; KeyName = 'omapi_key'
           ConfigurationPath = '\\isc1\dhcp\dhcpd.conf'; LeasesPath = '\\isc1\dhcp\dhcpd.leases' }
    )
}
```

## Oaduc

Ce qu'[OADUC](../getting-started/from-oaduc.md), qui fait maintenant partie de HGPM, a laissé dans le
domaine.

| Réglage | Par défaut | |
|---|---|---|
| `Oaduc.Read` | `$true` | les rôles et les serveurs DHCP de `SYSVOL\<domaine>\OADUC\Configuration.psd1` sont utilisés avec ceux de HGPM, dont le rôle ou le serveur l'emporte quand les deux ont le même nom. La première modification d'un rôle ou d'un serveur les copie tous ici et écrit `$false` |
| `Oaduc.AuditPath` | vide | le dossier du journal d'audit d'OADUC, quand ce n'est pas celui d'`Audit.Path` : ses modifications sont affichées avec celles de HGPM, ses anciens mois archivés. Vide : le dossier que nomme la configuration d'OADUC, sinon le sien sur l'ordinateur |

HGPM n'écrit jamais la configuration d'OADUC. `(Get-PSGPOConfiguration).Oaduc` dit ce qui y a été trouvé,
ou pourquoi elle ne sert pas.

## AddOns

Les réglages des [add-ons](../technical/add-ons.md) pour le domaine : une table par add-on, nommée
d'après lui sans `HGPM.` (`Contoso` pour `HGPM.Contoso`). HGPM les garde tels quels et chaque
add-on vérifie les siens ; la fenêtre Paramètres ne les montre pas, et les garde quand elle
enregistre.

```powershell
AddOns = @{
    Contoso = @{ Ticket = $true }
}
```

## Exemple

```powershell
# \\dc.hardenbox.labo\SYSVOL\hardenbox.labo\PSGPOTools\Configuration.psd1
@{
    NewGpo = @{
        Status = 'ComputerOnly'
        SecurityFilteringGroups = @{
            Create = $true
            Container = 'OU=Groups,OU=Tier 1'
            Scope = 'DomainLocal'
        }
    }
    Workflow = @{
        Enabled = $true
        Creators = 'GPO-Tier1-Admins, GPO-Tier2-Admins'
        CreatorRights = 'EditSettings'
    }
}
```
