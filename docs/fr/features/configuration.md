# Configuration du domaine

La configuration de HGPM est **celle du domaine**, la même pour toutes les consoles du
domaine :

```text
\\<contrôleur de domaine>\SYSVOL\<domaine>\PSGPOTools\Configuration.psd1
```

- Seuls les **administrateurs du domaine** peuvent l'écrire : SYSVOL laisse Authenticated Users la
  lire et les administrateurs l'écrire, si bien qu'un technicien ne peut pas se donner une autre
  configuration.
- Il n'y a **pas de configuration par utilisateur**, et aucun fichier local ne dit où elle se
  trouve : la console la lit sur le contrôleur de domaine depuis lequel elle lit le domaine.
- **Elle est créée au premier démarrage de la console par un administrateur du domaine**, vide :
  chaque réglage a sa valeur par défaut. Elle ne contient ensuite que les réglages qu'elle change ;
  les autres gardent la valeur par défaut du module (`Resources/Configuration.psd1`, chaque réglage
  commenté).
- La console reconnaît un administrateur du domaine à ses groupes (tokenGroups) : Admins du
  domaine ou Administrateurs de l'entreprise, trouvés par leur SID quel que soit leur nom dans la
  langue du contrôleur de domaine, ou Administrateurs.
- Elle est lue comme des données (`Import-PowerShellDataFile`), jamais exécutée. Un fichier
  illisible ou qui contient une valeur fausse est signalé, et les valeurs par défaut s'appliquent.

```powershell
@{
    NewGpo = @{
        Status = 'ComputerOnly'
        SecurityFilteringGroups = @{ Create = $true; Container = 'OU=GPO,OU=Groups' }
    }
    Workflow = @{ Enabled = $true; Creators = 'GPO-Tier1-Admins, GPO-Tier2-Admins' }
}
```

Chaque réglage est décrit dans [la référence de la configuration](../reference/configuration.md).

## La fenêtre Settings

**Paramètres** dans la barre d'outils liste chaque réglage avec sa valeur, sa valeur par défaut et
l'origine de la valeur. Choisissez un réglage, donnez sa valeur, **Définir la valeur**, ou
**Retirer** pour revenir à sa valeur par défaut ; **Enregistrer** écrit le fichier. Une valeur est
vérifiée avec les autres avant d'être retenue.

La zone de recherche au-dessus de la liste trouve un réglage au fil de la frappe : `backup` garde
`Backup.Path` et les réglages dont la description parle des backups, `sauvegardes` ceux dont la
description en français en parle, `tier 1 lisent` les réglages qui contiennent chaque mot dans leur
nom, leur valeur ou leur description (dans la langue de l'interface, et en anglais). Le premier
réglage dont le nom contient les mots est choisi, sinon le premier de la liste ; **Entrée** va à sa
valeur, **Échap** efface la recherche, **Ctrl+F** y revient.

**Paramètres** est réservé aux administrateurs du domaine : il est grisé pour tout autre compte (son
info-bulle dit pourquoi), sans domaine, et pour un annuaire qu'on ne peut pas écrire.

![La fenêtre Settings](../assets/screenshots/09-configuration-window.fr.png)

## L'outil Configuration { #fenetre-configuration }

**Configuration** dans la [fenêtre HGPM](start-hgpm.md), ou `Show-ConfigurationAvalonia`, montre les
mêmes paramètres sans la console des GPO :

```powershell
Show-ConfigurationAvalonia -Server dc.hardenbox.labo
```

- **Ajouter des groupes...** choisit des groupes du domaine pour un réglage qui contient des noms de
  groupes (les approbateurs et les créateurs du workflow, les tiers du journal d'audit,
  `View.HideUnmanagedFor`), ajoutés aux noms déjà là.
- Un compte qui n'est pas administrateur du domaine voit les réglages et n'enregistre rien.
- Les rôles (`Delegation.Roles`, définis par [Délégation et rôles](delegation-and-roles.md)), les
  serveurs [DHCP](dhcp.md) (`Dhcp.Servers`) et les réglages des add-ons ne sont pas listés, et sont
  gardés tels quels.

Les consoles ouvertes prennent la configuration enregistrée quand elles relisent le domaine
(**Actualiser**).

![La configuration du domaine](../assets/screenshots/134-configuration.fr.png)

## Quand elle est lue

Avec le domaine (`Get-PSGPODirectory`), à l'ouverture de la fenêtre ou de la fenêtre Settings, et
par chaque commande à laquelle on donne un annuaire. `Get-PSGPOConfiguration` montre d'où elle
vient :

```powershell
Get-PSGPOConfiguration -Server dc.hardenbox.labo | Format-List DefaultPath, Domain, DomainPath, DomainFileExists, Problem
```
