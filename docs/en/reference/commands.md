# Commands

Each command has its page, its help with its parameters and examples: click its name.
`Get-Help <command> -Full` gives the same help in PowerShell, and `Get-Help <command> -Online` opens its
page. The commands that change the domain support `-WhatIf` and `-Confirm`. The parameters that
take an account (`-ApplyTo`, `-DenyTo`, `-Account`) complete the [well-known accounts](well-known-accounts.md)
with Tab.

## The domain

| Command | Does |
|---|---|
| [`Get-PSGPODirectory`](commands/get-psgpodirectory.md) `[-Server] [-Credential] [-UseSsl] [-Port]` | reads the domain over LDAP: its OUs, GPOs, links, the rights of the account, the configuration of the domain and its approval workflow |
| [`Import-PSGPODirectory`](commands/import-psgpodirectory.md) `-Path` | reads a domain from a JSON description (offline, demonstrations, tests) |
| [`Show-GPOManagerAvalonia`](commands/show-gpomanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-NoDirectory] [-PolicyDefinitions] [-UICulture] [-Language]` | opens the console |
| [`Get-PSGPOConfiguration`](commands/get-psgpoconfiguration.md) `[-Directory] [-Server]` | the configuration in use, and where it comes from |
| [`Show-ConfigurationAvalonia`](commands/show-configurationavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Language]` | opens the window of the configuration of the domain: each setting, its value and its default, changed and saved in SYSVOL by an administrator of the domain |
| [`Test-PSGPOHealth`](commands/test-psgpohealth.md) `[-Name] [-Directory] [-Server] [-DomainController]` | checks the GPOs as GPMC and gpotool: their folder and versions in SYSVOL, their client-side extensions, the folders without a GPO, the links, and their replication on each domain controller |
| [`Test-PSGPOSecurityPosture`](commands/test-psgposecurityposture.md) `[-Directory] [-Server] [-SystemLog]` | checks who can create, change and link GPOs beyond the Tier 0 and the workflow, and who owns the folders of SYSVOL the computers and the consoles read; the High findings to the log of the system |
| [`Get-PSGPOReplicationStatus`](commands/get-psgporeplicationstatus.md) `[-Name] [-Directory] [-Server] [-DomainController]` | compares the GPOs of each domain controller, in its directory and its SYSVOL, to the baseline, as the Status tab of GPMC |

## GPOs

| Command | Does |
|---|---|
| [`Find-PSGPO`](commands/find-psgpo.md) `[-Name] [-Id] [-LinkedTo] [-Linked\|-NotLinked] [-WmiFilter] [-Account [-Permission]] [-Extension] [-Setting] [-Status] [-ApprovalState] [-Comment]` | searches the GPOs, as the Search of GPMC |
| [`New-PSGPO`](commands/new-psgpo.md) `-Name [-Template\|-StarterGpo] [-Status Enabled\|ComputerOnly\|UserOnly] [-Comment]` | creates a GPO, empty, from a template or from a Starter GPO |
| [`Copy-PSGPO`](commands/copy-psgpo.md) `-Name -TargetName [-CopyAcl]` | copies a GPO into a new GPO of its domain, as Copy and Paste of GPMC: its settings, status, WMI filter and comment, not its links |
| [`Get-PSGPOStarterGpo`](commands/get-psgpostartergpo.md) `[-Name]` | the Starter GPOs of the domain, System and Custom |
| [`New-PSGPOStarterGpo`](commands/new-psgpostartergpo.md) `-Name [-Description] [-FromGpo]` | creates a Starter GPO, empty or with the Administrative Templates of a GPO |
| [`Remove-PSGPOStarterGpo`](commands/remove-psgpostartergpo.md) `-Name` | deletes Custom Starter GPOs |
| [`Get-PSGPOModeling`](commands/get-psgpomodeling.md) `[-Computer] [-ComputerGroup] [-User] [-UserGroup] [-Site] [-Loopback] [-FalseWmiFilter]` | the GPOs a computer and a user would apply, from the directory, as Group Policy Modeling of GPMC |
| [`Get-PSGPOResult`](commands/get-psgporesult.md) `[-ComputerName] [-User] [-Scope] [-Path]` | what a computer and a user applied, as Group Policy Results (gpresult, samba-gpupdate --rsop) |
| [`Invoke-PSGPOUpdate`](commands/invoke-psgpoupdate.md) `[-ComputerName] [-Target] [-User] [-Force]` | has computers apply their GPOs now (gpupdate, Invoke-GPUpdate, samba-gpupdate) |
| [`Remove-PSGPO`](commands/remove-psgpo.md) `-Name [-BackupPath] [-NoBackup]` | deletes GPOs and their links, backed up first |
| [`Approve-PSGPO`](commands/approve-psgpo.md) `-Name [-CreatorRights ReadOnly\|EditSettings] [-ApplyTo] [-DenyTo] [-CreateFilteringGroups] [-GroupContainer] [-BackupPath]` | approves GPOs waiting for their approval, with their security filtering (and its groups) |
| [`Initialize-PSGPOWorkflow`](commands/initialize-psgpoworkflow.md) `[-Apply]` | checks, and with `-Apply` sets, the delegation of the creation of GPOs to the creators, once the central store exists |
| [`New-PSGPOLink`](commands/new-psgpolink.md) `-Name -Target [-Enforced] [-Disabled]` | links GPOs to the domain or an OU, with the lowest precedence |
| [`Set-PSGPOLink`](commands/set-psgpolink.md) `-Name -Target [-Enabled] [-Enforced] [-Order]` | enables, disables, enforces or moves links |
| [`Remove-PSGPOLink`](commands/remove-psgpolink.md) `-Name -Target` | deletes links, the GPOs kept |
| [`Set-PSGPOInheritance`](commands/set-psgpoinheritance.md) `-Target -Blocked` | blocks the inheritance of the domain or an OU, or not |
| [`Get-PSGPOInheritance`](commands/get-psgpoinheritance.md) `-Target` | the links of the domain or an OU by link order, and the GPOs that apply there by precedence, as the tabs of GPMC |
| [`Set-PSGPO`](commands/set-psgpo.md) `-Name [-NewName] [-Status Enabled\|ComputerOnly\|UserOnly\|Disabled] [-WmiFilter] [-NoWmiFilter] [-Comment]` | renames a GPO, sets the status, the WMI filter and the comment of GPOs |
| [`Get-PSGPOPermission`](commands/get-psgpopermission.md) `-Name` | the permissions of GPOs, as the Delegation tab of GPMC: each account and its level |
| [`Get-PSGPOReport`](commands/get-psgporeport.md) `-Name`, `-All` `[-ReportType Object\|Xml\|Html] [-Path]` | the report of GPOs, as Get-GPOReport of GPMC: details, links, delegation, settings, and what HMAD does not interpret |
| [`Set-PSGPOPermission`](commands/set-psgpopermission.md) `-Name -Account [-Permission GpoRead\|GpoApply\|GpoEdit\|GpoEditDeleteModifySecurity\|None] [-SecurityFiltering Add\|Remove]` | gives an account a level on GPOs, or changes their security filtering, in the directory and in SYSVOL |
| [`Get-PSGPOWmiFilter`](commands/get-psgpowmifilter.md) `[-Name]` | the WMI filters of the domain, their queries and their GPOs |
| [`New-PSGPOWmiFilter`](commands/new-psgpowmifilter.md) `-Name -Query [-Namespace] [-Description]` | creates a WMI filter |
| [`Set-PSGPOWmiFilter`](commands/set-psgpowmifilter.md) `-Name [-NewName] [-Description] [-Query] [-Namespace]` | changes the name, description or queries of a WMI filter |
| [`Remove-PSGPOWmiFilter`](commands/remove-psgpowmifilter.md) `-Name` | deletes WMI filters no GPO uses |
| [`Export-PSGPOWmiFilter`](commands/export-psgpowmifilter.md) `-Name -Path [-Force]`, `-InputObject -Path [-Domain]` | exports WMI filters to `.mof` files, as GPMC does; with `-InputObject`, filters written without a domain |
| [`Import-PSGPOWmiFilter`](commands/import-psgpowmifilter.md) `-Path [-Name]` | creates WMI filters from `.mof` files of GPMC or HMAD |
| [`Get-PSGPOWmiFilterPermission`](commands/get-psgpowmifilterpermission.md) `[-Name]` | who creates WMI filters (without `-Name`), who changes each filter, as the Delegation tabs of GPMC |
| [`Show-WmiFilterCreatorAvalonia`](commands/show-wmifiltercreatoravalonia.md) `[-Path] [-Server] [-Credential] [-UseSsl] [-Language]` | opens the WMI filter creator: ready-made queries, query builder, check, test, `.mof` export, creation in the domain |
| [`Get-PSGPOWmiQueryTemplate`](commands/get-psgpowmiquerytemplate.md) `[-Id] [-Category] [-Value]` | the ready-made WQL queries of the creator, their parameters filled |
| [`Test-PSGPOWmiFilter`](commands/test-psgpowmifilter.md) `-Query [-Namespace]`, `-InputObject`, `-Path` `[-ComputerName] [-Credential]` | tests a WMI filter on a computer, as Windows evaluates it (Windows) |
| [`Set-PSGPOWmiFilterPermission`](commands/set-psgpowmifilterpermission.md) `[-Name] -Account -Permission WmiCreate\|WmiEdit\|WmiFullControl\|None` | delegates the creation of the WMI filters, or the change of a filter, with the ACEs of GPMC |

A name given with `-Name` is the name of the GPO, brackets included (`Servers [Lyon]`); with `*` or `?` it is a wildcard pattern. Two GPOs with the same name are each taken.

`-Directory` (from `Get-PSGPODirectory`) or `-Server` gives the domain to each of them; without
them, the domain of the computer is read.

```powershell
$Directory = Get-PSGPODirectory -Server dc.hardenbox.labo
New-PSGPO -Directory $Directory -Name 'T1 - Servers - Proxy' -Status ComputerOnly
Approve-PSGPO -Directory $Directory -Name 'T1 - Servers - Proxy' -ApplyTo 'APPLY_T1 - Servers - Proxy'
```

## Backups

| Command | Does |
|---|---|
| [`Backup-PSGPO`](commands/backup-psgpo.md) `-Path [-Name] [-Comment] [-Label] [-Approve] [-Force]` | backs up the GPOs that changed since their last backup |
| [`Get-PSGPOBackup`](commands/get-psgpobackup.md) `-Path [-Name] [-Id] [-Label] [-Approved] [-Template] [-Deleted]` | lists the backups, newest first; `-Deleted`: the recycle bin |
| [`Compare-PSGPOBackup`](commands/compare-psgpobackup.md) `-ReferenceBackup -DifferenceBackup` | what changed between two backups, setting by setting |
| [`Restore-PSGPO`](commands/restore-psgpo.md) `-Backup [-NoBackup] [-RestoreLink]` | puts a GPO back as a backup has it, or creates a deleted GPO again |
| [`Remove-PSGPOBackup`](commands/remove-psgpobackup.md) `-Backup` | deletes for good a GPO of the recycle bin: all its backups |
| [`Set-PSGPOBackup`](commands/set-psgpobackup.md) `-Backup [-Comment] [-AddLabel] [-RemoveLabel] [-Approve] [-Unapprove]` | changes the notes of a backup |
| [`Get-PSGPODrift`](commands/get-psgpodrift.md) `-Path [-Name] [-Label]` | compares each GPO to its approved version: `InSync`, `Drifted`, `NotApproved` |
| [`Get-PSGPOAuditLog`](commands/get-psgpoauditlog.md) `[-Path] [-Domain] [-Name] [-Action] [-Account] [-After] [-Before]` | what the consoles and the commands changed in the domain, newest first |
| [`Show-AuditLogAvalonia`](commands/show-auditlogavalonia.md) `[-Path] [-Directory \| -Server] [-Language]` | opens the audit log in a window: filtered by period, domain, action and a search, the details of a change, the changes shown exported to CSV |
| [`Initialize-PSGPOAuditShare`](commands/initialize-psgpoauditshare.md) `[-Path] [-Directory \| -Server]` | prepares the share of the central audit log: a folder per tier, the permissions of the roles |
| [`Initialize-PSGPOBackupShare`](commands/initialize-psgpobackupshare.md) `[-Path] [-Directory \| -Server]` | prepares the share of the central backups: for Tier 0 only |
| [`Import-PSGPOAuditLog`](commands/import-psgpoauditlog.md) `-Path [-Destination] [-Remove]` | moves the log of a console into the central log, each change in the folder of the tier of its account |
| [`Invoke-PSGPOAuditRetention`](commands/invoke-psgpoauditretention.md) `[-Path] [-RetentionMonths] [-Directory \| -Server]` | archives the months of the audit log older than its retention, then deletes their files |
| [`Register-PSGPOEventSource`](commands/register-psgpoeventsource.md) | registers the event source HMAD of the Windows event log, once per computer |
| [`Get-PSGPOGpmcBackup`](commands/get-psgpogpmcbackup.md) `-Path [-Name]` | the backups of GPMC (`Backup-GPO`) of a folder |
| [`Import-PSGPO`](commands/import-psgpo.md) `-Path -TargetName [-SourceName] [-BackupId] [-MigrationTable] [-Exclusive] [-CreateIfNeeded] [-BackupPath] [-NoBackup]` | imports the settings of a backup (GPMC or HMAD) into a GPO, with a migration table |
| [`Get-PSGPOMigrationEntry`](commands/get-psgpomigrationentry.md) `-Path [-Name] [-IncludePermission]` | the accounts and UNC paths the settings of backups reference |
| [`New-PSGPOMigrationTable`](commands/new-psgpomigrationtable.md) `-Path -BackupPath [-Name] [-IncludePermission] [-MapByRelativeName] [-Force]` | writes a migration table (`.migtable`) for backups, as GPMC writes it |
| [`Get-PSGPOMigrationTable`](commands/get-psgpomigrationtable.md) `-Path` | reads a migration table of GPMC, checked |

```powershell
Backup-PSGPO -Path /srv/gpo-backups -Comment 'Nightly'
Get-PSGPODrift -Path /srv/gpo-backups | Where-Object State -EQ 'Drifted' | ForEach-Object Changes
```

## Policy Analyzer

| Command | Does |
|---|---|
| [`Show-PolicyAnalyzerAvalonia`](commands/show-policyanalyzeravalonia.md) `[-Path] [-Directory \| -Server] [-PolicyDefinitions] [-Language]` | opens Policy Analyzer: rule sets compared in a window, as Policy Analyzer does |
| [`Get-PSGPOPolicyRuleSet`](commands/get-psgpopolicyruleset.md) `-Path \| -Name \| -Backup \| -GpmcBackupPath [-SetName]` | reads `.PolicyRules` files (the security baselines of Microsoft), or makes a rule set from GPOs of the domain, backups of HMAD or GPMC |
| [`Compare-PSGPOPolicyRuleSet`](commands/compare-psgpopolicyruleset.md) `-RuleSet [-DifferenceOnly] [-ConflictOnly]` | compares rule sets setting by setting, a column per set, as Policy Analyzer does |
| [`Export-PSGPOPolicyRuleSet`](commands/export-psgpopolicyruleset.md) `-RuleSet -Path [-Force]` | saves rule sets as a `.PolicyRules` file, which Policy Analyzer and `LGPO.exe /p` read |
| [`Export-PSGPOPolicyRuleComparison`](commands/export-psgpopolicyrulecomparison.md) `-InputObject -Path [-All] [-Force]` | saves a comparison as an Excel workbook, with the colours of Policy Analyzer |
| [`Import-PSGPOPolicyRuleSet`](commands/import-psgpopolicyruleset.md) `-RuleSet -TargetName [-PolicyName] [-Replace] [-CreateIfNeeded] [-BackupPath] [-NoBackup]` | writes the settings of a rule set in a GPO of the domain, as `LGPO.exe /p` applies it to a computer |

```powershell
$baseline = Get-PSGPOPolicyRuleSet -Path .\MSFT-Win11-v25H2.PolicyRules
$domain = Get-PSGPOPolicyRuleSet -Name 'Workstations - *' -SetName 'Domain'
Compare-PSGPOPolicyRuleSet -RuleSet $baseline, $domain -DifferenceOnly | Export-PSGPOPolicyRuleComparison -Path ./Differences.xlsx
```

## Administrative templates

| Command | Does |
|---|---|
| [`Initialize-PSGPOAdmx`](commands/initialize-psgpoadmx.md) `-Path [-UICulture]` | loads the ADMX and ADML files of a folder (local PolicyDefinitions or the central store) |
| [`Install-PSGPOAdmx`](commands/install-psgpoadmx.md) `[-UICulture] [-AllLanguages] [-Path] [-CentralStore] [-MsiPath] [-Force]` | installs the ADMX files of Windows from the package of Microsoft (checked), into a folder or the central store of the domain |
| [`Install-PSGPOProductAdmx`](commands/install-psgpoproductadmx.md) `-Name\|-SourcePath [-UICulture] [-AllLanguages] [-Path] [-CentralStore] [-PackagePath] [-Force]` | installs the ADMX files of other products (Office, Firefox, Adobe, Edge, Chrome, Google Update) from their publishers (checked), or of any product from a folder, into a folder or the central store of the domain |
| [`Get-PSGPOProductAdmx`](commands/get-psgpoproductadmx.md) `[-Name]` | the products whose ADMX files it installs, the version pinned and its languages |
| [`Get-PSGPOPolicy`](commands/get-psgpopolicy.md) `[-Scope Machine\|User]` | the policies loaded |
| [`Get-PSGPOCategory`](commands/get-psgpocategory.md) | their categories |
| [`Get-PSGPOSupportedOn`](commands/get-psgposupportedon.md) | the platforms they support |

```powershell
Initialize-PSGPOAdmx -Path C:\Windows\PolicyDefinitions -UICulture en-US
Get-PSGPOPolicy -Scope Machine | Where-Object DisplayName -Like '*biometrics*' | Select-Object DisplayName, Registry
```

## The module

| Command | Does |
|---|---|
| [`Start-HMAD`](commands/start-hmad.md) `[-View] [-Server] [-Credential] [-UseSsl] [-Language] [-FormPath] [-FormCommand]` | opens [the window of HMAD](../features/start-hmad.md): every tool of the module, on the same domain |
| [`Test-PSGPOUpdate`](commands/test-psgpoupdate.md) `[-Prerelease] [-Quiet] [-Repository]` | tells whether a newer version of HMAD, or of its add-ons, is on the PowerShell Gallery, and the command that installs it |
| [`Register-PSGPOAddOn`](commands/register-psgpoaddon.md) `-Name -Contract [-Version] [-Edition] [-WindowLogo] [-ReportHtml]` | for an add-on ([add-ons](../technical/add-ons.md)): registers it when it is imported, with its hooks |
| [`Get-PSGPOAddOnConfiguration`](commands/get-psgpoaddonconfiguration.md) `-Name [-Directory]` | for an add-on: a copy of its settings for the domain (`AddOns.<name>`) |
| [`Save-PSGPOAddOnConfiguration`](commands/save-psgpoaddonconfiguration.md) `-Directory -Name -Settings` | for an add-on: writes its settings for the domain, the others as they are (an administrator of the domain) |
| [`Get-PSGPOInterfaceLanguage`](commands/get-psgpointerfacelanguage.md) `[-ListAvailable]` | the language of the interface of the consoles, for the texts of an add-on |

## The forms of the domain

| Command | Does |
|---|---|
| [`Get-PSGPOForm`](commands/get-psgpoform.md) `[-Name] [-Directory\|-Path]` | the forms [Forms.json](../features/forms.md) can change, and their fields |
| [`Export-PSGPOForm`](commands/export-psgpoform.md) `-Path -Name\|-Directory [-Force]` | writes a Forms.json to start from, or the one the domain has |
| [`Test-PSGPOForm`](commands/test-psgpoform.md) `-Path [-Directory]` | checks a Forms.json, its attributes against the schema of the forest too |
| [`Import-PSGPOForm`](commands/import-psgpoform.md) `-Path -Directory` | gives the forms of a file to the domain |
| [`Remove-PSGPOForm`](commands/remove-psgpoform.md) `-Directory` | removes the forms of the domain: they are those of HMAD again |

## Users and Computers

| Command | Does |
|---|---|
| [`Show-UsersAndComputersAvalonia`](commands/show-usersandcomputersavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Language]` | opens the console of the users and computers, as Active Directory Users and Computers: the tree of the domain, the containers and objects of the selected container, Advanced Features, Refresh |
| [`Get-PSGPOObject`](commands/get-psgpoobject.md) `[-Container] [-Type] [-Advanced] [-Directory] [-Server] [-Credential] [-UseSsl]` | gives the objects of a container, as the list of Active Directory Users and Computers: its users, groups, computers, contacts and other objects, one level, read when the command runs |
| [`Find-PSGPOObject`](commands/find-psgpoobject.md) `[[-Name]] [-SearchBase] [-Type] [-Advanced] [-First] [-Directory] [-Server] [-Credential] [-UseSsl]` | finds the users, groups, computers and contacts of a container and below it whose name begins with the text, as Find of Active Directory Users and Computers (ambiguous name resolution), the first 1000 by default |
| [`Get-PSGPOObjectProperty`](commands/get-psgpoobjectproperty.md) `[-DistinguishedName] [-Advanced] [-Directory] [-Server] [-Credential] [-UseSsl]` | gives the properties of an object, as its property pages in Active Directory Users and Computers: General, Account, Member Of, Members, Object... for its kind, and with `-Advanced` every attribute |

Without `-Server`, the domain is read from its PDC emulator, where the configuration of the domain
is written. On Linux, get a Kerberos ticket first (`kinit`).

```powershell
$Directory = Get-PSGPODirectory -Server dc.hardenbox.labo -SkipGpo
$Directory.GetRootContainer().Children | Format-Table Name, Kind, DistinguishedName
Get-PSGPOObject -Directory $Directory -Container "CN=Users,$($Directory.Domain.DistinguishedName)"
$Directory.GetContainers() | Get-PSGPOObject -Directory $Directory -Type Computer | Format-Table Name, OperatingSystem, IsDisabled
```

## New objects

The objects New of Active Directory Users and Computers makes, in a container (`-Path`, its
distinguished name), written to the domain controller the domain is read from, then to the audit
log; an add-on may refuse them. A name already there, an account name already used, a character an
account name cannot hold are refused before anything is written.

| Command | Does |
|---|---|
| [`New-PSGPOUser`](commands/new-psgpouser.md) `-Name -Path [-GivenName] [-Surname] [-DisplayName] [-SamAccountName] [-UserPrincipalName] [-AccountPassword \| -GeneratePassword [-Kind]] [-ChangePasswordAtLogon] [-PasswordNeverExpires] [-Disabled]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | makes a user: its logon names made from its names by default, its password typed or generated (given once), enabled when it has one; a password the policy refuses leaves nothing |
| [`New-PSGPOGroup`](commands/new-psgpogroup.md) `-Name -Path [-SamAccountName] [-GroupScope] [-GroupCategory]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | makes a group: Global and Security by default |
| [`New-PSGPOComputer`](commands/new-psgpocomputer.md) `-Name -Path [-SamAccountName]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | makes the account of a computer before it joins the domain |
| [`New-PSGPOContact`](commands/new-psgpocontact.md) `-Name -Path [-GivenName] [-Surname] [-DisplayName] [-EmailAddress]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | makes a contact: a person with no account |
| [`New-PSGPOOrganizationalUnit`](commands/new-psgpoorganizationalunit.md) `-Name -Path [-Description] [-ProtectedFromAccidentalDeletion]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | makes an organizational unit, protected from accidental deletion by default |

```powershell
$users = "OU=Users,OU=Paris,$($Directory.Domain.DistinguishedName)"
New-PSGPOUser -Directory $Directory -Path $users -Name 'Zoe Martin' -GivenName Zoe -Surname Martin -SamAccountName zmartin -GeneratePassword -ChangePasswordAtLogon
New-PSGPOGroup -Directory $Directory -Path $users -Name 'GL-Paris-Print' -GroupScope DomainLocal
```

## Rename, move, delete

Rename, Move and Delete of Active Directory Users and Computers, for an object or a container
(`-Identity`: a distinguished name, an account name or a name, or the objects piped), written to the
domain controller the domain is read from, then to the audit log; an add-on may refuse them. The
domain controller keeps the links: the groups follow an object renamed or moved.

| Command | Does |
|---|---|
| [`Rename-PSGPOObject`](commands/rename-psgpoobject.md) `-Identity -NewName [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | renames an object or a container (its CN or OU) |
| [`Move-PSGPOObject`](commands/move-psgpoobject.md) `-Identity -TargetPath [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | moves an object or a container to a container of the tree, not a container below itself |
| [`Remove-PSGPOObject`](commands/remove-psgpoobject.md) `-Identity [-Recursive]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | deletes an object or a container (with what it holds: `-Recursive`); one protected from accidental deletion is refused; asks to confirm |
| [`Set-PSGPOObject`](commands/set-psgpoobject.md) `-Identity [-Replace] [-Add] [-Remove] [-Clear] [-ProtectedFromAccidentalDeletion] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | changes the attributes of an object (values replaced, added, removed, cleared), as its properties and the Attribute Editor; protects it from accidental deletion, or no longer |

```powershell
Move-PSGPOObject -Directory $Directory -Identity amartin -TargetPath "OU=Disabled Objects,$($Directory.Domain.DistinguishedName)"
Set-PSGPOObject -Directory $Directory -Identity "OU=Staging,$($Directory.Domain.DistinguishedName)" -ProtectedFromAccidentalDeletion $false
Set-PSGPOObject -Directory $Directory -Identity amartin -Replace @{ title = 'Accountant'; department = 'Finance' } -Add @{ otherTelephone = '05 49 00 00 02' } -Clear pager
Remove-PSGPOObject -Directory $Directory -Identity "OU=Staging,$($Directory.Domain.DistinguishedName)" -Recursive
```

## The members of the groups

The members of a group, as Add to a group and the pages Members and Member Of of Active Directory
Users and Computers change them; the members (`-Members`) by distinguished name, account name or
name. A group holds what its scope lets it: a global group users, computers and global groups; a
universal group global and universal groups too; a domain local group any of them. Those already
members, or no longer, are left; an account is not removed from its primary group.

| Command | Does |
|---|---|
| [`Add-PSGPOGroupMember`](commands/add-psgpogroupmember.md) `-Identity -Members [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | adds users, groups, computers or contacts to a group |
| [`Remove-PSGPOGroupMember`](commands/remove-psgpogroupmember.md) `-Identity -Members [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | removes members from a group; asks to confirm |

```powershell
Add-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members amartin, bdurand
Remove-PSGPOGroupMember -Directory $Directory -Identity 'GL-Paris-Share-RW' -Members bdurand -Confirm:$false
```

## The accounts

The actions of Active Directory Users and Computers on an account, written to the domain controller
the domain is read from, then to the audit log; an add-on may refuse them. `-Identity` is a
distinguished name, an account name (`DOMAIN\name` too), a user principal name or a name, or the
objects of `Get-PSGPOObject` and `Find-PSGPOObject`, piped.

| Command | Does |
|---|---|
| [`Disable-PSGPOAccount`](commands/disable-psgpoaccount.md) `-Identity [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | disables a user or a computer, as Disable Account |
| [`Enable-PSGPOAccount`](commands/enable-psgpoaccount.md) `-Identity [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | enables a user or a computer, as Enable Account |
| [`Unlock-PSGPOAccount`](commands/unlock-psgpoaccount.md) `-Identity [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | unlocks a user locked out by its failed logons |
| [`Set-PSGPOAccountPassword`](commands/set-psgpoaccountpassword.md) `-Identity -NewPassword \| -Generate [-Kind] [-ChangePasswordAtLogon] [-Unlock] [-PassThru] [-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | resets the password of a user, as Reset Password: typed, or generated as long as its policy (its PSO) asks and given once; to change at the next logon, the account unlocked |

```powershell
Disable-PSGPOAccount -Directory $Directory -Identity amartin
Set-PSGPOAccountPassword -Directory $Directory -Identity amartin -Generate -ChangePasswordAtLogon -Unlock
```

## The passwords

| Command | Does |
|---|---|
| [`New-PSGPOPassword`](commands/new-psgpopassword.md) `[-Kind] [-Length] [-WordCount] [-NoSymbol] [-AccountName] [-Language] [-Count] [-AsSecureString] [-Directory]` | generates a password of random characters or a passphrase of words (English or French), meeting the complexity of a domain and the minimum length of its password policy, without the names of the account |
| [`Get-PSGPODefaultPasswordPolicy`](commands/get-psgpodefaultpasswordpolicy.md) `[-Directory] [-Server] [-Credential] [-UseSsl]` | the password policy of the domain (its domain object): what applies to the accounts no PSO applies to |
| [`Get-PSGPOResultantPasswordPolicy`](commands/get-psgporesultantpasswordpolicy.md) `-Identity [-Directory] [-Server] [-Credential] [-UseSsl]` | which PSO applies to a user, and why the others do not, as "View resultant password settings" of the Active Directory Administrative Center; the domain controller has the last word (msDS-ResultantPSO) |

With `-Identity`, `New-PSGPOPassword` gives a password at least as long as the PSO of the account
asks: the generator of the console does the same for a reset or a new account.

```powershell
Get-PSGPOResultantPasswordPolicy -Directory $Directory -Identity amartin
New-PSGPOPassword -Directory $Directory -Identity amartin
```

## The fine-grained password policies

The password settings objects (PSO) of the domain, as the Active Directory Administrative Center
manages them: msDS-PasswordSettings objects of `CN=Password Settings Container,CN=System`, on Windows
and Samba AD (4.9 and later) domain controllers alike. A change is written to the domain controller
the domain is read from, then to the audit log; an add-on may refuse it. A value is changed only if
the domain still has the one read: a PSO another console changed meanwhile is refused. By default,
only the administrators of the domain read and change the PSOs.

| Command | Does |
|---|---|
| [`Show-PSOManagerAvalonia`](commands/show-psomanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-View] [-Identity] [-Language]` | opens the console of the PSOs, as the Active Directory Administrative Center: Password Settings (the PSOs, New, Properties, Delete in the menu of a right-click) and Resultant Password Settings |
| [`Get-PSGPOFineGrainedPasswordPolicy`](commands/get-psgpofinegrainedpasswordpolicy.md) `[[-Name]] [-Directory] [-Server] [-Credential] [-UseSsl]` | the PSOs, by order of priority, with their settings and the users and groups they directly apply to |
| [`New-PSGPOFineGrainedPasswordPolicy`](commands/new-psgpofinegrainedpasswordpolicy.md) `-Name -Precedence [-MinPasswordLength] [-PasswordHistoryCount] [-ComplexityEnabled] [-ReversibleEncryptionEnabled] [-MinPasswordAge] [-MaxPasswordAge] [-LockoutThreshold] [-LockoutDuration] [-LockoutObservationWindow] [-Description] [-ProtectedFromAccidentalDeletion] [-AppliesTo]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | creates a PSO, with the settings of the Administrative Center by default (protected from accidental deletion) |
| [`Set-PSGPOFineGrainedPasswordPolicy`](commands/set-psgpofinegrainedpasswordpolicy.md) `-Name [-NewName] [-Precedence] [-MinPasswordLength] [-PasswordHistoryCount] [-ComplexityEnabled] [-ReversibleEncryptionEnabled] [-MinPasswordAge] [-MaxPasswordAge] [-LockoutThreshold] [-LockoutDuration] [-LockoutObservationWindow] [-Description] [-ProtectedFromAccidentalDeletion]` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | changes, renames, protects a PSO: only the settings given |
| [`Remove-PSGPOFineGrainedPasswordPolicy`](commands/remove-psgpofinegrainedpasswordpolicy.md) `-Name` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | deletes a PSO; one protected from accidental deletion is kept; asks to confirm |
| [`Add-PSGPOFineGrainedPasswordPolicySubject`](commands/add-psgpofinegrainedpasswordpolicysubject.md) `-Name -Subject` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | applies a PSO to users and groups (Directly Applies To) |
| [`Remove-PSGPOFineGrainedPasswordPolicySubject`](commands/remove-psgpofinegrainedpasswordpolicysubject.md) `-Name -Subject` `[-Directory] [-Server] [-Credential] [-UseSsl] [-WhatIf] [-Confirm]` | stops applying it |

A duration is a `TimeSpan` (`180.00:00:00` is 180 days); a `MaxPasswordAge` of zero means that the
passwords never expire, a `LockoutDuration` of zero that the account stays locked until an
administrator unlocks it.

```powershell
New-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 1 Admins' -Precedence 20 -MinPasswordLength 16 -MaxPasswordAge 180.00:00:00 -LockoutThreshold 10 -AppliesTo 'GG-Tier1-Admins'
Set-PSGPOFineGrainedPasswordPolicy -Directory $Directory -Name 'PSO - Tier 1 Admins' -MinPasswordLength 18
Add-PSGPOFineGrainedPasswordPolicySubject -Directory $Directory -Name 'PSO - Tier 1 Admins' -Subject 'adm-t1-bdurand'
```

## LAPS

The password of the local administrator of the computers, as LAPS keeps it in the directory:
Windows LAPS (`msLAPS-Password`, encrypted in `msLAPS-EncryptedPassword`) and legacy Microsoft LAPS
(`ms-Mcs-AdmPwd`). The passwords are confidential attributes: only the accounts given the right read
them, and each read that gives a password goes to the audit log, never the password. The expiration
of a computer is read with it (`LapsKind`, `LapsExpirationTime` of `Get-PSGPOObject`).

An encrypted password is decrypted when the account is among the readers the policy of Windows LAPS
names: on Windows by the system, on Linux by HMAD with the key the domain controller gives (the
Group Key Distribution Service, called with the Samba Python bindings, `python3-samba`, and the
Kerberos ticket of the session). Only Windows domain controllers serve that key: a Samba AD domain
has no encrypted password.

| Command | Does |
|---|---|
| [`Get-PSGPOLapsPassword`](commands/get-psgpolapspassword.md) `-Identity [-AsPlainText] [-IncludeHistory]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the LAPS password of computers: its account, when it was set, when it expires, the password as a SecureString (a text with `-AsPlainText`), an encrypted one decrypted (or an error that says why not); with `-IncludeHistory` the passwords kept before it too (encrypted Windows LAPS) |
| [`Set-PSGPOLapsPasswordExpiration`](commands/set-psgpolapspasswordexpiration.md) `-Identity [-WhenEffective] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | when the LAPS password of computers expires: now by default, so that the computer sets a new one at its next processing cycle |

```powershell
Get-PSGPOLapsPassword -Directory $Directory -Identity PAR-WS-001 -AsPlainText
Set-PSGPOLapsPasswordExpiration -Directory $Directory -Identity PAR-WS-001
```

## The permissions

Who may do what on an object, as the Security tab of Active Directory Users and Computers shows it
(Advanced Security Settings): its owner, whether it inherits the permissions of its container, and
each entry of its DACL in words. The names of the classes, attributes, property sets, extended
rights and validated writes are read once from the schema and the extended rights of the forest,
as Active Directory Users and Computers names them; an inherited entry says the container it comes
from.

The changes are those of Advanced Security Settings: an entry set on the object (the denied ones
first, the domain controller computing again those its descendants inherit), another owner, the
inheritance of the permissions of its container disabled or enabled again. Each one is asked first
to the add-ons, then written to the audit log (event IDs 1151-1154), the entry in SDDL.

| Command | Does |
|---|---|
| [`Get-PSGPOObjectSecurity`](commands/get-psgpoobjectsecurity.md) `-Identity` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the permissions of objects: their owner, whether they inherit, their entries (`Permissions`): the account, Allow or Deny, the access (Full control, Read, Reset Password, Create User objects...), what it applies to, where an inherited one comes from |
| [`Get-PSGPOObjectPermission`](commands/get-psgpoobjectpermission.md) `-Identity [-Principal] [-Explicit]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the entries of the permissions of objects: those of some accounts (`-Principal`, wildcards), those set on the object itself (`-Explicit`) |
| [`Add-PSGPOObjectPermission`](commands/add-psgpoobjectpermission.md) `-Identity -Principal -Rights [-Type] [-ObjectType] [-AppliesTo] [-InheritedObjectType] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | an entry set on objects: an account allowed or denied rights, for a class, an attribute, a property set, an extended right or a validated write, on the object, its descendants or those of a class |
| [`Remove-PSGPOObjectPermission`](commands/remove-psgpoobjectpermission.md) `-InputObject` or `-Identity -Principal [-Rights] [-Type] [-ObjectType] [-AppliesTo] [-InheritedObjectType]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | entries set on objects removed: those piped from `Get-PSGPOObjectPermission`, or those of an account that match; never an inherited one |
| [`Set-PSGPOObjectOwner`](commands/set-psgpoobjectowner.md) `-Identity -Owner [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | another owner for objects |
| [`Disable-PSGPOObjectInheritance`](commands/disable-psgpoobjectinheritance.md) `-Identity [-KeepInherited]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | the permissions of their container no longer apply to objects: those they inherit kept as their own (`-KeepInherited`) or removed |
| [`Enable-PSGPOObjectInheritance`](commands/enable-psgpoobjectinheritance.md) `-Identity` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | the permissions of their container apply to objects again |

```powershell
(Get-PSGPOObjectSecurity -Directory $Directory -Identity 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com').Permissions |
    Format-Table Type, Principal, Access, AppliesTo, InheritedFrom
Get-PSGPOObjectPermission -Directory $Directory -Identity amartin -Principal 'GG-Paris-Helpdesk'
Add-PSGPOObjectPermission -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' `
    -Rights ControlAccess -ObjectType 'Reset Password' -AppliesTo Descendants -InheritedObjectType user
Get-PSGPOObjectPermission -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Explicit |
    Remove-PSGPOObjectPermission -Directory $Directory -WhatIf
```

## The delegation of control

The control of a container delegated to users or groups for common tasks, as the Delegation of
Control Wizard of Active Directory Users and Computers: each task sets on the container the entries
the wizard of Windows sets; the tasks of LAPS those of the attributes of LAPS the schema has.

| Command | Does |
|---|---|
| [`Get-PSGPODelegationTask`](commands/get-psgpodelegationtask.md) | the tasks: their name for the commands, their text, whether they are of LAPS or for SELF |
| [`Grant-PSGPODelegation`](commands/grant-psgpodelegation.md) `-Identity -Principal [-Task] [-Role] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | the control of containers delegated to accounts for tasks or roles |
| [`Revoke-PSGPODelegation`](commands/revoke-psgpodelegation.md) `-Identity -Principal [-Task] [-Role]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | the entries of tasks or roles taken back from accounts |
| [`Get-PSGPODelegation`](commands/get-psgpodelegation.md) `-Identity [-Principal]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the tasks a container delegates, and to whom: granted, or partial |
| [`Show-DelegationAvalonia`](commands/show-delegationavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-View] [-Language]` | opens the console of the delegation: the roles of the domain (New role, Edit role, Delete role, Delegate this role) and who holds what (Grant the missing entries again, Take back, Delegate Control) |

```powershell
Grant-PSGPODelegation -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Paris-Helpdesk' -Task ResetUserPasswords, UnlockUsers
Get-PSGPODelegation -Directory $Directory -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com'
```

### The roles

A role is tasks of the wizard and permissions of its own under a name, defined once for the domain
in its configuration (`Delegation.Roles`, the same for every console), then granted to accounts on
containers. Which roles the containers give is read back from their entries: a role whose entries
are all there is granted; one with some of them only is partial, the drift from the role (changed
since it was granted, or an entry removed by hand).

| Command | Does |
|---|---|
| [`Get-PSGPODelegationRole`](commands/get-psgpodelegationrole.md) `[-Name]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the roles of the domain: their name, description, tasks and own permissions |
| [`New-PSGPODelegationRole`](commands/new-psgpodelegationrole.md) `-Name [-Description] [-Task] [-Permission] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | a role defined in the configuration of the domain |
| [`Set-PSGPODelegationRole`](commands/set-psgpodelegationrole.md) `-Name [-NewName] [-Description] [-Task] [-Permission] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | a role changed or renamed |
| [`Remove-PSGPODelegationRole`](commands/remove-psgpodelegationrole.md) `-Name` `[-Directory] [-Server] [-Credential] [-UseSsl]` `[-WhatIf] [-Confirm]` | a role deleted from the configuration; the containers keep its entries |
| [`Get-PSGPORoleAssignment`](commands/get-psgporoleassignment.md) `[-Role] [-Principal] [-SearchBase]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | who holds which role, on which container: granted, or partial and how many entries are missing |

```powershell
New-PSGPODelegationRole -Name 'Helpdesk' -Description 'Passwords and unlocking' -Task ResetUserPasswords, UnlockUsers
Grant-PSGPODelegation -Identity 'OU=Users,OU=Lyon,OU=Sites,DC=corp,DC=contoso,DC=com' -Principal 'GG-Lyon-Helpdesk' -Role 'Helpdesk'
Get-PSGPORoleAssignment | Where-Object State -EQ 'Partial'
```

## DNS

The zones integrated in Active Directory and their records, read over LDAP for Windows and Samba
AD domains alike: the zones of the partitions DomainDnsZones and ForestDnsZones and of
`CN=MicrosoftDNS,CN=System`, the values of `dnsRecord` of their nodes ([MS-DNSP]). Written over LDAP
as the DNS server writes them: the serial of the zone incremented at each change, the node of a
last record deleted tombstoned. The DNS server of Samba AD answers a change at once; that of Windows
once it reads the directory again (every 3 minutes by default): a warning says so.

| Command | Does |
|---|---|
| [`Get-PSGPODnsZone`](commands/get-psgpodnszone.md) `[-Name] [-All] [-FileBacked]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the zones: forward and reverse, where they are, their type, their dynamic updates, the aging of their records; the root hints and the trust anchors with `-All`; those a DNS server of Windows keeps in files with `-FileBacked` |
| [`Get-PSGPODnsRecord`](commands/get-psgpodnsrecord.md) `-Zone [-Name] [-Type]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the records of a zone: their name, type, data as the DNS console shows it, TTL, time stamp (none: static) |
| [`Add-PSGPODnsRecord`](commands/add-psgpodnsrecord.md) `-Zone -Name -Type -Data [-Preference] [-Priority] [-Weight] [-Port] [-TimeToLive] [-AgeRecord] [-CreatePtr] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | adds a record: host (A, AAAA) and its pointer, alias (CNAME), mail exchanger (MX), service location (SRV), text (TXT), pointer (PTR), name server (NS); one there already, or an alias sharing its name, refused |
| [`Set-PSGPODnsRecord`](commands/set-psgpodnsrecord.md) `-Record [-Data] [-Preference] [-Priority] [-Weight] [-Port] [-TimeToLive] [-AgeRecord] [-UpdatePtr] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | changes a record at once: only what is given changes; the pointer of a host moved with its address |
| [`Remove-PSGPODnsRecord`](commands/remove-psgpodnsrecord.md) `-Record [-RemovePtr]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | deletes a record, and the pointer of a host |
| [`New-PSGPODnsZone`](commands/new-psgpodnszone.md) `[-Name] [-NetworkId] [-Partition] [-DynamicUpdate] [-PrimaryServer] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | creates a primary zone integrated in Active Directory, forward or reverse (by its network), with its SOA and its NS |
| [`Set-PSGPODnsZone`](commands/set-psgpodnszone.md) `-Zone [-DynamicUpdate] [-AgingEnabled] [-NoRefreshInterval] [-RefreshInterval] [-PrimaryServer] [-ResponsiblePerson] [-Refresh] [-Retry] [-Expire] [-MinimumTimeToLive] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | changes the properties of a zone: its dynamic updates, the aging of its records, its SOA |
| [`Remove-PSGPODnsZone`](commands/remove-psgpodnszone.md) `-Zone [-Force]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | deletes a zone with its records; the zone of the domain and `_msdcs` only with `-Force` |
| [`Move-PSGPODnsZone`](commands/move-psgpodnszone.md) `-Zone -Partition [-Force] [-IgnoreReplicationError] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | moves a zone stored in Active Directory to another partition (DomainDnsZones, ForestDnsZones, System) with its records and permissions; on Windows and Samba AD |
| [`Convert-PSGPODnsZone`](commands/convert-psgpodnszone.md) `-Zone [-ZoneFile] [-Partition] [-Force] [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | takes a primary zone out of Active Directory to a file of the DNS server, or puts it back; a DNS server of Windows only |
| [`Repair-PSGPODnsPartition`](commands/repair-psgpodnspartition.md) `[-Directory] [-Server] [-Credential] [-UseSsl]` | sets the domain of reference of the partitions DomainDnsZones and ForestDnsZones, which Samba leaves out when it makes a domain, and without which a domain controller of Windows refuses new names there |
| [`Show-DnsManagerAvalonia`](commands/show-dnsmanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Zone] [-Language]` | opens the console of the DNS, as the DNS Manager: the tree of the zones and of their folders, the records of the node selected |

```powershell
Get-PSGPODnsZone | Format-Table Name, Kind, Partition, DynamicUpdate, AgingEnabled
Get-PSGPODnsRecord -Zone corp.contoso.com -Type A, AAAA | Format-Table HostName, Data, TimeStamp
Add-PSGPODnsRecord -Zone corp.contoso.com -Name www -Type A -Data 10.0.1.80 -CreatePtr
Get-PSGPODnsRecord -Zone corp.contoso.com -Name www | Set-PSGPODnsRecord -Data 10.0.1.81 -UpdatePtr
New-PSGPODnsZone -NetworkId 10.0.2.0/24
Set-PSGPODnsZone -Zone corp.contoso.com -AgingEnabled $true -NoRefreshInterval 168 -RefreshInterval 168
```

## Sites and Services

The topology of the replication of the forest, as Active Directory Sites and Services shows it,
read over LDAP from `CN=Sites` of the configuration partition, for Windows and Samba AD forests
alike: the sites and their subnets, the inter-site transports, the site links and their bridges,
the servers of the sites with their NTDS Settings, and the connections of the domain controllers.
The schedules are in UTC, as the directory keeps them.

| Command | Does |
|---|---|
| [`Get-PSGPOReplicationSite`](commands/get-psgporeplicationsite.md) `[-Name]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the sites: their description and location, their subnets, servers and site links, the caching of the universal groups of their NTDS Site Settings |
| [`Get-PSGPOReplicationSubnet`](commands/get-psgporeplicationsubnet.md) `[-Name] [-Site]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the subnets and their site, IPv4 first, by address |
| [`Get-PSGPOReplicationTransport`](commands/get-psgporeplicationtransport.md) `[-Name]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the inter-site transports IP and SMTP: whether they bridge all their site links, whether they ignore the schedules |
| [`Get-PSGPOReplicationSiteLink`](commands/get-psgporeplicationsitelink.md) `[-Name] [-Site] [-Transport]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the site links: their sites, cost, replication interval, schedule (UTC), change notification |
| [`Get-PSGPOReplicationSiteLinkBridge`](commands/get-psgporeplicationsitelinkbridge.md) `[-Name] [-Transport]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the site link bridges and their site links |
| [`Get-PSGPOReplicationServer`](commands/get-psgporeplicationserver.md) `[-Name] [-Site]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the servers of the sites: their computer, whether they are domain controllers, global catalogs, read-only, preferred bridgehead servers |
| [`Get-PSGPOReplicationConnection`](commands/get-psgporeplicationconnection.md) `[-Name] [-ReplicatingServer] [-FromServer]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the connections of the domain controllers: from which one each replicates, its transport, made by the KCC or by hand, enabled, its schedule |
| [`Show-SitesAndServicesAvalonia`](commands/show-sitesandservicesavalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Site] [-Language]` | opens the console of the sites, as Active Directory Sites and Services: the tree of the sites, transports, subnets and servers, what the node selected holds |
| [`New-PSGPOReplicationSite`](commands/new-psgporeplicationsite.md) `-Name [-SiteLink] [-Description] [-Location]` | creates a site with its NTDS Site Settings and its Servers, in the site links given |
| [`Set-PSGPOReplicationSite`](commands/set-psgporeplicationsite.md) `-Identity [-NewName] [-Description] [-Location] [-UniversalGroupCaching] [-PassThru]` | changes a site; renamed, its subnets, site links and servers follow it |
| [`Remove-PSGPOReplicationSite`](commands/remove-psgporeplicationsite.md) `-Identity` | deletes a site out of its site links, its subnets left in no site; refused while it has domain controllers |
| [`New-PSGPOReplicationSubnet`](commands/new-psgporeplicationsubnet.md) `-Name [-Site] [-Description] [-Location]` | creates a subnet (IPv4 or IPv6), in a site or in none |
| [`Set-PSGPOReplicationSubnet`](commands/set-psgporeplicationsubnet.md) `-Identity [-Site] [-Description] [-Location] [-PassThru]` | changes the site, the description, the location of a subnet |
| [`Remove-PSGPOReplicationSubnet`](commands/remove-psgporeplicationsubnet.md) `-Identity` | deletes a subnet |
| [`New-PSGPOReplicationSiteLink`](commands/new-psgporeplicationsitelink.md) `-Name -Site [-Transport] [-Cost] [-ReplicationInterval] [-ChangeNotification] [-Schedule] [-Description]` | creates a site link between two sites at least, its schedule in UTC |
| [`Set-PSGPOReplicationSiteLink`](commands/set-psgporeplicationsitelink.md) `-Identity [-NewName] [-Site] [-Cost] [-ReplicationInterval] [-ChangeNotification] [-Schedule] [-Description] [-PassThru]` | changes a site link: its sites, cost, interval, schedule, notification, name |
| [`Remove-PSGPOReplicationSiteLink`](commands/remove-psgporeplicationsitelink.md) `-Identity` | deletes a site link, out of its bridges |
| [`New-PSGPOReplicationSiteLinkBridge`](commands/new-psgporeplicationsitelinkbridge.md) `-Name -SiteLink [-Transport] [-Description]` | creates a bridge of two site links of a transport at least |
| [`Set-PSGPOReplicationSiteLinkBridge`](commands/set-psgporeplicationsitelinkbridge.md) `-Identity [-NewName] [-SiteLink] [-Description] [-PassThru]` | changes the site links, the description, the name of a bridge |
| [`Remove-PSGPOReplicationSiteLinkBridge`](commands/remove-psgporeplicationsitelinkbridge.md) `-Identity` | deletes a bridge, its site links kept |
| [`Set-PSGPOReplicationTransport`](commands/set-psgporeplicationtransport.md) `-Identity [-BridgeAllSiteLinks] [-IgnoreSchedules] [-PassThru]` | sets whether a transport bridges all its site links, whether it ignores their schedules |
| [`Set-PSGPOReplicationServer`](commands/set-psgporeplicationserver.md) `-Identity [-Description] [-GlobalCatalog] [-BridgeheadTransport] [-PassThru]` | makes a domain controller a global catalog or not, a preferred bridgehead server |
| [`Move-PSGPOReplicationServer`](commands/move-psgporeplicationserver.md) `-Identity -Site [-PassThru]` | moves a server to another site, with its NTDS Settings and connections |
| [`New-PSGPOReplicationConnection`](commands/new-psgporeplicationconnection.md) `-ReplicatingServer -FromServer [-Name] [-Enabled] [-Schedule] [-Description]` | creates a connection by hand: a domain controller replicates from another one |
| [`Set-PSGPOReplicationConnection`](commands/set-psgporeplicationconnection.md) `-Identity [-ReplicatingServer] [-NewName] [-FromServer] [-Enabled] [-Schedule] [-Description] [-PassThru]` | changes a connection; one of the KCC becomes one made by hand |
| [`Remove-PSGPOReplicationConnection`](commands/remove-psgporeplicationconnection.md) `-Identity [-ReplicatingServer]` | deletes a connection |
| [`Sync-PSGPOReplication`](commands/sync-psgporeplication.md) `[-DomainController] [-Source] [-Partition]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | forces the replication now: every domain controller from all its partners, or those given; one result by replication |

```powershell
Get-PSGPOReplicationSite | Format-Table Name, Description, Subnets, Servers, SiteLinks
Get-PSGPOReplicationSubnet -Site Paris
Get-PSGPOReplicationSiteLink | Format-Table Name, Sites, Cost, ReplicationInterval, Schedule
Get-PSGPOReplicationConnection | Format-Table Server, FromServer, FromSite, Transport, IsGenerated
```

The changes are asked first to the add-ons, then written to the audit log (event IDs 1201-1219),
and reach the other domain controllers by the replication of the configuration partition:

```powershell
New-PSGPOReplicationSite -Name Marseille -SiteLink DEFAULTIPSITELINK
New-PSGPOReplicationSubnet -Name 10.0.4.0/24 -Site Marseille
New-PSGPOReplicationSiteLink -Name Lyon-Marseille -Site Lyon, Marseille -Cost 200 -ReplicationInterval 60 `
    -Schedule @{ hours = @(@{ days = 1..5; from = 7; to = 17; value = 0 }) }   # not during the working hours (UTC)
Set-PSGPOReplicationServer -Identity DC02 -GlobalCatalog $true
```

## Directory Editor

Every entry of the forest, in every naming context, as ADSI Edit (adsiedit.msc) shows them, over
LDAP, for Windows and Samba AD forests alike: the domain, Configuration, Schema and the application
partitions (DomainDnsZones, ForestDnsZones). The console opens read only; Allow changes in its
header unlocks it for the session, and the schema is never written.

| Command | Does |
|---|---|
| [`Get-PSGPODirectoryEntry`](commands/get-psgpodirectoryentry.md) `-SearchBase [-Scope] [-Filter] [-Property]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | searches the entries of any naming context (Default, Configuration, Schema, or a DN): their name, class and attributes, the bytes as byte arrays |
| [`Show-DirectoryEditorAvalonia`](commands/show-directoryeditoravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-Path] [-Language]` | opens the Directory Editor, as ADSI Edit: the tree of the naming contexts, the children of the entry selected, the Attribute Editor and the Security of an entry |

```powershell
Get-PSGPODirectoryEntry -SearchBase Configuration -Scope OneLevel | Format-Table Name, ObjectClass
Get-PSGPODirectoryEntry -SearchBase Schema -Scope OneLevel -Filter '(lDAPDisplayName=ms-Mcs-AdmPwd*)' -Property lDAPDisplayName, schemaIDGUID
Show-DirectoryEditorAvalonia -Path 'CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
```

## DHCP

The DHCP servers of the domain and of its network, as the DHCP console of Windows shows them: their
scopes, the range and the exclusions of each one, its reservations, its leases, and the options of
the server, of a scope, of a reservation. Three servers: the DHCP server of Windows Server over its
own RPC ([MS-DHCPM]: dhcpsapi.dll on Windows, the RPC client of Samba on Linux, with the identity of
the user), Kea over the REST API of its control agent, ISC dhcpd over OMAPI and its files (its
scopes and options read in `dhcpd.conf`, never written). The servers of Windows are those authorized
in the domain; Kea and ISC dhcpd those its configuration names (`Dhcp.Servers`), without their
secrets. Each change is asked to the add-ons of the domain and written to its audit log.

| Command | Does |
|---|---|
| [`Get-PSGPODhcpServer`](commands/get-psgpodhcpserver.md) `[-Name] [-ComputerName] [-KeaUri] [-KeaCredential] [-OmapiHost] [-OmapiPort] [-OmapiKey] [-ConfigurationPath] [-LeasesPath]` `[-Domain] [-Directory] [-Credential] [-UseSsl]` | the DHCP servers of the domain, or a server by its address: Windows Server, Kea, ISC dhcpd |
| [`Get-PSGPODhcpScope`](commands/get-psgpodhcpscope.md) `-DhcpServer [-ScopeId]` | the scopes of a server: network, mask, name, state, range, exclusions, lease duration |
| [`New-PSGPODhcpScope`](commands/new-psgpodhcpscope.md) `-DhcpServer -ScopeId -SubnetMask -PrefixLength -StartRange -EndRange [-Name] [-Description] [-Exclusion] [-LeaseDuration] [-Inactive]` | creates a scope, checked first (its range within its network, its exclusions within its range) |
| [`Set-PSGPODhcpScope`](commands/set-psgpodhcpscope.md) `-Scope [-Name] [-Description] [-State] [-StartRange] [-EndRange] [-Exclusion] [-LeaseDuration] [-PassThru]` | changes a scope: only what is given changes; its network and mask stay |
| [`Remove-PSGPODhcpScope`](commands/remove-psgpodhcpscope.md) `-Scope` | deletes a scope with its reservations, leases and options |
| [`Get-PSGPODhcpReservation`](commands/get-psgpodhcpreservation.md) `-Scope [-IPAddress]` | the reservations of a scope: address, MAC address, name, description |
| [`Add-PSGPODhcpReservation`](commands/add-psgpodhcpreservation.md) `-Scope -IPAddress -ClientId -Lease [-Name] [-Description] [-Type]` | reserves an address for a client, or makes a lease a reservation |
| [`Set-PSGPODhcpReservation`](commands/set-psgpodhcpreservation.md) `-Reservation [-IPAddress] [-ClientId] [-Name] [-Description] [-Type] [-PassThru]` | changes a reservation |
| [`Remove-PSGPODhcpReservation`](commands/remove-psgpodhcpreservation.md) `-Reservation` | deletes a reservation |
| [`Get-PSGPODhcpLease`](commands/get-psgpodhcplease.md) `-Scope [-State]` | the leases of a scope: address, client, state, end; the reservations no client holds |
| [`Remove-PSGPODhcpLease`](commands/remove-psgpodhcplease.md) `-Lease` | deletes a lease: its address may go to another client |
| [`Get-PSGPODhcpOption`](commands/get-psgpodhcpoption.md) `-DhcpServer -Scope -Reservation -Policy [-OptionId] [-PolicyName] [-VendorClass] [-UserClass]` | the options of the server, of a scope, of a reservation or of a policy; those of a user or vendor class (Windows) |
| [`Set-PSGPODhcpOption`](commands/set-psgpodhcpoption.md) `-DhcpServer -Scope -Reservation -Policy -OptionId -Value [-VendorClass] [-UserClass] [-PassThru]` | sets an option, its values checked as its definition wants them; of a policy, of a user or vendor class (Windows) |
| [`Remove-PSGPODhcpOption`](commands/remove-psgpodhcpoption.md) `-Option` | deletes an option: the clients get it from the level above |
| [`Get-PSGPODhcpOptionDefinition`](commands/get-psgpodhcpoptiondefinition.md) `-DhcpServer [-OptionId] [-VendorClass] [-Custom]` | the definitions of the options of a server: the standard ones, those of its administrator, those of its vendor classes |
| [`Add-PSGPODhcpOptionDefinition`](commands/add-psgpodhcpoptiondefinition.md) `-DhcpServer -OptionId -Name -Type [-Multiple] [-Description] [-VendorClass] [-RecordType] [-DefaultValue] [-PassThru]` | defines an option, as Set Predefined Options of the DHCP console of Windows or `option-def` of Kea |
| [`Set-PSGPODhcpOptionDefinition`](commands/set-psgpodhcpoptiondefinition.md) `-Definition [-Name] [-Description] [-DefaultValue] [-PassThru]` | changes the name, description and default value of a definition; its code and type stay |
| [`Remove-PSGPODhcpOptionDefinition`](commands/remove-psgpodhcpoptiondefinition.md) `-Definition` | deletes the definition of an option with its values; not a standard one |
| [`Get-PSGPODhcpClass`](commands/get-psgpodhcpclass.md) `-DhcpServer [-Name] [-Type]` | the user and vendor classes of a DHCP server of Windows |
| [`Add-PSGPODhcpClass`](commands/add-psgpodhcpclass.md) `-DhcpServer -Name -Type [-Data] [-DataHex] [-Description] [-PassThru]` | adds a user or vendor class: what its clients send (option 77, option 60) |
| [`Set-PSGPODhcpClass`](commands/set-psgpodhcpclass.md) `-Class [-Description] [-Data] [-DataHex] [-PassThru]` | changes the description and the data of a class |
| [`Remove-PSGPODhcpClass`](commands/remove-psgpodhcpclass.md) `-Class` | deletes a class, not one a policy names |
| [`Get-PSGPODhcpPolicy`](commands/get-psgpodhcppolicy.md) `-DhcpServer -Scope [-Name]` | the policies of a server or of a scope by their rank; the client classes of Kea, the classes of ISC dhcpd |
| [`New-PSGPODhcpPolicy`](commands/new-psgpodhcppolicy.md) `-DhcpServer -Scope -Name [-Condition] [-VendorClass] [-UserClass] [-MacAddress] [-ClientId] [-Fqdn] [-RelayAgent] [-CircuitId] [-RemoteId] [-SubscriberId] [-Description] [-Disabled] [-ProcessingOrder] [-Range] [-LeaseDuration] [-PassThru]` | creates a policy: its conditions, its ranges in its scope, its lease duration |
| [`Set-PSGPODhcpPolicy`](commands/set-psgpodhcppolicy.md) `-Policy [-NewName] [-Description] [-Enabled] [-ProcessingOrder] [-Condition] [-VendorClass] [-UserClass] [-MacAddress] [-ClientId] [-Fqdn] [-RelayAgent] [-CircuitId] [-RemoteId] [-SubscriberId] [-Range] [-LeaseDuration] [-PassThru]` | changes a policy: a condition given replaces that of its kind |
| [`Remove-PSGPODhcpPolicy`](commands/remove-psgpodhcppolicy.md) `-Policy` | deletes a policy with its options |
| [`Get-PSGPODhcpAuthorizedServer`](commands/get-psgpodhcpauthorizedserver.md) `[-DnsName]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | the DHCP servers authorized in the domain (`CN=NetServices` of the configuration of the forest) |
| [`Add-PSGPODhcpAuthorizedServer`](commands/add-psgpodhcpauthorizedserver.md) `-DnsName -IPAddress [-PassThru]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | authorizes a DHCP server, as `Add-DhcpServerInDC` |
| [`Remove-PSGPODhcpAuthorizedServer`](commands/remove-psgpodhcpauthorizedserver.md) `-AuthorizedServer [-DnsName] [-IPAddress]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | takes the authorization of a DHCP server out |
| [`Register-PSGPODhcpServer`](commands/register-psgpodhcpserver.md) `-Name -KeaUri [-UserName] -OmapiHost [-OmapiPort] [-KeyName] -ConfigurationPath [-LeasesPath]` `[-Directory] [-Server] [-Credential] [-UseSsl]` | adds a Kea or ISC dhcpd server to the configuration of the domain, for every console |
| [`Unregister-PSGPODhcpServer`](commands/unregister-psgpodhcpserver.md) `-Name` `[-Directory] [-Server] [-Credential] [-UseSsl]` | takes it out |
| [`Show-DhcpManagerAvalonia`](commands/show-dhcpmanageravalonia.md) `[-Server] [-Credential] [-UseSsl] [-Directory] [-DhcpServer] [-Language]` | opens the console of the DHCP, as the DHCP console of Windows: the tree of the servers, their scopes and their folders, what the node selected holds |

```powershell
$dhcp = Get-PSGPODhcpServer -ComputerName dhcp1.corp.contoso.com
$scope = $dhcp | New-PSGPODhcpScope -ScopeId 10.0.4.0 -PrefixLength 24 -StartRange 10.0.4.50 -EndRange 10.0.4.250 -Name 'Lyon - Workstations'
$scope | Set-PSGPODhcpOption -OptionId 3 -Value 10.0.4.1
$scope | Get-PSGPODhcpLease | Where-Object HostName -Like 'lyo-prn-*' | Add-PSGPODhcpReservation
Get-PSGPODhcpServer -KeaUri http://kea01.corp.contoso.com:8000/ -KeaCredential (Get-Credential kea-api) | Get-PSGPODhcpScope
```

## The names of GroupPolicy and ActiveDirectory

The commands that have the names, the parameters and the objects of the modules of Microsoft, for the
scripts written for them, on Windows and on Linux, against Active Directory and Samba AD. What each one
does as Microsoft's, and where it differs: [GroupPolicy](compatibility-grouppolicy.md),
[ActiveDirectory](compatibility-activedirectory.md).

HMAD imported, `Get-ADUser` or `New-GPO` is its own command, even where the modules of Microsoft are
installed. The name of the module before the command chooses: `ActiveDirectory\Get-ADUser`,
`GroupPolicy\New-GPO`, `HMAD\New-GPO`.

<!-- The names of Microsoft: written by CI/Update-CommandReference.ps1 -->

| Object | Module of Microsoft | Commands |
|---|---|---|
| `GPInheritance` | GroupPolicy | [`Get-GPInheritance`](commands/get-gpinheritance.md), [`Set-GPInheritance`](commands/set-gpinheritance.md) |
| `GPLink` | GroupPolicy | [`New-GPLink`](commands/new-gplink.md), [`Remove-GPLink`](commands/remove-gplink.md), [`Set-GPLink`](commands/set-gplink.md) |
| `GPO` | GroupPolicy | [`Backup-GPO`](commands/backup-gpo.md), [`Copy-GPO`](commands/copy-gpo.md), [`Get-GPO`](commands/get-gpo.md), [`Import-GPO`](commands/import-gpo.md), [`New-GPO`](commands/new-gpo.md), [`Remove-GPO`](commands/remove-gpo.md), [`Rename-GPO`](commands/rename-gpo.md), [`Restore-GPO`](commands/restore-gpo.md) |
| `GPOManagerAvalonia` | GroupPolicy | [`Show-GPOManagerAvalonia`](commands/show-gpomanageravalonia.md) |
| `GPOReport` | GroupPolicy | [`Get-GPOReport`](commands/get-gporeport.md) |
| `GPPermission` | GroupPolicy | [`Get-GPPermission`](commands/get-gppermission.md), [`Set-GPPermission`](commands/set-gppermission.md) |
| `GPPrefRegistryValue` | GroupPolicy | [`Get-GPPrefRegistryValue`](commands/get-gpprefregistryvalue.md), [`Remove-GPPrefRegistryValue`](commands/remove-gpprefregistryvalue.md), [`Set-GPPrefRegistryValue`](commands/set-gpprefregistryvalue.md) |
| `GPRegistryValue` | GroupPolicy | [`Get-GPRegistryValue`](commands/get-gpregistryvalue.md), [`Remove-GPRegistryValue`](commands/remove-gpregistryvalue.md), [`Set-GPRegistryValue`](commands/set-gpregistryvalue.md) |
| `GPResultantSetOfPolicy` | GroupPolicy | [`Get-GPResultantSetOfPolicy`](commands/get-gpresultantsetofpolicy.md) |
| `GPStarterGPO` | GroupPolicy | [`Get-GPStarterGPO`](commands/get-gpstartergpo.md), [`New-GPStarterGPO`](commands/new-gpstartergpo.md) |
| `GPUpdate` | GroupPolicy | [`Invoke-GPUpdate`](commands/invoke-gpupdate.md) |
| `ADAccount` | ActiveDirectory | [`Disable-ADAccount`](commands/disable-adaccount.md), [`Enable-ADAccount`](commands/enable-adaccount.md), [`Search-ADAccount`](commands/search-adaccount.md), [`Unlock-ADAccount`](commands/unlock-adaccount.md) |
| `ADAccountAuthorizationGroup` | ActiveDirectory | [`Get-ADAccountAuthorizationGroup`](commands/get-adaccountauthorizationgroup.md) |
| `ADAccountControl` | ActiveDirectory | [`Set-ADAccountControl`](commands/set-adaccountcontrol.md) |
| `ADAccountExpiration` | ActiveDirectory | [`Clear-ADAccountExpiration`](commands/clear-adaccountexpiration.md), [`Set-ADAccountExpiration`](commands/set-adaccountexpiration.md) |
| `ADAccountPassword` | ActiveDirectory | [`Set-ADAccountPassword`](commands/set-adaccountpassword.md) |
| `ADComputer` | ActiveDirectory | [`Get-ADComputer`](commands/get-adcomputer.md), [`New-ADComputer`](commands/new-adcomputer.md), [`Remove-ADComputer`](commands/remove-adcomputer.md), [`Set-ADComputer`](commands/set-adcomputer.md) |
| `ADComputerServiceAccount` | ActiveDirectory | [`Get-ADComputerServiceAccount`](commands/get-adcomputerserviceaccount.md) |
| `ADDefaultDomainPasswordPolicy` | ActiveDirectory | [`Get-ADDefaultDomainPasswordPolicy`](commands/get-addefaultdomainpasswordpolicy.md), [`Set-ADDefaultDomainPasswordPolicy`](commands/set-addefaultdomainpasswordpolicy.md) |
| `ADDirectoryServer` | ActiveDirectory | [`Move-ADDirectoryServer`](commands/move-addirectoryserver.md) |
| `ADDomain` | ActiveDirectory | [`Get-ADDomain`](commands/get-addomain.md) |
| `ADDomainController` | ActiveDirectory | [`Get-ADDomainController`](commands/get-addomaincontroller.md) |
| `ADDomainControllerPasswordReplicationPolicy` | ActiveDirectory | [`Get-ADDomainControllerPasswordReplicationPolicy`](commands/get-addomaincontrollerpasswordreplicationpolicy.md) |
| `ADFineGrainedPasswordPolicy` | ActiveDirectory | [`Get-ADFineGrainedPasswordPolicy`](commands/get-adfinegrainedpasswordpolicy.md), [`New-ADFineGrainedPasswordPolicy`](commands/new-adfinegrainedpasswordpolicy.md), [`Remove-ADFineGrainedPasswordPolicy`](commands/remove-adfinegrainedpasswordpolicy.md), [`Set-ADFineGrainedPasswordPolicy`](commands/set-adfinegrainedpasswordpolicy.md) |
| `ADFineGrainedPasswordPolicySubject` | ActiveDirectory | [`Add-ADFineGrainedPasswordPolicySubject`](commands/add-adfinegrainedpasswordpolicysubject.md), [`Get-ADFineGrainedPasswordPolicySubject`](commands/get-adfinegrainedpasswordpolicysubject.md), [`Remove-ADFineGrainedPasswordPolicySubject`](commands/remove-adfinegrainedpasswordpolicysubject.md) |
| `ADForest` | ActiveDirectory | [`Get-ADForest`](commands/get-adforest.md) |
| `ADGroup` | ActiveDirectory | [`Get-ADGroup`](commands/get-adgroup.md), [`New-ADGroup`](commands/new-adgroup.md), [`Remove-ADGroup`](commands/remove-adgroup.md), [`Set-ADGroup`](commands/set-adgroup.md) |
| `ADGroupMember` | ActiveDirectory | [`Add-ADGroupMember`](commands/add-adgroupmember.md), [`Get-ADGroupMember`](commands/get-adgroupmember.md), [`Remove-ADGroupMember`](commands/remove-adgroupmember.md) |
| `ADObject` | ActiveDirectory | [`Get-ADObject`](commands/get-adobject.md), [`Move-ADObject`](commands/move-adobject.md), [`New-ADObject`](commands/new-adobject.md), [`Remove-ADObject`](commands/remove-adobject.md), [`Rename-ADObject`](commands/rename-adobject.md), [`Set-ADObject`](commands/set-adobject.md), [`Sync-ADObject`](commands/sync-adobject.md) |
| `ADOptionalFeature` | ActiveDirectory | [`Get-ADOptionalFeature`](commands/get-adoptionalfeature.md) |
| `ADOrganizationalUnit` | ActiveDirectory | [`Get-ADOrganizationalUnit`](commands/get-adorganizationalunit.md), [`New-ADOrganizationalUnit`](commands/new-adorganizationalunit.md), [`Remove-ADOrganizationalUnit`](commands/remove-adorganizationalunit.md), [`Set-ADOrganizationalUnit`](commands/set-adorganizationalunit.md) |
| `ADPrincipalGroupMembership` | ActiveDirectory | [`Add-ADPrincipalGroupMembership`](commands/add-adprincipalgroupmembership.md), [`Get-ADPrincipalGroupMembership`](commands/get-adprincipalgroupmembership.md), [`Remove-ADPrincipalGroupMembership`](commands/remove-adprincipalgroupmembership.md) |
| `ADReplicationConnection` | ActiveDirectory | [`Get-ADReplicationConnection`](commands/get-adreplicationconnection.md), [`Set-ADReplicationConnection`](commands/set-adreplicationconnection.md) |
| `ADReplicationPartnerMetadata` | ActiveDirectory | [`Get-ADReplicationPartnerMetadata`](commands/get-adreplicationpartnermetadata.md) |
| `ADReplicationSite` | ActiveDirectory | [`Get-ADReplicationSite`](commands/get-adreplicationsite.md), [`New-ADReplicationSite`](commands/new-adreplicationsite.md), [`Remove-ADReplicationSite`](commands/remove-adreplicationsite.md), [`Set-ADReplicationSite`](commands/set-adreplicationsite.md) |
| `ADReplicationSiteLink` | ActiveDirectory | [`Get-ADReplicationSiteLink`](commands/get-adreplicationsitelink.md), [`New-ADReplicationSiteLink`](commands/new-adreplicationsitelink.md), [`Remove-ADReplicationSiteLink`](commands/remove-adreplicationsitelink.md), [`Set-ADReplicationSiteLink`](commands/set-adreplicationsitelink.md) |
| `ADReplicationSiteLinkBridge` | ActiveDirectory | [`Get-ADReplicationSiteLinkBridge`](commands/get-adreplicationsitelinkbridge.md), [`New-ADReplicationSiteLinkBridge`](commands/new-adreplicationsitelinkbridge.md), [`Remove-ADReplicationSiteLinkBridge`](commands/remove-adreplicationsitelinkbridge.md), [`Set-ADReplicationSiteLinkBridge`](commands/set-adreplicationsitelinkbridge.md) |
| `ADReplicationSubnet` | ActiveDirectory | [`Get-ADReplicationSubnet`](commands/get-adreplicationsubnet.md), [`New-ADReplicationSubnet`](commands/new-adreplicationsubnet.md), [`Remove-ADReplicationSubnet`](commands/remove-adreplicationsubnet.md), [`Set-ADReplicationSubnet`](commands/set-adreplicationsubnet.md) |
| `ADReplicationUpToDatenessVectorTable` | ActiveDirectory | [`Get-ADReplicationUpToDatenessVectorTable`](commands/get-adreplicationuptodatenessvectortable.md) |
| `ADRootDSE` | ActiveDirectory | [`Get-ADRootDSE`](commands/get-adrootdse.md) |
| `ADServiceAccount` | ActiveDirectory | [`Get-ADServiceAccount`](commands/get-adserviceaccount.md) |
| `ADTrust` | ActiveDirectory | [`Get-ADTrust`](commands/get-adtrust.md) |
| `ADUser` | ActiveDirectory | [`Get-ADUser`](commands/get-aduser.md), [`New-ADUser`](commands/new-aduser.md), [`Remove-ADUser`](commands/remove-aduser.md), [`Set-ADUser`](commands/set-aduser.md) |
| `ADUserResultantPasswordPolicy` | ActiveDirectory | [`Get-ADUserResultantPasswordPolicy`](commands/get-aduserresultantpasswordpolicy.md) |

<!-- End of the names of Microsoft -->

## What they return

| Type | From | Main properties |
|---|---|---|
| `GPOToolsDirectory` | `Get-PSGPODirectory`, `Import-PSGPODirectory` | `DomainName`, `Domain`, `Gpos`, `Account`, `CanCreateGpo`, `Workflow` |
| `GPOToolsGpo` | `.Gpos`, `New-PSGPO` | `DisplayName`, `Id`, `Version`, `Flags`, `SecurityFiltering`, `DeniedTo`, `CanEdit`, `Owner`, `ApprovalState`, `RemovedAtApproval`, `WmiFilterId` |
| `PSGPOTools.GpoReport` | `Get-PSGPOReport` | `DisplayName`, `Id`, `Status`, `Links`, `Permissions`, `Extensions`, `Computer`, `User`, `NotInterpreted` |
| `PSGPOTools.Permission` | `Get-PSGPOPermission`, `Set-PSGPOPermission` | `GpoName`, `GpoId`, `Trustee`, `Sid`, `Permission`, `Inherited`, `Denied` |
| `PSGPOTools.Backup` | `Backup-PSGPO`, `Get-PSGPOBackup` | `Path`, `Id`, `DisplayName`, `BackedUp`, `BackedUpBy`, `Modified`, `Comment`, `Labels`, `Files` |
| `PSGPOTools.SettingChange` | `Compare-PSGPOBackup`, `Get-PSGPODrift` | `Change`, `Scope`, `Path`, `Name`, `Before`, `After` |
| `GPOToolsPolicyRuleSet` | `Get-PSGPOPolicyRuleSet` | `Name`, `Path`, `Rules`, `Extensions`, `GetPolicyNames()` |
| `PSGPOTools.PolicyRuleComparison` | `Compare-PSGPOPolicyRuleSet` | `Scope`, `Path`, `Name`, `Option`, a property per set, `Conflict`, `Difference`, `PolicyType`, `Group`, `Setting`, `Explain`, `Cells` |
| `PSGPOTools.Drift` | `Get-PSGPODrift` | `DisplayName`, `State`, `Approved`, `ApprovedBy`, `Changes` |
| `PSGPOTools.HealthFinding` | `Test-PSGPOHealth` | `Severity`, `Check`, `Target`, `Id`, `DomainController`, `Detail` |
| `PSGPOTools.PostureFinding` | `Test-PSGPOSecurityPosture` | `Severity`, `Check`, `Target`, `Principal`, `Detail` |
| `PSGPOTools.GpoInheritance` | `Get-PSGPOInheritance` | `Name`, `ContainerType`, `Path`, `GpoInheritanceBlocked`, `GpoLinks`, `InheritedGpoLinks` |
| `PSGPOTools.ReplicationStatus` | `Get-PSGPOReplicationStatus` | `DomainController`, `IsBaseline`, `DisplayName`, `Id`, `State`, `DirectoryVersion`, `SysvolVersion`, `BaselineVersion`, `Detail` |
| `PSGPOTools.Restore` | `Restore-PSGPO` | `DisplayName`, `Id`, `Version`, `BackupBefore`, `CreatedAgain`, `Linked`, `Problems` |
| `PSGPOTools.RemovedBackup` | `Remove-PSGPOBackup` | `DisplayName`, `Id`, `Backups`, `Templates`, `Path` |
| `PSGPOTools.Link` | `New-PSGPOLink`, `Set-PSGPOLink` | `DisplayName`, `Target`, `Order`, `Enabled`, `Enforced` |
| `PSGPOTools.AuditEntry` | `Get-PSGPOAuditLog` | `Time`, `Account`, `Computer`, `Server`, `Action`, `Target`, `GpoName`, `GpoId`, `Module`, `Details` |
| `PSGPOTools.WmiFilter` | `Get-PSGPOWmiFilter`, `New-PSGPOWmiFilter`, `Set-PSGPOWmiFilter` | `Name`, `Id`, `Description`, `Queries`, `Gpos`, `DistinguishedName` |
| `PSGPOTools.Approval` | `Approve-PSGPO` | `DisplayName`, `Owner`, `CreatedBy`, `CreatorRights`, `AppliedBy`, `DeniedTo`, `GroupsCreated`, `RemovedPermissions`, `Backup` |
| `GPOToolsLdapDirectory` | `Get-PSGPODirectory` | those of `GPOToolsDirectory`, and `Server`, `ServerType`, `ServerVersion`, `PdcEmulator` |
| `GPOToolsContainer` | `.GetRootContainer()`, `.Children` | `Name`, `DistinguishedName`, `Kind`, `Description`, `IsAdvanced`, `CreatableClasses`, `Children`, `Parent` |
| `GPOToolsObject` | `Get-PSGPOObject`, `.GetObjects()` | `Name`, `DistinguishedName`, `ObjectClass`, `Description`, `ObjectGuid`, `ObjectSid`, `WhenCreated`, `WhenChanged`, `IsAdvanced` |
| `GPOToolsUser` | `Get-PSGPOObject` | those of `GPOToolsObject`, and `SamAccountName`, `UserPrincipalName`, `DisplayName`, `GivenName`, `Surname`, `Mail`, `IsDisabled`, `PasswordNeverExpires`, `LockoutTime`, `LastLogon`, `PasswordLastSet`, `AccountExpires`, `MemberOf` |
| `GPOToolsGroup` | `Get-PSGPOObject` | those of `GPOToolsObject`, and `SamAccountName`, `Scope` (`DomainLocal`, `Global`, `Universal`), `IsSecurity`, `IsBuiltin`, `Mail`, `ManagedBy`, `MemberOf` |
| `GPOToolsComputer` | `Get-PSGPOObject` | those of `GPOToolsObject`, and `SamAccountName`, `DnsHostName`, `OperatingSystem`, `OperatingSystemVersion`, `IsDisabled`, `IsDomainController`, `IsReadOnlyDomainController`, `LastLogon`, `MemberOf` |
| `GPOToolsContact` | `Get-PSGPOObject` | those of `GPOToolsObject`, and `DisplayName`, `GivenName`, `Surname`, `Mail`, `MemberOf` |
| `PSGPOTools.AuditShareFolder` | `Initialize-PSGPOAuditShare` | `Path`, `Writers`, `Readers`, `Sddl` |
| `PSGPOTools.AuditImport` | `Import-PSGPOAuditLog` | `File`, `Tier`, `Account`, `Computer`, `Changes` |
| `PSGPOTools.AuditRetention` | `Invoke-PSGPOAuditRetention` | `Module`, `Month`, `Files`, `Archive` |
| `PSGPOTools.AddOn` | `Register-PSGPOAddOn` | `Name`, `Edition`, `Version`, `Contract`, `State`, `Reason`, `Path` |
| `PSGPOTools.Update` | `Test-PSGPOUpdate` | `Name`, `InstalledVersion`, `LatestVersion`, `UpdateAvailable`, `Published`, `UpdateCommand`, `AddOns`, `Package` |
| `PSGPOTools.EventSource` | `Register-PSGPOEventSource` | `Source`, `Log`, `Created` |
| `GPOToolsDnsZone` | `Get-PSGPODnsZone` | `Name`, `DistinguishedName`, `Partition` (`Domain`, `Forest`, `Legacy`), `Kind` (`Forward`, `Reverse`, `RootHints`, `TrustAnchors`), `ZoneType`, `DynamicUpdate`, `AgingEnabled`, `NoRefreshInterval`, `RefreshInterval`, `ScavengingServers` |
| `GPOToolsDnsRecord` | `Get-PSGPODnsRecord` | `Zone`, `Name`, `HostName`, `Type`, `Data`, `TimeToLive`, `TimeStamp`, `Address`, `Target`, `Preference`, `Priority`, `Weight`, `Port`, `Text`, and for the SOA `SerialNumber`, `PrimaryServer`, `ResponsiblePerson`, `Refresh`, `Retry`, `Expire`, `MinimumTimeToLive` |
| `GPOToolsDelegationRole` | `Get-PSGPODelegationRole` | `Name`, `Description`, `Tasks`, `Permissions`, `Source` |
| `GPOToolsRoleAssignment` | `Get-PSGPORoleAssignment`, `Grant-PSGPODelegation -Role -PassThru` | `Role`, `Principal`, `Sid`, `DistinguishedName`, `State` (`Granted`, `Partial`), `Missing` |
| `PSCustomObject` | `Get-PSGPOConfiguration` | `DefaultPath`, `Domain`, `DomainPath`, `DomainFileExists`, `Problem`, `Configuration` |
