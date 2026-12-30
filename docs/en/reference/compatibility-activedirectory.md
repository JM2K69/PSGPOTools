# Compatibility with the ActiveDirectory module

HGPM has commands with the names of Microsoft's `ActiveDirectory` module. A script written for that
module runs with HGPM when it uses the commands below, on Windows and on Linux, against a Samba domain or
a Windows one. This page says, for each of the 151 commands of the module, whether HGPM has it, which
command of HGPM does the work, and what is different.

HGPM has 78 of them. The 73 others are in [Commands that are not written](#commands-that-are-not-written),
each with the reason.

## What is true of all the commands

- They read and write over LDAP. Active Directory Web Services are not used, so that a Samba domain
  controller answers as a Windows one does.
- The parameters have the names, the aliases, the positions and the values of Microsoft's, from its
  documentation for Windows Server 2025. A test of HGPM compares them. A parameter that HGPM accepts
  but cannot apply is an error, not a silent omission.
- The objects returned have the names of the properties and of the types of Microsoft's. They are not
  instances of its .NET classes: a script that tests `-is [Microsoft.ActiveDirectory.Management.ADUser]`
  does not work, `$user['mail']` gives nothing (write `$user.mail`), and there is no `PropertyNames`.
- An account is named by its whole sAMAccountName: `PC1$` for a computer. The commands of computers and
  of service accounts take `PC1` too.
- An object that is not found is an error that `catch` gets by the name of Microsoft's,
  `[Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException]`. With
  `-ErrorAction SilentlyContinue` the command returns nothing.
- `-Filter` has the language of the module: `-eq`, `-like`, `-and`, the variables of the script. It is
  translated to an LDAP filter. An empty text after `-eq` is an error, so that the empty cell of a CSV
  file does not find every account without a value: `-eq $null` finds those. An empty `-SearchBase` is an
  error, but on a global catalog.
- A date written as a text in a filter (`whenCreated -gt "01/01/2020"`) is read as a date, the month first.
  Microsoft's module finds nothing with it: give a date in a variable in a script that must do the same
  with both.
- `-Replace`, `-Add` and `-OtherAttributes` refuse the attributes of a password (`unicodePwd`,
  `userPassword`), whose values would be in the audit log: `Set-ADAccountPassword` sets a password. When
  a parameter and `-Replace` name the same attribute, the parameter is the one written.
- There is no `AD:` drive, and no AD LDS instance.
- Outside Windows, `-Credential` and `-AuthType Basic` go over LDAPS. Without them, the Kerberos ticket
  of the session is used.
- Each change asks as Microsoft's does (`-WhatIf`, `-Confirm`), and is written to the audit log of HGPM.
  A script run with `-WhatIf`, or that sets `$WhatIfPreference` or `$ConfirmPreference`, is obeyed.
- When Microsoft's module is loaded in the same session, the commands of HGPM come first, whatever the
  order. Write `HGPM\Get-ADUser` or `ActiveDirectory\Get-ADUser` to choose.
- With `ForEach-Object -Parallel` or `Start-ThreadJob`, import HGPM in the session first, then in the
  block.

## Commands of HGPM

### Users, groups and computers

| Command | HGPM command behind it | Differences |
| --- | --- | --- |
| `Get-ADUser` | `Get-PSGPOObject` | Never returns the computers. In a filter, `LockedOut` is read from lockoutTime, which stays until the next logon: `Search-ADAccount -LockedOut` gives the accounts locked out now. `AccountExpirationDate -notlike "*"` finds the accounts that never expire; Microsoft's module may find none. |
| `New-ADUser` | `New-PSGPOUser` | When an attribute or the password is refused, nothing is left behind; Microsoft's module leaves a disabled user. An enabled user without a password is refused, unless `-PasswordNotRequired $true`. |
| `Set-ADUser` | `Set-PSGPOObject` | An empty value of a parameter empties its attribute. |
| `Remove-ADUser` | `Remove-PSGPOObject` | None known. |
| `Get-ADGroup` | `Get-PSGPOObject` | `-ShowMemberTimeToLive` is an error: the temporary members are not read. |
| `New-ADGroup` | `New-PSGPOGroup` | When an attribute is refused, the group is deleted again. |
| `Set-ADGroup` | `Set-PSGPOObject` | An empty value of a parameter empties its attribute. |
| `Remove-ADGroup` | `Remove-PSGPOObject` | None known. |
| `Get-ADComputer` | `Get-PSGPOObject` | The LAPS password is not returned: `Get-PSGPOLapsPassword` reads it and writes it to the audit log. The addresses come from the DNS of this computer. |
| `New-ADComputer` | `New-PSGPOComputer` | When an attribute is refused, the account is deleted again. |
| `Set-ADComputer` | `Set-PSGPOObject` | An empty value of a parameter empties its attribute. |
| `Remove-ADComputer` | `Remove-PSGPOObject` | A computer that holds other objects is refused: `Remove-ADObject -Recursive` deletes them with it. |
| `Add-ADGroupMember` | `Add-PSGPOGroupMember` | `-MemberTimeToLive` is an error: a temporary member is not written. When one member is not found, none is added. |
| `Remove-ADGroupMember` | `Remove-PSGPOGroupMember` | When one member is not found, none is removed. |
| `Get-ADGroupMember` | `Get-PSGPOObjectProperty` | A member of another domain is not returned. A well-known identity (`Authenticated Users`) is returned as its object of the domain, named by its SID. `-Recursive` also gives the accounts whose primary group is a nested group: with Microsoft's module, `Users`, which holds `Domain Users`, has none. |
| `Get-ADPrincipalGroupMembership` | `Get-PSGPOObjectProperty` | The groups of the domain only. |
| `Add-ADPrincipalGroupMembership` | `Add-PSGPOGroupMember` | When one group is not found, the account is added to none. |
| `Remove-ADPrincipalGroupMembership` | `Remove-PSGPOGroupMember` | When one group is not found, the account is removed from none. |
| `Get-ADAccountAuthorizationGroup` | `Get-PSGPOObject` | A group of another domain, or a well-known identity that is no object of the domain (`Everyone`, `Authenticated Users`), is not returned, nor a group the account is in through one. |

### Accounts

| Command | HGPM command behind it | Differences |
| --- | --- | --- |
| `Enable-ADAccount` | `Enable-PSGPOAccount` | None known. |
| `Disable-ADAccount` | `Disable-PSGPOAccount` | None known. |
| `Unlock-ADAccount` | `Unlock-PSGPOAccount` | None known. |
| `Search-ADAccount` | `Find-PSGPOObject` | `-PasswordExpired` gives the accounts whose property `PasswordExpired` is true, those that must change their password at the next logon too. Microsoft's module may return none of them, while its `Get-ADUser` says they are expired: check what a script does with them. An account that never logged on is inactive. Without `-DateTime` nor `-TimeSpan`, 10 days ahead for `-AccountExpiring`, 15 days back for `-AccountInactive`. |
| `Set-ADAccountPassword` | `Set-PSGPOAccountPassword` | Never asks for a password: without `-NewPassword`, or without `-Reset` nor `-OldPassword`, it is an error. The password goes over an encrypted connection only. |
| `Set-ADAccountControl` | `Set-PSGPOObject` | None known. |
| `Set-ADAccountExpiration` | `Set-PSGPOObject` | None known. |
| `Clear-ADAccountExpiration` | `Set-PSGPOObject` | None known. |

### Objects and organizational units

| Command | HGPM command behind it | Differences |
| --- | --- | --- |
| `Get-ADObject` | `Get-PSGPODirectoryEntry` | `-IncludeDeletedObjects` finds the deleted objects; HGPM does not restore them. |
| `New-ADObject` | `New-PSGPOContact`, `New-PSGPOUser`, `New-PSGPOGroup`… | A user, a group and a computer get the default values of `New-ADUser`, `New-ADGroup` and `New-ADComputer`. |
| `Set-ADObject` | `Set-PSGPOObject` | The names, the passwords and the schema are refused. |
| `Remove-ADObject` | `Remove-PSGPOObject` | `-IncludeDeletedObjects` is an error: an object already deleted is not deleted for good. |
| `Rename-ADObject` | `Rename-PSGPOObject` | None known. |
| `Move-ADObject` | `Move-PSGPOObject` | `-TargetServer` is an error: an object stays in its domain. |
| `Get-ADOrganizationalUnit` | `Get-PSGPODirectory` | None known. |
| `New-ADOrganizationalUnit` | `New-PSGPOOrganizationalUnit` | Protected from accidental deletion by default, as with Microsoft's module. When an attribute is refused, the unit is deleted again. |
| `Set-ADOrganizationalUnit` | `Set-PSGPOObject` | An empty value of a parameter empties its attribute. |
| `Remove-ADOrganizationalUnit` | `Remove-PSGPOObject` | None known. |

### Domain, forest and domain controllers

| Command | HGPM command behind it | Differences |
| --- | --- | --- |
| `Get-ADRootDSE` | `Get-PSGPODirectory` | The functional levels are texts. `supportedControl` and `supportedCapabilities` have the OIDs without their names. |
| `Get-ADDomain` | `Get-PSGPODirectory` | `-Current` gives the domain HGPM works with, for the computer and for the user alike. `DomainMode` is a text. |
| `Get-ADForest` | `Get-PSGPOReplicationSite` | Same for `-Current`. `ForestMode` is a text. `CrossForestReferences` is always empty. |
| `Get-ADDomainController` | `Get-PSGPOReplicationServer` | `-Discover` chooses among the domain controllers of the directory without asking them whether they answer; `-Service ADWS` is not checked. `-Server` and `-Credential` are accepted with `-Discover` too. |
| `Move-ADDirectoryServer` | `Move-PSGPOReplicationServer` | Does nothing when the server is in the site already. |
| `Get-ADDomainControllerPasswordReplicationPolicy` | `Get-PSGPOObject` | A writable domain controller is an error. `-Allowed` is the default. |
| `Get-ADOptionalFeature` | `Get-PSGPOObject` | None known. |
| `Get-ADTrust` | `Get-PSGPOObject` | Read from the directory; the trust is not tested. |
| `Get-ADServiceAccount` | `Get-PSGPOObject` | Never the password of a group managed service account. |
| `Get-ADComputerServiceAccount` | `Get-PSGPOObject` | The standalone accounts, linked to the computer. The group managed ones are not linked to a computer. |

### Password policies

| Command | HGPM command behind it | Differences |
| --- | --- | --- |
| `Get-ADDefaultDomainPasswordPolicy` | `Get-PSGPODefaultPasswordPolicy` | Read from the head of the domain. `-Current` gives the domain HGPM works with. |
| `Set-ADDefaultDomainPasswordPolicy` | `Set-PSGPOObject` | The settings are checked together first. See [below](#the-password-policy-of-the-domain) for what a group policy does with them. |
| `Get-ADFineGrainedPasswordPolicy` | `Get-PSGPOFineGrainedPasswordPolicy` | An account that may not read the policies gets nothing, and no error. |
| `New-ADFineGrainedPasswordPolicy` | `New-PSGPOFineGrainedPasswordPolicy` | `ReversibleEncryptionEnabled` is false when it is not given; give it in a script that must do the same with both modules. The settings are checked together first. |
| `Set-ADFineGrainedPasswordPolicy` | `Set-PSGPOFineGrainedPasswordPolicy` | The settings are checked together first. |
| `Remove-ADFineGrainedPasswordPolicy` | `Remove-PSGPOFineGrainedPasswordPolicy` | None known. |
| `Get-ADFineGrainedPasswordPolicySubject` | `Get-PSGPOFineGrainedPasswordPolicy` | None known. |
| `Add-ADFineGrainedPasswordPolicySubject` | `Add-PSGPOFineGrainedPasswordPolicySubject` | A computer is refused. HGPM warns about a group whose members do not get the policy. |
| `Remove-ADFineGrainedPasswordPolicySubject` | `Remove-PSGPOFineGrainedPasswordPolicySubject` | None known. |
| `Get-ADUserResultantPasswordPolicy` | `Get-PSGPOResultantPasswordPolicy` | None known. |

### Sites and replication

| Command | HGPM command behind it | Differences |
| --- | --- | --- |
| `Get-ADReplicationSite` | `Get-PSGPOReplicationSite` | Without a parameter, the site of the subnet of this computer, else that of the domain controller. Outside Windows, the schedule is the one of HGPM. |
| `New-ADReplicationSite` | `New-PSGPOReplicationSite` | When a step is refused, those before it are undone. |
| `Set-ADReplicationSite` | `Set-PSGPOReplicationSite` | The KCC of Samba reads some of the options only. When a step is refused, those before it are undone. |
| `Remove-ADReplicationSite` | `Remove-PSGPOReplicationSite` | A site that has domain controllers is refused, and so is the last one. The site is taken out of its site links and its subnets first. |
| `Get-ADReplicationSubnet` | `Get-PSGPOReplicationSubnet` | None known. |
| `New-ADReplicationSubnet` | `New-PSGPOReplicationSubnet` | An address that is not the one of its network is refused before it is sent. |
| `Set-ADReplicationSubnet` | `Set-PSGPOReplicationSubnet` | None known. |
| `Remove-ADReplicationSubnet` | `Remove-PSGPOReplicationSubnet` | None known. |
| `Get-ADReplicationSiteLink` | `Get-PSGPOReplicationSiteLink` | Outside Windows, the schedule is the one of HGPM. |
| `New-ADReplicationSiteLink` | `New-PSGPOReplicationSiteLink` | A link of one site is accepted; a link without a site is refused. |
| `Set-ADReplicationSiteLink` | `Set-PSGPOReplicationSiteLink` | A link of one site is accepted; a link without a site is refused. |
| `Remove-ADReplicationSiteLink` | `Remove-PSGPOReplicationSiteLink` | The link is taken out of its bridges first. |
| `Get-ADReplicationSiteLinkBridge` | `Get-PSGPOReplicationSiteLinkBridge` | None known. |
| `New-ADReplicationSiteLinkBridge` | `New-PSGPOReplicationSiteLinkBridge` | None known. |
| `Set-ADReplicationSiteLinkBridge` | `Set-PSGPOReplicationSiteLinkBridge` | None known. |
| `Remove-ADReplicationSiteLinkBridge` | `Remove-PSGPOReplicationSiteLinkBridge` | None known. |
| `Get-ADReplicationConnection` | `Get-PSGPOReplicationConnection` | Outside Windows, the schedule is the one of HGPM. |
| `Set-ADReplicationConnection` | `Set-PSGPOReplicationConnection` | A connection of the KCC becomes one made by hand. Microsoft has no command to make or to delete one: `New-PSGPOReplicationConnection` and `Remove-PSGPOReplicationConnection` do. |
| `Get-ADReplicationPartnerMetadata` | `Get-PSGPOReplicationConnection` | Read from the attributes repsFrom and repsTo of each domain controller, with the rights of an administrator. `IntersiteTransport` is not given, and `Writable` is false on a Samba domain controller. |
| `Get-ADReplicationUpToDatenessVectorTable` | `Get-PSGPOReplicationServer` | Read from the attribute replUpToDateVector, with the rights of an administrator. The former domain controllers are in it, without a partner. |
| `Sync-ADObject` | `Sync-PSGPOReplication` | A domain controller of Samba replicates the whole naming context of the object, not the object alone. `-PasswordOnly` is an error there, and Linux needs python3-samba to ask it. |

## The password policy of the domain

`Set-ADDefaultDomainPasswordPolicy` writes the attributes of the head of the domain, as Microsoft's
command does. What happens next is not the same everywhere.

- On a Windows domain, a group policy sets the same values, usually Default Domain Policy. The PDC
  emulator applies it again and puts its values back. Change the group policy too; HGPM reminds you with a
  warning.
- On a Samba domain, the head is what counts, and `samba-tool domain passwordsettings` writes the same
  attributes. A group policy changes them only when the domain controllers apply group policies
  (`apply group policies = yes` in `smb.conf`).

## Commands that are not written

*Not possible* means that LDAP cannot do it. *Not written* means that nothing in HGPM does it, or that
another command does; that command is given when there is one. In these commands `<DN>` is a distinguished
name, and `…` the end of the name of your domain.

### Service accounts

| Command | What to use instead | Why |
| --- | --- | --- |
| `New-ADServiceAccount` | Outside HGPM, on Samba: `samba-tool service-account create`. | Not written: HGPM does not make the list of those who may read the password, nor the key of the forest it is derived from. |
| `Set-ADServiceAccount` | `Set-ADObject`, with what `Get-ADServiceAccount` returns | Not written: the ordinary attributes are changed by `Set-ADObject`; who may read the password is not. |
| `Remove-ADServiceAccount` | `Remove-ADObject`, with what `Get-ADServiceAccount` returns | Not written: the command beside does it. |
| `Add-ADComputerServiceAccount` | `Set-ADObject <DN> -Add @{ 'msDS-HostServiceAccount' = <DN> }` | Not written: the command beside does it, with the distinguished names of the computer and of the account. |
| `Remove-ADComputerServiceAccount` | `Set-ADObject <DN> -Remove @{ 'msDS-HostServiceAccount' = <DN> }` | Not written: the command beside does it. |
| `Install-ADServiceAccount` | None. | Not possible: it acts on the local Windows computer (its LSA), not on the directory. |
| `Uninstall-ADServiceAccount` | None. | Not possible: same reason. |
| `Test-ADServiceAccount` | None. | Not possible: it asks the local Windows computer whether it can use the account. |
| `Reset-ADServiceAccountPassword` | None. | Not possible: it is run on the Windows computer the account is installed on. |
| `Start-ADServiceAccountMigration` | None. | Not written: the migration to a delegated managed service account needs Windows Server 2025 domain controllers, and HGPM has nothing for it. |
| `Complete-ADServiceAccountMigration` | None. | Not written: the migration to a delegated managed service account needs Windows Server 2025 domain controllers, and HGPM has nothing for it. |
| `Undo-ADServiceAccountMigration` | None. | Not written: the migration to a delegated managed service account needs Windows Server 2025 domain controllers, and HGPM has nothing for it. |
| `Reset-ADServiceAccountMigration` | None. | Not written: the migration to a delegated managed service account needs Windows Server 2025 domain controllers, and HGPM has nothing for it. |

### Domain, forest and domain controllers (not written)

| Command | What to use instead | Why |
| --- | --- | --- |
| `Set-ADDomain` | `Set-ADObject <DN>` | Not written: the attributes are those of the head of the domain (`managedBy`, `msDS-AllowedDNSSuffixes`), which the command beside changes. |
| `Set-ADForest` | `Set-ADObject (Get-ADForest).PartitionsContainer -Add @{ uPNSuffixes = … }` | Not written: the UPN suffixes are changed by the command beside. |
| `Set-ADDomainMode` | Outside HGPM, on Samba: `samba-tool domain level raise`. | Not written: the level cannot always be lowered again, and HGPM does not check the domain controllers first. |
| `Set-ADForestMode` | Outside HGPM, on Samba: `samba-tool domain level raise`. | Not written: same reason. |
| `Move-ADDirectoryServerOperationMasterRole` | Outside HGPM, on Samba: `samba-tool fsmo transfer`. | Not written: HGPM shows the roles but does not move them. `Get-ADDomain` and `Get-ADForest` say who has them. |
| `Enable-ADOptionalFeature` | None. | Not written: it cannot be undone for the recycle bin, and HGPM has nothing for it. `Get-ADOptionalFeature` says what is enabled. |
| `Disable-ADOptionalFeature` | None. | Not written: same reason. |
| `Restore-ADObject` | None. | Not written: HGPM does not restore a deleted object. `Get-ADObject -IncludeDeletedObjects` finds it. |
| `Add-ADDomainControllerPasswordReplicationPolicy` | `Set-ADObject <DN> -Add @{ 'msDS-RevealOnDemandGroup' = <DN> }` | Not written: the command beside does it on the computer account of the read-only domain controller (`msDS-NeverRevealGroup` for the denied ones). |
| `Remove-ADDomainControllerPasswordReplicationPolicy` | `Set-ADObject <DN> -Remove @{ 'msDS-RevealOnDemandGroup' = <DN> }` | Not written: same reason. |
| `Get-ADDomainControllerPasswordReplicationPolicyUsage` | None. | Not written: HGPM does not read which passwords a read-only domain controller keeps. |
| `Get-ADAccountResultantPasswordReplicationPolicy` | None. | Not written: HGPM does not compute what a read-only domain controller decides for an account. |
| `Get-ADDCCloningExcludedApplicationList` | None. | Not possible: it looks at the programs and services of the local Windows domain controller. |
| `New-ADDCCloneConfigFile` | None. | Not possible: it writes a file on the local Windows domain controller, for its virtual machine to be cloned. |

### Replication

| Command | What to use instead | Why |
| --- | --- | --- |
| `Get-ADReplicationFailure` | `Get-ADReplicationPartnerMetadata` | Not written: the directory does not keep the time of the first failure over LDAP. The command beside gives the number of failures in a row and the last error. |
| `Get-ADReplicationQueueOperation` | None. | Not written: the queue is in the memory of the domain controller, and Samba does not give it over LDAP. |
| `Get-ADReplicationAttributeMetadata` | None. | Not written: HGPM does not read replPropertyMetaData. |

### Authentication policies and silos

| Command | What to use instead | Why |
| --- | --- | --- |
| `Get-ADAuthenticationPolicy` | `Get-ADObject -SearchBase 'CN=AuthN Policy Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-AuthNPolicy)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADAuthenticationPolicySilo` | `Get-ADObject -SearchBase 'CN=AuthN Policy Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-AuthNPolicySilo)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `New-ADAuthenticationPolicy` | Outside HGPM, on Samba: `samba-tool domain auth policy`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADAuthenticationPolicy` | Outside HGPM, on Samba: `samba-tool domain auth policy`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADAuthenticationPolicy` | Outside HGPM, on Samba: `samba-tool domain auth policy`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `New-ADAuthenticationPolicySilo` | Outside HGPM, on Samba: `samba-tool domain auth silo`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADAuthenticationPolicySilo` | Outside HGPM, on Samba: `samba-tool domain auth silo`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADAuthenticationPolicySilo` | Outside HGPM, on Samba: `samba-tool domain auth silo`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Grant-ADAuthenticationPolicySiloAccess` | Outside HGPM, on Samba: `samba-tool domain auth silo`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Revoke-ADAuthenticationPolicySiloAccess` | Outside HGPM, on Samba: `samba-tool domain auth silo`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADAccountAuthenticationPolicySilo` | `Set-ADUser -AuthenticationPolicy … -AuthenticationPolicySilo …` | Not written: the parameters of `Set-ADUser` and `Set-ADComputer` do it. |
| `Show-ADAuthenticationPolicyExpression` | None. | Not possible: it opens a window of Windows to edit the conditions. |

### Claims and central access

| Command | What to use instead | Why |
| --- | --- | --- |
| `Get-ADClaimType` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ClaimType)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADClaimTransformPolicy` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ClaimsTransformationPolicyType)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADResourceProperty` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ResourceProperty)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADResourcePropertyList` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ResourcePropertyList)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADResourcePropertyValueType` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msDS-ValueType)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADCentralAccessPolicy` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msAuthz-CentralAccessPolicy)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `Get-ADCentralAccessRule` | `Get-ADObject -SearchBase 'CN=Claims Configuration,CN=Services,CN=Configuration,…' -LDAPFilter '(objectClass=msAuthz-CentralAccessRule)' -Properties *` | Not written: the command beside reads the objects, with the names of their LDAP attributes. |
| `New-ADClaimType` | Outside HGPM, on Samba: `samba-tool domain claim claim-type`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADClaimType` | Outside HGPM, on Samba: `samba-tool domain claim claim-type`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADClaimType` | Outside HGPM, on Samba: `samba-tool domain claim claim-type`. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `New-ADClaimTransformPolicy` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADClaimTransformPolicy` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADClaimTransformPolicy` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADClaimTransformLink` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Clear-ADClaimTransformLink` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `New-ADResourceProperty` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADResourceProperty` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADResourceProperty` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `New-ADResourcePropertyList` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADResourcePropertyList` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADResourcePropertyList` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Add-ADResourcePropertyListMember` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADResourcePropertyListMember` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `New-ADCentralAccessPolicy` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADCentralAccessPolicy` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADCentralAccessPolicy` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Add-ADCentralAccessPolicyMember` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADCentralAccessPolicyMember` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `New-ADCentralAccessRule` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Set-ADCentralAccessRule` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
| `Remove-ADCentralAccessRule` | None. | Not written: HGPM does not know the rules of these objects (conditions, links, defaults), and a wrong one opens or closes access. |
