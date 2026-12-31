# Add-ons

Un add-on est un module installé à côté de HMAD qui le complète. HMAD n'en a jamais besoin : un
add-on absent, ou qui ne peut pas être chargé, laisse les consoles telles qu'elles sont.

On parle d'add-ons, pas d'extensions : une GPO a déjà des extensions côté client.

## Ce qui fait d'un module un add-on

- Son nom est `HMAD.<nom>` (`HMAD.Contoso`).
- Son manifeste le marque `HMADAddOn` (`PrivateData.PSData.Tags`).
- Il exige HMAD (`RequiredModules`) : la version qui a les points d'accroche qu'il utilise, ou une
  plus récente. La façon dont il l'exige dit comment les deux se mettent à jour (voir
  [Versions](#versions)).
- Quand il est importé, il s'enregistre avec
  [`Register-PSGPOAddOn`](../reference/commands/register-psgpoaddon.md), en donnant le
  **contrat** des points d'extension pour lequel il a été fait, et ses points d'accroche.

```powershell
# HMAD.Contoso.psd1
@{
    RootModule      = 'HMAD.Contoso.psm1'
    ModuleVersion   = '1.0.0'
    RequiredModules = @(@{ ModuleName = 'HMAD'; ModuleVersion = '0.3.2' })
    PrivateData     = @{ PSData = @{ Tags = @('HMADAddOn') } }
}
```

```powershell
# HMAD.Contoso.psm1 : sa version est lue dans son manifeste
Register-PSGPOAddOn -Name 'HMAD.Contoso' -Contract 1 -Edition 'Contoso' -WindowLogo {
    param($Kind)
    Join-Path $PSScriptRoot "$Kind.png"
}
```

## Comment HMAD les charge

HMAD cherche les add-ons installés (`Get-Module -ListAvailable HMAD.*`, la version la plus récente
de chacun de ceux marqués `HMADAddOn`) la première fois que quelque chose en a besoin : une
fenêtre, un rapport, la barre d'état. Il le fait dans chaque processus, puisque chaque console de
`Start-HMAD` tourne dans le sien, et les importe dans la session.

| État | Pourquoi | Ce que font les consoles |
|---|---|---|
| Loaded | il s'est enregistré avec le contrat de ce HMAD | elles appellent ses points d'accroche et montrent sa version |
| Refused | fait pour un autre contrat, ou pour une autre version de HMAD que celle chargée (voir [Versions](#versions)) : jamais importé | elles s'ouvrent sans lui |
| Failed | il ne peut pas être importé (une erreur), ou ne s'est pas enregistré | elles s'ouvrent sans lui |

Un add-on laissé de côté est signalé dans le journal technique et dans **À propos** de la fenêtre,
avec la raison. `PSGPOTOOLS_NO_ADDON=1` n'en charge aucun (les tests le posent).

Le premier contrat, celui de HMAD 0.3.0, qui apporte les add-ons, est le **1**. Il change
quand un point d'accroche change ou disparaît, de sorte qu'un add-on fait pour lui ne marcherait
plus : un add-on fait pour un autre contrat est refusé avec un message qui dit quel paquet
installer, jamais avec une erreur dans une console. Un point d'accroche **ajouté** garde le
contrat : les add-ons faits avant lui marchent comme avant, et celui qui l'utilise exige la
version de HMAD qui l'a.

## Les points d'accroche du contrat 1

Chaque point d'accroche est un scriptblock, appelé dans un try : une erreur, ou rien de renvoyé,
laisse ce que fait HMAD tel quel.

| Point d'accroche | Appelé avec | Renvoie | Où |
|---|---|---|---|
| `WindowLogo` | `Icon` ou `Header` | le chemin d'une image | `Icon` : l'icône de chaque fenêtre (barre de titre, barre des tâches) ; `Header` : l'image de l'en-tête des consoles, affichée en 44 x 44 |
| `ReportHtml` | le HTML d'un rapport | le HTML modifié | les rapports HTML (`Get-PSGPOReport -ReportType Html`, **Enregistrer le rapport...**) |
| `ReportFormat` (HMAD 0.3.2) | son `Save` : le HTML d'un rapport (`ReportHtml` appliqué) et un chemin | le fichier écrit | les types de fichier de **Enregistrer le rapport...**, après HTML et XML ; `Get-PSGPOReport -ReportType Html -Path` avec son extension |
| `BeforeChange` (HMAD 0.3.2) | l'annuaire du domaine | rien ; **une erreur refuse la modification** | avant chaque modification du domaine : GPO, liens, filtres WMI, permissions, paramètres, configuration |
| `AuditEntry` (HMAD 0.3.2) | la ligne du journal d'audit, avant son écriture | rien : il ajoute à `$Entry.Details` | chaque ligne du [journal d'audit](../features/audit-log.md), et du journal du système |
| `ConsoleField` (HMAD 0.3.2) | son `Get` et son `Set` | la valeur, gardée par l'add-on | un champ de l'en-tête de la [fenêtre HMAD](../features/start-hmad.md), pour tous les outils (avant la 0.5.1 : de la barre d'outils de la console GPO) |
| `AuditColumn` (HMAD 0.3.2) | son `Get` : une ligne du journal d'audit | sa valeur pour cette ligne | une colonne de la fenêtre du journal d'audit, et une liste de ses valeurs qui filtre les lignes |
| `ApprovalNote` (HMAD 0.3.2) | l'annuaire et la GPO en attente | des lignes de texte | le formulaire d'approbation d'une GPO en attente, sous ce qu'approuve l'approbateur |
| `BeforeApproval` (HMAD 0.3.2) | l'annuaire et la GPO en attente | rien ; **une erreur refuse l'approbation** | avant l'approbation d'une GPO en attente, par la console et `Approve-PSGPO` |

Un rapport HTML contient trois repères où un add-on ajoute ce qu'il donne, sans lire le reste de
la page : `<!-- hgpm:head -->` avant `</head>`, `<!-- hgpm:body-start -->` après `<body>`,
`<!-- hgpm:body-end -->` avant `</body>`. Un rapport reste un seul fichier : ce qu'ajoute un
add-on est dans la page.

### Formats de rapport

`ReportFormat` donne les formats de fichier dans lesquels un add-on écrit les rapports, en plus de
la page HTML et du document XML de HMAD. Chacun est une table de hachage :

| Clé | Quoi |
|---|---|
| `Name` | son nom (`Text`), dans le journal technique |
| `Extension` | son extension, lettres et chiffres (`txt`) ; ni `html`, ni `htm`, ni `xml`, celles de HMAD |
| `TypeName` | le type de fichier de la boîte d'enregistrement : un texte, ou un texte par langue (`@{ 'en-US' = 'Text file'; 'fr-FR' = 'Fichier texte' }`, l'anglais quand la langue de l'interface n'en a pas) |
| `Save` | `param($Html, $Path)` : écrit le rapport HTML dans `$Path` dans ce format |

```powershell
Register-PSGPOAddOn -Name 'HMAD.Contoso' -Contract 1 -ReportFormat @{
    Name      = 'Text'
    Extension = 'txt'
    TypeName  = @{ 'en-US' = 'Text file'; 'fr-FR' = 'Fichier texte' }
    Save      = { param($Html, $Path) Set-Content -LiteralPath $Path -Value ($Html -replace '<[^>]+>', '') }
}
```

**Enregistrer le rapport...** propose chaque type, et le rapport est écrit selon l'extension du
fichier choisi ; `Get-PSGPOReport -ReportType Html -Path ./gpo.txt` fait de même. Contrairement
aux autres points d'accroche, l'erreur de `Save` est celle de l'enregistrement : la console dit
que le rapport n'est pas enregistré, avec elle, et un `Save` qui n'écrit aucun fichier est aussi
une erreur. Un format qui ne convient pas (une extension de HMAD, pas de `Save`...) arrête
l'enregistrement : l'add-on n'est pas chargé, et le journal technique dit pourquoi.

### Une valeur de la console, avant chaque modification

Un add-on peut demander une valeur dans la fenêtre HMAD (`ConsoleField`), l'écrire dans chaque ligne
du journal d'audit (`AuditEntry`) et refuser une modification sans elle (`BeforeChange`) : un
ticket de changement, par exemple. Le champ est dans l'en-tête de la fenêtre, après le domaine : tous
les outils le montrent, et la valeur saisie vaut pour tous, comme `BeforeChange` est appelé pour les
modifications de tous. Un champ est une table de hachage :

| Clé | Quoi |
|---|---|
| `Name` | son nom, lettres et chiffres |
| `Label`, `ToolTip`, `Placeholder` | ses textes : un texte, ou un texte par langue |
| `Width` | sa largeur, de 80 à 400 pixels (160) ; moins quand la fenêtre a moins de place |
| `Get` | sa valeur, telle que l'add-on la garde |
| `Set` | `param($Value)` : la valeur saisie (Entrée, ou le champ quitté) ; son erreur est dite sous l'en-tête, en rouge, et le champ montre la valeur que l'add-on garde |

```powershell
Register-PSGPOAddOn -Name 'HMAD.Contoso' -Contract 1 -ConsoleField @{
    Name  = 'Ticket'
    Label = @{ 'en-US' = 'Ticket'; 'fr-FR' = 'Ticket' }
    Get   = { $env:CONTOSO_TICKET }
    Set   = { param($Value) $env:CONTOSO_TICKET = $Value }
} -BeforeChange {
    param($Directory)
    if (-not $env:CONTOSO_TICKET) { throw 'Saisissez d''abord le ticket du changement.' }
} -AuditEntry {
    param($Entry)
    $Entry.Details['Ticket'] = $env:CONTOSO_TICKET
}
```

![Le champ d'un add-on dans l'en-tête de la fenêtre HMAD, sur les utilisateurs et ordinateurs](../assets/screenshots/166-window-add-on-field.fr.png)

Deux ou trois champs, ou un long nom de domaine, prennent une deuxième ligne de l'en-tête quand la
fenêtre est étroite. Sans add-on qui donne un champ, l'en-tête reste tel quel.

`BeforeChange` n'est appelé que pour le domaine, pas pour un annuaire en mémoire (un exemple, un
fichier lu). Contrairement aux autres points d'accroche, son erreur est le refus : la modification
n'est pas faite, et son message est celui que le compte lit. Une console fait ses longues
opérations dans un runspace à elle : une valeur que l'add-on garde pour le processus (une variable
d'environnement du processus) est vue des deux. Le déplacement d'une zone DNS et la réplication
chargent à nouveau les add-ons dans ce runspace : HMAD demande d'abord au `BeforeChange` de la
fenêtre, puis donne les valeurs des champs aux add-ons du runspace (`Get`, puis `Set`), pour qu'un
add-on qui les garde dans une variable de son module les y trouve aussi.

### Une colonne du journal d'audit

`AuditColumn` donne des colonnes de la [fenêtre du journal d'audit](../features/audit-log.md),
après la GPO ou l'objet : ce que l'add-on lit dans chaque ligne (ses `Details`), affiché et filtré.
Chaque colonne est une table de hachage :

| Clé | Quoi |
|---|---|
| `Name` | son nom, des lettres et des chiffres |
| `Header` | son titre : un texte, ou un texte par langue |
| `Width` | sa largeur, 60 à 400 pixels (130) |
| `Get` | `param($Entry)` : sa valeur pour une ligne du journal (`Get-PSGPOAuditLog`) |
| `Filter` | `$true` : une liste de ses valeurs, les plus récentes d'abord, filtre les lignes, à côté de la recherche |
| `All` | le premier élément de cette liste : un texte, ou un texte par langue (`<titre> : toutes les valeurs` sinon) |

```powershell
Register-PSGPOAddOn -Name 'HMAD.Contoso' -Contract 1 -AuditColumn @{
    Name   = 'Ticket'
    Header = 'Ticket'
    Filter = $true
    All    = @{ 'en-US' = 'All the tickets'; 'fr-FR' = 'Tous les tickets' }
    Get    = { param($Entry) $Entry.Details.Ticket }
}
```

La recherche de la fenêtre lit aussi les valeurs des colonnes. La fenêtre a trois places pour les
colonnes des add-ons : celles au-delà sont laissées de côté, et le journal technique le dit. Un
`Get` qui échoue laisse sa colonne vide, dit une fois dans le journal technique.

### L'approbation d'une GPO

Avec le [workflow d'approbation](../workflows/approval.md), un add-on peut dire à l'approbateur ce
qu'il sait d'une GPO en attente (`ApprovalNote` : sa demande, son ticket...) et refuser son
approbation (`BeforeApproval`) : les deux sont appelés avec l'annuaire et la GPO.

```powershell
Register-PSGPOAddOn -Name 'HMAD.Contoso' -Contract 1 -ApprovalNote {
    param($Directory, $Gpo)
    "Ticket de cette session : $env:CONTOSO_TICKET"
} -BeforeApproval {
    param($Directory, $Gpo)
    if (-not $env:CONTOSO_TICKET) { throw "Saisissez d'abord le ticket qui autorise la GPO '$($Gpo.DisplayName)'." }
}
```

Les lignes de `ApprovalNote` s'affichent à l'ouverture du formulaire, dans un cadre sous son texte ;
un add-on qui échoue ne dit rien. `BeforeApproval` est appelé avant toute écriture (les groupes de
filtrage de sécurité, les permissions, le propriétaire) : son erreur est le refus, son message
celui que l'approbateur lit dans le formulaire, et la GPO reste en attente.

### Réglages pour le domaine

Un add-on garde ses réglages pour le domaine dans la configuration du domaine, `AddOns.<nom>`
([configuration](../reference/configuration.md#addons)) : toutes les consoles du domaine les
lisent, seul un administrateur du domaine les écrit.
[`Get-PSGPOAddOnConfiguration -Name Contoso`](../reference/commands/get-psgpoaddonconfiguration.md)
en donne une copie (`-Directory` : ceux de son domaine), et
[`Save-PSGPOAddOnConfiguration -Directory $Directory -Name Contoso -Settings @{ ... }`](../reference/commands/save-psgpoaddonconfiguration.md)
les écrit (`$null` les retire), les autres réglages tels que le domaine les a, dans le journal
d'audit comme toute configuration enregistrée. HMAD les garde tels quels : l'add-on vérifie les
siens.

### La langue de l'interface

Un add-on donne ses textes dans la langue de la console :
[`Get-PSGPOInterfaceLanguage`](../reference/commands/get-psgpointerfacelanguage.md) la donne
(`en-US`, `fr-FR`), et `-ListAvailable` les langues qu'a HMAD. Les lignes de `ApprovalNote` et le
message de l'erreur de `BeforeChange` ou `BeforeApproval` s'affichent dans la console tels que
l'add-on les écrit. Hors d'une console, les commandes restent en anglais, comme celles de
PowerShell.

```powershell
$Texts = @{ 'en-US' = 'The GPO is linked nowhere.'; 'fr-FR' = "La GPO n'est liée nulle part." }
$Text = $Texts[(Get-PSGPOInterfaceLanguage)]
if (-not $Text) { $Text = $Texts['en-US'] }
```

Ces trois commandes et `Register-PSGPOAddOn` sont l'API des add-ons, en plus de leurs points
d'accroche et des commandes de HMAD : un add-on qui suit la PowerShell Gallery n'utilise qu'elles,
jamais l'intérieur du module, pour qu'une mise à jour de HMAD le laisse fonctionner.

## Versions

Un add-on n'arrête jamais les mises à jour de HMAD. La façon dont son manifeste exige HMAD dit
comment les deux se mettent à jour :

| Son manifeste exige | L'add-on | Les mises à jour |
|---|---|---|
| une version minimale : `@{ ModuleName = 'HMAD'; ModuleVersion = '0.3.2' }` | suit la PowerShell Gallery, comme HMAD | HMAD propose celles de la Gallery, et sa commande met à jour avec lui les add-ons installés depuis la Gallery : `Update-PSResource -Name HMAD, HMAD.Contoso` |
| une seule version : `@{ ModuleName = 'HMAD'; RequiredVersion = '0.3.2' }` | vient dans un paquet qui apporte ce HMAD, testé avec lui | HMAD se met à jour avec le paquet de l'add-on : les consoles ne proposent jamais la Gallery |

Un add-on publié sur la PowerShell Gallery exige une version **minimale** : la première version de
HMAD qui a les points d'accroche qu'il utilise. Un point d'accroche ajouté garde le contrat : les
versions de HMAD qui suivent laissent l'add-on fonctionner. `MaximumVersion` est respecté aussi,
pour un add-on qui connaît la version de HMAD qu'il ne prend plus.

Un add-on qui vient dans un paquet exige **une seule** version de HMAD. Sa version est celle de HMAD
avec un quatrième nombre à lui : `HMAD.Contoso` `0.3.2.1` est fait pour HMAD `0.3.2`, et une
nouvelle version de HMAD amène un nouveau paquet de l'add-on.

Un add-on qui ne prend pas le HMAD chargé est refusé **avant** d'être importé, avec la raison dans
le journal technique et dans **À propos** de la fenêtre :

- une seule version, autre que celle chargée : installez le paquet de l'add-on fait pour elle ;
- une version minimale plus récente que celle chargée : mettez HMAD à jour ;
- une version maximale plus ancienne que celle chargée : mettez l'add-on à jour.

Importé, un tel add-on ferait charger par PowerShell le HMAD qu'il exige à côté de celui de la
session, puisque `Update-PSResource` garde les versions d'avant à côté de la nouvelle : deux HMAD
dans une même session.

Avec des add-ons chargés, les consoles montrent leurs versions à côté de celle de HMAD
(`HMAD 0.3.2 + Contoso 1.0.0`). [`Test-PSGPOUpdate`](../reference/commands/test-psgpoupdate.md)
donne les add-ons qui suivent la Gallery dans `AddOns`, chacun avec sa version installée et la
dernière, et l'add-on dont le paquet apporte HMAD dans `Package`.
