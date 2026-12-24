# Éditeur de l'annuaire

![La tuile Éditeur de l'annuaire](../assets/screenshots/155-tile-directory-editor.fr.png){ align=right width="170" }

`Show-DirectoryEditorAvalonia` (ou la tuile **Éditeur de l'annuaire** de `Start-HGPM`) ouvre
l'équivalent d'**ADSI Edit** (adsiedit.msc) : chaque entrée de la forêt et ses attributs, dans chaque
contexte de nommage, lus et écrits en LDAP, pour les forêts Windows et Samba AD de la même façon,
depuis Windows ou Linux.

```powershell
Show-DirectoryEditorAvalonia                                          # la forêt de l'ordinateur
Show-DirectoryEditorAvalonia -Server dc.hardenbox.labo -Path 'CN=Sites,CN=Configuration,DC=hardenbox,DC=labo'
```

## L'arborescence et la liste

Les racines de l'arborescence sont les contextes de nommage que le contrôleur de domaine donne dans
son rootDSE : **Contexte de nommage par défaut** (le domaine), **Configuration**, **Schéma**, puis les
partitions d'application par leur nom (`DC=DomainDnsZones`, `DC=ForestDnsZones`). Les enfants d'une
entrée sont lus quand elle est ouverte, un niveau à la fois, par leur RDN comme ADSI Edit les nomme
(`CN=Users`, `OU=Paris`). La liste montre les enfants de l'entrée sélectionnée : **Nom** (son RDN),
**Classe** (la dernière valeur de son `objectClass`) et **Nom unique**. Un double-clic ouvre un
conteneur, les propriétés des autres ; **Actualiser** (F5) relit la forêt, l'entrée affichée gardée.

![L'éditeur de l'annuaire](../assets/screenshots/147-directory-editor.fr.png)

**Propriétés** donne les **Attributs** de l'entrée, comme l'Éditeur d'attributs : chaque attribut qui
a une valeur, les octets en texte (un GUID, un SID, sinon de l'hexadécimal), et sa **Sécurité**,
comme les propriétés d'un objet.

![Les attributs d'une entrée](../assets/screenshots/148-directory-editor-properties.fr.png)

## Modifications

L'éditeur s'ouvre **en lecture seule** : **Autoriser les modifications**, dans son en-tête, le
déverrouille, pour la session seulement. Les menus donnent alors, là où ils sont ouverts :

- **Nouvel objet...** : la classe de la nouvelle entrée, parmi celles que le compte peut créer sous
  l'entrée (`allowedChildClassesEffective`), la valeur de son RDN, et les attributs que sa classe doit
  avoir, lus dans le schéma (`mustContain` et `systemMustContain` de la classe et de celles dont elle
  dérive) ; l'annuaire pose les autres ;
- **Renommer** : la valeur de son RDN, l'attribut gardé ;
- **Déplacer...** : le nom unique de l'entrée sous laquelle la déplacer, dans son contexte de nommage ;
- **Supprimer**, confirmé : une entrée qui en contient d'autres est supprimée avec elles (le contrôle
  de suppression d'arborescence), la fenêtre dit combien ;
- l'Éditeur d'attributs de ses propriétés modifie ses attributs.

![Nouvel objet](../assets/screenshots/149-directory-editor-new-object.fr.png)

Des garde-fous, avant que le contrôleur de domaine ait son mot à dire :

- le **schéma** n'est jamais écrit : ses entrées sont en lecture seule, leurs propriétés aussi ;
- la tête d'un contexte de nommage n'est ni supprimée, ni renommée, ni déplacée ;
- une entrée dont le système a besoin (`isCriticalSystemObject`) n'est ni supprimée, ni renommée, ni
  déplacée ; une que le système protège (`systemFlags` : *suppression interdite*) n'est pas supprimée,
  et dans la configuration renommée ou déplacée seulement quand ses indicateurs le permettent ; dans
  le domaine, les indicateurs *renommage interdit* et *déplacement interdit* sont suivis.

Chaque modification est d'abord soumise aux modules complémentaires, puis écrite dans le journal
d'audit : une entrée créée (`NewDirectoryObject`, ID d'événement 1221), renommée, déplacée ou supprimée
(`RenameObject`, `MoveObject`, `RemoveObject`, 1121-1123), ses attributs modifiés (`SetAttributes`,
1125).

## Commandes

`Get-PSGPODirectoryEntry` recherche dans n'importe quel contexte de nommage, comme ldapsearch :
`-SearchBase` un nom unique, ou `Default`, `Configuration`, `Schema` ; `-Scope` Base (par défaut),
OneLevel ou Subtree ; `-Filter` un filtre LDAP ; `-Property` les attributs à lire (tous par défaut).
Les valeurs que l'annuaire garde en octets sont des tableaux d'octets.

```powershell
Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
```

Dans un annuaire en mémoire (l'exemple), les entrées de sa configuration, de son schéma (les classes
et attributs qu'HGPM connaît) et de ses partitions d'application, et ses conteneurs et objets comme
les entrées de son domaine ; les objets du domaine sont créés depuis la console des utilisateurs et
ordinateurs.
