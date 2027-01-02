# Journal d'audit

`Show-AuditLogAvalonia` (ou **Journal d'audit** dans la [fenêtre HMAD](start-hmad.md), `Start-HMAD`) montre le journal d'audit
de HMAD : chaque modification acceptée par le domaine, depuis une console ou une commande, la plus
récente d'abord. Qui, quand, depuis quel ordinateur, sur quel contrôleur de domaine, quoi et sur
quelle GPO, UO ou réglage. Il ne demande aucun droit sur le domaine : seulement la lecture du
dossier du journal.

```powershell
Show-AuditLogAvalonia
Show-AuditLogAvalonia -Path \\fichiers\gpo-audit              # un autre dossier
Show-AuditLogAvalonia -Server dc.hardenbox.labo -Language fr-FR
```

=== "Samba AD (Linux)"

    ![Le journal d'audit](../assets/screenshots/63-audit-log.fr.png)

=== "Active Directory (Windows)"

    ![Le journal d'audit sous Windows, le partage central](../assets/screenshots/66-audit-log-active-directory.fr.png)

## Les modifications

| Colonne | |
|---|---|
| **Heure** | quand, à l'heure de l'ordinateur (le journal garde l'UTC) |
| **Compte** | le compte de l'annuaire qui a fait la modification |
| **Action** | quoi, par son nom : *GPO créée*, *Lien modifié*, *Paramètres d'une GPO enregistrés*, *GPO approuvée*... |
| **GPO ou objet** | la GPO, sinon l'objet (un utilisateur, un groupe, une UO, une zone DNS...), le domaine ou la configuration |
| **Type** | GPO, ou la classe de l'objet : utilisateur, groupe, ordinateur, unité d'organisation... |
| **Tier** | le dossier du journal central où elle est : Tier 0, 1, 2, Sans tier |
| **Vérification** | si la modification est celle que son compte a écrite : *Vérifiée*, *Altérée*, *Tier différent*, *Propriétaire différent*, *Non chaînée* ([plus bas](#un-journal-fiable)) |
| **Ordinateur**, **Domaine** | d'où, sur quel domaine |
| **Module** | lequel de HMAD et d'OADUC l'a écrite ; là seulement quand une modification est [d'OADUC](#les-modifications-doaduc) |

- **La période** : les dernières 24 heures, 7 jours, 30 jours (au départ) ou tout.
- **Le domaine** et **l'action** : ceux que contient le journal.
- **La recherche** lit tous les textes d'une modification, détails compris : chaque mot doit être
  trouvé (`registry.pol tiers1`).
- **Les colonnes des add-ons**, quand un add-on est installé avec HMAD : après *GPO ou objet* (un
  ticket de changement, par exemple), chacune avec une liste de ses valeurs, les plus récentes
  d'abord, qui filtre les modifications ([add-ons](../technical/add-ons.md#une-colonne-du-journal-daudit)).
- **Les détails** de la modification choisie : tout ce que le journal en garde, comme le contrôleur
  de domaine, la GPO et son identifiant, et ses détails (les options d'un lien modifiées, le
  fichier enregistré avec son SHA-256 et sa nouvelle version, les droits des créateurs à une
  approbation...).
- **Exporter en CSV...** : les modifications affichées, telles qu'elles sont filtrées, l'heure en UTC
  (ISO 8601), les détails en JSON.

### Les modifications des objets

Les [utilisateurs et ordinateurs](users-and-computers.md), depuis la console ou ses commandes,
écrivent :

| Action | Affichée comme | Écrite par |
|---|---|---|
| `EnableAccount`, `DisableAccount` | Compte activé, Compte désactivé | Activer le compte, Désactiver le compte ; `Enable-PSGPOAccount`, `Disable-PSGPOAccount` |
| `UnlockAccount` | Compte déverrouillé | Réinitialiser le mot de passe, le compte déverrouillé ; `Unlock-PSGPOAccount` |
| `ResetPassword` | Mot de passe réinitialisé | Réinitialiser le mot de passe ; `Set-PSGPOAccountPassword` ; jamais le mot de passe |
| `NewUser`, `NewGroup`, `NewComputer`, `NewContact`, `NewOrganizationalUnit` | Utilisateur créé, Groupe créé, Ordinateur créé, Contact créé, Unité d'organisation créée | Nouveau ; `New-PSGPOUser`, `New-PSGPOGroup`... |
| `RenameObject`, `MoveObject`, `RemoveObject` | Objet renommé, Objet déplacé, Objet supprimé | Renommer, Déplacer, Supprimer ; `Rename-PSGPOObject`, `Move-PSGPOObject`, `Remove-PSGPOObject` |
| `SetDeletionProtection` | Protection contre la suppression accidentelle modifiée | Supprimer un objet protégé ; `Set-PSGPOObject` |
| `AddGroupMember`, `RemoveGroupMember` | Membres ajoutés à un groupe, Membres retirés d'un groupe | Ajouter à un groupe, Membres, Membre de ; `Add-PSGPOGroupMember`, `Remove-PSGPOGroupMember` |
| `ReadLapsPassword`, `SetLapsPasswordExpiration` | Mot de passe LAPS lu, Expiration du mot de passe LAPS modifiée | `Get-PSGPOLapsPassword` (une lecture qui donne un mot de passe, jamais le mot de passe), `Set-PSGPOLapsPasswordExpiration` |
| `AddPermission`, `RemovePermission`, `SetOwner`, `SetInheritance` | Autorisation ajoutée, Autorisation supprimée, Propriétaire modifié, Héritage des autorisations modifié | `Add-PSGPOObjectPermission`, `Remove-PSGPOObjectPermission` (le compte et l'entrée en SDDL), `Set-PSGPOObjectOwner` (le propriétaire avant et après), `Disable-PSGPOObjectInheritance`, `Enable-PSGPOObjectInheritance` |

Le [DNS](dns.md) (`AddDnsRecord`, `NewDnsZone`...), le [DHCP](dhcp.md) (`NewDhcpScope`,
`SetDhcpOption`...), les [sites](sites-and-services.md) (`NewReplicationSite`...) et
l'[Éditeur de l'annuaire](directory-editor.md) (`NewDirectoryObject`) ont aussi leurs actions : chacune
est dans la table des [identifiants d'événements](#le-journal-du-systeme-pour-un-siem).

![Le journal d'audit, les modifications des GPO et des objets](../assets/screenshots/94-audit-log.fr.png)

![Les détails d'une modification](../assets/screenshots/95-audit-log-details.fr.png)

### Les modifications d'OADUC { #les-modifications-doaduc }

[OADUC](../getting-started/from-oaduc.md), qui fait maintenant partie de HMAD, avait son propre journal
d'audit. Ses modifications sont affichées avec celles de HMAD, marquées *OADUC* dans la colonne **Module**
(la recherche les trouve avec `oaduc`), vérifiées et filtrées de la même façon :

- celles de ses fichiers (`-oaduc.jsonl`) dans le dossier du journal de HMAD, quand les deux écrivent sur
  le même partage ;
- celles de son propre dossier, quand il en avait un : `Oaduc.AuditPath` de la [configuration du
  domaine](../reference/configuration.md#oaduc), sinon le dossier que nomme la configuration d'OADUC, sinon
  celui qu'il écrivait sur cet ordinateur sans journal central. Elles sont lues avec le dossier de la
  configuration de HMAD, pas avec un autre dossier choisi (`-Path`, **Parcourir...**).

`Get-PSGPOAuditLog` les donne aussi, avec le `Module` de chacune, et le fichier CSV a une colonne
`Module`. Un dossier d'OADUC injoignable est signalé, les modifications de HMAD affichées quand même.

![Les modifications d'OADUC avec celles de HMAD](../assets/screenshots/164-audit-log-oaduc.fr.png)

```powershell
Get-PSGPOAuditLog | Where-Object Module -EQ 'OADUC'
```

## Où est le journal

Le dossier est `Audit.Path` de la [configuration du domaine](configuration.md) : la fenêtre lit le
domaine une fois affichée (`-Server`, sinon le domaine de l'ordinateur). Sans domaine, ou quand la
configuration ne donne pas de dossier, c'est le dossier `Audit` des sauvegardes du compte, que seule
sa console écrit. **Parcourir...** et **Actualiser** lisent un autre dossier, ou relisent le même.

Le journal est **activé par défaut** : `Audit.Enabled = $false` dans la configuration du domaine
l'arrête, les modifications étant toujours faites. Voir [le journal d'audit](backup-history.md#journal-daudit)
pour ce que contient chaque ligne.

```powershell
# Les mêmes modifications dans un script
Get-PSGPOAuditLog -After (Get-Date).AddDays(-7) -Action SaveGpoFile, ApproveGpo |
    Export-Csv .\audit.csv -NoTypeInformation
```

## Le journal central, un dossier par tier

Un journal partagé par les consoles est sur **un partage d'un serveur de fichiers**, `Audit.Path`
de la configuration du domaine. Pas SYSVOL : il est copié sur chaque contrôleur de domaine (DFSR),
le journal grossirait sur chacun d'eux, et deux contrôleurs qui complètent le même fichier
perdraient des lignes ; Samba ne copie pas du tout SYSVOL.

Le partage a un dossier par tier, et les droits des rôles :

| Dossier | Y écrit (son propre fichier) | Le lit |
|---|---|---|
| `Tier0` | les approbateurs du workflow (`Workflow.Approvers`), Admins du domaine | le Tier 0, les lecteurs |
| `Tier1` | les groupes de `Audit.Tiers.Tier1` | le Tier 1, le Tier 0, les lecteurs, les lecteurs du Tier 1 |
| `Tier2` | les groupes de `Audit.Tiers.Tier2` | le Tier 2, le Tier 0, les lecteurs, les lecteurs du Tier 2 |
| `Unassigned` | un utilisateur du domaine sans tier (Domain Users, pas les ordinateurs) | le Tier 0, les lecteurs |
| `Archive` | la rétention (`Audit.Purgers`) | le Tier 0, les lecteurs |
| le partage lui-même | personne | listé par les groupes des tiers, les lecteurs et les lecteurs d'un tier ; tout autre compte ne fait que le traverser, vers `Unassigned` |

- Chaque compte ajoute ses modifications à **son propre fichier** :
  `<tier>\<domaine>-<aaaa-MM>-<compte>-<ordinateur>.jsonl`. Deux consoles n'écrivent jamais le même
  fichier. Son propriétaire **ne fait qu'y ajouter** : il ne l'écrase pas, ne le supprime pas et ne
  change pas ses droits ; personne d'autre que les administrateurs ne le fait.
- **Le Tier 0 lit tous les tiers**, un compte du Tier 1 ou du Tier 2 les modifications de son tier
  seulement, les lecteurs (`Audit.Readers`, les auditeurs) tout, sans écrire. La fenêtre montre ce
  que le compte peut lire, et le tier de chaque modification.
- **Les lecteurs d'un tier** (`Audit.TierReaders.Tier1`, `Audit.TierReaders.Tier2`) lisent le
  dossier de leur tier seulement, sans écrire, jamais celui du Tier 0 : un auditeur d'un tier, ou le
  compte d'un service qui envoie les modifications hors du Tier 0 (vers un outil de messagerie), et
  qui ne doit pas lire ce que fait le Tier 0.
- Le tier d'un compte est lu dans ses groupes à la lecture du domaine : un administrateur du domaine
  ou un approbateur est Tier 0, puis les groupes de `Audit.Tiers`.

### 1. Le partage

=== "Windows"

    Sur un serveur de fichiers Windows, en administrateur :

    [Télécharger windows/New-PSGPOShare.ps1](../assets/scripts/windows/New-PSGPOShare.ps1){ download }

    ```powershell
    .\New-PSGPOShare.ps1 -Name gpo-audit                     # \\<serveur>\gpo-audit, D:\Shares\gpo-audit
    .\New-PSGPOShare.ps1 -Name gpo-audit -Path E:\Shares\GPO-Audit -WhatIf
    ```

    ??? example "windows/New-PSGPOShare.ps1"

        ```powershell
        --8<-- "docs/assets/scripts/windows/New-PSGPOShare.ps1"
        ```

=== "Linux"

    Sur un serveur Samba (un serveur membre, ou le contrôleur de domaine d'un lab), en root :

    [Télécharger linux/New-PSGPOShare.sh](../assets/scripts/linux/New-PSGPOShare.sh){ download }

    ```bash
    sudo ./New-PSGPOShare.sh                             # //<serveur>/gpo-audit, /srv/gpo-audit
    sudo ./New-PSGPOShare.sh gpo-audit /srv/gpo-audit
    ```

    ??? example "linux/New-PSGPOShare.sh"

        ```bash
        --8<-- "docs/assets/scripts/linux/New-PSGPOShare.sh"
        ```

### 2. Les rôles, dans la configuration du domaine

Dans **Paramètres** de la console (un administrateur du domaine), ou `Configuration.psd1` :

```powershell
Audit = @{
    Path = '\\fichiers.contoso.com\gpo-audit'
    Tiers = @{ Tier1 = 'GPO-Tier1-Admins'; Tier2 = 'GPO-Tier2-Admins' }
    Readers = 'GPO-Auditeurs'
    TierReaders = @{ Tier1 = 'GPO-Tier1-Lecteurs'; Tier2 = 'GPO-Tier2-Lecteurs' }
}
```

### 3. Les dossiers et leurs droits

`Initialize-PSGPOAuditShare` crée les dossiers des tiers et ajoute leurs droits, à partir des
rôles, à ceux déjà en place (une même entrée n'est pas doublée). À relancer chaque fois que les
groupes des tiers changent : les fichiers sont gardés, les nouveaux groupes ajoutés ; les droits
d'un groupe retiré de la configuration restent, à retirer à la main. Le partage peut aussi être celui du
journal d'audit d'[OADUC](#les-modifications-doaduc) : ses fichiers et ses droits restent.

```powershell
Initialize-PSGPOAuditShare -WhatIf
Initialize-PSGPOAuditShare                                   # Audit.Path de la configuration
Initialize-PSGPOAuditShare -Path //fichiers.contoso.com/gpo-audit -Server dc.contoso.com    # Linux
```

### 4. Les journaux des consoles, déplacés dedans

Les modifications que les consoles écrivaient avant, dans le dossier `Audit` des sauvegardes de leur
compte :

```powershell
Import-PSGPOAuditLog -Path "$HOME/PSGPOTools Backups/Audit" -WhatIf
Import-PSGPOAuditLog -Path "$HOME/PSGPOTools Backups/Audit" -Remove
```

Chaque modification va dans le fichier de son compte, de son ordinateur et de son mois, dans le
dossier du tier de son compte ; une modification déjà présente n'est pas écrite deux fois, et
`-Remove` supprime les fichiers lus. Seuls les fichiers écrits par HMAD sont pris : un fichier d'OADUC
reste où il est, un avertissement le nomme.

## Un journal fiable { #un-journal-fiable }

Le journal est une preuve : un technicien ne doit ni changer ce qu'il a fait, ni écrire au nom d'un
autre.

- **Ajout seul** : le propriétaire d'un fichier a `FILE_APPEND_DATA`, pas `FILE_WRITE_DATA`
  (`0x12019d`). Windows ajoute à la fin du fichier quoi que demande l'écrivain ; Samba refuse de
  l'ouvrir pour écrire (`smbclient put`, `del` : *accès refusé*), mais laisse un handle ouvert en
  ajout écrire n'importe où. Sous Linux, la console ajoute avec les bindings Python de Samba, plus
  avec `smbclient get` et `put` (le propriétaire ne peut pas écrire le fichier, et chaque ligne
  copiait tout le fichier).
- **Des lignes chaînées** : chaque ligne commence par `Seq` (1, 2...) et `PrevHash`, le SHA-256 de
  la ligne précédente de son fichier. Une ligne modifiée ou retirée au milieu rompt la chaîne : la
  ligne suivante est *Altérée*.
- **Vérifié à la lecture** : la colonne **Vérification** dit *Vérifiée* quand la ligne suit la
  précédente, que son tier est le dossier de son fichier (*Tier différent* sinon : une ligne du
  Tier 0 écrite dans le dossier du Tier 1), et que son fichier appartient à son compte
  (`AccountSid`, *Propriétaire différent* sinon), ou au compte qui l'a importée (`ImportedBy`). Les
  lignes écrites avant 0.1.15 sont *Non chaînées*.
- **Rien de perdu** : la modification part d'abord au [journal du système](#le-journal-du-systeme-pour-un-siem),
  puis au partage. Un partage injoignable garde la modification dans `audit-waiting.jsonl`, dans le
  dossier du [journal technique](#le-journal-technique), écrite avec la modification suivante (un
  avertissement dit combien attendent).
- **Un fichier de son nom créé par quelqu'un d'autre** (un technicien du même tier peut créer un
  fichier dans son dossier) : la modification part dans un fichier d'un nouveau nom à côté, et un
  avertissement le dit.
- `Initialize-PSGPOAuditShare` passe aussi en ajout seul les fichiers déjà sur le partage (Samba ne
  transmet pas les droits d'un dossier à ses fichiers ; Windows si).

La chaîne montre une ligne modifiée, pas un fichier entier réécrit avec une nouvelle chaîne : la
limite de Samba ci-dessus demande un outil délibéré. Le journal du système, envoyé à un SIEM, garde
une copie de chaque modification hors de portée des techniciens. Le
[durcissement](../technical/hardening.md#audit-log) dit ce qui a été testé.

## Rétention et archives

Le journal central garde `Audit.RetentionMonths` mois (13 par défaut ; `0` garde tout) : ce mois-ci
et ceux d'avant. `Invoke-PSGPOAuditRetention` met les fichiers d'un mois plus ancien,
de tous les tiers, dans `Archive\audit-<aaaa-MM>.zip` (avec leur dossier), vérifie que l'archive les
contient, puis les supprime ; un mois déjà archivé reçoit les fichiers écrits depuis. Le dossier `Archive` a
les droits du partage : le Tier 0 et les lecteurs le lisent. La rétention est écrite dans le
journal lui-même (`PurgeAuditLog`).

Les fichiers d'[OADUC](#les-modifications-doaduc) ont la même rétention, dans des archives à part,
`Archive\audit-oaduc-<aaaa-MM>.zip` (celles qu'OADUC a faites reçoivent les fichiers écrits depuis) : sur
le partage de HMAD, et dans le dossier d'OADUC quand il a le sien, où le compte de la rétention a besoin des
mêmes droits (un purgeur du journal d'OADUC). Un dossier d'OADUC qui ne peut pas être archivé est une
erreur, le journal de HMAD archivé quand même.

Seuls les administrateurs du domaine et les purgeurs suppriment des fichiers du partage.
Planifiez-la avec un purgeur, pas avec un administrateur : mettez un compte dédié dans un groupe de
`Audit.Purgers`, puis relancez `Initialize-PSGPOAuditShare`. Les purgeurs lisent tous les tiers,
suppriment les fichiers des anciens mois et écrivent les archives, sans aucun autre droit dans le
domaine.

=== "Windows (un gMSA)"

    Un compte de service géré de groupe : Windows garde son mot de passe, la tâche n'en stocke aucun.

    ```powershell
    # Une fois, en administrateur du domaine (la clé racine KDS existe déjà quand des gMSA sont utilisés)
    New-ADServiceAccount -Name hmad-purge -DNSHostName hmad-purge.contoso.com -PrincipalsAllowedToRetrieveManagedPassword 'ADMIN-SERVER$'
    Add-ADGroupMember -Identity 'GPO-Audit-Purgers' -Members 'hmad-purge$'   # Audit.Purgers = 'GPO-Audit-Purgers'
    Install-ADServiceAccount hmad-purge                                       # sur ADMIN-SERVER

    Invoke-PSGPOAuditRetention -WhatIf
    # Chaque mois, en tant que gMSA : -LogonType Password sans mot de passe, Windows le récupère
    $action = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument '-NoProfile -Command "Import-Module HMAD; Invoke-PSGPOAuditRetention"'
    $principal = New-ScheduledTaskPrincipal -UserId 'CONTOSO\hmad-purge$' -LogonType Password
    Register-ScheduledTask -TaskName 'HMAD audit retention' -Action $action -Principal $principal -Trigger (New-ScheduledTaskTrigger -Weekly -WeeksInterval 4 -DaysOfWeek Sunday -At 3am)
    ```

=== "Linux (un keytab)"

    Un compte dédié du domaine, dans un groupe de `Audit.Purgers` ; son keytab lisible par le seul
    compte qui lance la rétention.

    ```bash
    # Une fois, sur un contrôleur de domaine Samba, en root
    samba-tool user add hmad-purge --random-password
    samba-tool group addmembers GPO-Audit-Purgers hmad-purge
    samba-tool domain exportkeytab /root/hmad-purge.keytab --principal=hmad-purge
    # Copié sur l'ordinateur de la rétention, pour le seul compte hmad
    sudo install -o hmad -g hmad -m 600 hmad-purge.keytab /etc/hmad/hmad-purge.keytab

    # Chaque mois
    echo '0 3 1 * * hmad kinit -k -t /etc/hmad/hmad-purge.keytab hmad-purge && pwsh -NoProfile -Command "Import-Module HMAD; Invoke-PSGPOAuditRetention -Server dc.contoso.com"' | sudo tee /etc/cron.d/hmad-audit-retention
    ```

## Le journal du système, pour un SIEM

Les modifications faites avec d'autres outils : [l'audit sur les contrôleurs de
domaine](../technical/dc-audit.md).

Avec `Log.SystemLog` (activé par défaut), chaque modification du journal d'audit et chaque erreur
du journal technique partent aussi dans le journal du système, où un SIEM les collecte :

| | Windows | Linux |
|---|---|---|
| Où | le journal d'événements **Application**, source **HMAD** | syslog / journald, étiquette **hmad** (`logger`) |
| Une modification | Information, l'ID d'événement de son action | `user.notice`, `[<ID d'événement>]` |
| Un avertissement, une erreur | Warning 2000, Error 3000 | `user.warning`, `user.err` |
| La [posture](../technical/hardening.md#posture) (`Test-PSGPOSecurityPosture -SystemLog`) | 4000 un résumé (Information ; Warning avec un constat *High*), Warning 4001 chaque constat *High* | `[4000]`, `[4001]` |
| Une fois par ordinateur | `Register-PSGPOEventSource`, en administrateur | rien |

![Les événements de HMAD dans l'Observateur d'événements](../assets/screenshots/67-event-viewer.png)

Le message dit quoi, par qui, d'où et sur quoi, puis l'entrée du journal d'audit en JSON :

```text
HMAD audit: ApproveGpo by HARDENBOX\Administrator from dc on hardenbox.labo: T1 - Servers - Proxy - CN={AFE8...}
{"Format":"PSGPOTools.Audit/1","Time":"2026-10-24T15:44:02Z","Domain":"hardenbox.labo",...}
```

| ID | Action | ID | Action |
|---|---|---|---|
| 1001 | NewGpo | 1151 | AddPermission |
| 1002 | RenameGpo | 1152 | RemovePermission |
| 1003 | SetGpoStatus | 1153 | SetOwner |
| 1004 | RemoveGpo | 1154 | SetInheritance |
| 1005 | RemoveDeletedGpoBackup | 1161 | AddDnsRecord |
| 1006 | RestoreGpo | 1162 | SetDnsRecord |
| 1007 | ImportGpo | 1163 | RemoveDnsRecord |
| 1008 | SaveGpoFile | 1164 | NewDnsZone |
| 1009 | ImportPolicyRuleSet | 1165 | SetDnsZone |
| 1010 | PendingGpo | 1166 | RemoveDnsZone |
| 1011 | ApproveGpo | 1167 | MoveDnsZone |
| 1012 | SetGpoComment | 1168 | ConvertDnsZone |
| 1013 | SaveStarterGpo | 1169 | RepairDnsPartition |
| 1014 | RemoveStarterGpo | 1171 | NewDhcpScope |
| 1020 | NewLink | 1172 | SetDhcpScope |
| 1021 | SetLink | 1173 | RemoveDhcpScope |
| 1022 | RemoveLink | 1174 | AddDhcpReservation |
| 1023 | SetBlockInheritance | 1175 | SetDhcpReservation |
| 1030 | SetGpoPermission | 1176 | RemoveDhcpReservation |
| 1031 | SetGpoSecurityFiltering | 1177 | RemoveDhcpLease |
| 1032 | NewFilteringGroups | 1178 | SetDhcpOption |
| 1040 | SetWmiFilter | 1179 | RemoveDhcpOption |
| 1041 | NewWmiFilter | 1180 | AuthorizeDhcpServer |
| 1042 | EditWmiFilter | 1181 | UnauthorizeDhcpServer |
| 1043 | RemoveWmiFilter | 1182 | AddDhcpOptionDefinition |
| 1044 | SetWmiFilterPermission | 1183 | SetDhcpOptionDefinition |
| 1050 | NewPasswordPolicy | 1184 | RemoveDhcpOptionDefinition |
| 1051 | SetPasswordPolicy | 1185 | AddDhcpClass |
| 1052 | RemovePasswordPolicy | 1186 | SetDhcpClass |
| 1060 | SaveConfiguration | 1187 | RemoveDhcpClass |
| 1061 | InstallAdmx | 1188 | NewDhcpPolicy |
| 1062 | InitializeAuditShare | 1189 | SetDhcpPolicy |
| 1063 | InitializeBackupShare | 1190 | RemoveDhcpPolicy |
| 1064 | PurgeAuditLog | 1201 | NewReplicationSite |
| 1065 | SaveForms | 1202 | SetReplicationSite |
| 1101 | EnableAccount | 1203 | RemoveReplicationSite |
| 1102 | DisableAccount | 1204 | NewReplicationSubnet |
| 1103 | UnlockAccount | 1205 | SetReplicationSubnet |
| 1104 | ResetPassword | 1206 | RemoveReplicationSubnet |
| 1105 | ChangePassword | 1207 | NewReplicationSiteLink |
| 1111 | NewUser | 1208 | SetReplicationSiteLink |
| 1112 | NewGroup | 1209 | RemoveReplicationSiteLink |
| 1113 | NewComputer | 1210 | NewReplicationSiteLinkBridge |
| 1114 | NewContact | 1211 | SetReplicationSiteLinkBridge |
| 1115 | NewOrganizationalUnit | 1212 | RemoveReplicationSiteLinkBridge |
| 1121 | RenameObject | 1213 | MoveReplicationServer |
| 1122 | MoveObject | 1214 | SetReplicationServer |
| 1123 | RemoveObject | 1215 | NewReplicationConnection |
| 1124 | SetDeletionProtection | 1216 | SetReplicationConnection |
| 1125 | SetAttributes | 1217 | RemoveReplicationConnection |
| 1131 | AddGroupMember | 1218 | SetReplicationTransport |
| 1132 | RemoveGroupMember | 1219 | SyncReplication |
| 1141 | ReadLapsPassword | 1221 | NewDirectoryObject |
| 1142 | SetLapsPasswordExpiration | | |
| 2000, 3000 | un avertissement, une erreur | | |
| 4000 | la posture : un résumé | 4001 | la posture : un constat *High* |

```powershell
Register-PSGPOEventSource                                                # Windows, une fois, en administrateur
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'HMAD' } -MaxEvents 20
```

```bash
journalctl -t hmad --since today                                         # Linux
```

Jusqu'à la 0.5.2, le module s'appelait HGPM : ses événements avaient la source `HGPM` et le tag
`hgpm`. Un ordinateur Windows où seule la source `HGPM` est enregistrée continue d'écrire avec elle,
pour que rien ne soit perdu, jusqu'à ce que `Register-PSGPOEventSource` y enregistre `HMAD` ; une
règle de SIEM qui filtre sur la source ou le tag prend les deux d'ici là.

## Le journal technique

Ce qui se passe mal là où tourne une console, pour en trouver la cause après coup : les erreurs de
LDAP, de SYSVOL, des fenêtres, et les commandes du système (`samba-tool`, `smbclient`, `python3`,
`secedit`, `auditpol`) qui échouent, avec la commande, son code de sortie et ce qu'elle a écrit.
C'est le journal de l'ordinateur et de son utilisateur, pas du domaine :

| | |
|---|---|
| Où | `%LOCALAPPDATA%\PSGPOTools\Logs` (Windows), `~/.local/share/PSGPOTools/Logs` (Linux) |
| Fichiers | `hmad-<aaaa-MM-jj>.log`, une entrée par ligne, ses détails en retrait dessous |
| Quoi | `Log.Level` : `Error`, `Warning` (par défaut), `Information` (les commandes qui échouent), `Verbose` (chaque commande) |
| Combien de temps | `Log.RetentionDays` jours (30), supprimés quand la console y écrit la première fois |

```text
2026-10-26T09:14:03.512Z ERROR       LDAP         LDAP connection to dc.hardenbox.labo:389 failed: ...
    Exception: System.DirectoryServices.Protocols.LdapException: The LDAP server is unavailable.
2026-10-26T09:15:40.077Z INFORMATION smbclient    Exit code 1.
    Command: smbclient //dc.hardenbox.labo/gpo-audit --use-kerberos=required -c 'ls'
    Error: NT_STATUS_ACCESS_DENIED listing \*
```

Pour trouver un problème : `Log.Level = 'Verbose'` dans **Paramètres**, refaire le problème, puis
le fichier du jour.
