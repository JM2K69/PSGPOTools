<#
    Lightweight bindable node types used by Show-GPOManagerAvalonia.

    These are defined as real PowerShell classes (not PSCustomObject) so that Avalonia's
    reflection-based data binding (TreeDataTemplate / DataGrid columns) can see genuine
    CLR properties on them.
#>

class AvaloniaTreeNode {
    [string]$Header
    # Icon of Resources/Icons (Set-PSGPOTreeNodeIcon): its name, path data and colour
    [string]$Icon
    [string]$IconData
    [string]$IconBrush
    [System.Collections.ObjectModel.ObservableCollection[object]]$Children
    [AvaloniaTreeNode]$Parent
    [object]$Tag
    # Bound two-way to TreeViewItem.IsExpanded
    [bool]$IsExpanded
    # What the tooltip of the node says instead of its header (the Administrative Templates of the
    # editor: where their ADMX files come from).
    [string]$ToolTip
    # Greyed when the account does not manage it (Users and Computers)
    [double]$Opacity = 1.0
    # A shield on the icon of a container that delegates (Get-PSGPODelegationMarker): green when
    # granted, orange when partial
    [bool]$HasDelegation
    [string]$DelegationBrush

    AvaloniaTreeNode() {
        $this.Children = [System.Collections.ObjectModel.ObservableCollection[object]]::new()
    }

    # The tooltip of the editor tree shows the node ({Binding}): its text.
    [string] ToString() {
        if ($this.ToolTip) { return $this.ToolTip }
        return $this.Header
    }
}

class AvaloniaRegistryRow {
    [string]$Key
    [string]$Value
}

# One registry change of the "Registry Preview" list (Show-GPOManagerAvalonia, Setting tab)
class AvaloniaPreviewRow {
    [string]$Title
    [string]$Key
    [string]$ValueName
    [string]$Data
}

# One configured setting of the Settings tab of a GPO (Get-PSGPOConfiguredSetting)
class AvaloniaSettingRow {
    # Category path ('Policies > Administrative Templates > ...'), or 'Extra Registry Settings'
    [string]$Path
    [string]$Name
    [string]$State
    # The state where the Settings tab shows it: beside the name, or below it when it is long (the
    # accounts of a user right), where it does not push the name out
    [string]$ShortState
    [string]$LongState
    # One 'Label: value' line per option
    [string]$Options
    # A registry value no policy of the loaded ADMX explains, or a setting the console does not interpret
    [bool]$IsExtra
    # What tells it apart when two reports are compared (Compare-PSGPOSettingReport); empty: its
    # path and name
    [string]$Key
}

# One item of the status bar of the window: an icon (path data), a text and its tooltip
class AvaloniaStatusItem {
    [string]$IconData
    [string]$Text
    [string]$ToolTip
    # A coloured dot after the text (the version of HMAD: up to date, update available, not checked)
    [bool]$HasBadge
    [string]$BadgeBrush = '#8A8886'
}

# One GPO link of the Group Policy Management details ("Linked Group Policy Objects", "Links")
class AvaloniaLinkRow {
    [int]$Order
    [string]$Name
    [string]$Location
    [string]$Enforced
    [string]$LinkEnabled
    [string]$Status
}

# One link of the Linked Group Policy Objects tab of a domain or OU, as GPMC: its link order, its
# GPO and their state; the link itself (GPOToolsGpoLink), to move it.
class AvaloniaLinkedGpoRow {
    [int]$Order
    [string]$Name
    [string]$Enforced
    [string]$LinkEnabled
    [string]$Status
    [string]$WmiFilter
    [object]$Link
}

# One GPO of the Group Policy Inheritance tab of a domain or OU, as GPMC: its precedence, where it
# is linked, whether its link is enforced.
class AvaloniaInheritanceRow {
    [int]$Precedence
    [string]$Name
    [string]$Location
    [string]$Enforced
    [string]$Status
    [string]$WmiFilter
}

# One node of the timeline of a GPO (History tab): a backup, or the GPO as it is now
class AvaloniaHistoryNode {
    [string]$Title
    [string]$Subtitle
    # What changed from the previous node: "+2 ~1 -0", or "first backup"
    [string]$Summary
    [string]$NodeFill
    [string]$NodeStroke
    [string]$LineBrush
    # The backup (PSGPOTools.Backup); $null for the current state
    [object]$Backup
    [bool]$IsCurrent
    # The changes from the previous node (Compare-PSGPOSettingReport), and the date of that node
    [object[]]$Changes
    [string]$Previous
    # Notes of the backup: its labels on the node, its comment as its tool tip ($null: none)
    [string]$LabelsText
    [bool]$HasLabels
    [string]$LabelBrush
    [object]$Comment
    # The approved version of the GPO (Backup.ApprovedLabel of the configuration)
    [bool]$IsApproved
}

# One change of a setting between two nodes of the timeline (History tab)
class AvaloniaChangeRow {
    [string]$Change
    [string]$ChangeBrush
    [string]$Location
    [string]$Name
    [string]$Before
    [string]$After
    [bool]$HasBefore
    [bool]$HasAfter
}

# One item of a preference type in the editor (preferences panel)
class AvaloniaPreferenceRow {
    [string]$Name
    [string]$Summary
    # Disabled, targeting filters, stored password...
    [string]$Flags
    # The item (Get-PSGPOPreferenceItem)
    [object]$Item
}

# One setting of the configuration window (Get-PSGPOConfigurationSetting)
class AvaloniaConfigurationRow {
    [string]$Key
    [string]$Value
    [string]$Default
    # 'Set for the domain' or 'Default'
    [string]$Source
    [string]$SourceBrush
    [object]$Setting
    # The key, the value and the description (English and the language of the interface), in
    # lower case: what the search box of the window finds the setting by.
    [string]$SearchText
}

# One account of the permissions of a GPO (Delegation tab, Get-PSGPOPermissionFromDescriptor)
class AvaloniaPermissionRow {
    [string]$Name
    [string]$Sid
    # GpoRead, GpoApply, GpoEdit, GpoEditDeleteModifySecurity or GpoCustom
    [string]$Permission
    # As GPMC shows it, in the language of the interface
    [string]$PermissionText
    # Reads and applies the GPO (security filtering), whatever its level
    [bool]$Applies
    [bool]$Inherited
    [string]$InheritedText
}

# One PSO of the list of Show-PSOManagerAvalonia (Password Settings view)
class AvaloniaPasswordPolicyRow {
    [string]$Precedence
    [string]$Name
    [string]$Description
    # Settings in short: length, history, maximum age, lockout
    [string]$Summary
    # Number of users and groups it directly applies to
    [string]$AppliesTo
    [bool]$IsProtected
    # The PSO (GPOToolsPasswordPolicy)
    [object]$Policy
}

# One user or group: a subject of a PSO, a result of a search (Show-PSOManagerAvalonia)
class AvaloniaPasswordAccountRow {
    [string]$Name
    # User, or the scope and kind of a group, in the language of the interface
    [string]$Kind
    [string]$IconData
    [string]$DistinguishedName
    # The account (GPOToolsPasswordAccount); $null for a subject the domain does not have anymore
    [object]$Account
}

# One PSO that concerns an account, in the order of priority (Resultant Password Settings view)
class AvaloniaPasswordCandidateRow {
    [string]$Order
    [string]$Name
    [string]$Precedence
    # Directly, through which groups
    [string]$Through
    [string]$Status
    [string]$StatusBrush
    [string]$Reason
    [bool]$IsApplied
}

# One rule set of the Policy Analyzer view: a .PolicyRules file of its folder, GPOs of the domain,
# GPMC backups
class AvaloniaPolicyRuleSetItem {
    [bool]$IsChecked
    [string]$Name
    # Where it comes from and how many settings, in the language of the interface
    [string]$Detail
    [string]$Path
    # File, Domain or Gpmc
    [string]$Kind
    # The set (GPOToolsPolicyRuleSet)
    [object]$RuleSet
}

# One setting of the comparison of the Policy Analyzer view: a value and a background per set
class AvaloniaPolicyRuleRow {
    [string]$Scope
    [string]$Path
    [string]$Name
    [string]$Option
    [string[]]$Values
    [string[]]$Brushes
    # The row of Compare-PSGPOPolicyRuleSet (PSGPOTools.PolicyRuleComparison)
    [object]$Source
    # What the search reads: the texts of the row and the names of its GPOs
    [string]$SearchText
}

# One ready-made query of the WMI filter creator, its texts in the language of the interface
class AvaloniaWmiTemplateItem {
    [string]$Name
    [string]$Category
    [string]$Description
    # The query of Resources/WmiFilters.json
    [object]$Template
}

# One query of the WMI filter of the WMI filter creator, and what its check says
class AvaloniaWmiQueryRow {
    [string]$Namespace
    [string]$Query
    [string]$Status
    [string]$StatusBrush = '#107C10'
}

# The result of one query of the test of the WMI filter creator
class AvaloniaWmiTestRow {
    [string]$ResultText
    [string]$ResultBrush
    [string]$Query
    [string]$Error
}

# One change of the audit log window, its texts in the language of the interface
class AvaloniaAuditRow {
    # Local time, yyyy-MM-dd HH:mm:ss: sorted as text
    [string]$Time
    [string]$Account
    [string]$Action
    # The GPO or the object when there is one, else the target (a container, the configuration...)
    [string]$Object
    # What it is: GPO, User, Group, Computer...
    [string]$ObjectClass
    [string]$Computer
    [string]$Domain
    # Tier0, Tier1, Tier2, Unassigned in the central log; empty in the folder of an account
    [string]$Tier
    # What the check of the entry found (Verified, Altered...), as the window shows it
    [string]$Check
    # What wrote it: HMAD, or OADUC
    [string]$Module
    # The entry of Get-PSGPOAuditLog (PSGPOTools.AuditEntry)
    [object]$Entry
    # What the search reads, in lower case
    [string]$SearchText
    # The values of the columns the add-ons give (their hook AuditColumn), in their order
    [string]$AddOn1
    [string]$AddOn2
    [string]$AddOn3
}

# The value of a setting in one set, in the details of the Policy Analyzer view
class AvaloniaPolicyRuleValueItem {
    [string]$Set
    # The value each GPO of the set gives it, one per line
    [string]$Text
}

# One domain controller of the Status tab of the domain (Get-PSGPOHealthData): how it compares to
# the baseline, and the colour of its state
class AvaloniaControllerStatusRow {
    [string]$Name
    [string]$StateText
    [string]$Brush
}

# One problem of the GPOs of the domain (Test-PSGPOHealth), in the Status tab of the domain
class AvaloniaHealthRow {
    [string]$SeverityText
    [string]$Brush
    # What was checked, and on what: 'Version: Workstations'
    [string]$Title
    [string]$DomainController
    [string]$Detail
}

# One suggestion of an AutoCompleteBox (Register-PSGPOAccountSuggestion, the registry keys of a
# preference): what it writes in the box (Value), what the list shows (Display), and for an account
# its name and SID.
class AvaloniaSuggestionRow {
    [string]$Value
    [string]$Display
    [string]$Name
    [string]$Sid

    [string] ToString() { return $this.Display }
}

# A role or a task a container gives to an account, in the console of the delegation: where, to
# whom, what, whether all its entries are there
class AvaloniaAccessRow {
    [string]$Container
    [string]$Account
    [string]$Granted
    [string]$Kind
    [string]$State
    # 0.45 when the account does not manage the container
    [double]$Opacity = 1
    # The entry of the report (Read-PSGPODelegationReport)
    [object]$Entry
}

# One attribute of the page Attributes of the properties of an object, as the Attribute Editor of
# dsa.msc shows it: its name as the schema writes it, its values in words, <not set> without one
class AvaloniaAttributeRow {
    [string]$Name
    [string]$Value
    [bool]$IsSet
}

# A line of the window of a forced replication (New-PSGPOReplicationWindow): a naming context taken
# by a domain controller from another one, and what came of it.
class AvaloniaReplicationRow {
    [string]$Destination
    [string]$Source
    [string]$Partition
    [string]$Status
    [string]$StatusBrush = '#808080'
}

# A row of the list of the console of the DHCP (Show-DhcpManagerAvalonia): a server, a scope, a folder
# of a scope, its range and exclusions, a lease, a reservation, an option; its three columns after
# the name those of the node listed (Get-PSGPODhcpColumn)
class AvaloniaDhcpRow {
    [string]$IconData
    [string]$IconBrush
    [string]$Name
    [string]$Column1
    [string]$Column2
    [string]$Column3
    [string]$Column4
    # Server, Scope, Folder, Range, Exclusion, Lease, Reservation, Option, Policy, Definition, Class
    [string]$Kind
    # The GPOToolsDhcpServer, GPOToolsDhcpScope, the kind of the folder, the GPOToolsDhcpRange, the
    # GPOToolsDhcpLease, GPOToolsDhcpReservation, GPOToolsDhcpOption, GPOToolsDhcpPolicy,
    # GPOToolsDhcpOptionDefinition or GPOToolsDhcpClass
    [object]$Item
    # Greyed: an inactive scope, an expired lease, a policy disabled
    [double]$Opacity = 1.0
}

# A row of the Directory Editor: an entry of a naming context, a child of the node selected.
class AvaloniaDirectoryEntryRow {
    [string]$IconData
    [string]$IconBrush
    # Its RDN (CN=Users), as ADSI Edit names it
    [string]$Name
    # Its class: the last value of its objectClass
    [string]$Class
    [string]$DistinguishedName
    # The GPOToolsDirectoryEntry it shows
    [object]$Entry
    # Default, Configuration, Schema, Application: the naming context it is in
    [string]$Context
    [double]$Opacity = 1.0
}

# A row of the list of the console of the DNS (Show-DnsManagerAvalonia): a zone, a folder of a zone,
# or a record
class AvaloniaDnsRow {
    [string]$IconData
    [string]$IconBrush
    [string]$Name
    [string]$Type
    [string]$Data
    # When the record was refreshed, or static
    [string]$TimeStamp
    # Zone, Folder, Record
    [string]$Kind
    # The GPOToolsDnsZone, the relative name of the folder, or the GPOToolsDnsRecord
    [object]$Item
}

# One row of the list of the console of the users and computers: a container of the container, or
# one of its objects, its texts in the language of the interface
class AvaloniaObjectRow {
    [string]$IconData
    [string]$IconBrush
    [string]$Name
    # User, Security Group - Global, Computer, Organizational unit... as Active Directory Users and
    # Computers names them
    [string]$Type
    [string]$Description
    # Where an object found is: its domain and containers (corp.contoso.com/Sites/Paris/Users)
    [string]$Folder
    # An organizational unit, a container: a double-click opens it
    [bool]$IsContainer
    # The GPOToolsContainer, or the GPOToolsObject
    [object]$Item
    # Greyed when the account does not manage it
    [double]$Opacity = 1.0
    # A shield on the icon of a container that delegates, and to whom in its tooltip
    [bool]$HasDelegation
    [string]$DelegationBrush
    [string]$ToolTip
}

# A role of the domain in the console of the delegation (Start-PSGPODelegationConsole): its name,
# what it gives, its description
class AvaloniaRoleRow {
    [string]$Name
    [string]$Summary
    [string]$Description
    # The GPOToolsDelegationRole
    [object]$Role
}

# One entry of the permissions of an object on its Security page (the properties, in the advanced
# view), its texts in the language of the interface
class AvaloniaSecurityRow {
    # Allow, Deny
    [string]$Type
    [string]$Principal
    [string]$Access
    # The container it is inherited from; None for an entry set on the object
    [string]$InheritedFrom
    [string]$AppliesTo
    # The GPOToolsPermission
    [object]$Permission
}

# A row of the list of the console of the sites (Show-SitesAndServicesAvalonia): a folder, a site, a
# transport, a site link or bridge, a subnet, the NTDS Site Settings of a site, a server, its NTDS
# Settings, a connection; its four columns after the name those of the node listed
# (Get-PSGPOSiteColumn)
class AvaloniaSiteRow {
    [string]$IconData
    [string]$IconBrush
    [string]$Name
    [string]$Column1
    [string]$Column2
    [string]$Column3
    [string]$Column4
    # Folder, Site, Transport, SiteLink, SiteLinkBridge, Subnet, SiteSettings, Server, NtdsSettings,
    # Connection
    [string]$Kind
    # The PSGPOReplication* object it shows; the kind of the node a folder opens
    [object]$Item
    # Greyed: a subnet in no site, a connection disabled
    [double]$Opacity = 1.0
}
