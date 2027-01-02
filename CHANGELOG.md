# HMAD Release History

HMAD was named HGPM from 0.1.2-alpha to 0.5.2, and PSGPOTools before: the sections below keep the name of their time.

## 1.0.0

### Changed

* The logon name of a new user that has an `@` is taken as its whole user principal name, with another suffix than the domain.

* **HGPM is HMAD, Harden Box for Samba AD - Management Tools**: the module, its folder and its manifest, `Start-HMAD` (`Start-HGPM` is its alias), the windows, the documentation (https://jm2k69.github.io/HMAD/) and the repository (JM2K69/HMAD). The commands keep their names (the PSGPO prefix, those of Microsoft), and the data theirs: the configuration and the workflow in `SYSVOL\<domain>\PSGPOTools`, the folders of the user (`PSGPOTools`), the variables `PSGPOTOOLS_*`, the formats of the audit log and of the backups. A domain in service needs nothing.

* The add-ons are modules named `HMAD.<name>`, tagged `HMADAddOn`, that require `HMAD`: an add-on of HGPM (`HGPM.<name>`) requires HGPM, and is not loaded. The markers of the HTML reports (`<!-- hgpm:head -->`...) are the same.

* The events go to the Windows event log with the source `HMAD`, and to syslog/journald with the tag `hmad`. A computer where only the source of HGPM is registered goes on writing with `HGPM`, so that nothing is lost, until an administrator runs `Register-PSGPOEventSource` there; the messages begin with `HMAD`.

* The archives of a platform (`HMAD-<version>-<rid>.zip`) have the licenses of SkiaSharp and HarfBuzzSharp beside their libraries. A prerelease is a label and one digit at most (`preview9`, then `rc1`): the semantic versions compare it as text, and would put `preview10` before `preview9`.

* The sample domain the tools show when the computer is in no domain is `hardenbox.labo` (NetBIOS `HARDENBOX`), no longer `corp.contoso.com`.

* The column Module of the audit log window says `HMAD` for the changes of HMAD, those written by HGPM too: the files of the audit log keep their format, and `Get-PSGPOAuditLog` and the export to CSV their value `HGPM`.

* The technical log is written in `hmad-<yyyy-MM-dd>.log`: the files `hgpm-<yyyy-MM-dd>.log` of HGPM are deleted after `Log.RetentionDays`, as before.

### Added

* **The forms of HMAD can be those of the domain**: one JSON file, `SYSVOL\<domain>\PSGPOTools\Forms.json`, changes the fields of 79 forms ([Forms of the domain](https://jm2k69.github.io/HMAD/en/features/forms/)). A field gets another label, is required, is chosen in a drop-down list, has a default. An attribute the form does not have is added to it, for a user, a group, a computer, a contact and an organizational unit, in the new object and in its properties.

* A list, a default, and whether a field is shown (`visible`) or read only (`readOnly`, on a colour) can be calculated by a PowerShell command, which has what the form holds in `$Request`. The commands that read a field run again when it changes; `recalculate` has a field run them all, or none. The commands run beside the window, are stopped after their `timeout`, and never get a password.

* `Get-PSGPOForm`, `Test-PSGPOForm`, `Export-PSGPOForm`, `Import-PSGPOForm` and `Remove-PSGPOForm`, and a JSON schema for the editors. `Start-HMAD -FormPath` tries a file before the domain has it. A change of the forms of the domain is in the audit log (`SaveForms`, event 1065).

* The commands of `Forms.json` run with the account of the administrator who opens the form: whoever writes `SYSVOL\<domain>\PSGPOTools` runs code in Tier 0. Only those of the domain of the computer, or of the account of the session, run, read from a domain controller named in it, unless `Start-HMAD -FormCommand Always`; `Never` runs none. `Test-PSGPOSecurityPosture` checks the folder (`FormsFolder`).

* **HMAD installs with `apt` on Debian and Ubuntu**: each release has a Debian package `hmad`, for amd64 and arm64 (the module of the release with its Avalonia runtime, the command `hmad` that opens the window, an entry in the menu of the applications, the manual page `man hmad`), and the documentation has its signed APT repository beside it (https://jm2k69.github.io/HMAD/apt, the suites `stable` and `preview`). Every user of the computer has the module in PowerShell. The CI installs it with `apt` in Debian 12 and 13 and Ubuntu 24.04 and 26.04, and opens its window.

* `Test-PSGPOUpdate`, the import of the module and the status bar give the command of what installed HMAD: `sudo apt update && sudo apt install hmad` for the APT repository, `Update-Module` for a module installed by `Install-Module`, `-Scope AllUsers` for a module of all the users, which `Update-PSResource` does not update without it.

* A domain made by Samba with a domain controller of Windows: Samba leaves out the domain of reference of the permissions of the partitions `DomainDnsZones` and `ForestDnsZones` (`msDS-SDReferenceDomain`), and the domain controller of Windows then refuses the new DNS names there, and its DNS server to move or convert a zone there. `Repair-PSGPODnsPartition` writes it where it is missing, on the domain naming master of the forest, once for the domain (`RepairDnsPartition` in the audit log, event 1169). `Start-HMAD` recommends it in a banner to an account that may write it: **Copy the command**, **Later**, **Do not recommend again**. Tried on Windows Server 2022.

* Without that setting, a zone or a record created over LDAP on a domain controller of Windows gets the default permissions of its class, as Windows would give them, instead of being refused; moving or converting a zone there is refused first, with the command that sets it.

### Fixed

* Import a WMI filter: when another file is typed after one was read, the filter of the first one is no longer the one imported.

* A console opened on a domain read from a file (`-Directory`) on a computer in a domain no longer checks the DNS partitions of the domain of the computer: it wrote a warning in the technical log each time (a parameter `Directory` not found).

* The add-ons get the values typed in their fields of the HMAD window (`ConsoleField`) for every change made in the background: the line of the audit log of the central store installed, for instance, was written without them.

* A window of HMAD that is closed leaves the memory with its pages and their workers: each one kept some MB of it until PowerShell ended. A few MB can stay each time, such as the code Avalonia compiles to show it.

* The partition of Windows 2000 (`CN=MicrosoftDNS,CN=System`) is asked to the DNS server of Windows without a name, from Linux: the names given before were refused.

* A zone taken to a file whose name is on the DNS server of Windows already says so: a zone put back in Active Directory leaves its file there. A zone deleted says that the DNS servers of Windows answer its names a few minutes more.

* A change a domain controller does not make itself (a read-only one, one without the role the change needs) and refers to another one is an error: .NET returns that answer as it returns a success, and HGPM said the change was made, and wrote it to the audit log. Every change HMAD writes over LDAP goes through one function that reads the answer: the GPOs with their links, permissions and WMI filters, the accounts, the groups, the objects and their permissions, the password policies, the DNS, the DHCP servers, the replication. The error names the domain controller referred to.

* A change of a fine-grained password policy refused without an answer of the domain controller says why: its error had no text.

## 0.5.2

### Added

* A DNS zone stored in Active Directory moves between its three partitions (`ForestDnsZones`, `DomainDnsZones`, `CN=MicrosoftDNS,CN=System`), with its records and their permissions: **Change Replication Scope...** in the menu and the properties of a zone, and `Move-PSGPODnsZone` ([where a zone is stored](https://jm2k69.github.io/PSGPOTools/en/features/dns/#where-a-zone-is-stored)). On a domain controller of Windows its DNS server does it (`Set-DnsServerPrimaryZone` from Windows, its RPC from Linux). On one of Samba, whose DNS server cannot, HGPM does it over LDAP: the last changes of the other domain controllers taken, the zone copied, checked, replicated to them, then the old one deleted; undone when one of them does not send its changes or does not get the copy (`-IgnoreReplicationError` goes on). A zone the domain needs to work is moved only once the box is checked, or with `-Force`

* A primary zone goes out of Active Directory to a file of the DNS server, and back: **Change Zone Type...**, and `Convert-PSGPODnsZone`. The zones in files are shown in the tree (`Get-PSGPODnsZone -FileBacked`). A DNS server of Windows only: the one of Samba keeps every primary zone in Active Directory, and HGPM says so. In its file, the zone takes no dynamic updates: the DNS server makes *Secure only* into *Nonsecure and secure* there, which lets anybody change its names, and HGPM turns them off

* Sites and Services forces the replication: **Replicate Now** on a connection, a domain controller, a site or the whole forest, in a window that shows what comes of each one, and `Sync-PSGPOReplication` ([replicate now](https://jm2k69.github.io/PSGPOTools/en/features/sites-and-services/#replicate-now)). For Windows and Samba AD, from Windows (`ntdsapi.dll`) and Linux (`python3-samba`)

* `Sync-ADObject`, of the name and with the parameters of the command of Microsoft: the 78th command of the module ActiveDirectory in HGPM

* The import of a GPO says which accounts of the backup the domain does not have, when there is no migration table or when it does not name them: the console lists them before it imports anything, with the tables beside the backup; `Import-PSGPO` and `Import-GPO` warn. A table that is still a model (`%domain%` in its destinations) is named as such

The zones were moved and converted on a domain controller of Windows Server 2025, from Windows, and moved on Samba; the replication was forced between two domain controllers of Samba. Not tested yet: several domain controllers of Windows, and the DNS server of Windows from Linux

### Fixed

* The properties of a DNS zone made by the DNS server of Windows (its dynamic updates, its aging) are changed again, by the console and `Set-PSGPODnsZone`: "Cannot bind argument to parameter 'Data' because it is null" stopped each change, as Windows writes properties without data in its zones

* A GPO is deleted with all its links. They are read again from the domain (`Remove-PSGPO`, `Remove-GPO`, the console): one added since the domain was read stayed, to a GPO not found, or was not reported. Those of the sites of the forest are deleted too, or named when the account cannot. A GPO this computer cannot delete (another account, no `samba-tool` or RSAT) keeps its links: they were deleted first

* The Settings tab, the HTML report, the history and the editors show the accounts of the domain by name, `CONTOSO\Admins-T1`: the groups of a GPO imported with a migration table were shown by their SID, as if they had not been imported. An account the domain does not have keeps its SID, and Domain Admins of another domain are no longer shown as those of this one. The search finds a GPO by the name of an account of its settings

* The Settings tab shows a long value, such as the groups of a user right, whole and below the name of its setting: it pushed the name out and was cut

* `Import-PSGPO -CreateIfNeeded` creates no GPO when its migration table stops the import

* A window closed while its background work waits for a domain controller closes at once: it waited for the answer

* A comma, a semicolon or a quote in a security setting of several lines (`Interactive logon: Message text for users attempting to log on`) is saved as Windows writes it in `GptTmpl.inf`, `one"," two`. The comma cut the line in two, Windows ignored all that follows a semicolon, and the quotes were lost. The editor, the reports and Policy Analyzer read these lines whole, those of the Group Policy editor of Windows too. A message saved by an earlier version with one of these characters is to be typed again

## 0.5.1

### Changed

* The **fields of the add-ons** (hook `ConsoleField`: a ticket of change, for instance) are in the header of the HGPM window, after the domain, and every tool shows them: the value typed holds for all of them. They were only in the toolbar of **Group Policy Management**, while an add-on may refuse the changes of every tool without that value (`BeforeChange`): a change of the users, of the DNS or of a delegation was refused where nothing let you type it ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/)). The error of an add-on is said below the header, in red, and in the technical log. In a narrow window the fields take a second line, and a wide one gets narrower

* For the tests of an add-on: `-OnShown` of the window and of the console of the GPOs gives `addOnFieldPanel`, `AddOnFields` and `SubmitAddOnField` as before, and now each box by its name (`addOnField<Name>`). In `addOnFieldPanel`, a label and its box are in a grid of their own, no longer directly in the panel; an error is in `addOnFieldErrorTextBlock`, no longer in `directoryResultTextBlock`

## 0.5.0

### Added

* What OADUC left in a domain is found again without copying anything ([Coming from OADUC](https://jm2k69.github.io/PSGPOTools/en/getting-started/from-oaduc/)): the **roles** of the delegation and the **DHCP servers** of its configuration (`SYSVOL\<domain>\OADUC\Configuration.psd1`) are used by the consoles and the commands with those of HGPM, whose role or server wins when both have the same name. The first change of a role or of a server copies them all to the configuration of HGPM, which then reads those of OADUC no more (`Oaduc.Read`): a role deleted does not come back. The configuration of OADUC is never written; one that cannot be read or holds a wrong value is left out, with a warning. `(Get-PSGPOConfiguration).Oaduc` says what was found, `Get-PSGPODelegationRole` where a role comes from (`Source`)

* The **changes OADUC wrote** are in the audit log window and in `Get-PSGPOAuditLog`, those of a share both use and those of the folder OADUC had (`Oaduc.AuditPath`, else the one its configuration names, else its own on the computer), checked and filtered as those of HGPM; the column **Module** of the window, of the command and of the CSV file says which of the two wrote each one

### Changed

* `Invoke-PSGPOAuditRetention` archives the old months of OADUC as well, on the share and in the folder of OADUC, apart (`Archive\audit-oaduc-<yyyy-MM>.zip`), their files deleted once the archive holds them; its output says the `Module` of each archive. It left them to the retention of OADUC, which is not developed any more

### Fixed

* `Import-PSGPOAuditLog -Remove` on a folder where OADUC wrote too deleted the files of OADUC without importing them: only the files of HGPM are read and deleted, the others are named by a warning

* `Invoke-PSGPOAuditRetention` on Linux stopped with an error as soon as a month of a share was to be archived: nothing was archived, nothing deleted

* The column of the tier in the audit log window keeps its width when an add-on adds columns: the number of the tier was cut

## 0.4.1

### Added

* The commands of the **GroupPolicy** module of Microsoft, its 26 commands and its 2 aliases, with their names, their parameters and their objects: `Get-GPO`, `New-GPO`, `Import-GPO`, `Backup-GPO` (in the format of GPMC), `Set-GPLink`, `Set-GPPermission`, `Set-GPRegistryValue`, `Get-GPOReport`... A script written for that module runs with HGPM, on Windows and Linux, against Active Directory and Samba AD ([what differs](https://jm2k69.github.io/PSGPOTools/en/reference/compatibility-grouppolicy/))

* 77 commands of the **ActiveDirectory** module of Microsoft, over LDAP and never ADWS, with the language of its `-Filter`: `Get-ADUser`, `New-ADUser`, `Set-ADGroup`, `Get-ADDomain`, `New-ADFineGrainedPasswordPolicy`, `Get-ADReplicationSite`... ([what differs, and the commands that are not written](https://jm2k69.github.io/PSGPOTools/en/reference/compatibility-activedirectory/)). When the modules of Microsoft are loaded in the same session, `ActiveDirectory\Get-ADUser` and `HGPM\Get-ADUser` say which one to run

* `Start-HGPM` opens **one window for every tool**: Group Policy (the GPOs, the WMI filters, Policy Analyzer), the users and computers, the passwords, the delegation, the DNS, the DHCP, the sites, the editor of the directory, the audit log and the configuration, in a navigation bar. A tool is opened once and keeps what is done in it when another one is shown; the language, the theme and the status bar are those of the window; Ctrl+1 to Ctrl+0 show the tools; a button hides their names and keeps their icons; `-View` chooses the first one, `-Server`, `-Credential` and `-UseSsl` the domain. The command of a tool (`Show-GPOManagerAvalonia`, `Show-UsersAndComputersAvalonia`, `Show-DnsManagerAvalonia`...) opens this same window on it, with its own parameters ([the window](https://jm2k69.github.io/PSGPOTools/en/features/start-hgpm/))

* The central store of the ADMX files from the console: when the domain has none, the Group Policy tool offers to create it and to download the files of Windows, and those of Office, Edge, Chrome, Firefox and Adobe that are chosen, from their publishers (each file checked against its SHA-256). **Later** and **Do not propose it again for this domain** leave the domain as it is; **Central Store (ADMX)...** opens it again

* The console of the GPOs opens without any ADMX file, and says what is missing

### Changed

* `Start-HGPM` no longer opens a launcher that started each console in a process of its own, and a console no longer has a window of its own

### Fixed

* The configuration of a domain keeps what a console does not show and what another one wrote since it was read: the settings of the add-ons and those of a newer version were lost when the module had read another directory since, and a window wrote back every setting it had read when it opened. The windows and the commands write what they change, over what the domain has at that moment

* One role of delegation, or one DHCP server, stays a list once the configuration is saved: the next role could not be created

* `Install-PSGPOAdmx -CentralStore` and `Install-PSGPOProductAdmx -CentralStore` create the store in one go, written aside then renamed once whole: a copy that failed left a part of a store, which GPMC then used on every computer. On Windows, a central store that cannot be read is an error, no longer a domain without one. A download whose server stops answering ends with an error

* A name or a text with a `;` in a Registry.pol is read back as it was written: the GPO could not be read any more

* An import keeps the comment of the GPO when the backup has none: it was emptied

* A migration table written again in UTF-8 that still declares utf-16 is read: it was refused

* `Set-PSGPOObject -Add` works on an attribute without a value, and the name of a group may have 256 characters, no longer 20

* The previews of `-WhatIf` say everything: names were lost in some of them, and `Import-PSGPO -WhatIf` accepted a folder that holds the backups of several GPOs

* A password the policy of the domain refuses is said to be so on Samba 4.25, which answers `UnwillingToPerform`: the message blamed the encryption of the connection

* On a Samba domain controller whose computer has another DNS domain than Active Directory, or another name than the one given to `samba-tool domain provision`, the commands and the consoles without `-Server` find the domain

* The window of the GPO console stays open until a backup, a copy of a GPO or a change of a Starter GPO is done: closed, it stopped them half-way

* On Linux, an operation started in a window that another one opened could stay without an end: the timers of Avalonia were silent there

* `New-ADComputer` gives the computer a random password, and an account that needs one, as the module of Microsoft: the account could have none

* The objects of the commands of the ActiveDirectory module were compared with those of Microsoft on a Windows domain: `-Properties *` returns `createTimeStamp`, `modifyTimeStamp` and `sDRightsEffective` too, `nTSecurityDescriptor` is the class of .NET on Windows, `KerberosEncryptionType` is one value, and an account that no longer expires has the value of Microsoft

* `Get-GPOReport` no longer reports the security settings of a GPO whose template is empty

* `Get-GPInheritance` gives in `InheritedGpoLinks` the link order of each GPO where it is linked, as the module of Microsoft, and no longer its precedence: the list is sorted by it, and `Get-PSGPOInheritance` gives it

* The dates in a filter of `Get-ADUser` find the same accounts as with the module of Microsoft: `PasswordLastSet -lt $Date` finds those that must change their password at the next logon too

* A GPO whose permissions were set by `Set-GPPermission` of Microsoft is read right: Read and Read and apply were shown as Custom, the GPO as one no computer reads (MS16-072), and the modeling did not apply it

* An account that cannot change its password no longer keeps the right to change it beside the denial

* On a small screen, the Linked GPOs and Inheritance tabs scroll, instead of a name of a GPO cut to a few letters

* A button of the GPO console grows with its text: in French, `Delete GPO` was cut

* The dot of the version in the status bar stays green or orange once the console of the GPOs was opened: it turned grey

## 0.4.0

### Added

* OADUC (Open Active Directory Users and Computers), the module derived from HGPM for the objects of a domain, is merged into HGPM: its consoles are in the launcher, its commands are named as those of HGPM (`Get-OADUCObject` is `Get-PSGPOObject`), and they share one directory, one configuration of the domain, one audit log and one kind of add-on. The names of the consoles: `Show-OADUCUsersAndComputers` is `Show-UsersAndComputersAvalonia`, `Show-OADUCDelegation` is `Show-DelegationAvalonia`, `Show-OADUCDnsManager` is `Show-DnsManagerAvalonia`, `Show-OADUCDhcpManager` is `Show-DhcpManagerAvalonia`, `Show-OADUCSitesAndServices` is `Show-SitesAndServicesAvalonia`, `Show-OADUCDirectoryEditor` is `Show-DirectoryEditorAvalonia`, `Show-OADUCConfiguration` is `Show-ConfigurationAvalonia`, `Show-OADUCPasswordSettings` is `Show-PSOManagerAvalonia`, `Show-OADUCAuditLog` is `Show-AuditLogAvalonia` and `Start-OADUC` is `Start-HGPM`

* **Users and Computers** (`Show-UsersAndComputersAvalonia`), as Active Directory Users and Computers: the tree of the domain, its objects, the search, their properties read and changed, New, Move, Rename, Delete, the accounts and their passwords (generated as long as their PSO asks), the members of the groups, Windows LAPS and legacy LAPS (the encrypted passwords decrypted from Windows and Linux), the protection from accidental deletion, the permissions and the Delegation of Control, what the account does not manage greyed or hidden; each action is also a command (`Get-PSGPOObject`, `New-PSGPOUser`, `Set-PSGPOAccountPassword`, `Get-PSGPOLapsPassword`, `Add-PSGPOObjectPermission`...)

* **Delegation and Roles** (`Show-DelegationAvalonia`): roles of the domain, tasks and permissions under a name (`Delegation.Roles` of the configuration), granted, revoked, who holds them and where, their drift; predefined roles, those of a tiered administration included; `New-PSGPODelegationRole`, `Grant-PSGPODelegation`, `Get-PSGPORoleAssignment`...

* **DNS Manager** (`Show-DnsManagerAvalonia`): the zones integrated in Active Directory and their records, read and written over LDAP, their permissions and their delegation, for Windows and Samba AD domains; `Get-PSGPODnsZone`, `Add-PSGPODnsRecord`...

* **DHCP** (`Show-DhcpManagerAvalonia`): the DHCP servers of Windows (over RPC, from Windows and Linux), Kea (its REST API) and ISC dhcpd (OMAPI and its files): scopes, leases, reservations, options and their definitions, classes, policies, the authorization in the domain; `Get-PSGPODhcpServer`, `New-PSGPODhcpScope`...

* **Sites and Services** (`Show-SitesAndServicesAvalonia`): the sites of the forest, their subnets, the site links and their bridges, the servers, their connections and their schedules; `Get-PSGPOReplicationSite`, `New-PSGPOReplicationSiteLink`...

* **Directory Editor** (`Show-DirectoryEditorAvalonia`), as ADSI Edit: every entry of every naming context and its attributes, read only until the changes are allowed; `Get-PSGPODirectoryEntry`

* **Configuration** (`Show-ConfigurationAvalonia`): the window of the settings of the domain without the console of the GPOs; **Add groups...** chooses the groups of a setting in the domain. New settings: `View.HideUnmanagedFor`, `Password`, `Delegation.Roles`, `Dhcp.Servers`

* `Get-PSGPODirectory -SkipGpo` reads the domain without its GPOs, for the commands of the objects. `Import-PSGPODirectory` also reads the description of the objects, the DNS, the DHCP and the sites (`Samples/UsersAndComputers.sample.json`)

* The audit log says the type of the object of a change (user, group, computer, GPO...); the changes of the objects have their own actions and event IDs, 1101 to 1221

### Changed

* The launcher shows its twelve consoles by group (Group Policies, Directory, Network, Audit and settings), a line for each one instead of a tile, what a console does in its tooltip; a search finds one by its name, its acronym or what it does (`pso`, `laps`, `adsi`), Enter opens it; the language, the theme and About are small buttons of its header

* The audit log window and the configuration window take the objects and the settings above

* HGPM does not read the configuration OADUC wrote (`SYSVOL\<domain>\OADUC\Configuration.psd1`) nor its audit log (`-oaduc.jsonl` files): copy the roles (`Delegation.Roles`) and the DHCP servers (`Dhcp.Servers`) to the configuration of HGPM to keep them, as [Coming from OADUC](https://jm2k69.github.io/PSGPOTools/en/getting-started/from-oaduc/) says

### Fixed

* Between two domains (`-Directory` of each one), a command of a pipeline uses the configuration of its own domain, not the one of the command before it; a change is written to the audit log of the domain changed, not to the one of the last domain read

## 0.3.2

### Added

* The audit log can share its folder with the one of OADUC, each keeping to its own files: `Invoke-PSGPOAuditRetention` archives the files of HGPM only (their first line is an entry of HGPM, else their name does not end with `-oaduc`), and leaves the files of OADUC and its archives (`audit-oaduc-<yyyy-MM>.zip`) to its own retention; `Initialize-PSGPOAuditShare` adds its permissions to those of the folders already there, the same entry not doubled, instead of writing over them ([audit log](https://jm2k69.github.io/PSGPOTools/en/features/audit-log/))

* **Save report...** writes the report of a GPO as an HTML page or an XML document, by the type chosen in the dialog, as GPMC
* The HTML report of a GPO shows the column **Options** only for the settings that have some (a policy with values, a preference, a script): the security settings have none, and their tables were left with an empty column
* Add-ons: the hook `ReportFormat` of `Register-PSGPOAddOn` gives formats of file of the reports besides HTML and XML (a name, an extension, the type of file of the save dialog in each language, and `Save`, which writes the HTML report in that format): **Save report...** offers them, and `Get-PSGPOReport -ReportType Html -Path` writes in one by the extension of the path; the error of `Save` is the one of the save, and a format that does not fit stops the registration of the add-on. A hook added keeps the contract of the add-on points (1): the add-ons built before it work as they did ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/#formats-of-report))
* The message beside **Save the comment** of a GPO and **Apply** of a policy wraps in the width left: a long message (a change refused) was cut at the right of the window
* Add-ons: the hooks `BeforeChange` (before each change of the domain, from `AssertWritable` of the directory: GPOs, links, WMI filters, permissions, settings, configuration; its error refuses the change, nothing is written; never for a directory in memory), `AuditEntry` (each line of the audit log and of the log of the system, completed in its `Details`, the table of the caller left as it was) and `ConsoleField` (fields of the toolbar of the GPO console: a label and a box, the value given to the add-on with Enter or when the box is left, its error said in red); the settings of the add-ons for the domain in `AddOns.<name>` of the configuration of the domain, kept as they are, also when the Settings window saves (`Get-PSGPOAddOnConfiguration`, `Save-PSGPOAddOnConfiguration`) ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/#a-value-of-the-console-before-each-change))
* Add-ons: the hooks `AuditColumn` (columns of the audit log window after the GPO or object, three at most: a title in each language, a width, the value of each line, and a list of its values, the newest first, that filters the changes beside the search, which reads them too; a column that cannot be read stays empty), `ApprovalNote` (lines the approval form of a pending GPO shows the approver, in a frame below its text) and `BeforeApproval` (before a pending GPO is approved, by the console and `Approve-PSGPO`: its error refuses the approval before anything is written, its message in the form, the GPO pending) ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/#a-column-of-the-audit-log)); the columns of HGPM give the room the columns of the add-ons take (the time keeps its width)
* The audit log: the role `Audit.TierReaders` (`Tier1`, `Tier2`) reads the folder of one tier only, without writing, never the one of Tier 0, and lists the share: an auditor of a tier, or the account of a service that sends the changes outside Tier 0 and must not read what Tier 0 does; `Initialize-PSGPOAuditShare` writes its permissions ([audit log](https://jm2k69.github.io/PSGPOTools/en/features/audit-log/#the-central-log-a-folder-per-tier))
* Add-ons: `Get-PSGPOAddOnConfiguration` and `Save-PSGPOAddOnConfiguration` are public commands (a copy of the settings of an add-on for the domain, its tables and lists too; the write supports `-WhatIf` and `-Confirm`, and keeps the lists of the settings, which were written as one text), and `Get-PSGPOInterfaceLanguage` gives the language of the consoles for the texts of an add-on. With `Register-PSGPOAddOn`, they are the API of the add-ons: an add-on that follows the PowerShell Gallery never calls the inside of HGPM, and an update of HGPM leaves it working ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/#settings-for-the-domain))
* On Linux, the console reads the central store of the domain through SMB when SYSVOL is not mounted, as it reads the GPOs: `smbclient` and the Kerberos ticket of the session copy it into the cache of the user (`~/.cache/PSGPOTools/CentralStore/<domain>/Policies/PolicyDefinitions`), each start copying again only the files changed. A central store created from Linux (`Install-PSGPOAdmx -CentralStore`) was found by no console on Linux until SYSVOL was mounted, on the domain controller too, where Samba gives its SYSVOL to root and the administrators only: the console asked for a folder. When the store cannot be read through SMB (no ticket, no `smbclient`, the rights), the ADMX window and the warning of the console say why and what to do; mounting SYSVOL becomes optional ([the central store on Linux](https://jm2k69.github.io/PSGPOTools/en/getting-started/installation/#central-store-linux))
* The **Settings** window finds a setting as it is typed: its search box keeps the settings whose name, value or description (in the language of the interface, and in English) hold every word, `backup` for `Backup.Path`; the first one whose name holds the words is chosen, else the first one found, **Enter** goes to its value, **Escape** clears the search, **Ctrl+F** comes back to it

### Changed

* Add-ons never stop the updates of HGPM: how the manifest of an add-on requires HGPM says how both are updated. A minimum version (`ModuleVersion`): the add-on follows the PowerShell Gallery, the import and the consoles keep offering the updates of HGPM, and their command updates the add-ons installed from the Gallery with it (`Update-PSResource -Name HGPM, HGPM.Contoso`). One version only (`RequiredVersion`): the package of the add-on brings that HGPM, and the Gallery is not offered. An add-on that does not take the HGPM loaded (another version only, a newer minimum, an older maximum) is refused before it is imported, with the reason, as PowerShell would load the HGPM it requires beside the one of the session. `Test-PSGPOUpdate` gives the add-ons that follow the Gallery in `AddOns`, and the one whose package brings HGPM in `Package` ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/#versions))

### Fixed

* On Linux, a window started from a folder deleted since, or replaced by a folder of the same path (the module copied again or updated from its own folder), wrote `Fontconfig error: "/etc/fonts/fonts.conf", line 86: out of memory` and loaded no configuration of the fonts: Fontconfig resolves the relative globs of `fonts.conf` against the working directory of the process. The windows now take the folder of the same path, else the home folder, and the consoles of `Start-HGPM` start in the home folder, which also no longer holds the folder the launcher was started from (a share can be unmounted while they run)

## 0.3.1

### Fixed

* A command run with `-WhatIf` no longer leaves temporary files behind, nor says it would delete them: the copy of the configuration of the domain read over SMB (`PSGPOTools-<guid>.psd1` in the temporary folder, on Linux; seen with `Install-PSGPOProductAdmx -WhatIf`) and the probe of the folder `Install-PSGPOAdmx` installs in (`.write-<guid>`) are deleted as without it; on Linux, `Invoke-PSGPOAuditRetention -WhatIf` copies the log to read it, and says which months it would archive (it said nothing)

## 0.3.0

### Added

* The ADMX files of other products than Windows, from their publishers: `Install-PSGPOProductAdmx` installs those of Office (Microsoft 365 Apps, Office LTSC, Office 2016 to 2024), Firefox, Adobe Acrobat and Acrobat Reader, Edge, Chrome and Google Update into a folder or the central store of the domain, as `Install-PSGPOAdmx` those of Windows, and `Get-PSGPOProductAdmx` lists them with the version pinned. The module pins each package (its address, size and SHA-256) and each of its files (`Resources/AdmxProducts.json`, `CI/Update-AdmxProductCatalog.ps1`), reads a package without running anything (the cabinet the program of Office holds included) and finds its files by their content; `-SourcePath` installs those of any other product from a folder, checked as GPMC reads it (an `.adml` file in each language, with the strings and presentations), the folders of the languages named after their culture. A namespace that two files would declare is refused, a product that needs `windows.admx` warns when it is missing, and the install of the central store is in the audit log; checked on a Windows domain: the seven products installed into its central store, and GPMC names the policies of Office, Firefox, Edge, Chrome and Acrobat Reader that HGPM writes
* The central store on Linux: the console and `Initialize-PSGPOAdmx` find it in the SYSVOL share mounted (mount.cifs with Kerberos, `New-PSGPOShareMount.sh //<dc>/sysvol --fstab`), in `/proc/mounts` and `/etc/fstab`, the SYSVOL of the domain controller read first; the documentation says how to create a central store from Linux and mount it ([the central store on Linux](https://jm2k69.github.io/PSGPOTools/en/getting-started/installation/#central-store-linux))
* **Administrative Templates**, in the tree of the editor, says where the ADMX files come from, as the Group Policy editor: a blue folder when they come from the central store of the domain, the folder in its tooltip and in its details
* Add-ons: a module `HGPM.<name>` tagged `HGPMAddOn`, installed beside HGPM, is loaded the first time a console, a report or the status bar needs it, in each process, and registers itself with `Register-PSGPOAddOn` for a contract of the add-on points (1) and its hooks: the image of the windows (`WindowLogo`) and the HTML reports (`ReportHtml`, with the markers `hgpm:head`, `hgpm:body-start` and `hgpm:body-end`), each called in a try. One built for another contract, or that cannot be imported, is left out with the reason why (the technical log, the About of the launcher) and the consoles open without it; with an add-on loaded, the consoles and the reports show its version beside that of HGPM, and the updates of the PowerShell Gallery are not proposed ([add-ons](https://jm2k69.github.io/PSGPOTools/en/technical/add-ons/))

### Changed

* The console reads the central store of the domain whenever it holds ADMX files, as GPMC, before a folder chosen in its ADMX window: the folder chosen is read when there is no central store (it was read first)

## 0.2.0

The first release out of alpha: `Install-PSResource -Name HGPM` installs it, without `-Prerelease`.

### Added

* Group Policy Modeling, Results and Update, as GPMC: `Get-PSGPOModeling` (the GPOs a computer and a user would apply, from the directory: the links of the site, the domain and the OUs in the order Windows applies them, the token of the account with its nested groups or a container with its groups, MS16-072, WMI filters assumed true but those given false, empty parts, loopback Merge and Replace, each GPO denied with its reason), `Get-PSGPOResult` (gpresult /x on Windows, samba-gpupdate --rsop on Linux as root, or their file), `Invoke-PSGPOUpdate` (gpupdate, Invoke-GPUpdate of RSAT on other computers, samba-gpupdate); the modeling checked against the result on a Windows member and a Samba domain controller
* Starter GPOs, as GPMC: **Starter GPOs** under the domain (System and Custom, read from `SYSVOL\<domain>\StarterGPOs` when their node is selected), **New Starter GPO...** (empty, or with the Administrative Templates of a GPO), **New GPO from Starter GPO...** and **Start from** of the New GPO form, **Delete Starter GPO...**; `Get-PSGPOStarterGpo`, `New-PSGPOStarterGpo`, `Remove-PSGPOStarterGpo`, `New-PSGPO -StarterGpo`; the files and the extensions GPMC writes, checked on a Windows domain (GPMC reads the Starter GPOs of HGPM and the reverse); audit events 1013 and 1014
* The sites of the forest, as GPMC: **Sites** beside the domain in the console, each site with its links, read only (their links are changed with GPMC); the links of a GPO include its sites, `Find-PSGPO -LinkedTo` takes a site and counts a link to a site as a link, `Get-PSGPODirectory` reads them (`Sites`), `Import-PSGPODirectory` takes `sites`; deleting a GPO linked to a site says that the link stays
* Copy a GPO, as Copy and Paste of GPMC: **Copy...** (the context menu of a GPO and of a link to it) and `Copy-PSGPO`, a new GPO of the domain with the files of its folder (settings, comment), its status, client-side extensions and WMI filter, not its links; the permissions of a new GPO, or those of the GPO (`-CopyAcl`, Preserve the existing permissions), the denied and custom ones said; the copy of a creator of the approval workflow waits for its approval
* Search the GPOs, as the Search of GPMC: **Search...** (the context menu of the domain and of Group Policy Objects, Ctrl+F) and `Find-PSGPO`, by name, links (linked nowhere included), WMI filter, permission of an account or a group, client-side extension, text of the settings, status, approval and comment; every criterion given must match, the GPOs read in the background, the results kept while one of them is shown in the tree
* The comment of a GPO, as GPMC (`GPO.cmt` of its folder, UTF-16): in its details in the console, saved by an account that edits it, without changing its version; `Set-PSGPO -Comment`, `New-PSGPO -Comment`, in the report of the GPO, and in the audit log (`SetGpoComment`, event 1012)
* **About** in the launcher (`Start-HGPM`): the version of HGPM installed and the folder it runs from, PowerShell and the system, links to the documentation, the source code and [hardenad.net](https://hardenad.net/): HGPM is a product of the Hardenad community

### Fixed

* The ACL HGPM writes on the SYSVOL folder of a GPO follows the version of Samba of the domain controller, as its `samba-tool gpo aclcheck` derives it (Samba bug 14927): Windows and Samba 4.23 and later, the allow and deny ACEs without the object ones (*Apply Group Policy*), Samba 4.17 to 4.22 as before, Samba 4.16 and before the allow ACEs; `Get-PSGPODirectory` reads the version (`ServerVersion`, the `vendorVersion` of the rootDSE). With Samba 4.23, aclcheck said the GPOs whose permissions HGPM had changed were inconsistent

### Changed

* The long operations of the GPO console run in the background: Refresh (F5) and Change Domain Controller..., Detect Now (Status tab), Back up and Back up all (History tab), Save report.... The window stays drawn and answers, a banner says what runs, the tree and the details of the domain wait meanwhile, and **Cancel** stops a read (not a backup, which writes)
* An error that a handler of a window does not catch no longer closes the window: every console says it in a notification at the top right and stays open, and the technical log has it, with the script and the line where it happened (the same error again within 5 seconds is said once)
* The GPO console is split by view, a file each (`Initialize-PSGPOManager*View`), and its controls are made from its XAML in one loop instead of a line each; a test reads its code and fails on a variable that is neither assigned nor a control of the window

## 0.1.26 - alpha

### Added

* A backup keeps the owner and the permissions of the GPO, as the Delegation tab lists them; `Get-PSGPODrift -IncludePermissions` says who was given, or lost, a right on a GPO since its approval, or another owner. An approved version backed up before is said (`Permissions`: `NotRecorded`), not compared
* `Test-PSGPOHealth` finds a GPO whose folder in SYSVOL does not have the permissions of the GPO in the directory, as GPMC (*the permissions for this GPO in the SYSVOL folder are inconsistent*): an account the folder does not give its rights, or that an ACE of the folder lets change it. The folders of the default GPOs of Windows, given to Administrators, are consistent. On Linux, the ACLs of the folders are read in one connection
* `Test-PSGPOSecurityPosture` checks the sites of the forest: who can link GPOs to a site, and the GPOs linked to one (their domain controllers apply them)

### Changed

* `Install-PSGPOAdmx` installs the ADMX files of Windows from the package of Microsoft, *Administrative Templates (.admx) for Windows 11 2026 Update (26H2)*, downloaded from download.microsoft.com, instead of a copy kept in the repository of HGPM: those files are Microsoft's, and HGPM no longer redistributes them. The module pins the package (its size and SHA-256) and its files, as before; the package is extracted without being installed (`msiexec /a` on Windows, `msiextract` of `msitools` on Linux and macOS). `-MsiPath` installs from the package downloaded on another computer; `-Ref` is gone. The languages are installed in folders named after their culture (`fr-FR`), as in Windows
* The repository no longer holds the ADMX files of Microsoft, its history included: `CI/Get-AdmxSource.ps1` installs them from the package for the tests

### Documentation

* Audit on the domain controllers: what Windows (the audit policy, the SACLs, events 5136, 5137, 5141, 4663) and Samba (`dsdb_json_audit` and `vfs_full_audit` in `smb.conf`, each line explained) log of a change made to the GPOs with another tool than HGPM; tested on Samba

## 0.1.25 - alpha

### Added

* The domain and each OU have the tabs of GPMC: **Linked GPOs**, their links by link order with the state of each (enforced, enabled, the status and the WMI filter of the GPO), and **Move to top**, **Move up**, **Move down**, **Move to bottom** to change the order of application where the account links GPOs (link order 1 wins), each change audited; **Inheritance**, the GPOs that apply there by precedence and where each is linked, the enforced links first, an OU that blocks the inheritance said
* `Get-PSGPOInheritance`, as `Get-GPInheritance` of the GroupPolicy module: the links of the domain or an OU by link order (`GpoLinks`), whether it blocks the inheritance, and the GPOs that apply there by precedence (`InheritedGpoLinks`)

## 0.1.24 - alpha

### Fixed

* History tab: the line of the timeline was not straight, the backups with a label (Approved) a little higher than the others: the nodes are now aligned at the top
* Restricted groups: an account typed in the list of the members, or of the groups the group is a member of, was suggested nothing (HardenSamba/HardenBox#5); the suggestions were in one box above both lists, little seen. Each list now has its own box below it, with the suggestions, **Add** (or Enter) and **Remove**, as GPMC and the user rights; its accounts are shown by their name and their SID, the names of the accounts of the domain read from it. An account typed and not added stops the save, and is named
* A box of accounts (a restricted group, a user right, the members of a local group of the preferences) emptied once the account was added got its text back a moment later, from the suggestion picked or the search still running

## 0.1.23 - alpha

### Security

* `Initialize-PSGPOWorkflow -Apply` gives the creators nothing, and stops (a script that delegates stops with it), while the domain has no central store (`Policies\PolicyDefinitions`): a creator that creates folders in `Policies` could create it, own it, and choose the ADMX files every console reads. It is not created empty (an empty central store hides the administrative templates of GPMC): `Install-PSGPOAdmx -CentralStore` fills it. When the creators create folders already, it warns; its last row says whether Tier 0 owns the central store, and how to take it back otherwise

### Added

* `Test-PSGPOSecurityPosture`: who can create, change and link GPOs beyond Tier 0 and the workflow (Group Policy Creator Owners, `CN=Policies`, the GPOs and the links of the domain and of the domain controllers, a group of every account anywhere), who owns or changes the `Policies` folder, the central store and the configuration of HGPM in SYSVOL, and what the configuration leaves open. It only reads, as an account of no group; `-SystemLog` sends a summary (event 4000) and each High finding (event 4001) to the log of the system, for a SIEM

### Documentation

* Hardening: the security posture, tested on both labs; Production: the central store before the delegation, the posture checked each day by a gMSA or a keytab

## 0.1.22 - alpha

### Added

* Suggestions while typing an account: the well-known accounts of every computer and of every domain (Domain Admins, Key Admins... with the SID of the domain read), by their English or French name or their SID, then the accounts of the domain whose name begins with what is typed. In a restricted group, its members and the accounts of a user right, the account is written as its SID (`*S-1-5-32-544`), as GPMC does; in the delegation, the security filtering and the approval of a GPO, by its name. A local group of the preferences suggests the groups of every computer (`Administrators (built-in)`) and fills their SID, its members are picked with their SID
* A registry preference suggests the keys of the loaded ADMX files for its hive, with the policies that write them, then the value names of the key; it warns when a policy manages the key (a preference tattoos the computers: the value stays when the GPO no longer applies)
* `Approve-PSGPO -ApplyTo` and `-DenyTo`, `Set-PSGPOPermission -Account` and `Set-PSGPOWmiFilterPermission -Account` complete the well-known accounts with Tab
* One table of the well-known accounts (72: Builtin, NT AUTHORITY, and the RIDs of a domain, Enterprise Read-only Domain Controllers, Cloneable Domain Controllers, Key Admins, Enterprise Key Admins, RAS and IAS Servers and the RODC password replication groups included), in English and French, for the names shown and the names typed (page Well-known accounts)

### Fixed

* A name of a well-known account in the language of another domain controller was not found: `Domain Admins` (the default roles of the configuration) on a French domain controller, where it is `Admins du domaine`, and the French names on an English one; a well-known account of the domain is now found by its RID. `*S-1-...`, as `GptTmpl.inf` writes an account, is accepted wherever an account is typed

### Documentation

* Offline installation: the strict check of an attestation, the release workflow and the tag required (`gh attestation verify --signer-workflow ... --source-ref ...`)

## 0.1.21 - alpha

### Security

* The module published is the one the tests ran: the CI builds it once (job `build`), every job tests that one, and the release publishes it, where it built the module again. The build is reproducible (no date, the sources in the order of their names, LF line endings): the same bytes on Windows and on Linux, which the CI checks at each commit
* Each release lists the SHA-256 of every file of the module and of every archive (`SHA256SUMS`), attested by GitHub (`gh attestation verify <file> --repo JM2K69/PSGPOTools`); with the secrets `CODE_SIGNING_PFX` and `CODE_SIGNING_PASSWORD`, its scripts are signed with Authenticode and timestamped, with a catalog `HGPM.cat` of all its files
* The Avalonia runtime is checked file by file each time the console loads it (the SHA-256 of each file of each runtime pinned in the module), and a library added next to it is refused, before anything of it is loaded: a runtime changed in the folder of the module or of the user no longer runs in the console of an administrator
* The CI reads the repository only, and the release job has the rights it needs; the actions are pinned to a commit (Dependabot proposes their new versions), Pester, PSScriptAnalyzer and the site generator to a version

### Added

* Offline archives in each release: the module with the Avalonia runtime of win-x64, win-arm64, linux-x64 and linux-arm64, for the computers without internet (page Offline installation)
* `PSGPOTOOLS_NUGET_SOURCE`: the Avalonia packages from an internal NuGet feed (its `index.json` or the base address of its packages) or a folder of `.nupkg` files instead of nuget.org, checked the same; a download is tried three times, two minutes each

## 0.1.20 - alpha

### Added

* `Test-PSGPOHealth` checks the GPOs of the domain as GPMC and gpotool, and returns one row per problem, nothing when there is none: on the baseline (the domain controller read, its PDC emulator), a GPO redirected, without its folder or its `GPT.INI`, or whose versions differ between the directory and SYSVOL (errors); a file of settings (`Registry.pol`, `GptTmpl.inf`, `audit.csv`, `scripts.ini`, the preferences) whose client-side extension the GPO does not declare, so that the computers do not apply it, a folder of SYSVOL without a GPO, a link to a GPO of the domain that does not exist, and the other domain controllers that differ or cannot be read (warnings)
* `Get-PSGPOReplicationStatus` compares the GPOs of each domain controller of the domain, in its directory and in its SYSVOL, to those of the baseline: one row per GPO and domain controller (*InSync*, *DirectoryDiffers*, *SysvolDiffers*, *Missing*, *Extra*, *OrphanFolder*, *Unreachable*) with their versions. SYSVOL is listed once per domain controller, and on Linux the `GPT.INI` of every GPO read in one `smbclient`
* The **Status** tab of the domain, as the one of GPMC (*Group Policy Infrastructure Status*): **Detect Now** shows the domain controllers, in sync or with a replication in progress, and the problems of the GPOs

### Documentation

* Installation: the cache of the ADMX files, when it is written, read or not written, and how to clear it

## 0.1.19 - alpha

### Security

* A change of a GPO no longer stops halfway: its files are written aside then renamed over the former ones (a computer reads the former file or the new one), and put back as they were when a file cannot be written or the directory refuses the new version (the GPO changed meanwhile, a right, the server gone), the restore of a backup included; SYSVOL kept the new files with a version ahead of the directory, and the computers applied a change the console said was not saved
* Linux: the Kerberos ticket of the session is checked (`klist -s`) before SYSVOL or the directory is reached: an expired ticket says *run kinit*, nothing changed, instead of errors that did not say it after part of the change

### Added

* As GPMC, the domain is read from its PDC emulator (the `fSMORoleOwner` of the domain), found by the domain controller the computer reaches, and the changes go there; `Get-PSGPODirectory -Server` another domain controller warns, the status bar says *not the PDC emulator*, and **Change Domain Controller...** (right click on the domain) lists the domain controllers, the PDC emulator first, and reads the domain again from the one chosen
* The details of a GPO show its versions in the directory and in SYSVOL, as GPMC (*User version: 2 (AD), 2 (SYSVOL)*), and say when they differ: the computers apply SYSVOL

## 0.1.18 - alpha

### Changed

* The GPO console opens at once: the ADMX files, of the central store of the domain shown as in GPMC (not of the domain of the computer), or of the folder chosen instead in the window of the ADMX files (a folder chosen while no store was reached is taken after the stores), are read the first time it needs them (the policy editor, the **Settings** and **History** tabs, a report), under a banner, and what was asked for meanwhile runs once they are loaded; a console that only links, delegates or approves never reads them. The window of the ADMX files opens only when there are none, or at the next start after a load that failed: it opened at each start, and the console waited for the files before it showed. With `-NoDirectory`, they are loaded before the editor shows
* The ADMX files of a folder are parsed once, then read from a cache of the user (`%LOCALAPPDATA%\PSGPOTools\Admx` on Windows; `$XDG_CACHE_HOME/PSGPOTools/Admx`, else `~/.cache/PSGPOTools/Admx` elsewhere) while they keep their names, sizes and dates, for the same `HGPM.psm1`: about a second instead of five to thirteen on Windows, where each console opens in a process of its own. A load with an error, or with a file left out for a reason that may pass (the network, the rights), is not cached, and `Initialize-PSGPOAdmx -NoCache` parses the files. The cache gives the objects the files give, to the last property, and shows the warnings of the files again
* As the Group Policy editor, an ADMX file without an ADML in the language takes the one of en-US (a template shipped in English only, as LAPS), and a file that cannot be read is left out with a warning, named in the banner of the console: either failed the whole load. A load where no file can be read fails
* The ADMX parser reads the XML elements directly rather than through the adapter of PowerShell

### Fixed

* The explanation of a policy written in a CDATA section of the ADML (*Require special characters* of Windows Hello for Business) was empty
* The ADMX files loaded again in the same session (another language, another folder): the Settings tab, the configured settings and the reports named the settings with the policies of the former load when there were as many
* A load of the ADMX files that failed left the policies read before the failure: it now loads nothing (`Initialize-PSGPOAdmx`), and the console says that it runs without them

## 0.1.17 - alpha

### Security

* What the console does not interpret is shown where a GPO is reviewed: a client-side extension whose settings it does not read (Folder Redirection, Software Installation, IP Security, an extension it does not know...) and a file of the folder of the GPO none of its readers reads, in a box of the **Settings** tab, in the details of the GPO (*Not interpreted*), in its report and in the comparison of two backups. The approval form lists them and approves only once *I reviewed these settings* is checked; `Approve-PSGPO` says them in a warning and in its confirmation. The computers apply them all the same: an approver approved them unseen before

### Added

* The scripts of a GPO ([MS-GPSCR]): startup and shutdown scripts of the computer, logon and logoff scripts of the user (`scripts.ini`, `psscripts.ini`). The **Settings** tab and the comparison of two backups list each one with its parameters, whether the PowerShell scripts run first, and the file it runs in the GPO with its size and SHA-256 (a change of its content shows); the files no script runs are listed too. The editor has **Scripts (Startup/Shutdown)** and **Scripts (Logon/Logoff)**: add, edit, delete and move a script, a file of this computer copied into the GPO, the order of the PowerShell scripts, the content of the selected script; each change is one increase of the version, the extension of the scripts declared. Checked on Windows: the member registers the startup scripts in their order, and GPMC reads them
* `Get-PSGPOReport`, as `Get-GPOReport` of GPMC: the report of GPOs (`-Name`, `-All`) as `PSGPOTools.GpoReport` objects, an XML document of HGPM or an HTML page in one file (`-ReportType Object|Xml|Html`, `-Path`, `-Language`): details, links, security filtering, delegation, client-side extensions, the settings of both configurations, and what HGPM does not interpret. **Save report...**, in the Settings tab and in the context menu of a GPO, writes the HTML page

### Fixed

* `Approve-PSGPO -WhatIf` on Linux read the GPO to approve: the temporary folder of its copy, and of the audit log read by `Invoke-PSGPOAuditRetention -WhatIf`, were not made under `-WhatIf`. `ForEach-Object <property>` gives nothing under `-WhatIf` (it asks ShouldProcess): the workflow read again under `-WhatIf` lost the groups of creators of the account
* The launcher opens each console in a PowerShell process of its own (the same pwsh and HGPM, without the profile). Run in the process of the launcher, a console ran inside its loop, and the code of one window found the variables of another: the Audit Log opened beside the GPO console gave it no domain (*Approve...* failed with "Cannot bind argument to parameter 'Directory' because it is null"), and closing the launcher stopped the GPO console, whose window stayed open without its code (*Create the security filtering groups* then failed with "The term 'Update-ApproveGpoGroupState' is not recognized"). Several consoles can be open at once, one that fails does not close the others, and they stay open once the launcher is closed
* Each window stops its own loop only (`Invoke-PSGPOWindowLoop`, the token held by the handler), and a window whose code fails is closed with it rather than left open with buttons that do nothing
* The forms of the context menu of the GPO console (*Approve...*, *Delete*, *Rename...*, *Import Settings...*, *Link an Existing GPO...*, the WMI filters...) and the result of its actions show the Details tab: opened from the History tab, *Approve...* opened its form in the hidden Details tab and seemed to do nothing

### Changed

* The theme (*Dark mode* / *Light mode*) is kept in the settings of the user: the consoles open in their own processes follow it within a second, and the next start begins on it
* The CI installs Pester and PSScriptAnalyzer from the PowerShell Gallery with three attempts (`CI/Install-CIModule.ps1`): a download the Gallery refused failed the job
* The ADMX files are read once each, their namespace from their first lines, and as XML documents (not line by line): a central store of SYSVOL was read three times through the network

## 0.1.16 - alpha

### Changed

* The license is the Apache License 2.0 from this version, with a NOTICE file: a redistribution of HGPM, or a work derived from it (a fork included), keeps the NOTICE and its credit, and says what it changed. The versions up to 0.1.15-alpha were released under the MIT License; the code of the original PSGPOTools of NicolasB keeps its MIT notice, in NOTICE. LICENSE and NOTICE go with the module on the PowerShell Gallery
* SECURITY.md: the supported version (the latest on the Gallery), an answer within 7 days, a fix or an advisory within 90 days, the vulnerable versions unlisted; the code of conduct gives an address to write to

### Added

* `Audit.Purgers` in the configuration of the domain: the groups that run the retention of the audit log (the group of a gMSA) read every tier, delete the files of the old months and write the archives, without being administrators of the domain; `Initialize-PSGPOAuditShare` gives them their rights and makes the folder `Archive`
* The pages Production (the order of a deployment: each step, who runs it, how to check it, the acceptance test, the rollback) and Security model (the tiers, the assets, what HGPM protects and what the administrators protect, what is not covered) of the documentation; the planned tasks of the documentation run as a gMSA or with the keytab of a dedicated account, not with the password of an administrator

### Tests

* The approval workflow with two accounts against the Samba domain controller of the CI: a GPO of `tiers1` waits, applies to nobody, then its approval gives it and its SYSVOL folder to Domain Admins, removes the permission `tiers1` added, and `tiers1` cannot write it anymore; a GPO changed after its review is not approved. `PSGPOTOOLS_TEST_TIER1_CCACHE` runs it on a lab of your own, its configuration kept byte for byte
* `CI/Invoke-Tests.ps1 -RequireRun`: the blocks a run is there for; a test of them skipped with its block, or not run, fails it (the windows of the GUI on Windows and Linux, the tests against the domain on Samba). Each job writes a table of its tests to its summary on GitHub

## 0.1.15 - alpha

### Security

* The central audit log is append-only: the owner of a file appends to it (`FILE_APPEND_DATA`, `0x12019d`), without writing over it; `Initialize-PSGPOAuditShare` makes the files already there append-only too. Each line is chained to the previous one of its file (`Seq`, `PrevHash`, SHA-256), and the Audit Log tool checks each entry (a new **Check** column, in the CSV too): *Verified*, *Altered* (a line before it changed or removed), *Tier differs* (its tier is not the folder of its file), *Owner differs* (its file belongs to another account), *Not chained* (written before)
* A change of the audit log goes to the log of the system first, then to the share; a share that cannot be reached keeps it in `audit-waiting.jsonl` (the folder of the technical log), written with the next change. A file of its name someone else made: the change goes to a file of a new name
* `Unassigned` of the audit share is for Domain Users, not every account of the domain (computers included); the lines `Import-PSGPOAuditLog` copies say who imported them (`ImportedBy`)
* On Linux the audit log is appended with the Python bindings of Samba, the file opened to append, not copied and written back with `smbclient` for each line

* The approval approves what the approver reviewed, or nothing: a SHA-256 of the GPO (the attributes that make it apply and every file of its SYSVOL folder) is taken when the approval form opens, or before the confirmation of `Approve-PSGPO`, and again once the creator cannot write the folder anymore; if the GPO changed, it is not approved and stays pending
* A group `APPLY_<GPO>` or `DENY_<GPO>` that neither an approver nor an administrator of the domain owns is not proposed at the approval (a technician could make it before the approval to choose where the GPO applies), nor Authenticated Users in its place; `Approve-PSGPO` refuses without `-ApplyTo`
* The roles of the workflow are checked: a group in both `Workflow.Creators` and `Workflow.Approvers`, a group of every account (Domain Users, Authenticated Users...), an owner of the approved GPOs that is neither an approver nor an administrator of the domain stop the workflow (nobody approves, the accounts that are not administrators create no GPO)

## 0.1.14 - alpha

### Security

* A GPO whose `gPCFileSysPath` is not its folder in SYSVOL is *redirected*: the console neither reads, writes nor approves it, and shows it in red. Its creator owns it while it waits and could point it at another folder (the configuration of the console, another GPO, `C$`), which the approval gave the permissions of an approved GPO with the rights of the approver; the deletion sets the attribute back first, so that `samba-tool gpo del` and `Remove-GPO` do not delete that folder. The creators that keep editing an approved GPO (`EditSettings`) are denied writing its `gPCFileSysPath`
* The configuration of the domain fails closed: when it cannot be read, holds a wrong value or needs a newer console, and when it is missing on the domain controller while the domain delegates the creation of GPOs, the accounts that are not administrators of the domain create no GPO, instead of the defaults (approval workflow off). An administrator does not create an empty configuration on a domain controller without it when the domain delegates the creation of GPOs

### Added

* `Console.MinimumVersion` in the configuration of the domain: an older console does not use it
* A setting a console does not know (a newer version wrote it) is left out with a warning, the others are used, and it is kept when the configuration is saved; before, the whole configuration was left out
* The page [Hardening](https://jm2k69.github.io/PSGPOTools/en/technical/hardening/) of the documentation: what HGPM does not trust, and what was tested, by the tests and on both labs

## 0.1.13 - alpha

### Fixed

* A creator saw in **Waiting for approval (N)** and in the counters of the OUs the GPOs waiting of the other tiers: it sees its own only, the ones it edits; an approver still sees every one
* **Back up now** (History tab), `Backup-PSGPO`, the approval, the deletion, the import and the rule sets failed on the root of a share (`Backup.Path` = `\\server\share`) in a session of Windows: "The folder of the backups cannot be created: The specified path is invalid". The folder is created only when it is not there

## 0.1.12 - alpha

### Added

* `Show-AuditLogAvalonia`, the **Audit Log** tool, a tile of the launcher: the changes of the audit log in a window, newest first, by their name in the language of the interface; filtered by period, domain, action and a search in every text of a change, its details included; the details of the selected change; the changes shown exported to CSV. The folder is `Audit.Path` of the configuration of the domain, else the folder `Audit` of the backups of the account
* The central audit log on a share of a file server (`Audit.Path`), not SYSVOL, with a folder per tier: `Audit.Tiers.Tier1`, `Audit.Tiers.Tier2` and `Audit.Readers` in the configuration of the domain; each account adds its changes to its own file in the folder of its tier (read in its groups: an administrator of the domain or an approver is Tier 0), Tier 0 and the readers read every tier, an account of a tier its tier only; on Linux through smbclient. The Tier column in the Audit Log window
* `Initialize-PSGPOAuditShare`: the folders of the tiers of the share and their permissions, from the roles of the configuration; the scripts `New-PSGPOShare.ps1` (Windows) and `New-PSGPOShare.sh` (Samba) of the documentation create the share
* `Import-PSGPOAuditLog`: the logs the consoles wrote before moved into the central log, each change in the folder of the tier of its account, once
* The central backups of the GPOs on a share of a file server (`Backup.Path`), for Tier 0 only: the History tab, the drift, the deleted GPOs and their restore the same for every console of Tier 0; the accounts of Tier 1 and Tier 2 neither read nor write it (no History tab nor Deleted GPOs, no backup before their changes, said). `Initialize-PSGPOBackupShare` gives the share to Tier 0; on Linux the share is mounted (`New-PSGPOShareMount.sh`, Kerberos multiuser) and found in `/proc/mounts`. The scripts of the shares are `New-PSGPOShare.ps1` and `New-PSGPOShare.sh`, for the audit log and the backups
* The technical log of each console, in the data of the user (`hgpm-<yyyy-MM-dd>.log`): the errors of LDAP, SYSVOL and the windows, the commands of the system that fail (`samba-tool`, `smbclient`, `python3`...) with their exit code and error output; `Log.Level` (Warning by default, Verbose for every command) and `Log.RetentionDays` (30) in the configuration of the domain
* The log of the system, for a SIEM (`Log.SystemLog`, on by default): each change of the audit log, with an event ID per action, and each error, in the Windows event log (source HGPM, `Register-PSGPOEventSource` once per computer) or syslog/journald (`logger -t hgpm`)
* `Invoke-PSGPOAuditRetention`: the months of the audit log older than `Audit.RetentionMonths` (13) archived in `Archive\audit-<yyyy-MM>.zip`, then deleted, on the share (smbclient on Linux) or a folder
* The GPOs waiting for approval found without expanding the tree: a **Waiting for approval (N)** node lists them, expanded when the console opens, and an OU says how many are linked below it
* `Audit.Enabled` in the configuration of the domain, `$true` by default: the audit log is on unless an administrator of the domain turns it off in **Settings**

### Fixed

* The times of the audit log were read in the time zone of the computer, off by its offset: `ConvertFrom-Json` turns them into local dates itself

### Changed

* The documentation shows the lab of Windows as the one of Samba: the page of the lab compares both domains (tiers, groups, delegation, workflow, central shares, log of the system), with screenshots of the console and of the audit log on Active Directory and of the events of HGPM in the Event Viewer; the screenshots of the Settings window and of the audit log taken again
* The actions of the audit log listed in the documentation are all those the module writes (`InstallAdmx` and the password policies added)

* The screenshots of the approval workflow (the console of a Tier 1 technician, its new GPO, its approval, the GPO approved) taken again, in English and French: the header of the console without the Policy Analyzer button

## 0.1.11 - alpha

### Added

* Write a rule set in a GPO of the domain, as `LGPO.exe /p` applies one to a computer, on Active Directory and Samba AD: `Import-PSGPOPolicyRuleSet`, and **Write in a GPO...** in the Policy Analyzer window. The registry settings, security template and advanced audit policy of the set merged in the GPO (or in place of its own with `-Replace`), the client-side extensions they need declared (those the set lists included), the GPOs of the set chosen, the GPO backed up first, created when needed, the change audited (`ImportPolicyRuleSet`); checked on a Samba domain, the GPO read back
* The GPOs that apply to a domain or an OU as a rule set, by precedence as the Group Policy Inheritance tab of GPMC orders them (enforced links first, block inheritance, disabled links and GPO status): `Get-PSGPOPolicyRuleSet -Container`, and *The GPOs that apply to a domain or an OU* in the Policy Analyzer window. Each setting has the value that wins, the details list each GPO with its precedence; a `**delvals.` of higher precedence clears the values of its key
* The effective state of this computer for the settings of rule sets, as **Compare to Effective State** of Policy Analyzer (Windows only): `Get-PSGPOPolicyRuleSet -EffectiveState`, and **Compare to effective state** in the Policy Analyzer window, which saves it in the folder as `EffectiveState_<computer>_<date>.PolicyRules`. The registry of the computer and of the user (the security options and the startup of the services included), the other security settings (`secedit /export`) and the advanced audit policy (`auditpol /backup`); those two need PowerShell run as an administrator, the settings not read are counted. Checked on Windows 11 against the Windows 11 v26H2 baseline

### Changed

* The launcher shows its four tiles on one line
* The launcher has a list of languages (English, Français): its texts change at once, the tools opened after are in that language, and `Start-HGPM` starts on it the next time (`-Language` still chooses another one)
* The documentation groups the features as the tiles of the launcher: a page for the launcher, a section for each console (Group Policy Management, Password Settings), the WMI Filter Creator and Policy Analyzer under Tools, and the tile of each one at the top of its page
* The GPO console no longer has a **Policy Analyzer** button: the launcher and `Show-PolicyAnalyzerAvalonia` open it
* **Backups...** of the Policy Analyzer window, and `Get-PSGPOPolicyRuleSet -GpmcBackupPath` (alias `-BackupPath`), read the backups of HGPM too: their folder (the newest backup of each GPO), the folder of a GPO, one backup or its `Files` folder

### Fixed

* The title of a tile of the launcher on two lines (Group Policy Management) went to the left once the pointer left the tile
* The window of the ADMX files, the configuration window and the editor of a PSO did not follow the theme of the session: they open on it, and follow it while open

## 0.1.10 - alpha

### Added

* Policy Analyzer, as in the Security Compliance Toolkit of Microsoft, on Windows and Linux, with the same `.PolicyRules` files: `Get-PSGPOPolicyRuleSet` reads them (the security baselines of Microsoft) or makes a rule set from GPOs of the domain, backups of HGPM or of GPMC, the file `GPO2PolicyRules.exe` makes, byte for byte; `Compare-PSGPOPolicyRuleSet` compares sets setting by setting, a column per set (conflicts, differences, duplicates and `***CONFLICT***` in a set, lists of accounts in any order, `REG_DWORD` and `REG_SZ` told apart, the policies of the ADMX and the security settings by name); `Export-PSGPOPolicyRuleSet` saves a `.PolicyRules` file Policy Analyzer and `LGPO.exe /p` read, several sets merged; `Export-PSGPOPolicyRuleComparison` writes the comparison as an Excel workbook with the colours of Policy Analyzer, without Excel nor any module. A documentation page, Policy Analyzer
* `Show-PolicyAnalyzerAvalonia`, the **Policy Analyzer** window, a tool of its own (a tile of the launcher, and the button in the header of the GPO console, which gives it its domain); without domain nor ADMX files, the domain read the first time its GPOs are asked for: the `.PolicyRules` files of a folder (`Documents\PolicyAnalyzer` by default, as Policy Analyzer), GPOs of the domain and GPMC backups as rule sets; the comparison of those checked, a column per set with the colours of Policy Analyzer, sorted and filtered (only the differences, only the conflicts, a search), the details of a setting (where GPMC shows it, the value of each GPO, its explanation); a set saved as `.PolicyRules`, the comparison exported to Excel

* `Start-HGPM` opens a launcher: a tile for each console of HGPM (Group Policy Management, Password Settings, WMI Filter Creator), a click opens it in the language of the launcher; several consoles can be open at once

* The **WMI filter creator**, `Show-WmiFilterCreatorAvalonia`, on Windows and Linux: a WMI filter written from more than sixty ready-made queries (operating system and its versions up to Windows 11 26H2 and Windows Server 2025, edition, architecture, language, domain and name, hardware, virtual machines of Hyper-V, Azure, VMware, VirtualBox, KVM, Nutanix, Xen and EC2, TPM, BitLocker, VBS, antivirus, IP subnet, gateway, time zone, programs, services, updates, roles, files, time), each with its parameters, its pitfalls and its source (Microsoft Learn first), or from a query builder (25 classes, their properties and known values); each query checked as it is typed (WQL syntax, namespace of the class, costly classes), the filter tested on the computer as Windows evaluates it, exported to a `.mof` file in the format of GPMC, a `.mof` file opened, the filter created in the domain. A documentation page, WMI filter creator
* `Get-PSGPOWmiQueryTemplate` gives the ready-made queries of the creator, their parameters filled; `Test-PSGPOWmiFilter` tests a WMI filter (queries, a filter of the domain, a `.mof` file) on this computer or another one, as Windows evaluates it; `Export-PSGPOWmiFilter -InputObject` exports a filter written without a domain

### Changed

* The theme chosen with **Dark mode** / **Light mode** in a window of HGPM is the one of all of them, those open and those opened after: the launcher, the GPO and PSO consoles, the WMI filter creator
* The central store of the domain is used by default when it holds ADMX files, as GPMC: the window that asks for the ADMX files selects it, before the folder chosen last, and says it is the central store; `Initialize-PSGPOAdmx` without `-Path` loads it (Windows, and the SYSVOL of a Samba domain controller)

### Fixed

* A `Registry.pol` with an entry without data (a key created without value, as the `Safer` key of the security baselines) could not be written
* On Windows, the windows of the consoles (ADMX files, GPO console, PSO console) opened behind the terminal that started them: they now open in front

## 0.1.9 - alpha

### Added

* Delegation of the WMI filters, as GPMC: a **Delegation** tab on WMI Filters (who creates filters: Creator owner, Full control) and on each filter (who changes it: Edit, Full control), and `Get-PSGPOWmiFilterPermission`, `Set-PSGPOWmiFilterPermission`. The ACEs are those the GPMC API writes, checked both ways on a Windows domain; the filters inherit the full control of WMI Filters. Audited as `SetWmiFilterPermission`

* Export and import WMI filters as `.mof` files, as GPMC does: **Export...** on a filter, **Import...** on WMI Filters, and `Export-PSGPOWmiFilter`, `Import-PSGPOWmiFilter`. The format is the one of GPMC (UTF-16, `MSFT_SomFilter` and its `MSFT_Rule`), checked on a Windows domain both ways: Windows creates a filter again from a file of HGPM, HGPM imports a file of Windows that GPMC then reads. An imported filter gets a new Id; the console imports a file of one filter, the command all of them
* Give a WMI filter to a GPO from the filter, **Use it in a GPO...**, and from the details of the GPO, its **WMI filter** list, as the Scope tab of GPMC
* The WMI filters keep their author and dates (`msWMI-Author`, `msWMI-CreationDate`, `msWMI-ChangeDate`), as the `.mof` files hold them

* Rename a GPO, as GPMC: **Rename...** in the context menu of a GPO or of a link to it, or F2 in the tree, and `Set-PSGPO -NewName`. Only its display name changes (its GUID, SYSVOL folder, links, backups and filtering groups are kept); the name of another GPO, or a GPO renamed in the domain meanwhile, is refused. Audited as `RenameGpo`
* Rename a WMI filter with **Rename...** (or F2) in its context menu, and **Edit this WMI filter** in its details
* Delete a GPO of the recycle bin for good: **Delete for good...** on a GPO of Deleted GPOs, and `Remove-PSGPOBackup`, deletes all its backups, the templates made from it too, after a confirmation that counts them. Refused for a GPO still in the domain. Audited as `RemoveDeletedGpoBackup`
* The editor of a GPO says when its status disables the part being edited: its settings are saved, but nobody applies them

### Changed

* A documentation page, WMI filters and Linux clients: how a Windows computer evaluates a WMI filter, and what a Linux computer joined with Samba applies of a GPO (read in the code of Samba 4.22): it ignores the WMI filters, the GPO status and the *Apply Group Policy* right (only Read counts), and applies only the extensions of Samba (sudoers, scripts, messages, smb.conf, firewalld, Firefox, Chromium, GNOME, certificates, drive maps, VGP...); how to target or keep away the Linux computers
* The console, the help and the documentation say a WMI filter is true when each of its queries returns something (they said one of them): the queries are joined with AND, as Windows evaluates them
* The History tab names the versions of each node, `computer 3, user 0`, instead of `version 3 / 0` that read as a fraction

## 0.1.8 - alpha

### Added

* `View.ShowUnmanaged` in the configuration of the domain: `$true` (the default) shows every account the whole domain, what it does not manage greyed; `$false` shows each account only what it manages (the OUs where it links GPOs with their parents as the path to them, the GPOs it edits or that are linked there), and an account without delegation sees nothing. The console builds its tree again once the Settings window saved it

## 0.1.7 - alpha

### Changed

* The GPO console shows every account the whole domain, as GPMC: every OU, link and GPO. What the account does not manage (its delegations) is greyed and offers no action; it reads it. An account without any delegation reads the domain: the details say Delegation: None, the status bar (read only)

### Fixed

* New WMI Filter, Edit WMI filter and Delete WMI filter are offered only to an account the domain allows to (allowedChildClassesEffective of CN=SOM,CN=WMIPolicy,CN=System, allowedAttributesEffective of the filter); the commands refuse the others

## 0.1.6 - alpha

### Added

* The import of the module says its version, and, when the PowerShell Gallery has a newer one, the command that installs it (Update-PSResource, or Install-PSResource for a module not installed from the Gallery). The Gallery is read at most once a day (UpdateCheck.json in the local data folder of the user) and 8 seconds at most, never in a CI, a session started with -NonInteractive, or with PSGPOTOOLS_SKIP_UPDATE_CHECK=1; without network, the version only
* The Delegation tab of the GPO console gives the level Read and apply too: the account reads and applies the GPO (Apply Group Policy), as Set-PSGPOPermission -Permission GpoApply. The level is named Read and apply in the tab (GPMC: Read (from Security Filtering)). An Applies badge marks every account of the Delegation tab that applies the GPO, whatever its level (an editor in the security filtering, for instance)
* The status bar of both consoles (Show-GPOManagerAvalonia, Show-PSOManagerAvalonia) shows the version of HGPM with a dot: green when it is the latest of the PowerShell Gallery, orange when a newer one is there (its tooltip gives the command that installs it), grey when the Gallery was not read
* The consoles in French show the names of the security settings and options, of the preferences (types, items, their properties) and the descriptions of the configuration in French, from Resources/Strings/Catalogs/fr-FR.psd1 (683 names, those of the French Group Policy editor); the Settings and History tabs show their reports in French, the registry values and preview of the policy editor too. The commands and their reports stay in English
* The policy editor shows the tree of the Group Policy editor: Computer Configuration and User Configuration, each with Policies (Windows Settings > Security Settings, Administrative Templates and the ADMX policies under it) then Preferences
* The policy editor edits the advanced audit policy: Security Settings > Advanced Audit Policy Configuration > Audit Policies, the 60 subcategories of Windows in their 9 categories, written to Machine\Microsoft\Windows NT\Audit\audit.csv with the extension Audit Policy Configuration, as the Group Policy editor does (applied by a Windows member, checked with auditpol); the Settings and History tabs and the backups show it
* The policy editor edits the restricted groups: Security Settings > Restricted Groups, the groups of [Group Membership] in GptTmpl.inf with their members (or not defined) and the groups they are a member of, as the Group Policy editor writes them (applied by a Windows member); the Settings tab lists them instead of their raw keys
* The policy editor edits the public key policies: Security Settings > Public Key Policies, the certificate stores of the Group Policy editor for the computers (Encrypting File System, BitLocker Drive Encryption and its Network Unlock Certificate, Trusted Root, Enterprise Trust, Intermediate, Trusted Publishers, Untrusted Certificates, Third-Party Root, Trusted People) and the users (Enterprise Trust, Trusted People): their certificates listed, imported (.cer, .crt, .pem) and deleted, in Registry.pol as [MS-GPEF] describes them, with the EFSBlob of the EFS recovery agents (applied by a Windows member); the Settings tab lists them instead of extra registry settings
* A WMI filter can be changed: Edit WMI filter... in the context menu of a filter of the GPO console, and `Set-PSGPOWmiFilter` (-NewName, -Description, -Query, -Namespace). Its name, description and queries change in place, as GPMC edits a filter: the GPOs linked to it keep it; refused if the filter changed in the domain meanwhile. In the form, a query of another namespace is a line namespace: query

### Fixed

* In French, the title of the policy tree no longer runs over the check box Configured settings only, and a long name of the details of the console wraps instead of running over its value
* The name of the security option on PKU2U authentication ended with two line breaks
* Without network, the import and the consoles no longer wait for the PowerShell Gallery each time: a failed check is kept for an hour; the Gallery is waited 8 seconds at most (3 seconds were too short for a first connection)

## 0.1.5 - alpha

### Added

* `Test-PSGPOUpdate`: tells whether a newer version of HGPM is published on the PowerShell Gallery (Find-PSResource), comparing the version loaded with the latest as semantic versions (a prerelease before its release; the prereleases counted when the version loaded is one, or with -Prerelease), and gives the command that installs it (Update-PSResource, or Install-PSResource for a module not installed from the Gallery); -Quiet returns $true or $false. Documentation: Getting started > Installation > Updates

### Changed

* The icon of the module on the PowerShell Gallery (IconUri) is the logo of HGPM at 85 x 85 pixels with a transparent background, as the Gallery recommends (docs/assets/logo/hgpm-85.png)
* Documentation: the module is installed with PSResourceGet (`Install-PSResource -Name HGPM -Prerelease`, `Update-PSResource`), the module of PowerShell 7.4 that replaces PowerShellGet (`Install-Module`); the PowerShell Gallery is the first way in the installation page and in the README

## 0.1.4 - alpha

### Changed

* The Project Site of the module on the PowerShell Gallery is the documentation site (ProjectUri), and its icon the logo of HGPM (IconUri)
* The data files of the languages of the interface hold more than 500 texts: read with `-SkipLimitCheck`
* The "Edit" links of the documentation site open the pages on master; the technical pages (architecture, user interface, tests) and the first steps cover the console of the password policies

### Added

* `Show-PSOManagerAvalonia`: a second console, for the fine-grained password policies (password settings objects, PSO), as the Active Directory Administrative Center manages them, for Windows and Samba AD (4.9 and later) domains, from Windows and Linux, over LDAP. Its Password Settings view lists the PSOs by order of priority with the password policy of the domain; New, Properties and Delete open the fields of "Create Password Settings" (precedence, minimum length, history, complexity, reversible encryption, minimum and maximum ages, lockout until a duration or until an administrator unlocks the account, protection from accidental deletion, description, Directly Applies To with a search of the users and groups), checked as the domain controllers check them. Its Resultant Password Settings view shows, for a user or a group, every PSO that concerns it (directly, or through which groups, nested ones included) by order of priority, the one that applies and why the others do not; the domain controller has the last word for a user (msDS-ResultantPSO). The groups that pass a PSO on follow the domain controller: global security groups for Windows, every security group but the built-in ones for Samba AD. Sample policies when no domain is discovered, the interface in French, the changes in the audit log, a change refused when another console made one meanwhile
* The commands of the PSOs: `Get-PSGPOFineGrainedPasswordPolicy`, `New-`, `Set-` and `Remove-PSGPOFineGrainedPasswordPolicy`, `Add-` and `Remove-PSGPOFineGrainedPasswordPolicySubject`, `Get-PSGPODefaultPasswordPolicy` and `Get-PSGPOResultantPasswordPolicy`
* Documentation: Features > Password policies, and the workflow "Password policies of the tiers" on the groups of the lab, step by step with the screenshots of both views and of the window of a PSO, in English and in French

## 0.1.3 - alpha

### Changed

* The module is named HGPM (`Install-Module HGPM`, `Import-Module HGPM`, the folder `HGPM` with `HGPM.psd1`): the name PSGPOTools is taken on the PowerShell Gallery by its first versions. The commands keep their names (`Get-PSGPODirectory`...), and so do the data: the configuration of the domain in `SYSVOL\<domain>\PSGPOTools`, the backups and their formats, the folders of the user, the variables `PSGPOTOOLS_*`, the repository and the documentation site

### Added

* The logo of HGPM (Resources/hgpm.png): the icon of every window (title bar, task bar) and the image of the header of the console; the header trims its title and subtitle (the whole subtitle in its tooltip) so that its buttons always keep their place in a narrow window. The screenshots of the documentation show it
* Documentation: enabling the approval workflow of the domain step by step in the Settings window (Workflow.Enabled, Workflow.Creators with the groups of the scripts of the lab), with its screenshots, those of the French pages in the French interface
* The scripts of the lab, shown and downloadable in Getting started > The lab: `New-PSGPOTierLab.ps1` creates the tiering of hardenbox.labo in any domain (its distinguished name read from the domain controller): OU=Tier 1 (Servers, Groups), OU=Tier 2 (Workstations, Users, Groups), the groups GPO-Tier1-Admins and GPO-Tier2-Admins, and the technicians tiers1 and tiers2 with the password of the lab; `Grant-PSGPOTierDelegation.ps1` delegates finely to each group the links of GPOs to the OUs of its tier and the creation of GPOs through the approval workflow (Initialize-PSGPOWorkflow), never Group Policy Creator Owners, checking the workflow before any change. a version for Windows (LDAP with the identity of the session, System.DirectoryServices: no RSAT, Active Directory or Samba AD) and one for Linux (samba-tool with Kerberos), in tabs; both can run again, with -WhatIf; the Linux ones run twice by the CI against its Samba domain
* `Install-PSGPOAdmx`: the ADMX files are not in the module (nor in its package of the PowerShell Gallery); the command downloads those of the repository (`sources/PolicyDefinitions`: 236 `.admx` files, 22 languages) from GitHub at the tag of the version of the module, with the languages chosen (`-UICulture`, by default en-US and the language of the session) or all of them (`-AllLanguages`), each set checked against the SHA-256 the module pins before anything is written. Into a folder (next to the module, else the data folder of the user, where the console finds them), or with `-CentralStore` into the central store of the domain (`SYSVOL\<domain>\Policies\PolicyDefinitions`, through the share on Windows and smbclient on Linux), the ADMX files of other products kept
* Publication on the PowerShell Gallery, only for a tag of a version (`v0.1.3-alpha`), never for a commit: the Release workflow runs every test on the tagged commit, then `CI/04_Publish.ps1` checks that the tag is the version of the manifest, that `CHANGELOG.md` has its section and that the gallery does not have it yet, publishes the module (without the Avalonia runtime) with the secret `PSGALLERY_API_KEY` of the environment `psgallery`, and creates the release of GitHub with the notes of the version
* The help of each public command on the documentation site (Reference > Commands, in English and French): its synopsis, syntax, description, parameters, examples and outputs, written from its help by `CI/Update-CommandReference.ps1`; the first `.LINK` of each command is its page, which `Get-Help <command> -Online` opens. The release notes of the manifest point to the Changelog page of the site
* Import of GPOs with a migration table, as "Import Settings" of GPMC and the import of AGPM into an existing GPO: `Import-PSGPO` and "Import Settings..." in the context menu of a GPO replace its settings with those of a backup of GPMC (`Backup-GPO`: bkupInfo.xml, Backup.xml, DomainSysvol) or of PSGPOTools, of this domain or another, the GPO backed up first, its links, permissions, status and WMI filter kept. A migration table (.migtable, read and written as the Migration Table Editor of GPMC: User, Computer, LocalGroup, GlobalGroup, UniversalGroup, UNCPath, Unknown; Same As Source, by relative name, none, or a destination) maps the accounts and UNC paths of the security settings (user rights, restricted groups, SDDL), of the preferences, scripts and folder redirection; the administrative templates are copied as they are, as GPMC does. -Exclusive requires every reference in the table; a destination that cannot be found stops the import before any change. `Get-PSGPOGpmcBackup`, `Get-PSGPOMigrationEntry`, `New-PSGPOMigrationTable` (Populate from Backup) and `Get-PSGPOMigrationTable`. Tested with backups and a table made by GPMC on Windows
* Permissions of an existing GPO, as the Scope and Delegation tabs of GPMC: a Delegation tab lists the security filtering and every account of its permissions with its level (Read, Read from Security Filtering, Edit settings, Edit settings + delete + modify security, Custom; inherited or not), adds and removes an account from the security filtering, sets or removes the level of an account, and says when no computer can read the GPO anymore (MS16-072). `Get-PSGPOPermission` and `Set-PSGPOPermission -Permission / -SecurityFiltering` do the same in scripts. A change reads the DACL of the GPO again, writes it, then gives its SYSVOL folder and everything in it the ACL derived from it; it goes to the audit log; a GPO waiting for its approval is refused
* The configuration of the domain is created at the first start of the console by an administrator of the domain (Domain Admins, Enterprise Admins or Administrators, read in the groups of the account), empty: every setting has its default. Settings is greyed for any other account, without a domain and for a directory that cannot be written; saving no value writes an empty configuration instead of removing the file
* The console in French: the texts of the interface come from Resources/Strings/<culture>.psd1 (fr-FR, with the words of the French GPMC), the English text being the key and the fallback. `Show-GPOManagerAvalonia -Language` chooses the language, by default the one of the PowerShell session; the commands and their errors stay in English
* WMI filters, as GPMC: a WMI Filters container in the tree (each filter with its description, queries and the GPOs using it; New WMI Filter... and Delete WMI filter... in the context menus), read from the domain (msWMI-Som of CN=SOM,CN=WMIPolicy,CN=System, gPCWQLFilter of the GPOs), shown in the details of a GPO, set from its context menu (WMI Filter) or `Set-PSGPO -WmiFilter / -NoWmiFilter`; `Get-PSGPOWmiFilter`, `New-PSGPOWmiFilter`, `Remove-PSGPOWmiFilter` (refused while a GPO of the domain uses it). The backups keep the filter of a GPO, the drift shows its changes, and a restore links it again
* Audit log: each change a domain accepted, from the console or a command (GPOs, links, inheritance, status, files of a GPO, restore, deletion, approval, filtering groups, configuration), is a JSON line, never rewritten: when, account, computer, domain controller, action, target and details (the SHA-256 of a saved file, the permissions removed at an approval...). In `Audit.Path` of the configuration of the domain (a share, for every console), else the folder Audit of the backups; `Get-PSGPOAuditLog` reads it
* Refresh (F5) in the Group Policy Management view: the domain read again from the same domain controller with the same account, the tree keeping what is expanded and selected
* Links and inheritance as GPMC changes them: Enforced, Link Enabled, Move link up / down in the context menu of a link, Block Inheritance in the context menu of the domain and of an OU, and GPO Status in the context menu of a GPO; `New-PSGPOLink`, `Set-PSGPOLink`, `Remove-PSGPOLink`, `Set-PSGPOInheritance` and `Set-PSGPO -Status` do the same in scripts (`-Target`: a distinguished name, the domain, or the name of an OU). Each change reads the `gPLink` (or `gPOptions`) again, sends only what changes, and writes it in one request that removes the value read: a change another console made meanwhile is kept, and the objects of the links stay those the window or a script holds
* Configuration of PSGPOTools for the domain, in a PowerShell data file: Resources/Configuration.psd1 of the module (every setting with its default, commented), and over it the configuration of the domain, SYSVOL\<domain>\PSGPOTools\Configuration.psd1 on the domain controller the console reads, with the settings it changes: the same for every console of the domain, written only by its administrators (SYSVOL), never a configuration of the user, and no local file to say where it is. Read as data and checked (a wrong one is reported and left out). It sets what the window proposes for a new GPO: its name and status, and its security filtering groups (created or not, container, prefixes, scope Global / DomainLocal / Universal, descriptions), and the labels of the approved versions and of the templates. `Get-PSGPOConfiguration` shows it
* Settings window of the console: every setting with its value, its default and where it comes from; a value is set (created or changed) or removed (the default applies again), checked before it is kept, and Save writes the configuration of the domain, refused to an account that is not an administrator of the domain; a directory that cannot be written shows it without saving it
* GPO creation from Windows with the Group Policy Management tools of RSAT (New-GPO, on the domain controller of the directory), and the security filtering groups from Windows: the ACL of the SYSVOL folder set through its UNC path, without the ACEs of the extended rights as GPMC does
* Approval workflow of the GPOs, with the rights of the domain only (Workflow in the configuration of the domain: Enabled, Approvers, Creators, ApprovedOwner, CreatorRights). The role of the account is read in its groups (tokenGroups). `Initialize-PSGPOWorkflow` (by an approver) delegates the creation of GPOs to the groups of creators without Group Policy Creator Owners: create groupPolicyContainer objects in CN=Policies, list, read and create folders in the Policies folder of SYSVOL, CREATOR OWNER full control of what it creates; it says what is there and what is missing, and adds it with -Apply. A GPO a creator makes waits for its approval: it applies to nobody ("Apply Group Policy" removed), the groups of creators of its creator edit it, its rights set on every file of its folder while the creator owns them (Samba only changes the POSIX ACL of a file for its owner); a workflow that cannot be read stops the creation of GPOs. `Approve-PSGPO`, and "Approve..." in the window for an approver: the GPO, the containers it holds, its SYSVOL folder and every file in it are owned by the owner of the approved GPOs (an owner can always change the permissions), the ACEs of the creator and of the creators are removed, the groups of creators read it or still edit its settings (each change then differs from its approved version), it applies to the group chosen and is denied to another, and it is backed up as its approved version. The approver can create the security filtering groups of the GPO there (`Approve-PSGPO -CreateFilteringGroups -GroupContainer`, a check box in the window), as the New GPO form does: the GPO applies to APPLY_<GPO> and is denied to DENY_<GPO>, and is not approved when they cannot be created; the groups APPLY_<GPO> and DENY_<GPO> that exist already are proposed. A creator is not offered the groups at the creation: a GPO waiting for its approval applies to nobody. A pending GPO shows "(waiting for approval)" in the tree, its state and owner in its details; the details of the domain show the role of the account
* Deletion of a GPO, as GPMC "Delete": its links in the domain first (refused when the account cannot delete one of them), then the GPO, its container and its SYSVOL folder (Remove-GPO of RSAT on Windows, samba-tool gpo del on Linux), checked gone; the Default Domain Policy and the Default Domain Controllers Policy are never deleted. `Remove-PSGPO`, and "Delete GPO..." in the context menu of Group Policy Objects, both backing the GPO up first, its last backup saying when and by whom it was deleted
* Recycle bin of the GPOs, from their backups: "Deleted GPOs" in the tree and `Get-PSGPOBackup -Deleted` list the GPOs deleted from the domain, and `Restore-PSGPO` (or "Restore..." in the window) creates one again from its backup: a new GPO (new GUID from the domain) with its name, settings, status and client-side extensions, linked again where it was with -RestoreLink when its security filtering was Authenticated Users and its links enabled (its security filtering is not restored: it says so); the new GPO is backed up at once, saying where it comes from
* Templates of new GPOs: the backups with the template label of the configuration (Backup.TemplateLabel, 'Template' by default; a check box in the notes of a backup) are proposed in "Start from" of the New GPO form, and `New-PSGPO -Template`: the new GPO starts with their settings, checked against their SHA-256, whatever domain they come from. `New-PSGPO` creates a GPO, empty or from a template, with its status
* Notes of the backups: a comment (why the GPO changed, the ticket of the change) and labels, kept in notes.json beside the backup (its manifest and files do not change, so a restore still checks them), with who changed them and when; `Backup-PSGPO -Comment -Label -Approve`, `Set-PSGPOBackup` to change them later, `Get-PSGPOBackup -Label / -Approved`. The backup made before a restore says so in its comment
* Approved versions and drift, as the uncontrolled changes of AGPM: the newest backup with the approved label of the configuration (Backup.ApprovedLabel, 'Approved' by default) is the approved version of the GPO; `Get-PSGPODrift` compares each GPO to it setting by setting (InSync, Drifted with the changes, NotApproved), whoever changed it and with what tool
* History tab: a comment for the next backup, the labels of each backup under its node and its comment as tool tip, the approved version in green, the notes of the selected backup to change (comment, labels, approved version), and over the timeline whether the GPO is its approved version or what changed since
* "Link an Existing GPO..." in the context menu of the domain and of the OUs the account can link to, as GPMC: the GPOs of the domain not linked there yet, searched by name; the link is added last (lowest precedence)

* The Avalonia runtime of the window is installed on its first opening, for the runtime of the computer (win-x64, win-arm64, linux-x64, linux-arm64, osx): the 21 NuGet packages of Resources/AvaloniaPackages.json, downloaded from nuget.org and each checked against its pinned SHA-512 (the hash of the nuget.org catalog) before anything is extracted, then put in place at once; in the module when it can be written to, else in the data folder of the user. PSGPOTOOLS_AVALONIA_NO_DOWNLOAD=1 forbids the download; Get-AvaloniaBinaries.ps1 installs it beforehand, or for another computer

* Group Policy Preferences ([MS-GPPREF]): the policy editor has, for the computers and the users, Preferences > Windows Settings and Control Panel Settings with the 21 preference types (Resources/Preferences.json: their file, elements, CLSIDs and client-side extensions from [MS-GPPREF] 1.9 and 2.2.1). The items of the GPO are listed in their order and created, edited, moved and deleted with a form generated from their type, for the 35 item types of the 21 preference types: Drive Maps, Environment, Files, Folders, Ini Files, Registry, Network Shares, Shortcuts, Data Sources, Devices, Local Users and Groups (with their members), Printers (shared, TCP/IP, local), Services, and Folder Options, Network Options, Power Options, Regional Options, Start Menu whose fields come from their [MS-GPPREF] schema; what an item holds as XML (the Task Scheduler definition of a scheduled or immediate task, the Reg values of Internet Settings, the elements of an application) is edited as XML, checked before it is written, a valid task given as a start. The common options of every item: description, continue after an error, user context, remove when no longer applied. The XML is read and written with System.Xml as GPMC writes it (clsid, uid, changed in UTC, image of the action), keeping what the console does not edit (item-level targeting, unknown attributes); the file is written in Preferences of the GPO, its version increases and the extension is declared with its tool, and under the null extension as GPMC does
* Passwords are never written in preferences: the cpassword attribute is encrypted with a key Microsoft published, readable by every user of the domain (MS14-025); an item that stores one is reported, and its password kept as it is
* The Settings tab, the backups and the history show the preference items, compared item by item (by their uid, the XML they hold by its hash)
* The preferences have their own icons and colour in the tree of the editor (Fluent UI icons toolbox and wrench)

* Backups of GPOs: `Backup-PSGPO` keeps the files of the SYSVOL folder of each GPO and a manifest (versions, status, security filtering, links, client-side extensions, SHA-256 of each file) in <root>/<GPO name> {<GUID>}/<last change>/, only when the GPO changed since its last backup; `Get-PSGPOBackup` lists them; `Compare-PSGPOBackup` tells what changed between two backups setting by setting (policies by category path, security settings, other files, status, security filtering, links), Added, Removed or Changed with the value before and after. From Windows and Linux, against Windows and Samba domain controllers
* `Restore-PSGPO`: puts a GPO back as a backup has it, like GPMC Restore-GPO (its files, the files the backup does not have deleted, its status and client-side extensions; its version increases in both scopes), after checking the files of the backup against their SHA-256 and backing up the GPO as it is now; its links and permissions do not change
* History tab of a GPO: its backups as a timeline, as a git graph (oldest on the left, the GPO now when it changed since its last backup), what changed at the selected one, Back up now / Back up all GPOs, and Restore this version once confirmed

* Delegation (RBAC): the console shows what the account it reads the domain with manages, from the delegations of the domain (the attributes and classes it may write, allowedAttributesEffective and allowedChildClassesEffective). A Tier 1 or Tier 2 technician sees the OUs where it links GPOs, their parents greyed as the path to them, and the GPOs it edits or that are linked to its OUs; the menus offer only what it may do (create, link, edit, delete a link), and the directory refuses the rest before asking the domain. A domain administrator sees everything. This is not a security boundary: the permissions of the domain are
* The account the directory is read with ("Who am I?", RFC 4532) in the title, the status bar and the details of the domain, with the rights of the account in the details of each OU and GPO
* `CI/New-TierDelegationLab.ps1`: builds a tiered delegation lab in a test domain (OU=Tier 1 and OU=Tier 2, their delegated groups with "Link GPOs" on their OUs, a GPO per tier they edit)

* `Show-GPOManagerAvalonia` asks for the ADMX files when none is loaded: a window proposes the PolicyDefinitions folders found on this computer (the central store of the domain on Windows, the folder chosen last, the folder of Windows, the SYSVOL of a Samba domain controller, the copy next to the module) or another one (typed, or picked with the folder picker of the system), and the language of its ADML files; it loads them and remembers the choice for the next time (settings.json in the configuration folder of the user). The console does not open without them; `-PolicyDefinitions` and `-UICulture` load a folder without asking
* `Initialize-PSGPOAdmx` detects the language from the names of the language folders of PolicyDefinitions when `-UICulture` is not given: the language of the session, else the same language in another country, else en-US, else the only one there is; it asks for `-UICulture` when several languages remain

* Security filtering in the details of a GPO, as the Scope tab of GPMC: who applies it and who is denied it (the "Apply Group Policy" extended right of its DACL), by name; read for every GPO with the domain, in one search, the names resolved in the domain
* Deleting a link from the context menu of a link, once confirmed, as GPMC: the GPO itself is kept, the following links move up one link order; the gPLink is removed with the last link, as samba-tool gpo dellink does, and the change is refused when the links changed in the domain meanwhile

* New GPO: its GPO status (computer settings only, user settings only), written to the flags of the group policy container as samba-tool gpo create has no option for it; and optionally its security filtering groups APPLY_<GPO> (only its members apply the GPO) and DENY_<GPO> (its members never apply it), global security groups created in the users container or an OU. Authenticated Users keep reading the GPO (MS16-072); the ACL of its SYSVOL folder is derived from the directory one as samba-tool does, so that samba-tool gpo aclcheck finds them consistent. A GPO whose filtering failed is not linked, and the window says what was done and what failed
* `GPOToolsSecurityDescriptor`: security descriptors read and written byte for byte on any platform (the ACL classes of .NET are Windows-only), with their SDDL and the SYSVOL ACL of a GPO derived from its directory ACL

* Policy editor on a GPO: "Configured settings only" shows only the policies its Registry.pol files configure and the security settings its GptTmpl.inf defines, their folders expanded; it combines with the search
* Security settings of a GPO (GptTmpl.inf, [MS-GPSB]): read and written byte for byte (`GPOToolsSecurityTemplate`), with a catalog of 189 settings as the Group Policy editor shows them (password, account lockout and Kerberos policies, audit policy, user rights assignment, security options, event logs). Edited in the policy editor under Machine > Windows Settings > Security Settings ("Not Defined" / "Define this policy setting", the value checked against its range or choices) and listed in the Settings tab; saving increases the computer version and declares the Security client-side extension. Checked on a Samba 4.22 domain controller, which reads back the file (samba-tool gpo manage security list)
* `CI/Update-SecurityOptionCatalog.ps1` generates the catalog of the security options stored as registry values from the catalog of Windows (SeCEdit Reg Values, or sceregvl.inf)
* GPO creation in the domain (samba-tool gpo create against the domain controller of the directory: group policy container, SYSVOL folder and its permissions) and GPO links written to the gPLink of the domain or OU over LDAP, with the lowest precedence; the links are read again before writing and the change is refused when they changed meanwhile
* Registry.pol read and written byte for byte on any platform (`GPOToolsRegistryPol`): header, entries of every type, **del. / **delvals. deletions
* Setting of a policy read from and written to a Registry.pol: state and option values (Get-PSGPOPolicyState), and a new setting replacing only the entries of the policy (Set-PSGPOPolicyState); checked on every policy of the Windows ADMX set (written, read back and cleared, enabled and disabled)
* Policy editor on a GPO: each policy shows the setting its Registry.pol holds, and Apply saves it in SYSVOL (smbclient with Kerberos on Linux, UNC path on Windows), increasing the version of the GPO in GPT.INI and in the directory and declaring the Registry client-side extension
* GPMC-like Settings tab of a GPO: configured policies by Computer / User Configuration with their category path, state and option values, and the Extra Registry Settings
* `Show-GPOManagerAvalonia` reads the domain at launch (domain of the computer, the domain controller it runs on, or `-Server` with `-Credential` / `-UseSsl`) and opens on the Group Policy Management view; it shows why when the domain cannot be read, and the sample directory under a "demonstration environment" banner when no domain is discovered; `-NoDirectory` opens the policy editor only
* The window names the directory service of the domain controller, Active Directory or Samba AD (vendorName of the rootDSE), in its subtitle and in the details of the domain
* GUI status bar: this computer (name, system, domain controller role), its addresses, its domain and the domain controller the directory was read from
* `Get-PSGPODirectory`: reads the domain, its OUs, GPO links (gPLink by link order, enforced and disabled links, links to missing GPOs) and blocked inheritance, and the GPOs (versions, status, SYSVOL path) over LDAP, from Windows and Linux, for Windows and Samba domain controllers; Kerberos with the current identity, or a password over LDAPS only. The directory is read-only for now: the window offers no GPO creation on it
* Platform detection (private `Get-PSGPOPlatform`, kept in `$script:PSGPOPlatform`): operating system, domain of the computer, Windows or Samba domain controller (smb.conf server role), Kerberos realm, samba-tool and the native LDAP library
* Tests against a real domain controller, run when `PSGPOTOOLS_TEST_LDAP_SERVER` names one
* GUI Group Policy Management view (proof of concept): domain, OUs, GPO links by link order and the Group Policy Objects container, with a details panel (links of an OU, links and versions of a GPO) and a context menu to create a GPO (linked to the selected domain or OU, or unlinked) and to edit a GPO in the policy editor
* `Import-PSGPODirectory`: reads the domain of the view from JSON; `Samples/Directory.sample.json` describes a realistic domain (tiering, sites, servers by role, blocked inheritance, enforced and disabled links)
* GUI setting form generated from the ADMX elements and the ADML presentation, in presentation order: Not Configured / Enabled / Disabled, check boxes, drop-down lists (sorted unless `noSort`), bounded numeric boxes, text, multi-line text, editable lists (with name/value pairs for `explicitValue` lists) and explanation texts
* GUI registry preview: what the setting writes (the future Registry.pol content), refreshed on every edit, with validation messages (required, bounds, length)
* `Get-PSGPOPolicyRegistryChange` (private): registry values written for a state and the entered values, including list encoding (`valuePrefix`, `explicitValue`, `additive`) and the editor defaults flagged `Implicit`
* Complete registry model of the policies: `EnabledValues` / `DisabledValues` (enabledValue, disabledValue, enabledList, disabledList; decimal, longDecimal, string and delete values) and `Elements` (boolean, decimal, longDecimal, text, multiText, enum, list) with the schema defaults and their ADML presentation (control, label, default value, localized enum choices)
* Values that the ADMX does not write but the policy editor does (DWORD 1 when enabled, deletion when disabled) are flagged `Implicit`, to be confirmed against the GPMC
* The GUI details grid shows every registry value of the selected policy
* Linux job in the CI running every test, the GUI included (Avalonia X11 backend under Xvfb)

### Fixed

* Windows, a domain read with -Credential: SYSVOL was written with the identity of the session while the directory was written with the account given. SYSVOL is now reached with that account too, through an SMB connection to the share (as net use); a conflict with another account of the session is said, with how to close it
* Security: the approval of a GPO now rebuilds its permissions from what an approved GPO may hold (the allow ACEs of its possible owners and of CREATOR OWNER, the read of Authenticated Users and of the domain controllers), instead of only removing the ACEs of the creator and of the creators: an ACE the creator added outside the console while it owned the GPO (full control for another account, a deny ACE, OWNER RIGHTS) kept it in control of the approved GPO. Those ACEs are removed and reported (`RemovedPermissions` of `Approve-PSGPO`, a warning, the window, the comment of the approved backup); on Windows, the files of the SYSVOL folder lose their explicit ACEs and only inherit the folder
* Security: the approval writes SYSVOL first, then the containers the GPO holds, then the GPO, whose owner makes it approved: a failure left a GPO approved, and applied, with a SYSVOL folder its creator still owned. It now stays pending, and can be approved again
* Security: a pending GPO someone gave "Apply Group Policy" back to (its creator owns it) was shown as applying to nobody; the tree ("(waiting for approval, but it applies)", in red), its details and the approval form now say who it applies to, and the approval form shows where it is linked
* Security: the role of the account failed open when the server did not say which account the console used (LDAP "Who am I?") or that account was not found: neither creator nor approver, it created approved GPOs. No GPO can be created then, until it is fixed; an answer in the dn: form is resolved
* Security: the SID of the domain was taken from the owner of the approved GPOs: with a builtin group (Administrators), every GPO of Domain Admins was shown pending. It is read from the domain
* Security: an error other than a missing group, looking for the APPLY_ and DENY_ groups of a GPO to approve, made it apply to Authenticated Users; it now stops the approval
* Security: the paths of the files of a backup (manifest.json) were not checked: `..` wrote outside the GPO folder in SYSVOL (another GPO, or outside Policies) at a restore or from a template. A path outside the GPO folder makes the backup ignored, with a warning, and SYSVOL writes refuse it
* Security: `Restore-PSGPO` restored a backup of another domain on a GPO of this domain with its GUID, as the Default Domain Policy and the Default Domain Controllers Policy have in every domain; a backup of another domain is never restored (a template instead)
* Saving a setting wrote the whole file from the copy read with the GPO, without checking the GPO had not changed since: a setting another console or GPMC wrote meanwhile was lost without a word. The version of the GPO in the domain is now compared with the one read, and nothing is written when it changed
* A deleted GPO left the recycle bin even when its settings could not be restored; it now stays there
* A file the restore could not delete on Windows was kept without an error
* One damaged manifest made Get-PSGPOBackup, the drift and the recycle bin fail; it is ignored, with a warning
* `Backup-PSGPO` and `Get-PSGPODrift` skipped one of two GPOs with the same name; a GPO name with brackets (`Servers [Lyon]`) was taken as a wildcard pattern by the commands (`-Name`), matching nothing or failing: it is the name, and `*` or `?` make a pattern
* The user version of a GPO was negative from 0x8000
* `Get-PSGPOCategory`, `Get-PSGPOPolicy` and `Get-PSGPOSupportedOn` had no help
* The CI did not run on master, without a time limit, and its cache of the Avalonia runtime was not renewed when its packages changed
* The documentation said the vendorName of Samba is "Samba AD", the read mask of a file 0x1200A9 for every ACE, the tests run on Windows only, and that the status of a GPO is set at any time (at its creation only)

* The policy editor was empty without ADMX files loaded (Linux without `Initialize-PSGPOAdmx`), so the security settings of a GPO (the Default Domain Policy for example) could not be edited: they are now always shown, the breadcrumb saying that no ADMX policy is loaded
* The window froze when creating a GPO from a terminal: samba-tool gpo create asks for a password on it even with Kerberos. samba-tool and smbclient now run without standard input (samba-tool also with --no-pass) and are stopped after a time limit, with an error, instead of waiting forever
* Writing a file deeper than one folder in SYSVOL from Linux (Split-Path turned its \ into /, so smbclient created no intermediate folder)
* The registry preview wrote a value twice when an element writes the value of the policy itself (valueName without enabledValue): the element value is kept, the editor default of the policy dropped
* GUI details panels: the end of long values (distinguished names, SYSVOL paths) was cut under the right border: Avalonia measured the content of a padded scroll viewer on its full width; the padding is now a margin of the content
* GUI tests: a check of the preview position could pass without proof when the row could not be placed in the window
* GUI trees: selecting a node with a long name scrolled the tree horizontally and cut the domain and the OUs (seen on Linux); long names are now trimmed, with the full name as tooltip
* GUI: the Not Configured / Enabled / Disabled radio buttons shared a group name with those of the previously opened windows, so opening a window could run a handler of a closed one
* GUI copy to the clipboard: a failed copy is now reported with a warning instead of being silently lost
* Linux: `Get-AvaloniaBinaries.ps1 -Rid linux-x64` did not download `Tmds.DBus.Protocol`, required by Avalonia.FreeDesktop, and built its package paths with `\`
* Linux: ADML files whose case differs from their ADMX (InetRes.adml, KDC.adml, Messaging.adml, as shipped by Microsoft) and culture folders are now found on case-sensitive file systems; the .admx extension is compared case-insensitively
* GUI registry preview rows were never displayed (the DataGrid kept its header height inside the scroll viewer): the preview is now a list showing the key with its hive, the value name, the Windows type and the data, as selectable text
* GUI details: the setting form and the ADMX details are split into Setting / Details tabs, and the "Registry Key" field that showed the value name is now labelled "Value Name"
* `Show-GPOManagerAvalonia` failed with "Setup was already called" after the module was re-imported in the same session
* Policies of class `Both` (about a third of the Windows ADMX set) only existed in the User scope; they now exist once per scope, with the matching hive
* ADML paths, the Avalonia runtime path and the build no longer rely on `\` separators (Linux/macOS)
* `Initialize-PSGPOAdmx` requires `-Path` outside Windows instead of failing on `$Env:windir`
* `Get-PSGPOCategory` and `Get-PSGPOSupportedOn` never warned that nothing was loaded
* Parent categories referenced through a local prefix alias (e.g. `netcon:NetworkConnections`) were not found: Windows Defender Firewall and Preference snap-in extensions are no longer root categories
* GUI tree skipped each policy's own category: policies were shown one level too high
* GUI theme toggle assumed a light start while the window follows the OS theme
* `Get-PSGPOPolicy` without `-Scope` returned only User policies; it now returns all policies
* Category loading from `Code/` loaded no category (`[void]` cast on the pipeline input)
* Parent categories defined later in the same ADMX were silently dropped (22 orphan categories on the Windows ADMX set)
* Category presence check never matched because of a wrong overload parameter type
* `Code/` was missing the DataGrid fix and the `-Scope` parameter present only in the generated module

### Changed

* The policy editor shows Computer Configuration (Machine) first, then User Configuration, as the Group Policy editor does
* CI: PSScriptAnalyzer checks the sources (`PSScriptAnalyzerSettings.psd1`, no error and no warning allowed), and a test that every command that writes supports -WhatIf and -Confirm; `Backup-PSGPO` now does. Fixed what it found: comparisons with $null on the right, ConvertTo-Json without -InputObject, a dynamic member call, empty catch blocks, `$sender` assigned in event handlers, private functions with plural nouns
* Performance: the Settings tab of a GPO and the comparison of backups read a Registry.pol of a security baseline (380 entries) in under a second, instead of 34 s: the registry values of each policy are computed once for the loaded ADMX, and its entries found by key. Reading a domain of 2 000 GPOs sorts them once (it sorted them at each one: 140 s), and resolves the links and the OUs by distinguished name; the GPOs a delegated account sees are found in one pass over the tree
* The ADMX of Windows 11 26H2 in `sources/PolicyDefinitions` (236 ADMX files, the language folders in lower case)
* CI: a third job, `test-samba`, runs the tests that write to a domain against a Samba AD DC provisioned on the runner, with a Kerberos ticket; `CI/Invoke-Tests.ps1 -Path` runs some test files
* The build updates the exports of the manifest only when the public functions change; the manifest names this repository, its license, its changes and its authors
* README, contributing and the bug report template rewritten for the console; SECURITY.md says how to report a vulnerability and what the console relies on

* GUI icons: Microsoft Fluent UI System Icons (the Windows 11 icons, MIT license) are shipped with the module in `Resources/Icons` and drawn as vector paths, coloured by kind (OUs, blocked inheritance, links, enforced and disabled links, GPOs, User / Machine); they replace the emoji, drawn as empty boxes on Linux desktops without an emoji font
* Tests rewritten for Pester 5+, with new tests for the public functions and the Avalonia GUI (real window driven through a private test hook); `CI/Invoke-Tests.ps1` builds and runs them, also in a GitHub Actions workflow
* `Initialize-PSGPOAdmx` is about 5x faster (~20 s -> ~4 s on the Windows ADMX set): categories and ADMX namespaces are indexed, ADML strings are read through the hashtable indexer
* GUI context menu: the Enable/Disable/Create GPO placeholders (they only wrote to the console) are replaced by working copy actions (policy name, registry path, PowerShell command)
* GUI text is English only, the tree is built in linear time and a warning is shown when no policy is loaded
* Avalonia is the only GUI: the WPF `Show-GPOManager` and its notes were removed
* The manifest targets PowerShell 7.4+ (`Core` edition) and exports only the public functions
* `PSGPOTools.psm1` is no longer versioned; build it with `CI/03_Build.ps1`

## 0.01.1 - alpha

### Fixed

### Added

### Changed

- Change description manifeste

### Feature's Module

- [x] Read the principal content of ADMX and ADML files
    - [x] Categories
    - [x] SupportedOn
    - [x] Policy
    - [x] Simple Policy's key
- [x] Choice the UICulture

### Features Repository

- [ ] CI Task
    - [x] Build module
    - [ ] Test Module
    - [ ] Publish Module

## 0.01.0 - alpha

### Feature's Module

- [x] Read the principal content of ADMX and ADML files
    - [x] Categories
    - [x] SupportedOn
    - [x] Policy
    - [x] Simple Policy's key
- [x] Choice the UICulture

### Features Repository

- [ ] CI Task
    - [ ] Build module
    - [ ] Test Module
    - [ ] Publish Module

