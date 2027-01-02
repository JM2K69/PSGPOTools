<#
    The objects of a domain, as the consoles of HMAD show them: the domain and its containers (the
    organizational units, the containers such as CN=Users, the builtin domain), as Active Directory
    Users and Computers shows them, the objects of a container (users, groups, computers,
    contacts...), read when the container is opened, their permissions, their LAPS passwords, the
    DNS zones, the DHCP servers, the sites and the other entries of the forest.

    GPOToolsAdDirectory holds them in memory (a sample, the tests). GPOToolsDirectory adds the
    Group Policy of the domain to it, and GPOToolsLdapDirectory reads both over LDAP from a domain
    controller and writes their changes there: one directory for every console and command.

    A change goes through AssertWritable: refused for a directory read only, and asked first to the
    add-ons (BeforeChange, for a domain only) before anything is written.
#>

enum GPOToolsContainerKind {
    Domain
    OrganizationalUnit
    Container
    Builtin
}

class GPOToolsContainer {
    [string]$Name
    [string]$DistinguishedName
    [GPOToolsContainerKind]$Kind
    [string]$Description
    # Shown only in the advanced view, as Active Directory Users and Computers does
    # (showInAdvancedViewOnly): CN=System, CN=Program Data...
    [bool]$IsAdvanced
    # In memory: protected from accidental deletion (a domain controller reads it in the DACL)
    hidden [bool]$IsProtected
    # In memory: its permissions (Owner, InheritanceDisabled, Permissions as described, Aces once
    # read); a domain controller keeps them in its security descriptor
    hidden [hashtable]$MemorySecurity
    # In memory: the attributes changed that are not its properties (SetAttributes), by name
    hidden [hashtable]$MemoryAttributes
    # The account manages it, or an object below it (ReadManagedState of the directory)
    [bool]$IsManaged = $true
    hidden [bool]$ManagedKnown
    # What the account may do to it (Get-PSGPOAllowedAction): Delegate, Delete, Rename; all of them
    # for an administrator of the domain
    hidden [string[]]$Allowed = @('Delegate', 'Delete', 'Rename')
    # The classes of objects the account may create in it (allowedChildClassesEffective); in
    # memory, every class.
    [string[]]$CreatableClasses = @('*')
    [System.Collections.Generic.List[GPOToolsContainer]]$Children
    [GPOToolsContainer]$Parent

    GPOToolsContainer() {
        $this.Children = [System.Collections.Generic.List[GPOToolsContainer]]::new()
    }

    # The account may create objects of a class in it (user, group, computer, organizationalUnit).
    [bool] CanCreate([string]$Class) {
        return $this.CreatableClasses -contains '*' -or $this.CreatableClasses -contains $Class
    }

    [string] ToString() { return $this.Name }
}

# An object of a container, as the list of Active Directory Users and Computers shows it: a user,
# a group, a computer, a contact, or another object (a printer, a shared folder...). ObjectClass is
# its most specific class (user, inetOrgPerson, computer, group, contact,
# msDS-GroupManagedServiceAccount...); the subclasses hold what each kind has.
class GPOToolsObject {
    [string]$Name
    [string]$DistinguishedName
    [string]$ObjectClass
    [string]$Description
    [string]$ObjectGuid
    # The SID of a security principal (user, group, computer); empty otherwise
    [string]$ObjectSid
    [Nullable[datetime]]$WhenCreated
    [Nullable[datetime]]$WhenChanged
    # Shown only in the advanced view (showInAdvancedViewOnly)
    [bool]$IsAdvanced
    # In memory: protected from accidental deletion (a domain controller reads it in the DACL)
    hidden [bool]$IsProtected
    # In memory: its permissions (Owner, InheritanceDisabled, Permissions as described, Aces once
    # read); a domain controller keeps them in its security descriptor
    hidden [hashtable]$MemorySecurity
    # In memory: the attributes changed that are not its properties (SetAttributes), by name
    hidden [hashtable]$MemoryAttributes
    # The account may change it (ReadManagedState of the directory)
    [bool]$IsManaged = $true
    hidden [bool]$ManagedKnown
    # What the account may do to it (Get-PSGPOAllowedAction): Delete, Rename; all of them for an
    # administrator of the domain
    hidden [string[]]$Allowed = @('Delegate', 'Delete', 'Rename')

    # The container the object is in.
    [string] GetParentDistinguishedName() {
        $Match = [regex]::Match($this.DistinguishedName, '(?<!\\),')
        if ($Match.Success) { return $this.DistinguishedName.Substring($Match.Index + 1) }
        return $null
    }

    [string] ToString() { return $this.Name }
}

# A user (user, inetOrgPerson).
class GPOToolsUser : GPOToolsObject {
    [string]$SamAccountName
    [string]$UserPrincipalName
    [string]$DisplayName
    [string]$GivenName
    [string]$Surname
    [string]$Mail
    [int]$UserAccountControl
    # ACCOUNTDISABLE (0x2)
    [bool]$IsDisabled
    # DONT_EXPIRE_PASSWORD (0x10000)
    [bool]$PasswordNeverExpires
    # When the account was locked out (lockoutTime); $null when it is not. The domain unlocks it
    # after its lockout duration.
    [Nullable[datetime]]$LockoutTime
    # lastLogonTimestamp: replicated, up to two weeks behind the last logon
    [Nullable[datetime]]$LastLogon
    [Nullable[datetime]]$PasswordLastSet
    # $null: never
    [Nullable[datetime]]$AccountExpires
    [int]$PrimaryGroupId
    # The DNs of its groups, but its primary group (memberOf)
    [string[]]$MemberOf = @()
}

# A computer (computer, and the managed service accounts, which are computers too).
class GPOToolsComputer : GPOToolsObject {
    [string]$SamAccountName
    [string]$DnsHostName
    [string]$OperatingSystem
    [string]$OperatingSystemVersion
    [int]$UserAccountControl
    [bool]$IsDisabled
    # SERVER_TRUST_ACCOUNT (0x2000): a domain controller
    [bool]$IsDomainController
    # PARTIAL_SECRETS_ACCOUNT (0x4000000): a read-only domain controller
    [bool]$IsReadOnlyDomainController
    [Nullable[datetime]]$LastLogon
    [int]$PrimaryGroupId
    [string[]]$MemberOf = @()
    # Its LAPS password: Windows (msLAPS-PasswordExpirationTime) or Legacy (ms-Mcs-AdmPwdExpirationTime),
    # empty without LAPS; when it expires (the computer sets a new one then). Not confidential: the
    # password itself is read apart (ReadLapsPassword).
    [string]$LapsKind
    [Nullable[datetime]]$LapsExpirationTime
    # In memory: its LAPS password (Account, Password, Updated, Encrypted) of the JSON description
    hidden [hashtable]$LapsData
}

enum GPOToolsGroupScope {
    DomainLocal
    Global
    Universal
}

# A group: its scope and its type from groupType.
class GPOToolsGroup : GPOToolsObject {
    [string]$SamAccountName
    [int]$GroupType
    [GPOToolsGroupScope]$Scope
    # A security group; a distribution group otherwise
    [bool]$IsSecurity
    # Created by the system (0x1): the groups of the builtin domain
    [bool]$IsBuiltin
    [string]$Mail
    [string]$ManagedBy
    [string[]]$MemberOf = @()

    # Scope and type from groupType ([MS-ADTS] 2.2.12): 0x2 global, 0x4 domain local, 0x8
    # universal, 0x80000000 security.
    [void] SetGroupType([int]$Value) {
        $this.GroupType = $Value
        $this.IsBuiltin = ($Value -band 0x1) -ne 0
        $this.IsSecurity = ($Value -band 0x80000000) -ne 0
        $this.Scope = if ($Value -band 0x8) { [GPOToolsGroupScope]::Universal } elseif ($Value -band 0x2) { [GPOToolsGroupScope]::Global } else { [GPOToolsGroupScope]::DomainLocal }
    }
}

# A contact: a person with no account.
class GPOToolsContact : GPOToolsObject {
    [string]$DisplayName
    [string]$GivenName
    [string]$Surname
    [string]$Mail
    [string[]]$MemberOf = @()
}

# A field of a page of the properties of an object: its label (the English text, translated by
# the window) and its value; an option of the account is a check box of dsa.msc (IsFlag). The
# attribute it shows, when it can be changed there, and how: Text (its value), Flag (a bit of
# Attribute, Bit), MustChange (pwdLastSet), Unlock (lockoutTime), Expires (accountExpires),
# Reference (a DN, Raw: the DN, Value its name); Prefix: shown before the value (DOMAIN\).
class GPOToolsPropertyField {
    [string]$Label
    [string]$Value
    [bool]$IsFlag
    [bool]$Checked
    [string]$Attribute
    [string]$Kind = 'Text'
    [long]$Bit
    [string]$Prefix
    [string]$Raw

    [string] ToString() { return "$($this.Label): $($this.Value)" }
}

# An object a page lists (the members of a group, the groups of an object, the direct reports):
# its name and folder from its DN; the primary group of an account is marked.
class GPOToolsPropertyItem {
    [string]$Name
    [string]$Folder
    [string]$DistinguishedName
    [bool]$IsPrimary

    [string] ToString() { return $this.Name }
}

# A page of the properties of an object, as a tab of its properties in dsa.msc: General, Account,
# Member Of... (the English name, translated by the window); its fields, or the objects it lists.
class GPOToolsPropertyPage {
    [string]$Name
    [System.Collections.Generic.List[GPOToolsPropertyField]]$Fields
    [System.Collections.Generic.List[GPOToolsPropertyItem]]$Items
    # A page that lists objects (Members, Member Of...), even when it lists none
    [bool]$IsList

    GPOToolsPropertyPage([string]$Name) {
        $this.Name = $Name
        $this.Fields = [System.Collections.Generic.List[GPOToolsPropertyField]]::new()
        $this.Items = [System.Collections.Generic.List[GPOToolsPropertyItem]]::new()
    }

    [string] ToString() { return $this.Name }
}

# The properties of an object, as dsa.msc shows them: its pages, and every attribute read
# (Attributes: the values of each, by its name whatever its case; objectGUID and objectSid as
# their text).
class GPOToolsPropertySheet {
    [string]$Name
    [string]$DistinguishedName
    [string]$ObjectClass
    [System.Collections.Generic.Dictionary[string, object[]]]$Attributes
    [GPOToolsPropertyPage[]]$Pages = @()

    [GPOToolsPropertyPage] GetPage([string]$Name) {
        foreach ($Page in $this.Pages) { if ($Page.Name -eq $Name) { return $Page } }
        return $null
    }

    [string] ToString() { return $this.Name }
}

class GPOToolsAdDirectory {
    [string]$DomainName
    # NetBIOS name of the domain (CORP): the account is DOMAIN\user; empty when not read
    [string]$NetBiosName
    # Where the directory comes from, shown by the consoles
    [string]$Source = 'in memory'
    # The changes are refused
    [bool]$IsReadOnly
    # Sample data shown because no domain was discovered
    [bool]$IsDemonstration
    # Account the directory was read with (NetBIOS domain and user name); $null in memory
    [string]$Account
    # The SID of the account, read with its tier: written in its entries of the audit log
    [string]$AccountSid = ''
    # The account is an administrator of the domain (Domain Admins, Enterprise Admins,
    # Administrators): it changes the configuration of HMAD for the domain. In memory, the
    # directory is the one of its user.
    [bool]$IsDomainAdministrator = $true
    # The tier of the account in the central audit log (Audit.Path, Audit.Tiers): Tier0, Tier1,
    # Tier2 or Unassigned; empty without it
    [string]$AuditTier = ''

    GPOToolsAdDirectory([string]$DomainName) {
        if ([string]::IsNullOrWhiteSpace($DomainName)) { throw 'The domain name is required.' }
        $this.DomainName = $DomainName
        $this.RootContainer = [GPOToolsContainer]::new()
        $this.RootContainer.Name = $DomainName
        $this.RootContainer.DistinguishedName = (($DomainName.Split('.') | ForEach-Object { "DC=$_" }) -join ',')
        $this.RootContainer.Kind = [GPOToolsContainerKind]::Domain
    }

    # The domain as a container, with the containers and the organizational units below it: the tree
    # of Users and Computers. A domain controller gives them the first time they are asked for: the
    # consoles and the commands of the GPOs do not need them.
    hidden [GPOToolsContainer]$RootContainer
    hidden [bool]$ContainersRead
    [GPOToolsContainer] GetRootContainer() {
        if (-not $this.ContainersRead) {
            $this.ContainersRead = $true
            try { $this.LoadContainers() } catch { $this.RootContainer.Children.Clear(); $this.ContainersRead = $false; throw }
        }
        return $this.RootContainer
    }
    hidden [void] LoadContainers() {}

    # An organizational unit made ($Container alone), renamed or moved (its DN before and $Container)
    # or deleted (its DN alone): what else of the directory shows it (GPOToolsDirectory: the
    # containers the GPOs are linked to).
    hidden [void] UpdateOrganizationalUnit([string]$OldDistinguishedName, [GPOToolsContainer]$Container) {}

    # A container of the domain by its distinguished name (case-insensitive); $null when not there.
    [GPOToolsContainer] FindContainer([string]$DistinguishedName) {
        $Stack = [System.Collections.Generic.Stack[GPOToolsContainer]]::new()
        $Stack.Push($this.GetRootContainer())
        while ($Stack.Count) {
            $Container = $Stack.Pop()
            if ([string]::Equals($Container.DistinguishedName, $DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { return $Container }
            foreach ($Child in $Container.Children) { $Stack.Push($Child) }
        }
        return $null
    }

    # The objects of a container: its users, groups, computers, contacts and other objects, not the
    # containers the tree shows (organizational units, containers, the builtin domain); those of
    # the advanced view with -Advanced. Read each time: the domain is not kept in memory.
    [GPOToolsObject[]] GetObjects([string]$ContainerDistinguishedName, [bool]$Advanced) {
        if ([string]::IsNullOrWhiteSpace($ContainerDistinguishedName)) { throw 'The container is required.' }
        # By name, as the list of Active Directory Users and Computers.
        $Objects = [System.Collections.Generic.List[GPOToolsObject]]::new([GPOToolsObject[]]@($this.LoadObjects($ContainerDistinguishedName, $Advanced)))
        $Objects.Sort([System.Comparison[GPOToolsObject]] { param($a, $b) [string]::Compare($a.Name, $b.Name, $true) })
        return $Objects.ToArray()
    }

    # The attributes of an object or a container, read when its properties are shown: the values
    # of each attribute by its name, whatever its case (objectGUID and objectSid as their text).
    [System.Collections.Generic.Dictionary[string, object[]]] ReadAttributes([string]$DistinguishedName) {
        if ([string]::IsNullOrWhiteSpace($DistinguishedName)) { throw 'The object is required.' }
        return $this.LoadAttributes($DistinguishedName)
    }

    # The DN of the object of a SID ($null when not found): the primary group of an account.
    [string] FindDistinguishedNameBySid([string]$Sid) {
        if ([string]::IsNullOrWhiteSpace($Sid)) { return $null }
        return $this.LoadDistinguishedNameBySid($Sid)
    }

    # The password policies of the domain (an GPOToolsPasswordPolicyStore), read once by
    # Get-PSGPOPasswordPolicyStore: its policy and its fine-grained password policies (PSO).
    hidden [object]$PasswordPolicyStore
    # In memory: the password policy and the PSOs of the JSON description (Import-PSGPODirectory)
    hidden [hashtable]$PasswordPolicyData
    # The LAPS of the schema of the domain (Windows, Legacy), read once (GetLapsSchema); in memory,
    # those of the JSON description
    hidden [string[]]$LapsSchema

    # The LAPS the schema of the domain has: Windows (msLAPS-*), Legacy (ms-Mcs-AdmPwd); none when
    # it was not extended.
    [string[]] GetLapsSchema() {
        if ($null -eq $this.LapsSchema) { $this.LapsSchema = [string[]]@($this.LoadLapsSchema()) }
        return $this.LapsSchema
    }

    # The DNS zones of the domain integrated in Active Directory, read once (GetDnsZones); in
    # memory, those of the JSON description and their records (DnsRecordData: a list by zone name).
    hidden [GPOToolsDnsZone[]]$DnsZones
    hidden [hashtable]$DnsRecordData
    # In memory: the permissions of the partitions of the DNS (owner, permissions of dns of the
    # description), and the objects of the DNS a permission is read or set on, by DN, made once.
    hidden [hashtable]$DnsMemorySecurity
    hidden [hashtable]$DnsSecurityItems
    # What the schema says of the attributes edited (Get-PSGPOAttributeSchema), read once, by name.
    hidden [hashtable]$AttributeSchema
    # In memory: the DHCP servers of the JSON description (its dhcp), with their scopes.
    hidden [GPOToolsDhcpServer[]]$DhcpServers
    # In memory: the DHCP servers authorized in the domain (its dhcp: authorized).
    hidden [System.Collections.Generic.List[GPOToolsDhcpAuthorizedServer]]$DhcpAuthorized
    # In memory: the entries of the directory that are not those of the domain (its configuration
    # partition: the sites of the JSON description), by DN.
    hidden [System.Collections.Generic.Dictionary[string, GPOToolsDirectoryEntry]]$MemoryEntries
    # The naming contexts of the forest (GetNamingContexts), read once.
    hidden [hashtable]$NamingContexts
    # The topology of the replication of the forest (GetReplicationTopology), read once.
    hidden [GPOToolsReplicationTopology]$ReplicationTopology

    # The naming contexts of the forest, as the rootDSE of a domain controller gives them: Default
    # (the domain), Configuration, Schema, RootDomain (the root domain of the forest), All (every
    # one, the application partitions of the DNS too). Read once.
    [hashtable] GetNamingContexts() {
        if ($null -eq $this.NamingContexts) { $this.NamingContexts = $this.LoadNamingContexts() }
        return $this.NamingContexts
    }

    # The entries of the directory below $SearchBase, as LDAP searches them: Base (the entry), OneLevel
    # (its children), Subtree (it and all below it); those $Filter (RFC 4515) matches, with the
    # attributes asked (none: all of them), those of $BinaryAttribute as bytes. Read each time.
    [GPOToolsDirectoryEntry[]] SearchEntries([string]$SearchBase, [string]$Scope, [string]$Filter, [string[]]$Attribute, [string[]]$BinaryAttribute) {
        if ($Scope -notin 'Base', 'OneLevel', 'Subtree') { throw "The scope of a search is Base, OneLevel or Subtree, not '$Scope'." }
        return [GPOToolsDirectoryEntry[]]@($this.LoadEntries($SearchBase, $Scope, $Filter, [string[]]@($Attribute | Where-Object { $_ }), [string[]]@($BinaryAttribute | Where-Object { $_ })))
    }

    # The topology of the replication of the forest, as Active Directory Sites and Services shows
    # it: its sites, subnets, transports, site links and bridges, servers and connections. Read
    # once; ReadReplicationTopology reads it again.
    [GPOToolsReplicationTopology] GetReplicationTopology() {
        if ($null -eq $this.ReplicationTopology) { $this.ReplicationTopology = Read-PSGPOReplicationTopology -Directory $this }
        return $this.ReplicationTopology
    }

    [GPOToolsReplicationTopology] ReadReplicationTopology() {
        $this.ReplicationTopology = $null
        return $this.GetReplicationTopology()
    }

    # Changes the topology of the replication of the forest: $Change, the changes of the entries of
    # CN=Sites (New-PSGPOEntryChange) written in order, those done undone when one is refused; the
    # audit log says $Action of $Target. The topology is read again on its next use.
    [void] ChangeReplicationTopology([string]$Action, [string]$Target, [string]$ObjectClass, [string]$ObjectName, [hashtable[]]$Change, [System.Collections.IDictionary]$Details) {
        $this.ChangeEntries($Action, $Target, $ObjectClass, $ObjectName, $Change, $Details)
    }

    # Asks domain controllers to replicate now ($Request: Get-PSGPOReplicationRequest); what came of
    # each request. The audit log says SyncReplication of each destination; the topology is read
    # again on its next use, the configuration may have been replicated.
    [GPOToolsReplicationResult[]] SyncReplication([GPOToolsReplicationRequest[]]$Request) {
        if (-not @($Request).Count) { throw 'There is nothing to replicate.' }
        $this.AssertWritable()
        $Result = [GPOToolsReplicationResult[]]@($this.RunReplicationSync($Request))
        Write-PSGPOReplicationAudit -Directory $this -Result $Result
        $this.ReplicationTopology = $null
        return $Result
    }

    # In memory, there is nothing to replicate: every request succeeds.
    hidden [GPOToolsReplicationResult[]] RunReplicationSync([GPOToolsReplicationRequest[]]$Request) {
        return [GPOToolsReplicationResult[]]@(foreach ($Each in $Request) { [GPOToolsReplicationResult]@{ Destination = $Each.Destination; Source = $Each.Source; DestinationHostName = $Each.DestinationHostName; SourceHostName = $Each.SourceHostName; Partition = $Each.Partition; Status = 'Success' } })
    }

    # Changes entries of any naming context, as ADSI Edit does: $Change (New-PSGPOEntryChange)
    # written in order, those done undone when one is refused; never in the schema. The audit log
    # says $Action of $Target; the topology of the replication is read again on its next use.
    [void] ChangeEntries([string]$Action, [string]$Target, [string]$ObjectClass, [string]$ObjectName, [hashtable[]]$Change, [System.Collections.IDictionary]$Details) {
        if (-not @($Change).Count) { throw 'The changes of the entries are required.' }
        foreach ($Each in $Change) {
            foreach ($Dn in @($Each.DistinguishedName, $Each.NewDistinguishedName)) {
                if (Test-PSGPOSchemaEntry -Directory $this -DistinguishedName $Dn) { throw 'The schema is read-only here.' }
            }
        }
        $this.AssertWritable()
        try { $this.SaveEntries([hashtable[]]$Change, $Action) } finally { $this.ReplicationTopology = $null }
        Write-PSGPOAuditEntry -Directory $this -Action $Action -Target $Target -ObjectClass $ObjectClass -ObjectName $ObjectName -Details $Details
    }

    hidden [hashtable] LoadNamingContexts() { return Get-PSGPOMemoryNamingContext -Directory $this }
    hidden [GPOToolsDirectoryEntry[]] LoadEntries([string]$SearchBase, [string]$Scope, [string]$Filter, [string[]]$Attribute, [string[]]$BinaryAttribute) {
        return [GPOToolsDirectoryEntry[]]@(Search-PSGPOMemoryEntry -Directory $this -SearchBase $SearchBase -Scope $Scope -Filter $Filter -Attribute $Attribute)
    }
    hidden [void] SaveEntries([hashtable[]]$Change, [string]$Action) { Set-PSGPOMemoryEntryChange -Directory $this -Change $Change }

    # The DNS zones of the domain: forward and reverse, and those of the root hints and of the
    # trust anchors (their Kind).
    [GPOToolsDnsZone[]] GetDnsZones() {
        if ($null -eq $this.DnsZones) { $this.DnsZones = [GPOToolsDnsZone[]]@($this.LoadDnsZones()) }
        return $this.DnsZones
    }

    # The records of a zone, read each time: those of its nodes that are not deleted.
    [GPOToolsDnsRecord[]] ReadDnsRecords([GPOToolsDnsZone]$Zone) {
        if ($null -eq $Zone) { throw 'The zone is required.' }
        return [GPOToolsDnsRecord[]]@($this.LoadDnsRecords($Zone))
    }

    # Adds a record to a zone of the domain: refused when the zone has it already, or when an alias
    # (CNAME) would share its name; the serial of the zone incremented. The record written.
    [GPOToolsDnsRecord] AddDnsRecord([GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord]$Record) {
        if ($null -eq $Zone -or $null -eq $Record) { throw 'The zone and the record are required.' }
        $this.AssertWritable()
        return $this.SaveDnsRecord($Zone, $null, $Record)
    }

    # Changes a record of a zone: $Old replaced by $New in its node, at once.
    [GPOToolsDnsRecord] SetDnsRecord([GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord]$Old, [GPOToolsDnsRecord]$New) {
        if ($null -eq $Zone -or $null -eq $Old -or $null -eq $New) { throw 'The zone, the record and its change are required.' }
        $this.AssertWritable()
        return $this.SaveDnsRecord($Zone, $Old, $New)
    }

    # Deletes a record of a zone; its node tombstoned with its last record, as the DNS server does.
    [void] RemoveDnsRecord([GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord]$Record) {
        if ($null -eq $Zone -or $null -eq $Record) { throw 'The zone and the record are required.' }
        $this.AssertWritable()
        $null = $this.SaveDnsRecord($Zone, $Record, $null)
    }

    # Creates a zone integrated in Active Directory in its partition (its Partition), with its
    # start of authority (SOA) and name server (NS): $PrimaryServer, the domain controller.
    [GPOToolsDnsZone] NewDnsZone([GPOToolsDnsZone]$Zone, [string]$PrimaryServer) {
        if ($null -eq $Zone -or [string]::IsNullOrWhiteSpace($PrimaryServer)) { throw 'The zone and its primary server are required.' }
        $this.AssertWritable()
        return $this.SaveDnsZone($Zone, 'New', @{}, $PrimaryServer)
    }

    # Changes the properties of a zone: its dynamic updates, its aging, its SOA (its serial
    # incremented); $Setting: their new values by name (Test-PSGPODnsZoneChange).
    [GPOToolsDnsZone] SetDnsZone([GPOToolsDnsZone]$Zone, [hashtable]$Setting) {
        if ($null -eq $Zone) { throw 'The zone is required.' }
        $this.AssertWritable()
        return $this.SaveDnsZone($Zone, 'Set', $Setting, $null)
    }

    # Moves a zone stored in Active Directory to another partition (Domain, Forest, Legacy) with its
    # records and their permissions. $Critical: also one the domain needs to work;
    # $IgnoreReplicationError: also when a domain controller of Samba did not send its last changes,
    # or did not get the zone in its new partition. What the user must know after: DnsNotes.
    [GPOToolsDnsZone] MoveDnsZone([GPOToolsDnsZone]$Zone, [string]$Partition, [bool]$Critical, [bool]$IgnoreReplicationError) {
        if ($null -eq $Zone) { throw 'The zone is required.' }
        $Why = Test-PSGPODnsZoneStorage -Directory $this -Zone $Zone -Partition $Partition
        if ($Why) { throw $Why }
        if (-not $Critical -and (Test-PSGPODnsCriticalZone -Directory $this -Zone $Zone)) { throw (Get-PSGPOText 'The zone {0} is what the domain needs to work: it is moved only with -Force.' $Zone.Name) }
        $this.AssertWritable()
        $this.DnsNotes = @()
        $From = $Zone.DistinguishedName
        $Details = [ordered]@{ Zone = $Zone.Name; From = $Zone.Partition; To = $Partition }
        return $this.PlaceDnsZone('MoveDnsZone', $From, $Details, $Zone, $Partition, '', $IgnoreReplicationError)
    }

    # Converts a primary zone: taken out of Active Directory to a file of the DNS server ($ZoneFile),
    # or put in a partition ($Partition). Only the DNS server of Windows does it. $Critical: also one
    # the domain needs to work.
    [GPOToolsDnsZone] ConvertDnsZone([GPOToolsDnsZone]$Zone, [string]$Partition, [string]$ZoneFile, [bool]$Critical) {
        if ($null -eq $Zone) { throw 'The zone is required.' }
        if ([bool]$Partition -eq [bool]$ZoneFile) { throw 'Give the partition of the zone, or its file.' }
        $Why = Test-PSGPODnsZoneStorage -Directory $this -Zone $Zone -Partition $Partition -ZoneFile $ZoneFile -Convert
        if ($Why) { throw $Why }
        if (-not $Critical -and $ZoneFile -and (Test-PSGPODnsCriticalZone -Directory $this -Zone $Zone)) { throw (Get-PSGPOText 'The zone {0} is what the domain needs to work: it is taken out of Active Directory only with -Force.' $Zone.Name) }
        $this.AssertWritable()
        $this.DnsNotes = @()
        $Target = if ($Zone.DistinguishedName) { $Zone.DistinguishedName } else { $Zone.Name }
        $Details = [ordered]@{ Zone = $Zone.Name; From = $(if ($Zone.IsDsIntegrated) { $Zone.Partition } else { $Zone.ZoneFile }); To = $(if ($ZoneFile) { $ZoneFile } else { $Partition }) }
        return $this.PlaceDnsZone('ConvertDnsZone', $Target, $Details, $Zone, $Partition, $ZoneFile, $false)
    }

    # The change, then its entry in the audit log: also when something fails after the zone changed
    # its place, or when what was done could not be undone (DnsZoneAudit, set by the change).
    hidden [GPOToolsDnsZone] PlaceDnsZone([string]$Action, [string]$Target, [System.Collections.IDictionary]$Details, [GPOToolsDnsZone]$Zone, [string]$Partition, [string]$ZoneFile, [bool]$IgnoreReplicationError) {
        $Placed = $null
        $this.DnsZoneAudit = $null
        try {
            $Placed = $this.SaveDnsZonePlace($Zone, $Partition, $ZoneFile, $IgnoreReplicationError)
            if ($null -eq $this.DnsZoneAudit) { $this.DnsZoneAudit = @{} }
        } finally {
            if ($null -ne $this.DnsZoneAudit) {
                foreach ($Key in $this.DnsZoneAudit.Keys) { $Details[$Key] = $this.DnsZoneAudit[$Key] }
                Write-PSGPOAuditEntry -Directory $this -Action $Action -Target $Target -ObjectClass 'dnsZone' -ObjectName $Zone.Name -Details $Details
            }
        }
        return $Placed
    }

    # The partitions of the DNS (DomainDnsZones, ForestDnsZones) and the domain of reference of
    # their permissions, read each time (Read-PSGPOLdapDnsPartition).
    [object[]] ReadDnsPartitions() { return [object[]]@($this.LoadDnsPartitions()) }

    # Writes the domain of reference of a partition of ReadDnsPartitions that has none; false when it
    # was there already where it is written (PSGPODnsPartition.ps1).
    [bool] RepairDnsPartition([object]$Partition) {
        if ($null -eq $Partition) { throw 'The partition is required.' }
        if ($Partition.ReferenceDomain) { throw "The partition $($Partition.Name) has a domain of reference: $($Partition.ReferenceDomain)." }
        $this.AssertWritable()
        if (-not $this.SaveDnsPartition($Partition)) { return $false }
        Write-PSGPOAuditEntry -Directory $this -Action 'RepairDnsPartition' -Target $Partition.DistinguishedName -ObjectClass 'crossRef' -ObjectName $Partition.Name -Details ([ordered]@{ Partition = $Partition.Partition; ReferenceDomain = $Partition.ReferenceDomain; WrittenOn = $Partition.Server })
        return $true
    }

    # The zones the DNS server of the domain controller keeps out of Active Directory, read each
    # time: none with Samba, which has none.
    [GPOToolsDnsZone[]] ReadDnsFileZones() { return [GPOToolsDnsZone[]]@($this.LoadDnsFileZones()) }

    # Deletes a zone with its records.
    [void] RemoveDnsZone([GPOToolsDnsZone]$Zone) {
        if ($null -eq $Zone) { throw 'The zone is required.' }
        $this.AssertWritable()
        $null = $this.SaveDnsZone($Zone, 'Remove', @{}, $null)
    }

    # The names of the GUIDs of the schema and of the extended rights of the forest, as the
    # permissions name them (classes, attributes, property sets, extended rights, validated
    # writes), read once.
    hidden [hashtable]$SchemaGuids
    [hashtable] GetSchemaGuids() {
        if ($null -eq $this.SchemaGuids) { $this.SchemaGuids = $this.LoadSchemaGuids() }
        return $this.SchemaGuids
    }

    # The security descriptor of an object or a container: its owner, its group and its DACL.
    [GPOToolsSecurityDescriptor] ReadSecurityDescriptor([string]$DistinguishedName) {
        if ([string]::IsNullOrWhiteSpace($DistinguishedName)) { throw 'The object is required.' }
        return $this.LoadSecurityDescriptor($DistinguishedName)
    }

    # The names of SIDs as an ACL shows them (CORP\name, NT AUTHORITY\SYSTEM, Everyone), by SID; a
    # SID found nowhere keeps its text.
    [hashtable] ResolveAccountNames([string[]]$Sid) {
        return $this.LoadSidNames([string[]]@($Sid | Where-Object { $_ }))
    }

    # The SIDs of the account of the console (its own and those of its groups) when it is not an
    # administrator of the domain: what it manages is read from them; $null: it manages everything.
    hidden [string[]]$ManagerSids

    # Whether the account manages each of these objects and containers (their IsManaged), read once
    # for each; all of them for an administrator of the domain.
    [void] ReadManagedState([object[]]$Items) {
        $Unknown = @($Items | Where-Object { $_ -and -not $_.ManagedKnown })
        if (-not $Unknown.Count) { return }
        # The SIDs of the account are read with the containers.
        $null = $this.GetRootContainer()
        if ($null -eq $this.ManagerSids) {
            foreach ($Each in $Unknown) { $Each.IsManaged = $true; $Each.ManagedKnown = $true }
            return
        }
        $this.LoadManagedState([object[]]$Unknown)
    }

    # Adds entries to the permissions of an object or a container, as Advanced Security Settings of
    # Active Directory Users and Computers: set on it (not inherited), the denied ones first; an
    # entry it already has is left. The number added.
    [int] AddPermission([object]$Item, [GPOToolsAce[]]$Ace) {
        if (-not @($Ace).Count) { return 0 }
        $this.AssertWritable()
        return $this.SavePermission($Item, [GPOToolsAce[]]@($Ace), 'Add')
    }

    # Removes entries set on an object or a container; an inherited one is removed from the
    # container it comes from, or by disabling the inheritance. The number removed.
    [int] RemovePermission([object]$Item, [GPOToolsAce[]]$Ace) {
        if (-not @($Ace).Count) { return 0 }
        $this.AssertWritable()
        return $this.SavePermission($Item, [GPOToolsAce[]]@($Ace), 'Remove')
    }

    # Gives an object or a container another owner (a SID): the account that may always change
    # its permissions.
    [void] SetOwner([object]$Item, [string]$Sid) {
        if ([string]::IsNullOrWhiteSpace($Sid)) { throw 'The owner is required.' }
        $this.AssertWritable()
        $this.SaveOwner($Item, $Sid)
    }

    # Enables the inheritance of the permissions of its container on an object, or disables it: its
    # inherited entries then kept as its own ($KeepInherited, "Convert inherited permissions into
    # explicit permissions"), or removed.
    [void] SetInheritance([object]$Item, [bool]$Enabled, [bool]$KeepInherited) {
        if ($Item -is [GPOToolsContainer] -and $Item.Kind -eq [GPOToolsContainerKind]::Domain) { throw 'The domain inherits no permissions.' }
        $this.AssertWritable()
        $this.SaveInheritance($Item, $Enabled, $KeepInherited)
    }

    # The LAPS password of a computer (Windows LAPS, encrypted or not, else legacy LAPS): an error
    # when it has none the account may read. A read that gives a password goes to the audit log.
    [GPOToolsLapsPassword] ReadLapsPassword([GPOToolsObject]$Computer) {
        if ($Computer -isnot [GPOToolsComputer]) { throw "$($Computer.Name) is not a computer: only a computer has a LAPS password." }
        return $this.LoadLapsPassword([GPOToolsComputer]$Computer)
    }

    # The passwords kept before the current LAPS password of a computer (encrypted Windows LAPS
    # only), newest first; a read that gives them goes to the audit log.
    [GPOToolsLapsPassword[]] ReadLapsPasswordHistory([GPOToolsLapsPassword]$Laps) {
        return [GPOToolsLapsPassword[]]@($this.LoadLapsPasswordHistory($Laps))
    }

    # When the LAPS password of a computer expires: the computer sets a new one at its next
    # processing cycle once it is past ($When: now to have a new one at once). The expiration of
    # the LAPS the computer has (Windows, Legacy) is changed. The time written.
    [datetime] SetLapsExpiration([GPOToolsObject]$Computer, [datetime]$When) {
        if ($Computer -isnot [GPOToolsComputer]) { throw "$($Computer.Name) is not a computer: only a computer has a LAPS password." }
        if (-not $Computer.LapsKind) { throw "$($Computer.Name) has no LAPS password: no expiration time is set on it." }
        $this.AssertWritable()
        $Utc = $When.ToUniversalTime()
        $this.SaveLapsExpiration([GPOToolsComputer]$Computer, $Utc)
        $Computer.LapsExpirationTime = $Utc
        return $Utc
    }

    # The containers of the advanced view (CN=System and what is in it, LostAndFound...), added
    # to the tree, flagged advanced: read once, the first time the advanced view is shown. In
    # memory, the directory has them already.
    [void] ReadAdvancedContainers() {
        if ($this.AdvancedRead) { return }
        $null = $this.GetRootContainer()
        $this.LoadAdvancedContainers()
        $this.AdvancedRead = $true
    }

    hidden [bool]$AdvancedRead
    hidden [void] LoadAdvancedContainers() {}

    # The objects of a container and of those below it, as Find of Active Directory Users and
    # Computers: their name like $Text (ambiguous name resolution: the name, display name, given name,
    # surname or account begins with it; empty: every object), of the types asked (User, Group,
    # Computer, Contact; none: all four), by name; $First at most (0: all).
    [GPOToolsObject[]] FindObjects([string]$SearchBase, [string]$Text, [string[]]$Type, [bool]$Advanced, [int]$First) {
        if ([string]::IsNullOrWhiteSpace($SearchBase)) { throw 'The container to search is required.' }
        $Found = [System.Collections.Generic.List[GPOToolsObject]]::new([GPOToolsObject[]]@($this.SearchObjects($SearchBase, $Text, [string[]]@($Type | Where-Object { $_ }), $Advanced, $First)))
        $Found.Sort([System.Comparison[GPOToolsObject]] { param($a, $b) [string]::Compare($a.Name, $b.Name, $true) })
        return $Found.ToArray()
    }

    # Adds an object in memory, in its container (a sample, the tests).
    [GPOToolsObject] AddObject([GPOToolsObject]$Object) {
        $Parent = $Object.GetParentDistinguishedName()
        if (-not $Parent) { throw "$($Object.DistinguishedName) has no container." }
        if ($null -eq $this.MemoryObjects) { $this.MemoryObjects = [System.Collections.Generic.Dictionary[string, System.Collections.Generic.List[GPOToolsObject]]]::new([System.StringComparer]::OrdinalIgnoreCase) }
        if (-not $this.MemoryObjects.ContainsKey($Parent)) { $this.MemoryObjects[$Parent] = [System.Collections.Generic.List[GPOToolsObject]]::new() }
        $this.MemoryObjects[$Parent].Add($Object)
        return $Object
    }

    # Every container of the domain, the domain first, each parent before its children.
    [GPOToolsContainer[]] GetContainers() {
        $List = [System.Collections.Generic.List[GPOToolsContainer]]::new()
        $Stack = [System.Collections.Generic.Stack[GPOToolsContainer]]::new()
        $Stack.Push($this.GetRootContainer())
        while ($Stack.Count) {
            $Container = $Stack.Pop()
            $List.Add($Container)
            for ($i = $Container.Children.Count - 1; $i -ge 0; $i--) { $Stack.Push($Container.Children[$i]) }
        }
        return $List.ToArray()
    }

    # Parent DN: what follows the first comma that is not escaped.
    static [string] GetParentDistinguishedName([string]$DistinguishedName) {
        $Match = [regex]::Match($DistinguishedName, '(?<!\\),')
        if ($Match.Success) { return $DistinguishedName.Substring($Match.Index + 1) }
        return $null
    }

    # A value of a relative distinguished name, escaped as RFC 4514 says: , + " \ < > ; = and a
    # # or a space first, a space last.
    static [string] EscapeRdnValue([string]$Value) {
        $Text = $Value -replace '([,\\+"<>;=])', '\$1'
        if ($Text.StartsWith('#') -or $Text.StartsWith(' ')) { $Text = '\' + $Text }
        if ($Text.EndsWith(' ') -and -not $Text.EndsWith('\ ')) { $Text = $Text.Substring(0, $Text.Length - 1) + '\ ' }
        return $Text
    }

    # The value of the first relative distinguished name of a DN, unescaped: Paris for
    # OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com.
    static [string] GetRdnValue([string]$DistinguishedName) {
        $Match = [regex]::Match($DistinguishedName, '^[^=]+=((?:\\.|[^,\\])*)')
        if (-not $Match.Success) { return $DistinguishedName }
        return [regex]::Replace($Match.Groups[1].Value, '\\(.)', '$1')
    }

    # Adds a container read, below its parent.
    [GPOToolsContainer] AddContainer([GPOToolsContainer]$Parent, [string]$Name, [string]$DistinguishedName, [GPOToolsContainerKind]$Kind) {
        if ($null -eq $Parent) { throw "The parent of $DistinguishedName is not in the directory." }
        $Container = [GPOToolsContainer]::new()
        $Container.Name = $Name
        $Container.DistinguishedName = $DistinguishedName
        $Container.Kind = $Kind
        $Container.Parent = $Parent
        $Parent.Children.Add($Container)
        return $Container
    }

    # Adds an organizational unit named $Name below $Parent, its DN made from its name.
    [GPOToolsContainer] AddOrganizationalUnit([GPOToolsContainer]$Parent, [string]$Name) {
        $DistinguishedName = 'OU={0},{1}' -f [GPOToolsAdDirectory]::EscapeRdnValue($Name), $Parent.DistinguishedName
        return $this.AddContainer($Parent, $Name, $DistinguishedName, [GPOToolsContainerKind]::OrganizationalUnit)
    }

    # The containers by name below each parent, as Active Directory Users and Computers shows them.
    [void] SortContainers() {
        foreach ($Container in $this.GetContainers()) {
            $Container.Children.Sort([System.Comparison[GPOToolsContainer]] { param($a, $b) [string]::Compare($a.Name, $b.Name, $true) })
        }
    }

    # The configuration of HMAD for the domain: where it is, and its bytes ($null: none).
    [string] GetConfigurationPath() {
        return "SYSVOL\$($this.DomainName)\PSGPOTools\Configuration.psd1 ($($this.Source))"
    }

    [byte[]] ReadConfigurationFile() {
        return $this.LoadConfigurationFile()
    }

    # Writes the configuration of the domain; empty bytes remove it.
    [void] WriteConfigurationFile([byte[]]$Bytes) {
        $this.AssertWritable()
        $this.SaveConfigurationFile($Bytes)
    }

    # The forms of HMAD as the domain changes them (Forms.json, PSGPOForm.ps1): where they are, and
    # their bytes ($null: none).
    [string] GetFormPath() {
        return "SYSVOL\$($this.DomainName)\PSGPOTools\Forms.json ($($this.Source))"
    }

    [byte[]] ReadFormFile() {
        return $this.LoadFormFile()
    }

    # Writes the forms of the domain; empty bytes remove them.
    [void] WriteFormFile([byte[]]$Bytes) {
        $this.AssertWritable()
        $this.SaveFormFile($Bytes)
    }

    # The configuration OADUC left in the domain (its roles, its DHCP servers): where it is, and its
    # bytes ($null: none). Read only: HMAD never writes it.
    [string] GetOaducConfigurationPath() {
        return "SYSVOL\$($this.DomainName)\OADUC\Configuration.psd1 ($($this.Source))"
    }

    [byte[]] ReadOaducConfigurationFile() {
        return $this.LoadOaducConfigurationFile()
    }

    # An account (a user, a computer) by its distinguished name, its account name (DOMAIN\name,
    # name@domain too) or its name; an error when the domain has none, or several.
    [GPOToolsObject] FindAccount([string]$Identity) {
        if ([string]::IsNullOrWhiteSpace($Identity)) { throw 'The account is required.' }
        $Found = @($this.LoadAccounts($Identity.Trim()))
        if ($Found.Count -eq 1) { return $Found[0] }
        if ($Found.Count -gt 1) { throw "Several accounts are named '$Identity' in $($this.DomainName): give the distinguished name." }
        throw "No user or computer '$Identity' in $($this.DomainName)."
    }

    # Enables or disables an account (a user, a computer), as Enable Account and Disable Account
    # of Active Directory Users and Computers: ACCOUNTDISABLE of its userAccountControl.
    [void] SetAccountEnabled([GPOToolsObject]$Account, [bool]$Enabled) {
        if ($Account -isnot [GPOToolsUser] -and $Account -isnot [GPOToolsComputer]) { throw "$($Account.Name) is not an account: only a user or a computer is enabled or disabled." }
        $this.AssertWritable()
        $Account.UserAccountControl = $this.SaveAccountEnabled($Account, $Enabled)
        $Account.IsDisabled = -not $Enabled
    }

    # Unlocks a user locked out by its failed logons (lockoutTime), as Unlock account of its
    # properties.
    [void] UnlockAccount([GPOToolsObject]$Account) {
        if ($Account -isnot [GPOToolsUser]) { throw "$($Account.Name) is not a user: only a user is unlocked." }
        $this.AssertWritable()
        $this.SaveUnlock($Account)
        $Account.LockoutTime = $null
    }

    # Resets the password of a user, as Reset Password of Active Directory Users and Computers:
    # the user must change it at its next logon ($MustChange), and its account is unlocked
    # ($Unlock). The domain controller checks it against the policy of the account.
    [void] ResetPassword([GPOToolsObject]$Account, [securestring]$Password, [bool]$MustChange, [bool]$Unlock) {
        if ($Account -isnot [GPOToolsUser]) { throw "$($Account.Name) is not a user: only the password of a user is reset." }
        if ($null -eq $Password -or $Password.Length -eq 0) { throw 'The new password is required.' }
        $this.AssertWritable()
        $this.SavePassword($Account, $Password, $MustChange, $Unlock)
        $Account.PasswordLastSet = if ($MustChange) { $null } else { [datetime]::UtcNow }
        if ($Unlock) { $Account.LockoutTime = $null }
    }

    # Makes an object in a container, as New of Active Directory Users and Computers: a user, a
    # group, a computer or a contact, as $Object describes it (its class, its name, its account
    # name and its attributes); a user gets $Password (to change at its next logon: $MustChange)
    # and is enabled when it has one and $Object.IsDisabled is not set. The object made.
    [GPOToolsObject] NewObject([string]$Container, [GPOToolsObject]$Object, [securestring]$Password, [bool]$MustChange) {
        return $this.NewObject($Container, $Object, $Password, $MustChange, $null)
    }

    # The same with other attributes of the object (by name, each with its values), written with it in
    # one change: a form can have any attribute (PSGPOForm.ps1).
    [GPOToolsObject] NewObject([string]$Container, [GPOToolsObject]$Object, [securestring]$Password, [bool]$MustChange, [System.Collections.IDictionary]$Attributes) {
        if ([string]::IsNullOrWhiteSpace($Container)) { throw 'The container is required.' }
        $Other = Resolve-PSGPONewAttribute -Directory $this -Object $Object -Attributes $Attributes
        $Problems = @(Test-PSGPONewObject -Object $Object)
        if ($Problems.Count) { throw ($Problems -join ' ') }
        $this.AssertWritable()
        $Object.DistinguishedName = 'CN={0},{1}' -f [GPOToolsAdDirectory]::EscapeRdnValue($Object.Name.Trim()), $Container
        return $this.SaveNewObject($Object, $Password, $MustChange, $Other)
    }

    # Makes an organizational unit below a container of the tree, protected from accidental
    # deletion when asked (as dsa.msc does by default); added to the tree.
    [GPOToolsContainer] NewOrganizationalUnit([string]$Parent, [string]$Name, [string]$Description, [bool]$Protected) {
        return $this.NewOrganizationalUnit($Parent, $Name, $Description, $Protected, $null)
    }

    # The same with other attributes of the organizational unit, as NewObject.
    [GPOToolsContainer] NewOrganizationalUnit([string]$Parent, [string]$Name, [string]$Description, [bool]$Protected, [System.Collections.IDictionary]$Attributes) {
        $ParentContainer = $this.FindContainer($Parent)
        if (-not $ParentContainer) { throw "The container $Parent is not in the tree of $($this.DomainName)." }
        if ([string]::IsNullOrWhiteSpace($Name)) { throw 'The name is required.' }
        if ($Name.Trim().Length -gt 64) { throw "The name '$Name' has more than 64 characters." }
        $Other = Resolve-PSGPONewAttribute -Directory $this -Attributes $Attributes
        # The description is a property of the organizational unit: with the others, it replaces it.
        if ($Other.Contains('description')) { $Description = "$(@($Other['description'])[0])"; $Other.Remove('description') }
        $this.AssertWritable()
        $DistinguishedName = 'OU={0},{1}' -f [GPOToolsAdDirectory]::EscapeRdnValue($Name.Trim()), $ParentContainer.DistinguishedName
        foreach ($Child in $ParentContainer.Children) {
            if ([string]::Equals($Child.DistinguishedName, $DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { throw "An object named '$Name' already exists in $($ParentContainer.DistinguishedName)." }
        }
        $this.SaveNewOrganizationalUnit($DistinguishedName, $Name.Trim(), $Description, $Protected, $Other)
        $Unit = $this.AddContainer($ParentContainer, $Name.Trim(), $DistinguishedName, [GPOToolsContainerKind]::OrganizationalUnit)
        $Unit.Description = $Description
        $Unit.IsProtected = $Protected
        # In memory, the attributes are those the directory has; over LDAP, they are read there.
        if ($Other.Count) { Set-PSGPOMemoryNewAttribute -Item $Unit -Attributes $Other }
        $ParentContainer.Children.Sort([System.Comparison[GPOToolsContainer]] { param($a, $b) [string]::Compare($a.Name, $b.Name, $true) })
        $this.UpdateOrganizationalUnit('', $Unit)
        return $Unit
    }

    # An object or a container by its DN (a container of the tree, else any object), or a user, a
    # group, a computer or a contact by its account name or its name; an error when the domain has
    # none, or several. An GPOToolsContainer or an GPOToolsObject.
    [object] FindObject([string]$Identity) {
        if ([string]::IsNullOrWhiteSpace($Identity)) { throw 'The object is required.' }
        $Identity = $Identity.Trim()
        if ($Identity -match '^\w+=') {
            $Container = $this.FindContainer($Identity)
            if ($Container) { return $Container }
        }
        $Found = @($this.LoadObjectsByIdentity($Identity))
        if ($Found.Count -eq 1) { return $Found[0] }
        if ($Found.Count -gt 1) { throw "Several objects are named '$Identity' in $($this.DomainName): give the distinguished name." }
        throw "No object '$Identity' in $($this.DomainName)."
    }

    # Renames an object or a container, as Rename of Active Directory Users and Computers: the
    # name of its object (CN, OU); its DN changes, and those of what it holds.
    [object] RenameObject([object]$Item, [string]$NewName) {
        if ([string]::IsNullOrWhiteSpace($NewName)) { throw 'The new name is required.' }
        $NewName = $NewName.Trim()
        if ($NewName.Length -gt 64) { throw "The name '$NewName' has more than 64 characters." }
        if ($Item -is [GPOToolsContainer] -and $Item.Kind -eq [GPOToolsContainerKind]::Domain) { throw 'The domain is not renamed here.' }
        $Prefix = (Get-PSGPORelativeDistinguishedName -DistinguishedName $Item.DistinguishedName).Split('=')[0]
        $NewDistinguishedName = '{0}={1},{2}' -f $Prefix, [GPOToolsAdDirectory]::EscapeRdnValue($NewName), [GPOToolsAdDirectory]::GetParentDistinguishedName($Item.DistinguishedName)
        if ([string]::Equals($NewDistinguishedName, $Item.DistinguishedName, [System.StringComparison]::Ordinal)) { return $Item }
        $this.AssertWritable()
        $this.SaveMove($Item, $NewDistinguishedName, 'RenameObject')
        $OldDistinguishedName = $Item.DistinguishedName
        Set-PSGPODirectoryItemName -Directory $this -Item $Item -NewDistinguishedName $NewDistinguishedName
        if ($Item -is [GPOToolsContainer]) { $this.UpdateOrganizationalUnit($OldDistinguishedName, $Item) }
        return $Item
    }

    # Moves an object or a container to a container of the tree, as Move of Active Directory Users
    # and Computers; a container not below itself.
    [object] MoveObject([object]$Item, [string]$Target) {
        $TargetContainer = $this.FindContainer($Target)
        if (-not $TargetContainer) { throw "The container $Target is not in the tree of $($this.DomainName)." }
        if ($Item -is [GPOToolsContainer]) {
            if ($Item.Kind -eq [GPOToolsContainerKind]::Domain) { throw 'The domain is not moved.' }
            if ([string]::Equals($TargetContainer.DistinguishedName, $Item.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase) -or
                $TargetContainer.DistinguishedName.EndsWith(",$($Item.DistinguishedName)", [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "$($Item.Name) cannot be moved to itself, nor below itself."
            }
        }
        $NewDistinguishedName = '{0},{1}' -f (Get-PSGPORelativeDistinguishedName -DistinguishedName $Item.DistinguishedName), $TargetContainer.DistinguishedName
        if ([string]::Equals($NewDistinguishedName, $Item.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { return $Item }
        $this.AssertWritable()
        $this.SaveMove($Item, $NewDistinguishedName, 'MoveObject')
        $OldDistinguishedName = $Item.DistinguishedName
        Set-PSGPODirectoryItemName -Directory $this -Item $Item -NewDistinguishedName $NewDistinguishedName
        if ($Item -is [GPOToolsContainer]) { $this.UpdateOrganizationalUnit($OldDistinguishedName, $Item) }
        return $Item
    }

    # Deletes an object or a container, as Delete of Active Directory Users and Computers: one
    # protected from accidental deletion is refused, and a container that holds objects unless
    # $Recursive (then with all of them).
    [void] RemoveObject([object]$Item, [bool]$Recursive) {
        if ($Item -is [GPOToolsContainer] -and $Item.Kind -eq [GPOToolsContainerKind]::Domain) { throw 'The domain is not deleted.' }
        $this.AssertWritable()
        $this.SaveRemove($Item, $Recursive)
        Remove-PSGPODirectoryItem -Directory $this -Item $Item
        if ($Item -is [GPOToolsContainer]) { $this.UpdateOrganizationalUnit($Item.DistinguishedName, $null) }
    }

    # Protects an object or a container from accidental deletion, or no longer, as dsa.msc does.
    [void] SetDeletionProtection([object]$Item, [bool]$Protected) {
        $this.AssertWritable()
        $this.SaveProtection($Item, $Protected)
        $Item.IsProtected = $Protected
    }

    # Changes attributes of an object or a container, as its property pages and the Attribute Editor
    # of dsa.msc do: Replace (an attribute and its values; none: cleared), Add and Remove (values of an
    # attribute of several values).
    [void] SetAttributes([object]$Item, [hashtable]$Replace, [hashtable]$Add, [hashtable]$Remove) {
        if ($null -eq $Item) { throw 'The object is required.' }
        $this.AssertWritable()
        $this.SaveAttributes($Item, $(if ($Replace) { $Replace } else { @{} }), $(if ($Add) { $Add } else { @{} }), $(if ($Remove) { $Remove } else { @{} }))
    }

    # The object or the container is protected from accidental deletion.
    [bool] TestDeletionProtection([object]$Item) {
        return $this.LoadProtection($Item)
    }

    # Adds objects to a group, as Add to a group and the page Members of Active Directory Users and
    # Computers: those the scope of the group can hold, those already members left. The members
    # added.
    [GPOToolsObject[]] AddGroupMember([GPOToolsObject]$Group, [object[]]$Member) {
        $Problems = @(foreach ($Item in @($Member)) { Test-PSGPOGroupMember -Group $Group -Member $Item })
        if ($Problems.Count) { throw ($Problems -join ' ') }
        if (-not @($Member).Count) { return [GPOToolsObject[]]@() }
        $this.AssertWritable()
        return [GPOToolsObject[]]@($this.SaveGroupMember([GPOToolsGroup]$Group, [object[]]@($Member), 'Add'))
    }

    # Removes objects from a group; not from their primary group (set another one first). Those no
    # longer members left. The members removed.
    [GPOToolsObject[]] RemoveGroupMember([GPOToolsObject]$Group, [object[]]$Member) {
        if ($Group -isnot [GPOToolsGroup]) { throw "$($Group.Name) is not a group." }
        foreach ($Item in @($Member)) {
            if (Test-PSGPOPrimaryGroup -Group $Group -Member $Item) { throw "$($Group.Name) is the primary group of $($Item.Name): it is not removed from it (set another primary group first)." }
        }
        if (-not @($Member).Count) { return [GPOToolsObject[]]@() }
        $this.AssertWritable()
        return [GPOToolsObject[]]@($this.SaveGroupMember([GPOToolsGroup]$Group, [object[]]@($Member), 'Remove'))
    }

    # A change of the directory: refused when it is read only, then asked to the add-ons.
    hidden [void] AssertWritable() {
        if ($this.IsReadOnly) { throw "The directory $($this.DomainName) is read-only ($($this.Source))." }
        $this.BeforeChange()
    }

    # In memory, no add-on is asked: the directory is not the domain.
    hidden [void] BeforeChange() {}

    hidden [byte[]]$ConfigurationBytes
    hidden [byte[]] LoadConfigurationFile() { return $this.ConfigurationBytes }
    hidden [byte[]]$OaducConfigurationBytes
    hidden [byte[]] LoadOaducConfigurationFile() { return $this.OaducConfigurationBytes }

    # The forms of the domain kept in memory.
    hidden [byte[]]$FormBytes
    hidden [byte[]] LoadFormFile() { return $this.FormBytes }
    hidden [void] SaveFormFile([byte[]]$Bytes) { $this.FormBytes = if ($Bytes -and $Bytes.Length) { $Bytes } else { $null } }

    # The attributes of an object in memory, from its properties (a sample, the tests): those a
    # domain controller would give for them; its members from the memberOf of the other objects.
    hidden [System.Collections.Generic.Dictionary[string, object[]]] LoadAttributes([string]$DistinguishedName) {
        $Values = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
        $Item = $this.FindContainer($DistinguishedName)
        if (-not $Item -and $null -ne $this.MemoryObjects) {
            foreach ($List in $this.MemoryObjects.Values) {
                foreach ($Object in $List) { if ([string]::Equals($Object.DistinguishedName, $DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { $Item = $Object } }
            }
        }
        if (-not $Item) {
            # An entry of the configuration partition: its attributes, the bytes as their text.
            $Entry = $null
            if ($null -ne $this.MemoryEntries -and $this.MemoryEntries.TryGetValue($DistinguishedName, [ref]$Entry)) {
                foreach ($Name in $Entry.Attributes.Keys) {
                    $Values[$Name] = [object[]]@(foreach ($Value in $Entry.Attributes[$Name]) { if ($Value -is [byte[]]) { ConvertFrom-PSGPOBinaryAttribute -Name $Name -Bytes $Value } else { "$Value" } })
                }
                return $Values
            }
            throw "$DistinguishedName is not in the directory."
        }
        $Values['distinguishedName'] = [object[]]@($DistinguishedName)
        $Values['name'] = [object[]]@($Item.Name)
        if ($Item.Description) { $Values['description'] = [object[]]@($Item.Description) }
        if ($Item -is [GPOToolsContainer]) {
            $Class = switch ($Item.Kind) { 'Domain' { 'domainDNS' } 'OrganizationalUnit' { 'organizationalUnit' } 'Builtin' { 'builtinDomain' } default { 'container' } }
            $Values['objectClass'] = [object[]]@('top', $Class)
            $this.AddMemoryAttributes($Item, $Values)
            return $Values
        }
        $Values['objectClass'] = [object[]]@('top', $Item.ObjectClass)
        if ($Item.ObjectGuid) { $Values['objectGUID'] = [object[]]@($Item.ObjectGuid) }
        if ($Item.ObjectSid) { $Values['objectSid'] = [object[]]@($Item.ObjectSid) }
        foreach ($Pair in @(
                @('SamAccountName', 'sAMAccountName'), @('UserPrincipalName', 'userPrincipalName'), @('DisplayName', 'displayName'), @('GivenName', 'givenName'),
                @('Surname', 'sn'), @('Mail', 'mail'), @('DnsHostName', 'dNSHostName'), @('OperatingSystem', 'operatingSystem'),
                @('OperatingSystemVersion', 'operatingSystemVersion'), @('ManagedBy', 'managedBy'))) {
            $Property = $Item.PSObject.Properties[$Pair[0]]
            if ($Property -and $Property.Value) { $Values[$Pair[1]] = [object[]]@("$($Property.Value)") }
        }
        if ($Item.PSObject.Properties['UserAccountControl']) { $Values['userAccountControl'] = [object[]]@("$($Item.UserAccountControl)") }
        if ($Item.PSObject.Properties['PrimaryGroupId'] -and $Item.PrimaryGroupId) { $Values['primaryGroupID'] = [object[]]@("$($Item.PrimaryGroupId)") }
        if ($Item -is [GPOToolsGroup]) { $Values['groupType'] = [object[]]@("$($Item.GroupType)") }
        # The expiration of the LAPS of a computer (its password is read apart).
        if ($Item -is [GPOToolsComputer] -and $Item.LapsKind) {
            $Expiration = if ($Item.LapsExpirationTime) { $Item.LapsExpirationTime.ToFileTimeUtc() } else { 0 }
            $Values[$(if ($Item.LapsKind -eq 'Windows') { 'msLAPS-PasswordExpirationTime' } else { 'ms-Mcs-AdmPwdExpirationTime' })] = [object[]]@("$Expiration")
        }
        if ($Item.PSObject.Properties['LockoutTime'] -and $Item.LockoutTime) { $Values['lockoutTime'] = [object[]]@("$($Item.LockoutTime.ToFileTimeUtc())") }
        if ($Item.PSObject.Properties['MemberOf'] -and $Item.MemberOf.Count) { $Values['memberOf'] = [object[]]@($Item.MemberOf) }
        if ($Item -is [GPOToolsGroup] -and $null -ne $this.MemoryObjects) {
            $Members = [System.Collections.Generic.List[object]]::new()
            foreach ($List in $this.MemoryObjects.Values) {
                foreach ($Object in $List) {
                    if (-not $Object.PSObject.Properties['MemberOf']) { continue }
                    foreach ($Group in $Object.MemberOf) {
                        if ([string]::Equals($Group, $DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { $Members.Add($Object.DistinguishedName); break }
                    }
                }
            }
            if ($Members.Count) { $Values['member'] = $Members.ToArray() }
        }
        $this.AddMemoryAttributes($Item, $Values)
        return $Values
    }

    # The attributes changed in memory that are not properties: set, or cleared (no value).
    hidden [void] AddMemoryAttributes([object]$Item, [System.Collections.Generic.Dictionary[string, object[]]]$Values) {
        if (-not $Item.MemoryAttributes) { return }
        foreach ($Name in @($Item.MemoryAttributes.Keys)) {
            $Set = @($Item.MemoryAttributes[$Name])
            if ($Set.Count) { $Values[$Name] = [object[]]$Set } else { $null = $Values.Remove($Name) }
        }
    }

    # The accounts in memory: by DN, account name, user principal name or name.
    hidden [GPOToolsObject[]] LoadAccounts([string]$Identity) {
        $Found = [System.Collections.Generic.List[GPOToolsObject]]::new()
        if ($null -eq $this.MemoryObjects) { return $Found.ToArray() }
        # DOMAIN\name: the name; a DN as it is (its escaped commas hold backslashes).
        $Name = if ($Identity -match '^\w+=') { $Identity } else { ($Identity -split '\\')[-1] }
        foreach ($List in $this.MemoryObjects.Values) {
            foreach ($Object in $List) {
                if ($Object -isnot [GPOToolsUser] -and $Object -isnot [GPOToolsComputer]) { continue }
                $Names = @($Object.DistinguishedName, $Object.SamAccountName, ($Object.SamAccountName -replace '\$$', ''), $Object.Name)
                if ($Object -is [GPOToolsUser]) { $Names += $Object.UserPrincipalName }
                foreach ($Candidate in $Names) {
                    if ($Candidate -and [string]::Equals($Candidate, $Name, [System.StringComparison]::OrdinalIgnoreCase)) { $Found.Add($Object); break }
                }
            }
        }
        # A DN or an account name is one account, a name may be several.
        $Exact = @($Found | Where-Object { [string]::Equals($_.DistinguishedName, $Name, [System.StringComparison]::OrdinalIgnoreCase) -or [string]::Equals($_.SamAccountName, $Name, [System.StringComparison]::OrdinalIgnoreCase) })
        if ($Exact.Count -eq 1) { return [GPOToolsObject[]]$Exact }
        return $Found.ToArray()
    }

    # In memory, the changes are made to the objects; the policy of the account is checked as a
    # domain controller would (Assert-PSGPOMemoryPassword).
    hidden [int] SaveAccountEnabled([GPOToolsObject]$Account, [bool]$Enabled) {
        if ($Enabled) { return $Account.UserAccountControl -band -bnot 0x2 }
        return $Account.UserAccountControl -bor 0x2
    }
    hidden [void] SaveUnlock([GPOToolsObject]$Account) {}
    hidden [void] SavePassword([GPOToolsObject]$Account, [securestring]$Password, [bool]$MustChange, [bool]$Unlock) {
        Assert-PSGPOMemoryPassword -Directory $this -Account $Account -Password $Password
    }
    hidden [GPOToolsObject] SaveNewObject([GPOToolsObject]$Object, [securestring]$Password, [bool]$MustChange, [System.Collections.IDictionary]$Attributes) {
        return Add-PSGPOMemoryObject -Directory $this -Object $Object -Password $Password -MustChange $MustChange -Attributes $Attributes
    }
    hidden [void] SaveNewOrganizationalUnit([string]$DistinguishedName, [string]$Name, [string]$Description, [bool]$Protected, [System.Collections.IDictionary]$Attributes) {}
    # The objects in memory by DN, account name, user principal name or name.
    hidden [GPOToolsObject[]] LoadObjectsByIdentity([string]$Identity) {
        $Found = [System.Collections.Generic.List[GPOToolsObject]]::new()
        if ($null -eq $this.MemoryObjects) { return $Found.ToArray() }
        $Name = if ($Identity -match '^\w+=') { $Identity } else { ($Identity -split '\\')[-1] }
        foreach ($List in $this.MemoryObjects.Values) {
            foreach ($Object in $List) {
                $Names = @($Object.DistinguishedName, $Object.Name)
                foreach ($Property in 'SamAccountName', 'UserPrincipalName') { if ($Object.PSObject.Properties[$Property]) { $Names += $Object.$Property } }
                if ($Object.PSObject.Properties['SamAccountName'] -and $Object.SamAccountName) { $Names += ($Object.SamAccountName -replace '\$$', '') }
                foreach ($Candidate in $Names) {
                    if ($Candidate -and [string]::Equals($Candidate, $Name, [System.StringComparison]::OrdinalIgnoreCase)) { $Found.Add($Object); break }
                }
            }
        }
        # An object of the DNS (a zone, a node, their containers), for its permissions.
        if (-not $Found.Count -and $Identity -match '^\w+=') { $Dns = Get-PSGPOMemoryDnsItem -Directory $this -DistinguishedName $Identity; if ($Dns -is [GPOToolsObject]) { $Found.Add($Dns) } }
        # An entry of the configuration partition (a site, a subnet...).
        if (-not $Found.Count -and $Identity -match '^\w+=') { $Entry = Get-PSGPOMemoryEntryItem -Directory $this -DistinguishedName $Identity; if ($Entry -is [GPOToolsObject]) { $Found.Add($Entry) } }
        $Exact = @($Found | Where-Object { [string]::Equals($_.DistinguishedName, $Name, [System.StringComparison]::OrdinalIgnoreCase) -or ($_.PSObject.Properties['SamAccountName'] -and [string]::Equals($_.SamAccountName, $Name, [System.StringComparison]::OrdinalIgnoreCase)) })
        if ($Exact.Count -eq 1) { return [GPOToolsObject[]]$Exact }
        return $Found.ToArray()
    }
    hidden [void] SaveAttributes([object]$Item, [hashtable]$Replace, [hashtable]$Add, [hashtable]$Remove) {
        Set-PSGPOMemoryAttribute -Directory $this -Item $Item -Replace $Replace -Add $Add -Remove $Remove
    }
    hidden [void] SaveMove([object]$Item, [string]$NewDistinguishedName, [string]$Action) {
        foreach ($List in @(if ($this.MemoryObjects) { $this.MemoryObjects.Values })) {
            foreach ($Object in $List) {
                if ([string]::Equals($Object.DistinguishedName, $NewDistinguishedName, [System.StringComparison]::OrdinalIgnoreCase) -and $Object -ne $Item) {
                    throw "An object named '$([GPOToolsAdDirectory]::GetRdnValue($NewDistinguishedName))' already exists in $([GPOToolsAdDirectory]::GetParentDistinguishedName($NewDistinguishedName))."
                }
            }
        }
        if ($this.FindContainer($NewDistinguishedName)) { throw "An object named '$([GPOToolsAdDirectory]::GetRdnValue($NewDistinguishedName))' already exists in $([GPOToolsAdDirectory]::GetParentDistinguishedName($NewDistinguishedName))." }
    }
    hidden [void] SaveRemove([object]$Item, [bool]$Recursive) {
        Assert-PSGPOMemoryRemovable -Directory $this -Item $Item -Recursive $Recursive
    }
    hidden [void] SaveProtection([object]$Item, [bool]$Protected) {}
    hidden [object[]] SaveGroupMember([GPOToolsGroup]$Group, [object[]]$Member, [string]$Change) {
        return @(Set-PSGPOMemoryGroupMember -Directory $this -Group $Group -Member $Member -Change $Change)
    }
    hidden [bool] LoadProtection([object]$Item) { return [bool]$Item.IsProtected }
    hidden [string[]] LoadLapsSchema() { return [string[]]@() }
    hidden [GPOToolsDnsZone[]] LoadDnsZones() { return [GPOToolsDnsZone[]]@() }
    hidden [GPOToolsDnsRecord[]] LoadDnsRecords([GPOToolsDnsZone]$Zone) { return [GPOToolsDnsRecord[]]@(Read-PSGPOMemoryDnsRecord -Directory $this -Zone $Zone) }
    hidden [GPOToolsDnsRecord] SaveDnsRecord([GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord]$Old, [GPOToolsDnsRecord]$New) {
        return Set-PSGPOMemoryDnsRecord -Directory $this -Zone $Zone -Old $Old -New $New
    }
    hidden [GPOToolsDnsZone] SaveDnsZone([GPOToolsDnsZone]$Zone, [string]$Change, [hashtable]$Setting, [string]$PrimaryServer) {
        return Set-PSGPOMemoryDnsZone -Directory $this -Zone $Zone -Change $Change -Setting $Setting -PrimaryServer $PrimaryServer
    }
    hidden [GPOToolsDnsZone[]]$DnsFileZones = @()
    hidden [string[]]$DnsNotes = @()
    hidden [hashtable]$DnsZoneAudit
    hidden [GPOToolsDnsZone[]] LoadDnsFileZones() { return $this.DnsFileZones }
    hidden [object[]]$DnsPartitions = @()
    hidden [object[]] LoadDnsPartitions() { return $this.DnsPartitions }
    hidden [bool] SaveDnsPartition([object]$Partition) { $Partition.ReferenceDomain = $Partition.ExpectedDomain; return $true }
    hidden [GPOToolsDnsZone] SaveDnsZonePlace([GPOToolsDnsZone]$Zone, [string]$Partition, [string]$ZoneFile, [bool]$IgnoreReplicationError) {
        return Move-PSGPOMemoryDnsZone -Directory $this -Zone $Zone -Partition $Partition -ZoneFile $ZoneFile
    }
    hidden [hashtable] LoadSchemaGuids() { return Get-PSGPOMemorySchemaGuid -Directory $this }
    hidden [void] LoadManagedState([object[]]$Items) { Read-PSGPOMemoryManagedState -Directory $this -Item $Items }
    hidden [GPOToolsSecurityDescriptor] LoadSecurityDescriptor([string]$DistinguishedName) {
        return Get-PSGPOMemorySecurityDescriptor -Directory $this -DistinguishedName $DistinguishedName
    }
    hidden [hashtable] LoadSidNames([string[]]$Sid) { return Resolve-PSGPOMemorySidName -Directory $this -Sid $Sid }
    hidden [int] SavePermission([object]$Item, [GPOToolsAce[]]$Ace, [string]$Change) {
        return Set-PSGPOMemoryPermission -Directory $this -Item $Item -Ace $Ace -Change $Change
    }
    hidden [void] SaveOwner([object]$Item, [string]$Sid) { (Get-PSGPOMemorySecurity -Directory $this -Item $Item).Owner = $Sid }
    hidden [void] SaveInheritance([object]$Item, [bool]$Enabled, [bool]$KeepInherited) {
        Set-PSGPOMemoryInheritance -Directory $this -Item $Item -Enabled $Enabled -KeepInherited $KeepInherited
    }
    hidden [GPOToolsLapsPassword] LoadLapsPassword([GPOToolsComputer]$Computer) {
        return Read-PSGPOMemoryLapsPassword -Directory $this -Computer $Computer
    }
    hidden [void] SaveLapsExpiration([GPOToolsComputer]$Computer, [datetime]$When) {}
    hidden [GPOToolsLapsPassword[]] LoadLapsPasswordHistory([GPOToolsLapsPassword]$Laps) {
        return [GPOToolsLapsPassword[]]@(Read-PSGPOMemoryLapsPasswordHistory -Directory $this -Laps $Laps)
    }

    hidden [string] LoadDistinguishedNameBySid([string]$Sid) {
        if ($null -eq $this.MemoryObjects) { return $null }
        foreach ($List in $this.MemoryObjects.Values) {
            foreach ($Object in $List) { if ($Object.ObjectSid -eq $Sid) { return $Object.DistinguishedName } }
        }
        return $null
    }

    # The objects in memory found in a container and below.
    hidden [GPOToolsObject[]] SearchObjects([string]$SearchBase, [string]$Text, [string[]]$Type, [bool]$Advanced, [int]$First) {
        $Found = [System.Collections.Generic.List[GPOToolsObject]]::new()
        if ($null -eq $this.MemoryObjects) { return $Found.ToArray() }
        $Kinds = [string[]]@('User', 'Group', 'Computer', 'Contact')
        if ($Type.Count) { $Kinds = $Type }
        foreach ($Container in @($this.MemoryObjects.Keys | Sort-Object)) {
            if (-not ([string]::Equals($Container, $SearchBase, [System.StringComparison]::OrdinalIgnoreCase) -or $Container.EndsWith(",$SearchBase", [System.StringComparison]::OrdinalIgnoreCase))) { continue }
            foreach ($Object in $this.MemoryObjects[$Container]) {
                if ($Object.IsAdvanced -and -not $Advanced) { continue }
                if ($Kinds -notcontains (Get-PSGPOObjectKind -Object $Object)) { continue }
                if (-not (Test-PSGPOObjectMatch -Object $Object -Text $Text)) { continue }
                $Found.Add($Object)
                if ($First -gt 0 -and $Found.Count -ge $First) { return $Found.ToArray() }
            }
        }
        return $Found.ToArray()
    }

    # The objects in memory, by the DN of their container.
    hidden [System.Collections.Generic.Dictionary[string, System.Collections.Generic.List[GPOToolsObject]]]$MemoryObjects
    hidden [GPOToolsObject[]] LoadObjects([string]$ContainerDistinguishedName, [bool]$Advanced) {
        if ($null -eq $this.MemoryObjects -or -not $this.MemoryObjects.ContainsKey($ContainerDistinguishedName)) { return [GPOToolsObject[]]@() }
        $Shown = [System.Collections.Generic.List[GPOToolsObject]]::new()
        foreach ($Object in $this.MemoryObjects[$ContainerDistinguishedName]) { if ($Advanced -or -not $Object.IsAdvanced) { $Shown.Add($Object) } }
        return $Shown.ToArray()
    }
    hidden [void] SaveConfigurationFile([byte[]]$Bytes) { $this.ConfigurationBytes = if ($Bytes -and $Bytes.Length) { $Bytes } else { $null } }
}
