# Users and Computers

![The Users and Computers tile](../assets/screenshots/150-tile-users-and-computers.png){ align=right width="170" }

`Show-UsersAndComputersAvalonia` (or the **Users and Computers** tile of `Start-HGPM`) opens the
console of the users and computers of a domain, as Active Directory Users and Computers (dsa.msc):
the tree of the domain on the left, the containers and objects of the selected container on the
right. It works with Samba AD and Active Directory, from Windows and Linux, over LDAP.

```powershell
Show-UsersAndComputersAvalonia                                  # the domain of the computer
Show-UsersAndComputersAvalonia -Server dc.hardenbox.labo        # Linux: a Kerberos ticket first (kinit)
Show-UsersAndComputersAvalonia -Server dc.contoso.com -Credential (Get-Credential) -UseSsl
```

![The console of the users and computers](../assets/screenshots/96-users-computers.png)

The domain is read before the window opens: `-Server`, else the domain of the computer, from its
PDC emulator. When it cannot be read, the window says why, and **Refresh** tries again. The status
bar gives this computer, its domain, the domain controller read and the account it was read with,
and the version of HGPM.

## The tree and the list

- **The tree**: the domain, its organizational units and containers (`CN=Users`,
  `CN=Computers`...), the builtin domain. The selected container is listed on the right.
- **The list**: the containers and the objects of the selected container, by name: its users,
  groups, computers, contacts and other objects, their type as Active Directory Users and Computers
  names it (*Security Group - Global*...) and their description; a disabled account is greyed. A
  double-click opens a container, or the properties of an object.
- The objects of a container are read when it is selected, one level, never the whole domain at
  once: a domain of many objects opens as fast as a small one.
- **Advanced Features** shows the containers and objects kept for the advanced view (`CN=System`
  and what is in it, `LostAndFound`...), and the page **Security** of the properties.
- A **shield** on the icon of a container says that it delegates ([below](#where-the-delegations-are));
  **Delegated OUs** keeps in the tree only the containers that delegate and the path to them.
- **Refresh** (F5) reads the domain again, the container selected and the advanced view kept.

## Find { #find }

The text above the list (Ctrl+F) finds the users, groups, computers and contacts of the selected
container and of those below it whose name begins with it, as Find of Active Directory Users and
Computers: the name, the display name, the given name, the surname or the account; "Alice Martin"
finds the given name and the surname together. The list of the types narrows it. Enter finds,
**Clear** or Escape goes back to the container.

The objects found are listed with their folder, the first 1000. **Open the folder**, in the menu of
the list, opens the container of an object found, the object selected.

![Find](../assets/screenshots/97-users-computers-search.png)

## The properties { #properties }

A double-click on an object, or **Properties** in its menu, opens its properties in a window of
their own, beside the console, its pages listed on the left, as the property pages of Active
Directory Users and Computers for its kind: General, Address, Account (its logon names and its
options), Profile, Telephones, Organization, Member Of (its primary group said under it), Members,
Managed By, Operating System, Location, [LAPS](#laps), Object, [Security](#security) in the
advanced view, and [Attributes](#attributes). They are read when the window opens; several can be
open at once, and they close with the console.

![The properties of a user](../assets/screenshots/98-users-computers-properties.png)

The fields are changed there, as in Active Directory Users and Computers: the names, the address,
the logon names (the account name after the NetBIOS name of the domain), the options of the account
(Password never expires, Account is disabled... the bits of `userAccountControl`; User must change
password at next logon; Unlock account, when it is locked out), **Account expires** (Never, or a
date), the profile, the telephones, the organization, and **Manager** and **Managed By**
(**Change...** chooses the user or contact in the window Select, **Clear**). **Apply** writes what
changed in one change of the domain (the add-ons, then the [audit log](audit-log.md), `SetAttributes`:
each attribute, its values before and after), **OK** writes and closes, **Cancel** forgets it; a
refusal of the domain controller (an account name used twice, a right the account has not) is said
under the pages, the fields kept. What the account may not write (the domain controller says it:
`allowedAttributesEffective`), what the domain controller keeps (the GUID, the SID, the times), the
names (Rename), the groups (Member Of) and the scope of a group stay read only.

![The page General being changed](../assets/screenshots/129-users-computers-edit.png)

### Attributes { #attributes }

The page **Attributes**, as the Attribute Editor of Active Directory Users and Computers: every
attribute of the object, its name as the schema writes it, its values in words (a time in local
time, `(never)`, the flags of `userAccountControl` and `groupType`); the text above filters them,
**Show only attributes that have values** cleared lists those it may have too (`<not set>`). A
double-click or **Edit...** opens the editor of an attribute: one value (String Attribute Editor:
**Clear**) or several (Multi-valued String Editor: **Add**, **Remove**), the values checked against
its syntax (a number, TRUE or FALSE, a distinguished name, a generalized time) and written at once.
An attribute in bytes (a SID, a security descriptor...) is shown, not changed.

![The page Attributes](../assets/screenshots/130-users-computers-attributes.png)

![The editor of an attribute](../assets/screenshots/131-users-computers-attribute-editor.png)

The pages **Members** of a group and **Member Of** of an object have **Add...** and **Remove**:
Add chooses the objects, or the groups, in the window Select (their name begins with the text, the
first 200, several at once); Remove takes the selected rows out, once confirmed. The page is read
again. A group holds what its scope lets it, and an account is not removed from its primary group:
the window says why under the pages.

![The members of a group](../assets/screenshots/99-users-computers-members.png)

The page **Object** says whether the object is protected from accidental deletion: *Protect object
from accidental deletion*, read from its permissions, as on the page Object of Active Directory
Users and Computers. Checking it protects the object, clearing it removes the protection, at once
(to the [audit log](audit-log.md), `SetDeletionProtection`); a refusal of the domain controller
clears it back and is said under the pages. Not for the domain nor `Builtin`, not in a directory
read only. A new organizational unit is protected by default, and **Delete** of an object protected
asks whether to remove its protection first.

![Protect object from accidental deletion](../assets/screenshots/109-users-computers-protection.png)

## LAPS { #laps }

A computer whose LAPS manages the password of its local administrator has a **LAPS** page in its
properties, as the LAPS tab of Active Directory Users and Computers; **LAPS Password...** in the
menu of the computer opens its properties on that page. It says the kind of LAPS (Windows LAPS,
encrypted or not, or legacy Microsoft LAPS) and when the password expires. The password is not read
when the page opens: **Show password** reads it (once for the window) and shows it, **Hide
password** hides it again; **Copy** puts it on the clipboard without showing it. Each read goes to
the [audit log](audit-log.md) (`ReadLapsPassword`), never the password. The page then says the
account (legacy LAPS does not keep it) and when the password was set.

- An encrypted password of Windows LAPS is decrypted when the account is among the readers the
  policy of Windows LAPS names: on Windows by the system, on Linux by HGPM with the key the domain
  controller gives ([`Get-PSGPOLapsPassword`](../reference/commands/get-psgpolapspassword.md) says
  how). **Password history** lists the passwords it kept before, newest first.
- **Expire now** sets the expiration of the password to now: the computer sets a new one at its
  next processing cycle (`SetLapsPasswordExpiration` in the audit log). Not in a directory read
  only.
- Why a password is not read (the account may not, it is not decrypted) is said under the pages.

The passwords are never among the attributes of the properties, not even on the page Attributes:
only the LAPS page reads them, so that each read is in the audit log.

![The LAPS page of a computer](../assets/screenshots/108-users-computers-laps.png)

## Security { #security }

In the advanced view (**Advanced Features**), the properties of an object have a **Security** page,
as the Security tab and Advanced Security Settings of Active Directory Users and Computers: its
owner, whether it inherits the permissions of its container, and each entry of its permissions in
words: allowed or denied, the account, the access (Full control, Read, Reset Password, Create User
objects...), the container an inherited one comes from, and what it applies to (This object only,
Descendant User objects...). The names of the classes, attributes and extended rights are read once
from the schema of the forest; the permissions when the page is shown.

A right-click on the list opens its menu, with what the account may do there:

- **Add...** and **Edit...** open the window of an entry: the account (typed, or chosen with
  **Select...**), Allow or Deny, what it applies to; then either the general permissions (Full
  control, Read, Write, the rights one by one), or those for one class (Create, Delete), one
  property or property set (Read, Write), one extended right or one validated write, its name
  suggested.
- **Remove**, once confirmed: the entries set on the object. An inherited entry is changed on the
  container it comes from.
- **Change owner...**: the name of the new owner.
- **Disable inheritance**: the permissions of its container no longer apply to it, those it
  inherits converted into its own or removed, as Active Directory Users and Computers asks;
  **Enable inheritance** brings them back.

Each change is asked first to the add-ons, then written to the [audit log](audit-log.md), the entry
in SDDL. A directory read only shows the page without its menu.

![The Security page](../assets/screenshots/110-users-computers-security.png)

![The window of an entry](../assets/screenshots/111-users-computers-permission-entry.png)

## The actions

The actions are in the menus of the console, as in Active Directory Users and Computers: a
right-click on a container of the tree, or on an object of the list, opens the menu of what was
clicked, with what the account may do there. Once done, the container is listed again, the object
selected, and the list says it under it; a refusal is said there too, and in the
[technical log](audit-log.md#the-technical-log).

| Menu | Of | Does |
|---|---|---|
| **Delegate a role** | an organizational unit, a container, the domain | the roles of the domain: the one chosen checked in the window Delegation of Control ([below](#delegate-control)) |
| **Delegate Control...** | an organizational unit, a container, the domain | the users or groups, the tasks ([below](#delegate-control)) |
| **New** | a container of the tree; in the list, an organizational unit, else the container listed | User, Group, Computer, Contact, Organizational unit: those the account may create there (none in `Builtin`) |
| **Properties** | an object, a container | its properties |
| **Open the folder** | an object found | its container, the object selected |
| **Resultant Password Settings...** | a user, a group | the password policy that applies to it, and why ([below](#resultant-password-settings)) |
| **LAPS Password...** | a computer with LAPS | its properties on the LAPS page ([above](#laps)) |
| **Enable Account**, **Disable Account** | a user, a computer | the one the account needs |
| **Reset Password...** | a user | the window Reset Password |
| **Add to a group...** | the objects of the rows selected | the groups chosen in the window Select |
| **Move...** | an object, a container | to a container chosen in the tree of the domain |
| **Delete** | an object, a container | once confirmed |
| **Rename** | an object, a container | its new name |

### New { #new }

**New** opens the window New Object, as the wizards of Active Directory Users and Computers on one
page, for the container right-clicked:

- **a user**: its first name and its last name; its full name, its logon name and its
  pre-Windows 2000 name follow from them until they are typed. Its password is typed twice, or
  **generated**: at least as long as the password policy of the domain asks, without the names of
  the account, **Copy** and **Show the password** to keep it. The account is enabled when it has a
  password; *User must change password at next logon*, *Password never expires*, *Account is
  disabled*.
- **a group**: its name, its pre-Windows 2000 name, its scope (Domain Local, Global, Universal) and
  its type (Security, Distribution).
- **a computer**: its name and its pre-Windows 2000 name, before it joins the domain.
- **a contact**: a person with no account: its first name, its last name, its full name and its
  display name.
- **an organizational unit**: its name, *Protect container from accidental deletion* checked by
  default.

A name already in the container, an account name already used or a password the policy refuses
is said in the window, which stays open; nothing is left half made.

![A new user](../assets/screenshots/100-users-computers-new-user.png)

### Reset Password { #reset-password }

**Reset Password...** of a user, as in Active Directory Users and Computers: the new password typed
twice, *User must change password at next logon*, *Unlock the user's account* with the lockout
status read on the domain controller. Above them, the policy of the user: its fine-grained password
policy (PSO) when one applies, else the policy of the domain; the [Password Settings](password-policies.md)
console manages the PSOs and says why one applies.

**Generate** draws a password, or a passphrase, as the
[configuration](../reference/configuration.md#password) asks, at least as long as the policy of the
user asks and without the names of the account; **Copy** puts it on the clipboard, and **Show the
password** shows it. The domain controller checks the password: a refusal is said in the window,
which stays open.

![Reset Password](../assets/screenshots/101-users-computers-reset-password.png)

### Resultant Password Settings { #resultant-password-settings }

**Resultant Password Settings...** of a user or a group, as *View resultant password settings* of
the Active Directory Administrative Center, opens a window beside the console: the fine-grained
password policy (PSO) that applies to the account, or the password policy of the domain, and where
it comes from (for a user, the domain controller has the last word: `msDS-ResultantPSO`); every PSO
that concerns it by order of priority, how it reaches it (directly, through which groups) and why it
applies or not; the settings that apply. For a group: the PSO its members get through it. It reads
only, a directory read only shows it too; the groups of the account are read as they are now. The
[Password Settings](password-policies.md) console manages the PSOs, and shows the same.

![Resultant Password Settings](../assets/screenshots/107-users-computers-resultant-password.png)

### Delegate Control { #delegate-control }

**Delegate Control...** of an organizational unit, a container or the domain (in the tree, or a
row of the list), as the Delegation of Control Wizard of Active Directory Users and Computers on one
page: the users or groups (**Add...** chooses them in the window Select), the
[roles of the domain](delegation-and-roles.md) to give them, and the tasks to delegate:

- those of the wizard of Windows: Create, delete, and manage user accounts; Reset user passwords
  and force password change at next logon; Read all user information; Create, delete and manage
  groups; Modify the membership of a group; Manage Group Policy links; Generate Resultant Set of
  Policy (Planning, Logging); and those of inetOrgPerson;
- Unlock user accounts; Create, delete, and manage computer accounts;
- those of LAPS, when the schema of the forest has LAPS: Read the LAPS passwords of the computers,
  Expire the LAPS passwords of the computers, Let the computers write their own LAPS password (for
  SELF, as `Set-LapsADComputerSelfPermission`).

OK sets on the container the entries of each role and task for each account, as the wizard of
Windows sets them, each one through the add-ons and to the audit log; the [Security](#security) page
shows them, and [`Get-PSGPODelegation`](../reference/commands/get-psgpodelegation.md) says which
tasks a container delegates, and to whom (granted, or partial when some of their entries are
missing). A role is tasks and permissions of its own under a name, defined once for the domain: an
administrator of the domain creates, changes and deletes the roles by a right-click on their list;
the console [Delegation and Roles](delegation-and-roles.md) says who holds which role where.

**Delegate a role**, beside it in the same menus, lists the roles of the domain (their description
in the tooltip): the one chosen opens the window with that role checked, so that only the users or
groups remain to add. When the domain has no role yet, it says that the console Delegation and
Roles defines them.

![Delegation of Control](../assets/screenshots/112-users-computers-delegation.png)

### Where the delegations are { #where-the-delegations-are }

A delegation cannot be seen in Active Directory Users and Computers: it is entries in the
permissions of a container. The console shows it:

- **A shield** on the icon of an organizational unit, a container or the domain that delegates, in
  the tree and in the list: **green** when what it gives is complete, **orange** when it is
  partial: some entries of a role or a task are missing (the role was changed after it was given,
  or an entry was removed by hand). Its tooltip says to whom and what: *Delegated to:
  CORP\GG-Paris-Helpdesk: Helpdesk (role); Unlock user accounts (partial: 1 missing)*.
- What a container delegates is read from its own entries (not those it inherits): the
  [roles of the domain](delegation-and-roles.md), the tasks of the Delegation of Control Wizard, and the
  **other permissions** set by hand for an account (a user or a group created in a domain, whose
  RID is 1000 or more), which no role nor task names. The entries every container has by default
  (Domain Admins, Account Operators, Authenticated Users, SYSTEM...) are not delegations.
- **Delegated OUs**, in the header, keeps in the tree only the containers that delegate and the
  containers on the path to them.
- The page **Delegation** of the properties of an organizational unit, a container or the domain
  lists what it delegates: the account, the role, the task or the other permissions, granted or
  partial (and how many entries are missing). A right-click on the list: **Grant the missing
  entries again** (a partial role or task), **Take back...** once confirmed (its entries out of the
  container), **Delegate Control...**; each change is asked first to the add-ons, then written to the
  [audit log](audit-log.md), and the shields are read again.

The containers are read once when the console opens, in one pass (their security descriptors, a
search by parent container), and again after **Refresh**, a delegation, or a container that
delegates renamed, moved or deleted.

![Delegated OUs: the shields of the containers that delegate](../assets/screenshots/132-users-computers-delegated.png)

![The page Delegation of an organizational unit](../assets/screenshots/133-users-computers-delegation-page.png)

### Move, Delete, Rename { #move-delete-rename }

- **Move...** chooses the container in the tree of the domain; not a container below the one
  moved.
- **Delete** asks to confirm; for a container that holds objects, asks again: they are deleted with
  it. An object **protected from accidental deletion** is not deleted: the console asks whether to
  clear its protection first.
- **Rename** asks the new name of the object or the container.

The domain controller keeps the links: the groups follow an object renamed or moved. The console
reads the container again, following the one renamed or moved.

![Move](../assets/screenshots/102-users-computers-move.png)

### Add to a group { #add-to-a-group }

**Add to a group...** adds the objects of the rows selected (several with Ctrl or Shift) to the
groups chosen in the window Select. Those already members are left.

![Select Groups](../assets/screenshots/103-users-computers-select-groups.png)

## A directory read only, the sample { #read-only }

- A directory read only (`$Directory.IsReadOnly = $true`) shows no action: no New, no account
  action, no Move, Delete or Rename, no Add or Remove, no protection nor Expire now in the
  properties, no menu on the Security page (a LAPS password and the permissions can still be
  read).
- When the computer is in no domain and no `-Server` is given, the console shows **the sample
  domain of HGPM** (`corp.contoso.com`), as a demonstration: a banner says so. Its changes are
  kept in memory, never written to a domain. `-Directory` shows a domain already read, or one read
  from a file ([`Import-PSGPODirectory`](../reference/commands/import-psgpodirectory.md)).

```powershell
$sample = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HGPM).Path) 'Samples' 'UsersAndComputers.sample.json')
Show-UsersAndComputersAvalonia -Directory $sample -Language fr-FR
```

## Who may do what

The console does what the account it reads the domain with may do: the domain controller decides.
**New** lists only the objects the account may create in the container
(`allowedChildClassesEffective`); a change the domain controller refuses (*insufficient
rights*, a password too short...) is said with the reason. An [add-on](../technical/add-ons.md)
may refuse a change before it is made (`BeforeChange`): a ticket of change asked, for instance.

### What the account manages { #what-the-account-manages }

An account that is not an administrator of the domain sees the whole domain, as in Active
Directory Users and Computers, and what it manages stands out: what it does not manage is **greyed
and read only**, its menus offer no change of it (Move, Delete, Rename, Delegate Control, the
actions on an account, Add to a group); its properties can still be read. The title says so.

What an account manages is read from the permissions, for its SID and those of its groups
(`tokenGroups`):

- an object, when an entry of its DACL that applies to it gives the account a right that changes
  it: delete, write, a validated write, an extended right (Reset Password, the LAPS password), the
  permissions, the owner, Full control;
- a container, when one of its entries gives such a right on it or on the objects below it (the
  users of a unit delegated to a helpdesk), or to create objects in it.

The entries of Everyone and Authenticated Users are not counted, nor Change Password (everyone
changes their own). An administrator of the domain manages everything.

Of what it manages, the menus offer only what its rights give, as the domain controller decides
them (the first entry of the DACL that names a right, a denied one before an allowed one):

| Action | The right it needs |
|---|---|
| **Delegate a role**, **Delegate Control...**; **Grant the missing entries again** and **Take back...** of the page Delegation | Modify permissions on the container |
| **Delete**, **Move** | Delete on the object, or Delete child objects of its class on its container |
| **Rename** | Write the attribute `name` |

A Tier 1 delegated only the links of the Group Policy of an organizational unit manages it, but
cannot delegate it again, move it, delete it nor rename it: these menus are not shown. The domain
controller refuses anyway what the account may not do.

![What the helpdesk of Paris manages](../assets/screenshots/113-users-computers-managed.png)

With **`View.ShowUnmanaged`** set to `$false` in the [configuration of the
domain](../reference/configuration.md#view), each account sees only what it manages: the
containers above what it manages are shown greyed, as the path to it, the others not; the objects
it does not manage are not listed.

The account can do the same itself: **What I manage**, in the header of the console, hides what it
does not manage instead of greying it, and is kept for its next start. For the members of the groups
of **`View.HideUnmanagedFor`** (Tier 1, the groups the roles are delegated to), or every account
with `View.ShowUnmanaged` set to `$false`, the domain imposes it: the button is pressed and cannot
be released. The [window of the configuration](configuration.md#configuration-window)
chooses these groups.

![Only what it manages](../assets/screenshots/114-users-computers-managed-only.png)

## The audit log

Each change the domain accepts goes to the [audit log](audit-log.md): who, when, from which
computer, on which object, and what it set (the members added, the container a moved object came
from...). The commands do the same.

| Action | Shown as |
|---|---|
| `EnableAccount`, `DisableAccount`, `UnlockAccount` | Account enabled, Account disabled, Account unlocked |
| `ResetPassword` | Password reset (never the password) |
| `NewUser`, `NewGroup`, `NewComputer`, `NewContact`, `NewOrganizationalUnit` | User created, Group created... |
| `RenameObject`, `MoveObject`, `RemoveObject` | Object renamed, Object moved, Object deleted |
| `SetDeletionProtection` | Protection from accidental deletion changed |
| `AddGroupMember`, `RemoveGroupMember` | Members added to a group, Members removed from a group |
| `AddPermission`, `RemovePermission`, `SetOwner`, `SetInheritance` | Permission added, Permission removed, Owner changed, Inheritance of the permissions changed |
| `ReadLapsPassword`, `SetLapsPasswordExpiration` | LAPS password read (a read, never the password), LAPS password expiration changed |

## The same, from the command line

Each action of the console is a command, for scripts:

| Console | Command |
|---|---|
| The objects of a container, Find | [`Get-PSGPOObject`](../reference/commands/get-psgpoobject.md), [`Find-PSGPOObject`](../reference/commands/find-psgpoobject.md) |
| Properties | [`Get-PSGPOObjectProperty`](../reference/commands/get-psgpoobjectproperty.md) |
| New | [`New-PSGPOUser`](../reference/commands/new-psgpouser.md), [`New-PSGPOGroup`](../reference/commands/new-psgpogroup.md), [`New-PSGPOComputer`](../reference/commands/new-psgpocomputer.md), [`New-PSGPOContact`](../reference/commands/new-psgpocontact.md), [`New-PSGPOOrganizationalUnit`](../reference/commands/new-psgpoorganizationalunit.md) |
| Enable, Disable Account; unlock | [`Enable-PSGPOAccount`](../reference/commands/enable-psgpoaccount.md), [`Disable-PSGPOAccount`](../reference/commands/disable-psgpoaccount.md), [`Unlock-PSGPOAccount`](../reference/commands/unlock-psgpoaccount.md) |
| Reset Password, Generate | [`Set-PSGPOAccountPassword`](../reference/commands/set-psgpoaccountpassword.md), [`New-PSGPOPassword`](../reference/commands/new-psgpopassword.md), [`Get-PSGPOResultantPasswordPolicy`](../reference/commands/get-psgporesultantpasswordpolicy.md) |
| Move, Delete, Rename, the protection | [`Move-PSGPOObject`](../reference/commands/move-psgpoobject.md), [`Remove-PSGPOObject`](../reference/commands/remove-psgpoobject.md), [`Rename-PSGPOObject`](../reference/commands/rename-psgpoobject.md), [`Set-PSGPOObject`](../reference/commands/set-psgpoobject.md) |
| Add to a group, Members, Member Of | [`Add-PSGPOGroupMember`](../reference/commands/add-psgpogroupmember.md), [`Remove-PSGPOGroupMember`](../reference/commands/remove-psgpogroupmember.md) |
| Delegate Control | [`Get-PSGPODelegationTask`](../reference/commands/get-psgpodelegationtask.md), [`Grant-PSGPODelegation`](../reference/commands/grant-psgpodelegation.md), [`Revoke-PSGPODelegation`](../reference/commands/revoke-psgpodelegation.md), [`Get-PSGPODelegation`](../reference/commands/get-psgpodelegation.md), [`Get-PSGPODelegationRole`](../reference/commands/get-psgpodelegationrole.md), [`Get-PSGPORoleAssignment`](../reference/commands/get-psgporoleassignment.md) |
| Security | [`Get-PSGPOObjectSecurity`](../reference/commands/get-psgpoobjectsecurity.md), [`Add-PSGPOObjectPermission`](../reference/commands/add-psgpoobjectpermission.md), [`Remove-PSGPOObjectPermission`](../reference/commands/remove-psgpoobjectpermission.md), [`Set-PSGPOObjectOwner`](../reference/commands/set-psgpoobjectowner.md), [`Disable-PSGPOObjectInheritance`](../reference/commands/disable-psgpoobjectinheritance.md), [`Enable-PSGPOObjectInheritance`](../reference/commands/enable-psgpoobjectinheritance.md) |
| LAPS: Show password, Expire now | [`Get-PSGPOLapsPassword`](../reference/commands/get-psgpolapspassword.md), [`Set-PSGPOLapsPasswordExpiration`](../reference/commands/set-psgpolapspasswordexpiration.md) |

```powershell
$domain = Get-PSGPODirectory -Server dc.hardenbox.labo
Find-PSGPOObject -Directory $domain -Name 'martin' -Type User | Disable-PSGPOAccount -Directory $domain -WhatIf
Set-PSGPOAccountPassword -Directory $domain -Identity amartin -Generate -ChangePasswordAtLogon -Unlock
Add-PSGPOGroupMember -Directory $domain -Identity 'GL-Paris-Share-RW' -Members amartin, bdurand
```
