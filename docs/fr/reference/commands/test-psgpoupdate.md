# Test-PSGPOUpdate

Tells whether a newer version of HMAD, or of its add-ons, is published on the PowerShell Gallery.

_L'aide de la commande, telle que `Get-Help Test-PSGPOUpdate -Full` la donne (en anglais)._

## Syntaxe

```powershell
Test-PSGPOUpdate [[-Repository] <string>] [-Prerelease] [-Quiet] [<CommonParameters>]
```

## Description

Compares the version of HMAD loaded in the session with the latest one of the PowerShell Gallery (Find-PSResource), as semantic versions: a prerelease comes before its release (0.1.4-alpha before 0.1.4), and the prereleases sort by their label (alpha, beta, rc).

The prereleases of the Gallery count when the version loaded is one, or with -Prerelease; a stable version is otherwise only compared with the stable ones. The result gives the command that updates the module, the one of what installed it: Update-PSResource (with -Scope AllUsers when it is there for all the users) or Update-Module (PowerShellGet) from the Gallery; apt for the Debian package with the APT repository of HMAD, the page of the release without it; Install-PSResource otherwise (an archive, a copy of the repository). With -Repository, Update-PSResource when HMAD was installed from it, Install-PSResource otherwise.

The add-ons installed that follow the Gallery (their manifest requires a minimum version of HMAD, ModuleVersion) are compared too, in AddOns, and the command updates those installed from the Gallery with HMAD: Update-PSResource -Name HMAD, HMAD.Contoso. An add-on whose package brings HMAD (its manifest requires one version of HMAD only, RequiredVersion) is named in Package: HMAD is updated with that package, not from the Gallery, so UpdateAvailable is false and no command is given.

Nothing is installed: the command only reads the Gallery.

## Paramètres

### -Prerelease

Takes the prereleases of the Gallery into account, even when the version loaded is stable.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Quiet

Returns $true when a newer version of HMAD or of an add-on is published, $false otherwise, instead of the details.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `SwitchParameter` | Non | Nommé | Aucune | Non |

### -Repository

Repository of PSResourceGet to look in (Get-PSResourceRepository); PSGallery by default.

| Type | Obligatoire | Position | Valeur par défaut | Accepte le pipeline |
|---|---|---|---|---|
| `String` | Non | 1 | `PSGallery` | Non |

## Exemples

### Exemple 1

```powershell
Test-PSGPOUpdate
```

### Exemple 2

```powershell
(Test-PSGPOUpdate).AddOns
```

### Exemple 3

```powershell
if (Test-PSGPOUpdate -Quiet) { Update-PSResource -Name HMAD -Prerelease }
```

## Sorties

- `PSGPOTools.Update`

## Voir aussi

- [Toutes les commandes](../commands.md)
