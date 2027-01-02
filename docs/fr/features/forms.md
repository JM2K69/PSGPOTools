# Formulaires du domaine

Les formulaires de HMAD peuvent être adaptés à un domaine, sans toucher à son code : un fichier JSON dit quels
champs a un formulaire, comment ils s'appellent, lesquels sont obligatoires, en lecture seule ou masqués, et lesquels
se choisissent dans une liste. Une liste, une valeur, et le fait qu'un champ soit affiché ou en lecture seule
peuvent être calculés par une commande PowerShell qui connaît le contenu du formulaire.

```text
\\<contrôleur de domaine>\SYSVOL\<domaine>\PSGPOTools\Forms.json
```

Chaque HMAD du domaine le lit. Sans ce fichier, ou pour un formulaire et un champ qu'il ne nomme pas, rien ne
change.

![Le formulaire Nouvel objet - Utilisateur, modifié par Forms.json](../assets/screenshots/170-forms-new-user.fr.png)

## Commencer

```powershell
# 1. Un fichier de départ : le formulaire avec tous ses champs
Export-PSGPOForm -Name NewUser -Path ./Forms.json

# 2. Le modifier, et le vérifier
Test-PSGPOForm -Path ./Forms.json

# 3. L'essayer : seule cette fenêtre l'utilise. Enregistrer le fichier et rouvrir le formulaire pour voir un changement
Start-HMAD -View Users -FormPath ./Forms.json

# 4. Le donner au domaine (un administrateur du domaine)
Import-PSGPOForm -Path ./Forms.json -Directory (Get-PSGPODirectory)
```

`Export-PSGPOForm -Directory` enregistre le fichier qu'a le domaine, `Remove-PSGPOForm` le supprime : les formulaires
sont de nouveau ceux de HMAD. Une console ouverte utilise un nouveau fichier du domaine après **F5**.

## Un exemple

```json
{
  "$schema": "https://raw.githubusercontent.com/JM2K69/HMAD/master/HMAD/Resources/Forms.schema.json",
  "version": 1,
  "forms": {
    "NewUser": {
      "fields": [
        { "field": "givenName", "required": true },
        { "field": "sn", "label": { "en": "Family name", "fr": "Nom de famille" }, "required": true },

        // Une liste de valeurs, qui relance toutes les commandes du formulaire
        { "attribute": "l", "label": "Site", "required": true, "list": [ "Paris", "Lyon" ], "recalculate": true },

        // Une liste qui dépend du site
        { "attribute": "department", "label": { "en": "Department", "fr": "Service" },
          "list": { "command": "if ($Request.l -eq 'Paris') { 'Ventes', 'Finances' } else { 'Atelier' }" } },

        // Calculé, et en lecture seule
        { "attribute": "mail", "label": "E-mail", "readOnly": true,
          "default": { "command": "if ($Request.givenName) { \"$($Request.givenName).$($Request.sn)@hardenbox.labo\".ToLower() }" } },

        // Affiché pour un seul site
        { "attribute": "employeeType", "label": "Contrat", "list": [ "Interne", "Externe" ],
          "visible": { "command": "$Request.l -eq 'Paris'" } },

        { "field": "passwordNeverExpires", "visible": false }
      ]
    },
    "UserProperties": {
      "fields": [
        { "attribute": "employeeID", "label": "Matricule", "page": "Organization", "readOnly": true }
      ]
    }
  }
}
```

Un éditeur qui connaît les schémas JSON (Visual Studio Code) complète les clés et souligne les erreurs, grâce à
l'adresse de `$schema`. Les commentaires et une dernière virgule sont acceptés. `Test-PSGPOForm` vérifie plus : les noms
des formulaires et des champs, leurs valeurs, et le PowerShell. Avec `-Directory (Get-PSGPODirectory)`, il vérifie aussi que
la forêt a les attributs, comme `Import-PSGPOForm`.

## Les formulaires et leurs champs

`Get-PSGPOForm` liste les formulaires, `(Get-PSGPOForm -Name NewUser).Fields` les champs de l'un d'eux. Un champ est
désigné par son nom, avec `field`, ou `attribute` quand c'est un attribut de l'annuaire.

Un **attribut que le formulaire n'a pas y est ajouté**, par son nom LDAP, dans les formulaires qui créent ou modifient un
utilisateur, un groupe, un ordinateur, un contact ou une unité d'organisation (`NewUser`, `UserProperties`...). Le schéma
de la forêt dit ce qu'il est : un texte, plusieurs valeurs (une par ligne), un objet de l'annuaire, oui ou non (`TRUE` ou `FALSE`). Il
est écrit avec l'objet, dans la même modification, et figure dans le journal d'audit. Les attributs ajoutés viennent après
les champs du formulaire, dans l'ordre du fichier ; `page` choisit leur page dans les propriétés d'un objet
(**General** par défaut ; un nouveau nom crée une page). Les noms des pages sont ceux de l'interface en
anglais.

| Clé d'un champ | Valeur | Effet |
|---|---|---|
| `field` ou `attribute` | un nom | quel champ ; l'un des deux |
| `label` | un texte, ou un texte par langue | son nom dans le formulaire et dans les messages |
| `required` | `true`, `false` | OK est refusé tant qu'il est vide ; une étoile suit son nom |
| `visible` | `true`, `false`, ou une commande | s'il est affiché |
| `readOnly` | `true`, `false`, ou une commande | s'il est en lecture seule : sa valeur est affichée sur une couleur |
| `default` | une valeur, ou une commande | sa valeur à l'ouverture du formulaire |
| `list` | des valeurs, ou une commande | une liste déroulante |
| `recalculate` | `true`, `false` | si une modification de ce champ relance les commandes des autres |
| `page` | un nom | la page d'un attribut ajouté aux propriétés |

Une valeur par défaut ne remplace pas ce que vous avez choisi pour ouvrir le formulaire : le nom et les adresses du
bail d'**Ajouter à la réservation**, l'objet GPO Starter de **Nouvel objet GPO à partir de l'objet GPO Starter**, le type
de **Nouvel hôte**, les groupes qu'un GPO à approuver a déjà.

## Les commandes

`list`, `default`, `visible` et `readOnly` acceptent une commande :

```json
{ "attribute": "department", "list": { "command": [
    "Import-Csv '\\\\srv1\\rh$\\services.csv' |",
    "    Where-Object Site -EQ $Request.l |",
    "    ForEach-Object { [pscustomobject]@{ Value = $_.Code; Label = $_.Nom } }"
  ], "timeout": 10 } }
```

- `command` est du PowerShell : un texte, ou un tableau de textes, ses lignes.
- `timeout` est en secondes, de 1 à 300 ; 30 par défaut. Une commande plus longue est arrêtée.
- `dependsOn` nomme d'autres champs qui la relancent, ceux que HMAD ne peut pas voir dans la commande (plus bas).

Ce que la commande renvoie :

| Pour | Renvoie |
|---|---|
| `list` | les valeurs : des textes, ou des objets avec `Value` (ce qui est écrit) et `Label` (ce qui est affiché) ; 5000 au plus |
| `default` | la valeur ; plusieurs pour un attribut à plusieurs valeurs |
| `visible`, `readOnly` | vrai ou faux, comme le lit un `if` : rien, `$false`, `0`, un texte vide et le texte `false` sont faux |

### `$Request` : le contenu du formulaire

| | |
|---|---|
| `$Request.<nom>` | la valeur actuelle d'un champ : `$Request.givenName`, `$Request.l` |
| `$Request.Values` | les mêmes valeurs seules : `$Request.Values.givenName` |
| `$Request.Form`, `$Request.Action` | le nom du formulaire (`NewUser`) ; `New`, `Edit` ou `Action` |
| `$Request.Field` | le champ pour lequel la commande est lancée |
| `$Request.Domain`, `$Request.Server` | le domaine, et le contrôleur de domaine que lit HMAD |
| `$Request.Container` | où va le nouvel objet |
| `$Request.DistinguishedName` | l'objet modifié |
| `$Request.Language` | la langue de l'interface (`fr-FR`) |

Tous les champs du formulaire y sont, ceux que `Forms.json` ne nomme pas et ceux qui sont masqués aussi, sauf les quelques
champs du genre `Other` dans `Get-PSGPOForm` (un planning, les membres d'un groupe des préférences) ; une case à cocher vaut `$true` ou `$false`. **Un mot de passe n'est jamais donné.** Une commande qui commence par `param($Request)` le
reçoit en argument. `$Request` est une copie : la modifier ne change rien dans le formulaire.

Les noms de ce tableau passent avant les champs : un champ nommé `action`, comme dans les préférences d'un GPO, se lit avec
`$Request.Values.action`. `$Request.Action` reste celle du formulaire, et `Test-PSGPOForm` y refuse `$Request.action`.

Les commandes s'exécutent dans le PowerShell de HMAD, à côté de la fenêtre, l'une après l'autre, avec les commandes de HMAD et
des modules de l'ordinateur : `Get-ADUser`, `Get-PSGPOObject`... Donnez-leur `-Server $Request.Server`.
Elles s'exécutent avec le compte de la session PowerShell, pas avec celui de `Start-HMAD -Credential`.

**Écrivez des commandes qui ne font que lire.** HMAD exécute ce qu'elles contiennent sans rien demander, à chaque
ouverture d'un formulaire et après chaque modification : une commande qui supprime un fichier le supprime alors. Un
fichier qu'elles lisent doit avoir un chemin que chaque console peut ouvrir : PowerShell sous Linux n'ouvre pas `\\serveur\partage`.

### Quand elles sont relancées

Par défaut, quand un champ change, HMAD relance les commandes qui le lisent : il trouve `$Request.l` dans leur texte. Une
commande qui utilise `$Request` en entier (`Get-MaListe $Request`, `$Request.PSObject`, `param($Form)`) est relancée à chaque modification, sauf si son
`dependsOn` nomme les champs. La saisie attend une pause d'une demi-seconde.

`recalculate` décide pour un champ :

- `true` : une modification de ce champ relance **toutes** les commandes des autres champs du formulaire ;
- `false` : elle n'en relance aucune.

```json
{ "attribute": "l", "label": "Site", "list": [ "Paris", "Lyon" ], "recalculate": true }
```

Une modification faite par une commande compte comme une modification du champ. Deux commandes qui lisent chacune le champ
de l'autre et ne s'accordent jamais sont arrêtées après quelques tours, et le journal technique le dit.

### Quand l'une échoue

Toute erreur arrête une commande : celles de PowerShell, des modules, et un programme lancé par la commande qui se termine avec un autre code
que 0 (ajoutez `-ErrorAction SilentlyContinue`, ou un `try`, là où une erreur est une réponse). Elle est sous le champ,
avec **Réessayer**, et le reste du formulaire reste utilisable. Ce qui n'est pas connu n'est pas
ouvert : un champ est affiché en lecture seule quand son `visible` échoue, en lecture seule quand son `readOnly` échoue. OK
est refusé pendant qu'une commande s'exécute, quand la liste d'un champ obligatoire ne peut pas être lue, et quand la
valeur d'un champ masqué ou en lecture seule ne peut pas être calculée.

Quand les commandes d'un formulaire ne sont pas exécutées ([autre domaine](#security), `-FormCommand Never`), les champs
qu'elles masqueraient sont affichés, et dans un nouvel objet ceux qu'elles verrouilleraient ou rempliraient peuvent être
saisis. Dans les propriétés d'un objet, un champ dont le `readOnly` est une commande reste en lecture seule.

## Lecture seule

```json
{ "attribute": "company", "default": "Contoso", "readOnly": true },
{ "attribute": "employeeID", "readOnly": { "command": "$Request.Container -like '*OU=Managed,*'" } }
```

La valeur du champ est sur un fond jaune (jaune foncé dans le thème sombre). Elle peut être copiée, pas modifiée, et
elle est écrite avec l'objet. Un champ qui passe en lecture seule oublie ce qui y a été saisi : il reprend son défaut,
ce que sa commande calcule, ce que la fenêtre y met (comme le nom complet, ou le nom d'ouverture de session antérieur à
Windows 2000), ou la valeur de l'objet. Un champ d'un nouvel objet qui n'a rien de tout cela garde ce qui a été saisi.

## Affiché ou masqué

```json
{ "field": "accountDisabled", "visible": false },
{ "attribute": "mobile", "visible": { "command": "$Request.employeeType -ne 'Externe'" } }
```

Un champ masqué l'est avec son libellé. Il reprend la valeur qu'il avait au départ (son défaut, celle de l'objet, ou ce
que sa commande calcule) : personne n'écrit une valeur qu'il ne voit pas. Un champ masqué n'est pas obligatoire.
Un nouvel objet reçoit quand même le défaut d'un champ masqué. La liste d'un champ masqué n'est pas regardée : ce que sa
commande calcule est écrit, dans la liste ou non.

## Les listes

Une liste n'accepte que ses valeurs. La valeur qu'un objet existant a déjà reste, affichée avec les autres, jusqu'à ce qu'une
autre soit choisie. Dans un nouvel objet, une valeur qui n'est plus dans la liste est oubliée quand la liste est
recalculée. Un nombre ou un choix que la fenêtre remplit toujours (une longueur de mot de passe, un coût) prend la première
valeur d'une liste qui n'a pas la sienne. Tant que la liste d'un objet existant ne peut pas être lue, sa valeur, ou celle choisie
avant, reste et l'erreur est affichée. Un attribut à plusieurs valeurs qui a une liste prend une seule valeur ; un objet qui en a déjà
plusieurs garde sa zone de texte. La liste d'un nombre n'accepte que des nombres.

Les listes déroulantes de HMAD gardent leurs propres valeurs : une `list` choisit parmi elles, et peut les nommer. Leurs noms
sont les mêmes dans toutes les langues : `(Get-PSGPOForm -Name PreferenceRegistry).Fields` les montre dans `Values`. Celles du
domaine sont désignées par leur nom : un site par `Paris`, un GPO Starter par `Starter GPO: Baseline`.

## Les valeurs calculées

```json
{ "attribute": "displayName", "default": { "command": "\"$($Request.sn) $($Request.givenName)\".Trim()" } },
{ "field": "userPrincipalName", "default": { "command": "if ($Request.sn) { \"$($Request.sn)@contoso.net\".ToLower() }" } }
```

Le champ suit la commande jusqu'à ce que quelqu'un y saisisse ou y choisisse une valeur, et de nouveau une fois vidé. Un champ en
lecture seule la suit toujours. Une valeur qui n'est pas dans la liste du champ le vide, et c'est dit sous lui : la valeur calculée avant
n'est jamais gardée à sa place.
Le nom de connexion d'un utilisateur qui contient un `@` est son nom entier : un autre suffixe que le domaine.

Les formulaires qui modifient un objet n'ont pas de défaut : l'objet a ses valeurs. Ni les quelques champs qu'un nouvel
objet n'a pas encore (le nettoyage d'une zone DNS, l'activation d'une connexion).

## Les champs obligatoires d'un objet existant

Dans les propriétés d'un objet, un champ obligatoire qui était déjà vide n'empêche pas d'en modifier un autre : un ancien
compte sans matricule peut recevoir un nouveau numéro de téléphone. Un champ qui a une valeur ne peut pas être
vidé.

## Sécurité { #security }

- **Les commandes de `Forms.json` s'exécutent avec le compte de l'administrateur qui ouvre le formulaire**, comme le ferait un
  script d'ouverture de session. Qui peut écrire `SYSVOL\<domaine>\PSGPOTools` peut exécuter du code dans la session du
  Tier 0. SYSVOL laisse les administrateurs du domaine y écrire, personne d'autre : gardez-le ainsi.
  `Test-PSGPOSecurityPosture` vérifie ce dossier avec les autres de HMAD.
- HMAD n'exécute que les commandes du domaine de l'ordinateur, ou du compte de la session. Connecté à un autre domaine, il en utilise les formulaires
  sans leurs commandes et le dit ; `Start-HMAD -FormCommand Always` les exécute, pour un domaine de confiance. Le nom du
  contrôleur de domaine où le fichier est lu doit aussi être dans le domaine (`dc1.hardenbox.labo` pour
  `hardenbox.labo`) : un serveur dit lui-même de quel domaine il est. Sous Linux, le compte est celui du ticket Kerberos.
  `-FormCommand Never` n'en exécute aucune.
- `Import-PSGPOForm` figure dans le journal d'audit (`SaveForms`), et refuse un fichier qui n'est pas valide.
- **`Forms.json` aide à remplir les formulaires, ce n'est pas un contrôle de sécurité.** Les commandes (`New-ADUser`,
  `Set-ADUser`...), l'éditeur d'attributs et les autres outils du domaine ne le lisent pas. Les fenêtres
  qu'ouvre l'éditeur AD le lisent : un nouvel objet, son nouveau nom, ses propriétés. Les droits de l'annuaire décident de ce qu'un compte peut écrire.

## Quand le fichier a une erreur

Un formulaire qui n'est pas valide est affiché tel que HMAD le fait et dit pourquoi, les autres sont utilisés. Un fichier
qui n'est pas du JSON, ou pas en UTF-8, n'est pas utilisé du tout. Il est relu une minute plus tard, au formulaire suivant.

Quand SYSVOL ne peut pas être lu (pas de ticket Kerberos, SMB fermé), les formulaires sont ceux de HMAD, et le premier
ouvert le dit. **F5** réessaie, et HMAD le fait de lui-même après dix minutes.

Samba ne réplique pas SYSVOL lui-même : chaque contrôleur de domaine a les formulaires que votre réplication de SYSVOL
lui donne.

## Ce qu'il ne change pas

- Les confirmations, les recherches, les filtres, et les fenêtres de sélection d'objets.
- L'éditeur d'attributs, et les éditeurs d'autorisations et de droits délégués.
- Les paramètres des fichiers ADMX, les paramètres de sécurité, les groupes restreints et les certificats d'un GPO.
- Le créateur de filtres WMI, Policy Analyzer, les commentaires et l'historique des GPO, la configuration.
- Les identifiants demandés pour un serveur DHCP, le stockage d'une zone DNS, les champs des add-ons.
