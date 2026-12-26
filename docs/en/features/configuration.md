# Configuration of the domain

The configuration of HGPM is **the one of the domain**, the same for every console of the
domain:

```text
\\<domain controller>\SYSVOL\<domain>\PSGPOTools\Configuration.psd1
```

- Only the **administrators of the domain** can write it: SYSVOL lets Authenticated Users read
  it and the administrators write it, so a technician cannot give itself another configuration.
- There is **no configuration of the user**, and no local file says where it is: the console reads
  it from the domain controller it reads the domain from.
- **It is created at the first start of the console by an administrator of the domain**, empty:
  every setting has its default. It then holds only the settings it changes; the others keep the
  default of the module (`Resources/Configuration.psd1`, every setting commented).
- The console knows an administrator of the domain by its groups (tokenGroups): Domain Admins or
  Enterprise Admins, found by their SID whatever their name in the language of the domain
  controller, or Administrators.
- It is read as data (`Import-PowerShellDataFile`), never run. A file that cannot be read or holds
  a wrong value is reported, and the defaults apply.

```powershell
@{
    NewGpo = @{
        Status = 'ComputerOnly'
        SecurityFilteringGroups = @{ Create = $true; Container = 'OU=GPO,OU=Groups' }
    }
    Workflow = @{ Enabled = $true; Creators = 'GPO-Tier1-Admins, GPO-Tier2-Admins' }
}
```

Every setting is described in [the configuration reference](../reference/configuration.md).

## The Settings window

**Settings** in the toolbar lists every setting with its value, its default and where the value
comes from. Choose a setting, give its value, **Set the value**, or **Remove** it to use its
default; **Save** writes the file. A value is checked with the others before it is kept.

The search box above the list finds a setting as you type: `backup` keeps `Backup.Path` and the
settings whose description speaks of the backups, `tier 1 read` the settings that hold each word
in their name, their value or their description (in the language of the interface, and in
English). The first setting whose name holds the words is chosen, else the first of the list;
**Enter** goes to its value, **Escape** clears the search, **Ctrl+F** comes back to it.

**Settings** is for the administrators of the domain: it is greyed for any other account (its tool
tip says why), without a domain, and for a directory that cannot be written.

![The Settings window](../assets/screenshots/09-configuration-window.png)

## The Configuration tool { #configuration-window }

**Configuration** in the [window of HGPM](start-hgpm.md), or `Show-ConfigurationAvalonia`, shows the
same settings without the console of the GPOs:

```powershell
Show-ConfigurationAvalonia -Server dc.hardenbox.labo
```

- **Add groups...** chooses groups of the domain for a setting that holds names of groups (the
  approvers and the creators of the workflow, the tiers of the audit log, `View.HideUnmanagedFor`),
  added to the names already there.
- An account that is not an administrator of the domain sees the settings and saves nothing.
- The roles (`Delegation.Roles`, defined by [Delegation and Roles](delegation-and-roles.md)), the
  servers of [DHCP](dhcp.md) (`Dhcp.Servers`) and the settings of the add-ons are not listed, and are
  kept as they are.

The consoles open take the configuration saved when they read the domain again (**Refresh**).

![The configuration of the domain](../assets/screenshots/134-configuration.png)

## When it is read

With the domain (`Get-PSGPODirectory`), when the window or the Settings window opens, and by each
command given a directory. `Get-PSGPOConfiguration` shows where it comes from:

```powershell
Get-PSGPOConfiguration -Server dc.hardenbox.labo | Format-List DefaultPath, Domain, DomainPath, DomainFileExists, Problem
```
