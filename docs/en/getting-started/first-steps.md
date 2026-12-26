# First steps

## Open HGPM

```powershell
Import-Module HGPM
Start-HGPM
```

[The window of HGPM](../features/start-hgpm.md) has every tool of the module, in the navigation bar on
its left: the Group Policy (the GPOs, the WMI filters, Policy Analyzer), the users and computers, the
passwords, the delegation, the DNS, the DHCP, the sites, the AD editor, the audit log and the
configuration. All of them work on the domain of the computer, in the language and the theme chosen in
the header.

![The window of HGPM](../assets/screenshots/158-window.png)

Each tool is also a command, which opens the same window on it and takes the parameters `Start-HGPM`
does not have, as below.

## Open the console on your domain

```powershell
Import-Module HGPM
Show-GPOManagerAvalonia
```

Without parameters, the console finds the domain itself: the domain of the computer (Windows,
or `smb.conf` / `krb5.conf` on Linux), or the computer itself when it is a domain controller.
Give the domain controller when it cannot:

```powershell
# Linux: a Kerberos ticket first
kinit administrator@HARDENBOX.LABO
Show-GPOManagerAvalonia -Server dc.hardenbox.labo
```

When the domain cannot be read (no ticket, server unreachable...), the window still opens and
says why. When no domain is found at all, it shows a sample directory under a
**demonstration environment** banner, to discover the console offline.

## The administrative templates

The policy editor needs the ADMX and ADML files. When the domain has no central store and your account
administers it, a window [proposes to create it](installation.md#central-store-proposed), with the files
of Windows and of the products you choose. Otherwise, the first time, a window asks for the
`PolicyDefinitions` folder (the local one on Windows, a copy or the central store of SYSVOL on Linux) and the language of its ADML files, detected from the
names of its language folders; the choice is remembered, and asked for again after a load that
failed. After that, the console opens at once and reads them the first time it needs them (the
editor, the **Settings** and **History** tabs, a report), under a banner: a few seconds once, then
about a second from [the cache](installation.md#admx-cache) of the files read before. A template without an ADML in the language
takes the one of en-US, as the Group Policy editor, and a file that cannot be read is left out:
the banner names it.

![The console reading the administrative templates the first time it needs them](../assets/screenshots/82-admx-loading.png)

You can also load them beforehand:

```powershell
Initialize-PSGPOAdmx -Path \\hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions -UICulture en-US
Show-GPOManagerAvalonia
```

On Linux, the central store is read through the SYSVOL share mounted
(`/mnt/sysvol/hardenbox.labo/Policies/PolicyDefinitions`), which the console finds by itself: see
[the central store on Linux](installation.md#central-store-linux). Whenever the central store of the
domain is there, the console reads it, as GPMC: **Administrative Templates** in the tree is blue
then, and its tooltip gives the folder the ADMX files come from.

## Find your way in the window

![The details of a GPO](../assets/screenshots/02-gpo-details.png)

- **Left**: the domain, its OUs with their GPO links (by link order), **Group Policy Objects**,
  and **Deleted GPOs** (the recycle bin, from the backups).
- **Right**: the details of what is selected, and for a GPO its **Settings** and **History** tabs.
- **Right click**: what you can do there, as GPMC (create and link, link an existing GPO, edit,
  delete a link, delete, restore, approve...). Only what your account may do is offered.
- **Top**: the ADMX browser, the **Settings** window (configuration of the domain), light and dark
  themes.
- **Bottom**: this computer, its domain, and the domain controller with its directory service.

## The console of the password policies

`Show-PSOManagerAvalonia` opens the console of HGPM for the fine-grained password policies
(PSO) of the domain, as the Active Directory Administrative Center: the same `-Server`, `-Credential`,
`-UseSsl` and `-Language`.

```powershell
Show-PSOManagerAvalonia -Server dc.hardenbox.labo
```

![The console of the password policies](../assets/screenshots/29-pso-list.png)

See [password policies](../features/password-policies.md).

## From the command line

Everything the window does is also a command, for scripts and scheduled tasks:

```powershell
$Directory = Get-PSGPODirectory -Server dc.hardenbox.labo
Backup-PSGPO -Directory $Directory -Path /srv/gpo-backups
Get-PSGPODrift -Directory $Directory -Path /srv/gpo-backups | Where-Object State -EQ Drifted
```

See [the commands](../reference/commands.md).
