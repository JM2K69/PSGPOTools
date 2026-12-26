<#
    The objects the commands of the ActiveDirectory module of HGPM return and take: the properties
    of each class as Microsoft names and types them, the searches that read them, the object an
    -Identity names.

    A property is a friendly name (Office, Enabled, LastLogonDate) over an attribute of the
    directory, or an attribute by its LDAP name, converted by what the schema says of it. An object
    returned is a PSCustomObject with the type names of Microsoft's classes, for the scripts and the
    formats that look at them: not an instance of these classes.
#>

# The friendly properties: their kind and their attribute; for a flag its bit, and "not" when the
# property says the contrary of the bit.
$script:PSGPOActiveDirectoryPropertyTable = @{
    AccountExpirationDate = 'FileTime accountExpires'
    AccountLockoutTime = 'FileTime lockoutTime'
    AccountNotDelegated = 'Flag userAccountControl 0x100000'
    AllowReversiblePasswordEncryption = 'Flag userAccountControl 0x80'
    AuthenticationPolicy = 'Dn msDS-AssignedAuthNPolicy'
    AuthenticationPolicySilo = 'Dn msDS-AssignedAuthNPolicySilo'
    BadLogonCount = 'Number badPwdCount'
    CannotChangePassword = 'None nTSecurityDescriptor'
    CanonicalName = 'None canonicalName'
    Certificates = 'Certificate userCertificate'
    City = 'Text l'
    CN = 'Text cn'
    Company = 'Text company'
    CompoundIdentitySupported = 'None msDS-SupportedEncryptionTypes'
    Country = 'Text c'
    Created = 'Time whenCreated'
    Deleted = 'Boolean isDeleted'
    Department = 'Text department'
    Description = 'Text description'
    DisplayName = 'Text displayName'
    DistinguishedName = 'Dn distinguishedName'
    Division = 'Text division'
    DNSHostName = 'Text dNSHostName'
    DoesNotRequirePreAuth = 'Flag userAccountControl 0x400000'
    EmailAddress = 'Text mail'
    EmployeeID = 'Text employeeID'
    EmployeeNumber = 'Text employeeNumber'
    Enabled = 'Flag userAccountControl 0x2 not'
    Fax = 'Text facsimileTelephoneNumber'
    GivenName = 'Text givenName'
    GroupCategory = 'Category groupType'
    GroupScope = 'Scope groupType'
    HomeDirectory = 'Text homeDirectory'
    HomedirRequired = 'Flag userAccountControl 0x8'
    HomeDrive = 'Text homeDrive'
    HomePage = 'Text wWWHomePage'
    HomePhone = 'Text homePhone'
    Initials = 'Text initials'
    IPv4Address = 'None dNSHostName'
    IPv6Address = 'None dNSHostName'
    KerberosEncryptionType = 'None msDS-SupportedEncryptionTypes'
    LastBadPasswordAttempt = 'FileTime badPasswordTime'
    LastKnownParent = 'Dn lastKnownParent'
    LastLogonDate = 'FileTime lastLogonTimestamp'
    LinkedGroupPolicyObjects = 'None gPLink'
    Location = 'Text location'
    LockedOut = 'Computed lockoutTime'
    LogonWorkstations = 'Text userWorkstations'
    ManagedBy = 'Dn managedBy'
    Manager = 'Dn manager'
    MemberOf = 'DnList memberOf'
    Members = 'DnList member'
    MNSLogonAccount = 'Flag userAccountControl 0x20000'
    MobilePhone = 'Text mobile'
    Modified = 'Time whenChanged'
    Name = 'Text name'
    ObjectCategory = 'Dn objectCategory'
    ObjectClass = 'Class objectClass'
    ObjectGUID = 'Guid objectGUID'
    Office = 'Text physicalDeliveryOfficeName'
    OfficePhone = 'Text telephoneNumber'
    OperatingSystem = 'Text operatingSystem'
    OperatingSystemHotfix = 'Text operatingSystemHotfix'
    OperatingSystemServicePack = 'Text operatingSystemServicePack'
    OperatingSystemVersion = 'Text operatingSystemVersion'
    Organization = 'Text o'
    OtherName = 'Text middleName'
    PasswordExpired = 'None pwdLastSet'
    PasswordLastSet = 'FileTime pwdLastSet'
    PasswordNeverExpires = 'Flag userAccountControl 0x10000'
    PasswordNotRequired = 'Flag userAccountControl 0x20'
    POBox = 'Text postOfficeBox'
    PostalCode = 'Text postalCode'
    PrimaryGroup = 'None primaryGroupID'
    PrincipalsAllowedToDelegateToAccount = 'None msDS-AllowedToActOnBehalfOfOtherIdentity'
    ProfilePath = 'Text profilePath'
    ProtectedFromAccidentalDeletion = 'None nTSecurityDescriptor'
    SamAccountName = 'Text sAMAccountName'
    ScriptPath = 'Text scriptPath'
    ServiceAccount = 'DnList msDS-HostServiceAccount'
    ServicePrincipalNames = 'TextList servicePrincipalName'
    SID = 'Sid objectSid'
    SIDHistory = 'SidList sIDHistory'
    SmartcardLogonRequired = 'Flag userAccountControl 0x40000'
    State = 'Text st'
    StreetAddress = 'Text streetAddress'
    Surname = 'Text sn'
    Title = 'Text title'
    TrustedForDelegation = 'Flag userAccountControl 0x80000'
    TrustedToAuthForDelegation = 'Flag userAccountControl 0x1000000'
    UseDESKeyOnly = 'Flag userAccountControl 0x200000'
    UserPrincipalName = 'Text userPrincipalName'
}

# The properties of each class: those always returned, those -Properties * adds, and its type names.
# Table: the properties that are its own. For one that is not below the domain or has no account name,
# Base: where it is ({0} the domain, {1} the configuration of the forest), NameAttribute and
# GuidAttribute: what an -Identity may be. Reference: what a filter may name by its name.
$script:PSGPOActiveDirectoryObjectProperty = @('CanonicalName', 'CN', 'Created', 'Deleted', 'Description', 'DisplayName', 'LastKnownParent', 'Modified', 'ObjectCategory', 'ProtectedFromAccidentalDeletion')
$script:PSGPOActiveDirectoryAccountProperty = $script:PSGPOActiveDirectoryObjectProperty + @(
    'AccountExpirationDate', 'AccountLockoutTime', 'AccountNotDelegated', 'AllowReversiblePasswordEncryption', 'AuthenticationPolicy', 'AuthenticationPolicySilo', 'BadLogonCount',
    'CannotChangePassword', 'Certificates', 'CompoundIdentitySupported', 'DoesNotRequirePreAuth', 'HomedirRequired', 'HomePage', 'KerberosEncryptionType', 'LastBadPasswordAttempt',
    'LastLogonDate', 'LockedOut', 'MemberOf', 'MNSLogonAccount', 'PasswordExpired', 'PasswordLastSet', 'PasswordNeverExpires', 'PasswordNotRequired', 'PrimaryGroup',
    'PrincipalsAllowedToDelegateToAccount', 'ServicePrincipalNames', 'SIDHistory', 'TrustedForDelegation', 'TrustedToAuthForDelegation', 'UseDESKeyOnly'
)
$script:PSGPOActiveDirectoryClass = @{
    User = @{
        Filter = '(&(objectClass=user)(!(objectClass=computer)))'
        Default = @('DistinguishedName', 'Enabled', 'GivenName', 'Name', 'ObjectClass', 'ObjectGUID', 'SamAccountName', 'SID', 'Surname', 'UserPrincipalName')
        Extended = $script:PSGPOActiveDirectoryAccountProperty + @(
            'City', 'Company', 'Country', 'Department', 'Division', 'EmailAddress', 'EmployeeID', 'EmployeeNumber', 'Fax', 'HomeDirectory', 'HomeDrive', 'HomePhone', 'Initials',
            'LogonWorkstations', 'Manager', 'MobilePhone', 'Office', 'OfficePhone', 'Organization', 'OtherName', 'POBox', 'PostalCode', 'ProfilePath', 'ScriptPath', 'SmartcardLogonRequired',
            'State', 'StreetAddress', 'Title'
        )
        TypeName = @('ADUser', 'ADAccount', 'ADPrincipal', 'ADObject', 'ADEntity')
    }
    Computer = @{
        Filter = '(objectClass=computer)'
        Default = @('DistinguishedName', 'DNSHostName', 'Enabled', 'Name', 'ObjectClass', 'ObjectGUID', 'SamAccountName', 'SID', 'UserPrincipalName')
        Extended = $script:PSGPOActiveDirectoryAccountProperty + @('IPv4Address', 'IPv6Address', 'Location', 'ManagedBy', 'OperatingSystem', 'OperatingSystemHotfix', 'OperatingSystemServicePack', 'OperatingSystemVersion', 'ServiceAccount')
        TypeName = @('ADComputer', 'ADAccount', 'ADPrincipal', 'ADObject', 'ADEntity')
    }
    Group = @{
        Filter = '(objectClass=group)'
        Default = @('DistinguishedName', 'GroupCategory', 'GroupScope', 'Name', 'ObjectClass', 'ObjectGUID', 'SamAccountName', 'SID')
        Extended = $script:PSGPOActiveDirectoryObjectProperty + @('HomePage', 'ManagedBy', 'MemberOf', 'Members', 'SIDHistory')
        TypeName = @('ADGroup', 'ADPrincipal', 'ADObject', 'ADEntity')
    }
    OrganizationalUnit = @{
        Filter = '(objectClass=organizationalUnit)'
        Default = @('City', 'Country', 'DistinguishedName', 'LinkedGroupPolicyObjects', 'ManagedBy', 'Name', 'ObjectClass', 'ObjectGUID', 'PostalCode', 'State', 'StreetAddress')
        Extended = $script:PSGPOActiveDirectoryObjectProperty
        TypeName = @('ADOrganizationalUnit', 'ADObject', 'ADEntity')
        # An organizational unit has its address in street, a user in streetAddress.
        Table = @{ StreetAddress = 'Text street' }
    }
    Object = @{
        Filter = '(objectClass=*)'
        Default = @('DistinguishedName', 'Name', 'ObjectClass', 'ObjectGUID')
        Extended = $script:PSGPOActiveDirectoryObjectProperty
        TypeName = @('ADObject', 'ADEntity')
    }
    # What Search-ADAccount returns, and what an -Identity of an account names
    Account = @{
        Filter = '(|(objectClass=user)(objectClass=computer))'
        Default = @('AccountExpirationDate', 'DistinguishedName', 'Enabled', 'LastLogonDate', 'LockedOut', 'Name', 'ObjectClass', 'ObjectGUID', 'PasswordExpired', 'PasswordNeverExpires', 'SamAccountName', 'SID', 'UserPrincipalName')
        Extended = $script:PSGPOActiveDirectoryAccountProperty
        TypeName = @('ADAccount', 'ADPrincipal', 'ADObject', 'ADEntity')
    }
    # The members of a group
    Principal = @{
        Filter = '(objectSid=*)'
        Default = @('DistinguishedName', 'Name', 'ObjectClass', 'ObjectGUID', 'SamAccountName', 'SID')
        Extended = $script:PSGPOActiveDirectoryObjectProperty + @('SIDHistory')
        TypeName = @('ADPrincipal', 'ADObject', 'ADEntity')
    }
    # A fine-grained password policy (PSO)
    FineGrainedPasswordPolicy = @{
        Filter = '(objectClass=msDS-PasswordSettings)'
        Base = 'CN=Password Settings Container,CN=System,{0}'
        NameAttribute = @('name')
        Default = @(
            'AppliesTo', 'ComplexityEnabled', 'DistinguishedName', 'LockoutDuration', 'LockoutObservationWindow', 'LockoutThreshold', 'MaxPasswordAge', 'MinPasswordAge', 'MinPasswordLength', 'Name',
            'ObjectClass', 'ObjectGUID', 'PasswordHistoryCount', 'Precedence', 'ReversibleEncryptionEnabled'
        )
        Extended = $script:PSGPOActiveDirectoryObjectProperty
        TypeName = @('ADFineGrainedPasswordPolicy', 'ADObject', 'ADEntity')
        Table = @{
            AppliesTo = 'DnList msDS-PSOAppliesTo'; ComplexityEnabled = 'Boolean msDS-PasswordComplexityEnabled'; LockoutDuration = 'Interval msDS-LockoutDuration'
            LockoutObservationWindow = 'Interval msDS-LockoutObservationWindow'; LockoutThreshold = 'Number msDS-LockoutThreshold'; MaxPasswordAge = 'Interval msDS-MaximumPasswordAge'
            MinPasswordAge = 'Interval msDS-MinimumPasswordAge'; MinPasswordLength = 'Number msDS-MinimumPasswordLength'; PasswordHistoryCount = 'Number msDS-PasswordHistoryLength'
            Precedence = 'Number msDS-PasswordSettingsPrecedence'; ReversibleEncryptionEnabled = 'Boolean msDS-PasswordReversibleEncryptionEnabled'
        }
    }
    # The password policy of the domain: attributes of its head
    DefaultDomainPasswordPolicy = @{
        Filter = '(objectClass=domainDNS)'
        Default = @(
            'ComplexityEnabled', 'DistinguishedName', 'LockoutDuration', 'LockoutObservationWindow', 'LockoutThreshold', 'MaxPasswordAge', 'MinPasswordAge', 'MinPasswordLength', 'ObjectClass',
            'ObjectGUID', 'PasswordHistoryCount', 'ReversibleEncryptionEnabled'
        )
        Extended = @()
        TypeName = @('ADDefaultDomainPasswordPolicy', 'ADEntity')
        Table = @{
            ComplexityEnabled = 'Flag pwdProperties 0x1'; LockoutDuration = 'Interval lockoutDuration'; LockoutObservationWindow = 'Interval lockOutObservationWindow'; LockoutThreshold = 'Number lockoutThreshold'
            MaxPasswordAge = 'Interval maxPwdAge'; MinPasswordAge = 'Interval minPwdAge'; MinPasswordLength = 'Number minPwdLength'; PasswordHistoryCount = 'Number pwdHistoryLength'
            ReversibleEncryptionEnabled = 'Flag pwdProperties 0x10'
        }
    }
    # The replication of the forest, below CN=Sites. A site has its options, its schedule and its
    # generator in its NTDS Site Settings (Setting, SettingFlag).
    ReplicationSite = @{
        Filter = '(objectClass=site)'
        Base = 'CN=Sites,{1}'
        NameAttribute = @('name')
        Default = @(
            'Description', 'DistinguishedName', 'InterSiteTopologyGenerator', 'ManagedBy', 'Name', 'ObjectClass', 'ObjectGUID', 'ReplicationSchedule', 'UniversalGroupCachingEnabled',
            'UniversalGroupCachingRefreshSite'
        )
        Extended = $script:PSGPOActiveDirectoryObjectProperty + @(
            'AutomaticInterSiteTopologyGenerationEnabled', 'AutomaticTopologyGenerationEnabled', 'RedundantServerTopologyEnabled', 'ScheduleHashingEnabled', 'TopologyCleanupEnabled',
            'TopologyDetectStaleEnabled', 'TopologyMinimumHopsEnabled', 'WindowsServer2000BridgeheadSelectionMethodEnabled', 'WindowsServer2000KCCISTGSelectionBehaviorEnabled',
            'WindowsServer2003KCCBehaviorEnabled', 'WindowsServer2003KCCIgnoreScheduleEnabled', 'WindowsServer2003KCCSiteLinkBridgingEnabled'
        )
        TypeName = @('ADReplicationSite', 'ADObject', 'ADEntity')
        Table = @{
            AutomaticInterSiteTopologyGenerationEnabled = 'SettingFlag options 0x10 not'; AutomaticTopologyGenerationEnabled = 'SettingFlag options 0x1 not'
            InterSiteTopologyGenerator = 'Setting interSiteTopologyGenerator'; RedundantServerTopologyEnabled = 'SettingFlag options 0x400'; ReplicationSchedule = 'Schedule schedule'
            ScheduleHashingEnabled = 'SettingFlag options 0x200'; TopologyCleanupEnabled = 'SettingFlag options 0x2 not'; TopologyDetectStaleEnabled = 'SettingFlag options 0x8 not'
            TopologyMinimumHopsEnabled = 'SettingFlag options 0x4 not'; UniversalGroupCachingEnabled = 'SettingFlag options 0x20'; UniversalGroupCachingRefreshSite = 'Setting msDS-Preferred-GC-Site'
            WindowsServer2000BridgeheadSelectionMethodEnabled = 'SettingFlag options 0x100'; WindowsServer2000KCCISTGSelectionBehaviorEnabled = 'SettingFlag options 0x80'
            WindowsServer2003KCCBehaviorEnabled = 'SettingFlag options 0x40'; WindowsServer2003KCCIgnoreScheduleEnabled = 'SettingFlag options 0x800'; WindowsServer2003KCCSiteLinkBridgingEnabled = 'SettingFlag options 0x1000'
        }
        Reference = @{ InterSiteTopologyGenerator = 'Server'; UniversalGroupCachingRefreshSite = 'ReplicationSite' }
    }
    ReplicationSubnet = @{
        Filter = '(objectClass=subnet)'
        Base = 'CN=Subnets,CN=Sites,{1}'
        NameAttribute = @('name')
        Default = @('DistinguishedName', 'Location', 'Name', 'ObjectClass', 'ObjectGUID', 'Site')
        Extended = $script:PSGPOActiveDirectoryObjectProperty
        TypeName = @('ADReplicationSubnet', 'ADObject', 'ADEntity')
        Table = @{ Site = 'Dn siteObject' }
        Reference = @{ Site = 'ReplicationSite' }
    }
    ReplicationSiteLink = @{
        Filter = '(objectClass=siteLink)'
        Base = 'CN=Inter-Site Transports,CN=Sites,{1}'
        NameAttribute = @('name')
        Default = @('Cost', 'DistinguishedName', 'Name', 'ObjectClass', 'ObjectGUID', 'ReplicationFrequencyInMinutes', 'SitesIncluded')
        Extended = $script:PSGPOActiveDirectoryObjectProperty + @('InterSiteTransportProtocol', 'ReplicationSchedule')
        TypeName = @('ADReplicationSiteLink', 'ADObject', 'ADEntity')
        Table = @{ Cost = 'Number cost'; InterSiteTransportProtocol = 'Place -'; ReplicationFrequencyInMinutes = 'Number replInterval'; ReplicationSchedule = 'Schedule schedule'; SitesIncluded = 'DnList siteList' }
        Reference = @{ SitesIncluded = 'ReplicationSite' }
    }
    ReplicationSiteLinkBridge = @{
        Filter = '(objectClass=siteLinkBridge)'
        Base = 'CN=Inter-Site Transports,CN=Sites,{1}'
        NameAttribute = @('name')
        Default = @('DistinguishedName', 'Name', 'ObjectClass', 'ObjectGUID', 'SiteLinksIncluded')
        Extended = $script:PSGPOActiveDirectoryObjectProperty + @('InterSiteTransportProtocol')
        TypeName = @('ADReplicationSiteLinkBridge', 'ADObject', 'ADEntity')
        Table = @{ InterSiteTransportProtocol = 'Place -'; SiteLinksIncluded = 'DnList siteLinkList' }
        Reference = @{ SiteLinksIncluded = 'ReplicationSiteLink' }
    }
    ReplicationConnection = @{
        Filter = '(objectClass=nTDSConnection)'
        Base = 'CN=Sites,{1}'
        NameAttribute = @('name')
        Default = @('AutoGenerated', 'DistinguishedName', 'Name', 'ObjectClass', 'ObjectGUID', 'ReplicateFromDirectoryServer', 'ReplicateToDirectoryServer')
        Extended = $script:PSGPOActiveDirectoryObjectProperty + @('InterSiteTransportProtocol', 'PartiallyReplicatedNamingContexts', 'ReplicatedNamingContexts', 'ReplicationSchedule')
        TypeName = @('ADReplicationConnection', 'ADObject', 'ADEntity')
        Table = @{
            AutoGenerated = 'Flag options 0x1'; InterSiteTransportProtocol = 'Place transportType'; PartiallyReplicatedNamingContexts = 'None mS-DS-ReplicatesNCReason'
            ReplicatedNamingContexts = 'None mS-DS-ReplicatesNCReason'; ReplicateFromDirectoryServer = 'Dn fromServer'; ReplicateToDirectoryServer = 'Place -'; ReplicationSchedule = 'Schedule schedule'
        }
        Reference = @{ ReplicateFromDirectoryServer = 'Server' }
    }
    OptionalFeature = @{
        Filter = '(objectClass=msDS-OptionalFeature)'
        Base = 'CN=Optional Features,CN=Directory Service,CN=Windows NT,CN=Services,{1}'
        NameAttribute = @('name')
        GuidAttribute = @('msDS-OptionalFeatureGUID')
        Default = @('DistinguishedName', 'EnabledScopes', 'FeatureGUID', 'FeatureScope', 'IsDisableable', 'Name', 'ObjectClass', 'ObjectGUID', 'RequiredDomainMode', 'RequiredForestMode')
        Extended = $script:PSGPOActiveDirectoryObjectProperty
        TypeName = @('ADOptionalFeature', 'ADObject', 'ADEntity')
        Table = @{
            EnabledScopes = 'DnList msDS-EnabledFeatureBL'; FeatureGUID = 'Guid msDS-OptionalFeatureGUID'; FeatureScope = 'None msDS-OptionalFeatureFlags'; IsDisableable = 'Flag msDS-OptionalFeatureFlags 0x4'
            RequiredDomainMode = 'None msDS-RequiredDomainBehaviorVersion'; RequiredForestMode = 'None msDS-RequiredForestBehaviorVersion'
        }
    }
    ServiceAccount = @{
        Filter = '(|(objectClass=msDS-ManagedServiceAccount)(objectClass=msDS-GroupManagedServiceAccount)(objectClass=msDS-DelegatedManagedServiceAccount))'
        Default = @('DistinguishedName', 'Enabled', 'HostComputers', 'Name', 'ObjectClass', 'ObjectGUID', 'SamAccountName', 'SID', 'UserPrincipalName')
        Extended = $script:PSGPOActiveDirectoryAccountProperty + @('DNSHostName', 'ManagedPasswordIntervalInDays', 'PrincipalsAllowedToRetrieveManagedPassword')
        TypeName = @('ADServiceAccount', 'ADAccount', 'ADPrincipal', 'ADObject', 'ADEntity')
        Table = @{ HostComputers = 'DnList msDS-HostServiceAccountBL'; ManagedPasswordIntervalInDays = 'Number msDS-ManagedPasswordInterval'; PrincipalsAllowedToRetrieveManagedPassword = 'None msDS-GroupMSAMembership' }
    }
    Trust = @{
        Filter = '(objectClass=trustedDomain)'
        Base = 'CN=System,{0}'
        NameAttribute = @('name', 'trustPartner', 'flatName')
        Default = @(
            'Direction', 'DisallowTransivity', 'DistinguishedName', 'ForestTransitive', 'IntraForest', 'IsTreeParent', 'IsTreeRoot', 'Name', 'ObjectClass', 'ObjectGUID', 'SelectiveAuthentication',
            'SIDFilteringForestAware', 'SIDFilteringQuarantined', 'Source', 'Target', 'TGTDelegation', 'TrustAttributes', 'TrustedPolicy', 'TrustingPolicy', 'TrustType', 'UplevelOnly', 'UsesAESKeys',
            'UsesRC4Encryption'
        )
        Extended = $script:PSGPOActiveDirectoryObjectProperty
        TypeName = @('ADTrust', 'ADObject', 'ADEntity')
        Table = @{
            Direction = 'Enum trustDirection'; DisallowTransivity = 'Flag trustAttributes 0x1'; ForestTransitive = 'Flag trustAttributes 0x8'; IntraForest = 'Flag trustAttributes 0x20'
            IsTreeParent = 'Flag trustAttributes 0x400000'; IsTreeRoot = 'Flag trustAttributes 0x800000'; SelectiveAuthentication = 'Flag trustAttributes 0x10'; SIDFilteringForestAware = 'Flag trustAttributes 0x40'
            SIDFilteringQuarantined = 'Flag trustAttributes 0x4'; Source = 'None trustPartner'; Target = 'Text trustPartner'; TGTDelegation = 'None trustAttributes'; TrustAttributes = 'Number trustAttributes'
            TrustedPolicy = 'Dn msDS-TDOIngressBL'; TrustingPolicy = 'Dn msDS-TDOEgressBL'; TrustType = 'Enum trustType'; UplevelOnly = 'Flag trustAttributes 0x2'; UsesAESKeys = 'Flag trustAttributes 0x100'
            UsesRC4Encryption = 'Flag trustAttributes 0x80'
        }
    }
}
# The names of the numbers of an attribute (Enum), as Microsoft's module writes them
$script:PSGPOActiveDirectoryEnum = @{
    trustDirection = [ordered]@{ '0' = 'Disabled'; '1' = 'Inbound'; '2' = 'Outbound'; '3' = 'BiDirectional' }
    trustType = [ordered]@{ '1' = 'Downlevel'; '2' = 'Uplevel'; '3' = 'MIT'; '4' = 'DCE'; '5' = 'AAD' }
}
# The bits of msDS-User-Account-Control-Computed, which the domain controller computes: they are
# never set in userAccountControl.
$script:PSGPOComputedFlag = @{ LockedOut = 0x10; PasswordExpired = 0x800000 }
$script:PSGPOKerberosEncryption = [ordered]@{ DES = 0x3; RC4 = 0x4; AES128 = 0x8; AES256 = 0x10 }

# The definition of a friendly property for a class of object: Name, Kind, Attribute, Bit, Invert;
# nothing for another name. Email is taken for EmailAddress, as Microsoft's own examples do.
function Get-PSGPOActiveDirectoryProperty {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$Name, [string]$Type = 'Object')

    if ($Name -eq 'Email') { $Name = 'EmailAddress' }
    $special = $script:PSGPOActiveDirectoryClass[$Type].Table
    $text = if ($special -and $special.ContainsKey($Name)) { $special[$Name] } else { $script:PSGPOActiveDirectoryPropertyTable[$Name] }
    if (-not $text) { return $null }
    $class = $script:PSGPOActiveDirectoryClass[$Type]
    $parts = $text -split ' '
    @{
        # As Microsoft writes the name, whatever the script wrote.
        Name = @(@($class.Default) + @($class.Extended) + @($script:PSGPOActiveDirectoryPropertyTable.Keys) | Where-Object { $_ -eq $Name })[0]
        Kind = $parts[0]; Attribute = $parts[1]; Bit = $(if ($parts.Count -gt 2) { [long]$parts[2] } else { 0 }); Invert = $parts.Count -gt 3
        Reference = $(if ($class.Reference -and $class.Reference.ContainsKey($Name)) { $class.Reference[$Name] } else { 'Principal' })
    }
}

# Where the objects of a type are searched by default: the domain, or the container of its class.
function Get-PSGPOActiveDirectorySearchBase {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [string]$Type = 'Object')

    $base = $script:PSGPOActiveDirectoryClass[$Type].Base
    if (-not $base) { return $Directory.Domain.DistinguishedName }
    $base.Replace('{0}', $Directory.Domain.DistinguishedName).Replace('{1}', $(if ($base.Contains('{1}')) { $Directory.GetNamingContexts().Configuration } else { '' }))
}

# What an attribute named by its LDAP name holds, for a filter: a date, a GUID, a SID; else Text.
function Get-PSGPOActiveDirectoryAttributeKind {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Name)

    if ($Name -in $script:PSGPOFileTimeAttribute) { return 'FileTime' }
    if ($Name -in 'whenCreated', 'whenChanged', 'createTimeStamp', 'modifyTimeStamp', 'msDS-LastKnownRDNTime') { return 'Time' }
    if ($Name -in 'objectGUID') { return 'Guid' }
    if ($Name -in 'objectSid', 'sIDHistory', 'securityIdentifier') { return 'Sid' }
    if ($Name -in 'canonicalName', 'tokenGroups', 'msDS-User-Account-Control-Computed', 'msDS-UserPasswordExpiryTimeComputed', 'msDS-ResultantPSO', 'allowedAttributes', 'nTSecurityDescriptor') { return 'None' }
    'Text'
}

# What the schema says of attributes, by their LDAP name: Name (as the schema writes it),
# IsSingleValued, Syntax. Those not known yet are read in one search, and kept with the directory;
# a name the schema does not have gives nothing.
function Get-PSGPOActiveDirectorySchema {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Name)

    if ($Directory -isnot [GPOToolsLdapDirectory]) {
        foreach ($each in $Name) { Get-PSGPOAttributeSchema -Directory $Directory -Name $each }
        return
    }
    if ($null -eq $Directory.AttributeSchema) { $Directory.AttributeSchema = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase) }
    $missing = @($Name | Where-Object { $_ -and $_ -match '^[A-Za-z][\w-]*$' -and -not $Directory.AttributeSchema.ContainsKey($_) } | Select-Object -Unique)
    for ($start = 0; $start -lt $missing.Count; $start += 100) {
        $chunk = $missing[$start..([Math]::Min($start + 99, $missing.Count - 1))]
        $filter = "(&(objectClass=attributeSchema)(|$(-join ($chunk | ForEach-Object { "(lDAPDisplayName=$(ConvertTo-PSGPOLdapFilterValue -Value $_))" }))))"
        foreach ($entry in $Directory.SearchEntries($Directory.GetNamingContexts().Schema, 'OneLevel', $filter, @('lDAPDisplayName', 'isSingleValued', 'attributeSyntax', 'systemOnly'), @())) {
            $found = "$($entry.GetValue('lDAPDisplayName'))"
            $Directory.AttributeSchema[$found] = @{
                Name = $found; IsSingleValued = "$($entry.GetValue('isSingleValued'))" -eq 'TRUE'; Syntax = "$($entry.GetValue('attributeSyntax'))"; SystemOnly = "$($entry.GetValue('systemOnly'))" -eq 'TRUE'
            }
        }
    }
    foreach ($each in $Name) { if ($Directory.AttributeSchema.ContainsKey($each)) { $Directory.AttributeSchema[$each] } }
}

# A SID as the property of an object: the type of Windows where it is, else the one of HGPM.
function ConvertTo-PSGPOSecurityIdentifier {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string]$Sid)

    if ($IsWindows) { [System.Security.Principal.SecurityIdentifier]::new($Sid) } else { [PSGPOSecurityIdentifier]::new($Sid) }
}

# What a command reads and returns: Type, Property (the definitions of its properties, by name),
# All (-Properties *), Attribute (what is asked of the domain controller), Security (the security
# descriptor is needed). An unknown property is an error, as with Microsoft's module.
function New-PSGPOActiveDirectoryPlan {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A description made, nothing changed.')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Type,
        [AllowNull()] [AllowEmptyCollection()] [string[]]$Property = @()
    )

    $class = $script:PSGPOActiveDirectoryClass[$Type]
    $asked = @($Property | Where-Object { $_ })
    $all = $asked -contains '*'
    $names = [System.Collections.Generic.HashSet[string]]::new([string[]]$class.Default, [System.StringComparer]::OrdinalIgnoreCase)
    if ($all) { foreach ($each in $class.Extended) { $null = $names.Add($each) } }
    $raw = [System.Collections.Generic.List[string]]::new()
    foreach ($each in $asked) {
        if ($each -eq '*') { continue }
        if ($each -eq 'Email') { $each = 'EmailAddress' }
        if ($each -in $class.Default -or $each -in $class.Extended) { $null = $names.Add($each) } else { $raw.Add($each) }
    }
    $definitions = [System.Collections.Generic.SortedDictionary[string, object]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($each in $names) { $definition = Get-PSGPOActiveDirectoryProperty -Name $each -Type $Type; $definitions[$definition.Name] = $definition }
    if ($raw.Count) {
        $schema = @(Get-PSGPOActiveDirectorySchema -Directory $Directory -Name $raw)
        foreach ($each in $raw) {
            $known = @($schema | Where-Object { $_.Name -eq $each })[0]
            if (-not $known) { throw [System.ArgumentException]::new("One or more properties are invalid: $each.", 'Properties') }
            if ($each -in $script:PSGPOLapsSecretAttribute) { Write-Warning "$each holds a LAPS password: it is not returned here. Get-PSGPOLapsPassword reads it, and writes who read it in the audit log." }
            if (-not $definitions.ContainsKey($each)) { $definitions[$known.Name] = @{ Name = $known.Name; Kind = 'Raw'; Attribute = $known.Name; Schema = $known } }
        }
    }
    $attributes = [System.Collections.Generic.HashSet[string]]::new([string[]]@('objectClass', 'name', 'objectGUID'), [System.StringComparer]::OrdinalIgnoreCase)
    # What the domain controller gives only when it is named, and Microsoft's module returns with '*'.
    if ($all) { foreach ($each in '*', 'createTimeStamp', 'modifyTimeStamp', 'sDRightsEffective') { $null = $attributes.Add($each) } }
    foreach ($definition in $definitions.Values) {
        if ($definition.Attribute -in $script:PSGPOLapsSecretAttribute) { continue }
        # What is not an attribute of the entry: read apart (Get-PSGPOReplicationValue).
        if ($definition.Kind -in 'Setting', 'SettingFlag' -or $definition.Attribute -eq '-') { continue }
        $null = $attributes.Add($definition.Attribute)
        if ($script:PSGPOComputedFlag.ContainsKey($definition.Name)) { $null = $attributes.Add('msDS-User-Account-Control-Computed') }
        if ($definition.Name -eq 'PrimaryGroup') { $null = $attributes.Add('objectSid') }
    }
    @{
        Type = $Type; Property = $definitions; All = $all; Attribute = [string[]]@($attributes); Security = $attributes.Contains('nTSecurityDescriptor')
        TypeName = [string[]]@($class.TypeName)
        # The DNs of the primary groups found, by their SID; the NTDS Site Settings, by the DN of their site
        PrimaryGroup = @{}
        SiteSetting = $null
    }
}

# A search of the directory, read page by page (Read-PSGPOActiveDirectoryPage): the next page is only
# asked for when the command needs it.
function New-PSGPOActiveDirectorySearch {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a search, made.')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$SearchBase,
        [ValidateSet('Base', 'OneLevel', 'Subtree')] [string]$Scope = 'Subtree',
        [string]$Filter = '(objectClass=*)',
        [Parameter(Mandatory)] [string[]]$Attribute,
        [int]$PageSize = 500,
        # The first entries only; 0: all of them
        [int]$First = 0,
        # The security descriptor (owner, group, DACL) is one of the attributes
        [switch]$Security,
        # The deleted objects too
        [switch]$Deleted,
        # Nothing, instead of an error, when the search base is not in the directory
        [switch]$AllowMissing
    )

    @{
        Directory = $Directory; SearchBase = $SearchBase; Scope = $Scope; Filter = $Filter; Attribute = $Attribute; PageSize = $PageSize; First = $First
        Security = [bool]$Security; Deleted = [bool]$Deleted; AllowMissing = [bool]$AllowMissing; Connection = $null; Request = $null; Page = $null; Count = 0; Done = $false
    }
}

# The next page of a search: its entries (PSGPOActiveDirectoryEntry). A search base that is not in
# the directory is an ADIdentityNotFoundException.
function Read-PSGPOActiveDirectoryPage {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param([Parameter(Mandatory)] [hashtable]$Search)

    if ($Search.Done) { return }
    $missing = "Directory object not found: '$($Search.SearchBase)'."
    if ($Search.Directory -isnot [GPOToolsLdapDirectory]) {
        $Search.Done = $true
        try { $found = @($Search.Directory.SearchEntries($Search.SearchBase, $Search.Scope, $Search.Filter, [string[]]@(), [string[]]@())) }
        catch {
            if ($_.Exception.GetBaseException().Message -match 'is not in the directory') {
                if ($Search.AllowMissing) { return }
                throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message $missing -InnerException $_.Exception)
            }
            throw
        }
        foreach ($item in $found) {
            if ($Search.First -and $Search.Count -ge $Search.First) { return }
            $entry = [PSGPOActiveDirectoryEntry]::new($item.DistinguishedName)
            foreach ($name in $item.Attributes.Keys) { $entry.Values[$name] = [object[]]@($item.Attributes[$name]) }
            $Search.Count++
            $entry
        }
        return
    }
    if (-not $Search.Connection) {
        $Search.Connection = New-PSGPODirectoryConnection -Directory $Search.Directory
        $request = [System.DirectoryServices.Protocols.SearchRequest]::new($Search.SearchBase, $Search.Filter, [System.DirectoryServices.Protocols.SearchScope]$Search.Scope, $Search.Attribute)
        if ($Search.Scope -ne 'Base') {
            $size = if ($Search.First) { [Math]::Min($Search.PageSize, $Search.First) } else { $Search.PageSize }
            $Search.Page = [System.DirectoryServices.Protocols.PageResultRequestControl]::new($size)
            $null = $request.Controls.Add($Search.Page)
        }
        if ($Search.Security) { $null = $request.Controls.Add([System.DirectoryServices.Protocols.SecurityDescriptorFlagControl]::new([System.DirectoryServices.Protocols.SecurityMasks]'Owner,Group,Dacl')) }
        if ($Search.Deleted) { $null = $request.Controls.Add([System.DirectoryServices.Protocols.ShowDeletedControl]::new()) }
        $Search.Request = $request
    }
    try {
        $response = $Search.Connection.SendRequest($Search.Request)
    } catch {
        Close-PSGPOActiveDirectorySearch -Search $Search
        $base = $_.Exception.GetBaseException()
        $code = if ($base.PSObject.Properties['Response'] -and $base.Response) { "$($base.Response.ResultCode)" } else { '' }
        # A DN of another domain (a referral), or a text that is not one: not here either.
        if ($code -in 'NoSuchObject', 'InvalidDNSyntax', 'Referral', 'ReferralV2') {
            if ($Search.AllowMissing) { return }
            throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message $missing -InnerException $base)
        }
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The search of $($Search.SearchBase) ($($Search.Scope), $($Search.Filter)) failed on $($Search.Directory.Server)." -ErrorRecord $_
        throw
    }
    foreach ($item in $response.Entries) {
        if ($Search.First -and $Search.Count -ge $Search.First) { break }
        $entry = [PSGPOActiveDirectoryEntry]::new($item.DistinguishedName)
        foreach ($name in $item.Attributes.AttributeNames) {
            if ($name -match '^(?<name>[^;]+);range=\d+-(?<last>\d+|\*)$') { $entry.Values[$Matches.name] = Read-PSGPOActiveDirectoryRange -Connection $Search.Connection -Entry $item -Name $name }
            elseif (-not $entry.Values.ContainsKey($name)) { $entry.Values[$name] = $item.Attributes[$name] }
        }
        $Search.Count++
        $entry
    }
    $cookie = $null
    if ($Search.Page) {
        $answer = $response.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.PageResultResponseControl] } | Select-Object -First 1
        if ($answer) { $cookie = $answer.Cookie }
    }
    if (-not $cookie -or -not $cookie.Length -or ($Search.First -and $Search.Count -ge $Search.First)) { Close-PSGPOActiveDirectorySearch -Search $Search }
    else { $Search.Page.Cookie = $cookie }
}

# All the values of an attribute the domain controller gives by ranges (the members of a large
# group: member;range=0-1499).
function Read-PSGPOActiveDirectoryRange {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)] $Connection, [Parameter(Mandatory)] $Entry, [Parameter(Mandatory)] [string]$Name)

    $values = [System.Collections.Generic.List[object]]::new()
    $attribute = ($Name -split ';')[0]
    $current = $Entry
    while ($true) {
        foreach ($value in $current.Attributes[$Name].GetValues([string])) { $values.Add($value) }
        $last = ($Name -split '-')[-1]
        if ($last -eq '*') { break }
        $request = [System.DirectoryServices.Protocols.SearchRequest]::new($Entry.DistinguishedName, '(objectClass=*)', 'Base', "$attribute;range=$([int]$last + 1)-*")
        $answer = $Connection.SendRequest($request).Entries
        if (-not $answer.Count) { break }
        $current = $answer[0]
        $Name = @($current.Attributes.AttributeNames | Where-Object { $_ -like "$attribute;range=*" })[0]
        if (-not $Name) { break }
    }
    , $values.ToArray()
}

# Ends a search: its connection closed.
function Close-PSGPOActiveDirectorySearch {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Search)

    $Search.Done = $true
    if ($Search.Connection) { $Search.Connection.Dispose(); $Search.Connection = $null }
}

# Every entry of a search, at once.
function Search-PSGPOActiveDirectoryEntry {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$SearchBase,
        [string]$Scope = 'Subtree',
        [string]$Filter = '(objectClass=*)',
        [string[]]$Attribute = @('objectClass', 'name', 'objectGUID'),
        [int]$First = 0,
        [switch]$Security,
        [switch]$Deleted,
        # Nothing, instead of an error, when the search base is not in the directory
        [switch]$AllowMissing
    )

    $search = New-PSGPOActiveDirectorySearch -Directory $Directory -SearchBase $SearchBase -Scope $Scope -Filter $Filter -Attribute $Attribute -First $First -Security:$Security -Deleted:$Deleted -AllowMissing:$AllowMissing
    try { while (-not $search.Done) { Read-PSGPOActiveDirectoryPage -Search $search } }
    finally { Close-PSGPOActiveDirectorySearch -Search $search }
}

# The object an -Identity names, as Microsoft's module finds it: a DN, an objectGUID, a SID, a
# sAMAccountName (without its $ too for a command of computers or of service accounts), or an object a command returned; the name of a
# password policy, of a site or of another object without an account name. Never a part of a name,
# nor its display name. $null when there is none of this type.
function Find-PSGPOActiveDirectoryEntry {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Identity,
        [string]$Type = 'Object',
        [string[]]$Attribute = @('objectClass', 'name', 'objectGUID'),
        # The naming context searched for what is not a DN: the domain by default
        [string]$Partition,
        [switch]$Security,
        [switch]$Deleted
    )

    $class = $script:PSGPOActiveDirectoryClass[$Type]
    $classFilter = $class.Filter
    $attributes = [string[]]@(@($Attribute) + @('objectClass', 'sAMAccountName') | Select-Object -Unique)
    $common = @{ Directory = $Directory; Attribute = $attributes; Security = $Security; Deleted = $Deleted; AllowMissing = $true }
    $base = if ($Partition) { $Partition } else { Get-PSGPOActiveDirectorySearchBase -Directory $Directory -Type $Type }

    # An object: its DN, then its GUID (it was renamed or moved since it was read).
    $value = $Identity
    if ($Identity -isnot [string] -and $Identity -isnot [guid]) {
        $dn = $Identity.PSObject.Properties['DistinguishedName']
        if ($dn -and "$($dn.Value)") {
            $found = @(Search-PSGPOActiveDirectoryEntry @common -SearchBase "$($dn.Value)" -Scope Base -Filter $classFilter)
            if ($found.Count) { return $found[0] }
            $guid = $Identity.PSObject.Properties['ObjectGUID']
            if (-not $guid -or -not "$($guid.Value)") { return $null }
            $value = "$($guid.Value)"
        } elseif ($Identity.PSObject.Properties['SID'] -and "$($Identity.SID)") { $value = "$($Identity.SID)" }
        elseif ($Identity.PSObject.Properties['ObjectGUID'] -and "$($Identity.ObjectGUID)") { $value = "$($Identity.ObjectGUID)" }
        elseif ($Identity.PSObject.Properties['SamAccountName'] -and "$($Identity.SamAccountName)") { $value = "$($Identity.SamAccountName)" }
    }
    $text = "$value".Trim()
    if (-not $text) { return $null }

    if ($text -match '^([A-Za-z][\w-]*|\d+(\.\d+)+)\s*=.+') { return @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $text -Scope Base -Filter $classFilter)[0] }
    $guid = [guid]::Empty
    if ($text -match '^\{?[0-9A-Fa-f]{8}-' -and [guid]::TryParse($text, [ref]$guid)) {
        $value = ConvertTo-PSGPOLdapIdentifier -Kind Guid -Value $text -Directory $Directory
        # The connections the KCC makes have a GUID for name, which is not their objectGUID.
        $names = @(@('objectGUID') + @($class.GuidAttribute | Where-Object { $_ }) | ForEach-Object { "($_=$value)" }) + @(if ($class.NameAttribute) { "(name=$(ConvertTo-PSGPOLdapFilterValue -Value $text))" })
        return @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $base -Filter "(&$classFilter$(if ($names.Count -gt 1) { "(|$(-join $names))" } else { $names }))")[0]
    }
    if ($text -match '^[Ss]-1-\d+(-\d+)+$') {
        return @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $base -Filter "(&$classFilter(objectSid=$(ConvertTo-PSGPOLdapIdentifier -Kind Sid -Value $text -Directory $Directory)))")[0]
    }
    if ($class.NameAttribute) {
        if ($Type -eq 'ReplicationSubnet') { try { $text = ConvertTo-PSGPOSubnetName -Name $text } catch { Write-Verbose $_.Exception.Message } }
        $value = ConvertTo-PSGPOLdapFilterValue -Value $text
        $found = @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $base -Filter "(&$classFilter(|$(-join ($class.NameAttribute | ForEach-Object { "($_=$value)" }))))")
        if ($found.Count -gt 1) { throw (New-PSGPOActiveDirectoryException -Type 'ADMultipleMatchingIdentitiesException' -Message "'$text' names $($found.Count) objects: give a distinguished name ($(@($found | ForEach-Object { $_.DistinguishedName }) -join ' ; ')).") }
        return $found[0]
    }
    # An organizational unit and an object have no account name.
    if ($Type -in 'OrganizationalUnit', 'Object') { return $null }
    if ($text -match '^(?<domain>[^\\]+)\\(?<name>.+)$' -and $Matches.domain -in $Directory.NetBiosName, $Directory.DomainName) { $text = $Matches.name }
    $name = ConvertTo-PSGPOLdapFilterValue -Value $text
    # Only a command of computers knows that a computer is meant: elsewhere PC1 is not PC1$, which would
    # be disabled, or taken out of a group, for a user that is gone.
    $nameFilter = if ($Type -notin 'Computer', 'ServiceAccount' -or $text.EndsWith('$')) { "(sAMAccountName=$name)" } else { "(|(sAMAccountName=$name)(sAMAccountName=$name`$))" }
    $found = @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $base -Filter "(&$classFilter$nameFilter)")
    $exact = @($found | Where-Object { [string]::Equals($_.GetFirst('sAMAccountName'), $text, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($exact.Count) { $exact[0] } elseif ($found.Count) { $found[0] }
}

# The exception for an -Identity that names nothing.
function New-PSGPOIdentityNotFoundException {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An exception made, not thrown.')]
    [OutputType([System.Exception])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Identity, [string]$Partition, [string]$Type = 'Object')

    $base = if ($Partition) { $Partition } else { Get-PSGPOActiveDirectorySearchBase -Directory $Directory -Type $Type }
    New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "Cannot find an object with identity: '$(ConvertTo-PSGPOFilterText -Value $Identity)' under: '$base'."
}

# The object an -Identity names, an ADIdentityNotFoundException when there is none. A command looks
# with Find-PSGPOActiveDirectoryEntry and writes the error itself: thrown here, then caught, the
# error is several times in the -ErrorVariable of the script.
function Resolve-PSGPOActiveDirectoryIdentity {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Identity,
        [string]$Type = 'Object',
        [string[]]$Attribute = @('objectClass', 'name', 'objectGUID'),
        [string]$Partition,
        [switch]$Security,
        [switch]$Deleted
    )

    $found = Find-PSGPOActiveDirectoryEntry @PSBoundParameters
    if ($found) { return $found }
    throw (New-PSGPOIdentityNotFoundException -Directory $Directory -Identity $Identity -Partition $Partition -Type $Type)
}

# A time of the directory (100-nanosecond intervals since 1601) in local time; $null for never.
function ConvertFrom-PSGPOAdFileTime {
    [CmdletBinding()]
    [OutputType([datetime])]
    param([AllowNull()] [string]$Value)

    $number = [long]0
    if (-not [long]::TryParse($Value, [ref]$number) -or $number -le 0 -or $number -eq [long]::MaxValue) { return $null }
    try { [datetime]::FromFileTimeUtc($number).ToLocalTime() } catch { $null }
}

# The security descriptor of an entry: the one it was read with, or the one in memory.
function Get-PSGPOActiveDirectoryDescriptor {
    [CmdletBinding()]
    [OutputType([GPOToolsSecurityDescriptor])]
    param([Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry, [Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    if ($Directory -isnot [GPOToolsLdapDirectory]) { try { return $Directory.ReadSecurityDescriptor($Entry.DistinguishedName) } catch { return $null } }
    $bytes = $Entry.GetRaw('nTSecurityDescriptor')
    if ($bytes.Count) { return [GPOToolsSecurityDescriptor]::Parse([byte[]]$bytes[0]) }
    $null
}

# A value of an attribute named by its LDAP name, as the schema types it: a whole number, a large
# one, a boolean, a local time, a SID, a GUID, bytes; else a text. An array when it may have several.
function ConvertFrom-PSGPOActiveDirectoryAttribute {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry, [Parameter(Mandatory)] [hashtable]$Schema, [Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $name = $Schema.Name
    if (-not $Entry.Has($name) -or $name -in $script:PSGPOLapsSecretAttribute) { return $null }
    if ($Schema.Syntax -eq '2.5.5.15' -and $name -eq 'nTSecurityDescriptor') {
        $descriptor = Get-PSGPOActiveDirectoryDescriptor -Entry $Entry -Directory $Directory
        if (-not $IsWindows -or -not $descriptor) { return $descriptor }
        # The class of .NET a script knows (Access, Owner, GetAccessRules): only Windows has it.
        $security = [System.DirectoryServices.ActiveDirectorySecurity]::new()
        $security.SetSecurityDescriptorBinaryForm($descriptor.ToBytes())
        return $security
    }
    $values = [System.Collections.Generic.List[object]]::new()
    if ($Schema.Syntax -in '2.5.5.10', '2.5.5.15', '2.5.5.17') {
        foreach ($raw in $Entry.GetRaw($name)) {
            if ($Schema.Syntax -eq '2.5.5.17' -or $name -in 'objectSid', 'sIDHistory') { $values.Add((ConvertTo-PSGPOSecurityIdentifier -Sid $(if ($raw -is [byte[]]) { ConvertFrom-PSGPOBinarySid -Bytes $raw } else { "$raw" }))) }
            elseif ($name -eq 'objectGUID') { $values.Add($(if ($raw -is [byte[]]) { [guid]::new($raw) } else { [guid]"$raw" })) }
            else { $values.Add($raw) }
        }
    } else {
        foreach ($text in $Entry.GetText($name)) {
            $converted = switch ($Schema.Syntax) {
                '2.5.5.8' { $text -eq 'TRUE' }
                '2.5.5.9' { [int]$text }
                '2.5.5.16' { [long]$text }
                '2.5.5.11' { $time = ConvertFrom-PSGPOGeneralizedTime -Value $text; if ($time) { $time.ToLocalTime() } else { $text } }
                default { $text }
            }
            $values.Add($converted)
        }
    }
    if ($Schema.IsSingleValued) { if ($values.Count) { return , $values[0] }; return $null }
    , $values.ToArray()
}

# The value of a property of an object, from its entry: as Microsoft's module types it; $null when
# the object has none.
function Get-PSGPOActiveDirectoryValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry,
        [Parameter(Mandatory)] [hashtable]$Definition,
        [Parameter(Mandatory)] [hashtable]$Plan,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory
    )

    $attribute = $Definition.Attribute
    switch ($Definition.Kind) {
        'Raw' { return , (ConvertFrom-PSGPOActiveDirectoryAttribute -Entry $Entry -Schema $Definition.Schema -Directory $Directory) }
        'Text' { return $Entry.GetFirst($attribute) }
        'Dn' { if ($attribute -eq 'distinguishedName') { return $Entry.DistinguishedName }; return $Entry.GetFirst($attribute) }
        { $_ -in 'TextList', 'DnList' } { return , $Entry.GetText($attribute) }
        'Class' { $classes = $Entry.GetText('objectClass'); if ($classes.Count) { return $classes[-1] }; return $null }
        'Guid' { $raw = $Entry.GetRaw($attribute); if (-not $raw.Count) { return $null }; if ($raw[0] -is [byte[]]) { return [guid]::new([byte[]]$raw[0]) }; return [guid]"$($raw[0])" }
        { $_ -in 'Sid', 'SidList' } {
            $sids = @(foreach ($raw in $Entry.GetRaw($attribute)) { ConvertTo-PSGPOSecurityIdentifier -Sid $(if ($raw -is [byte[]]) { ConvertFrom-PSGPOBinarySid -Bytes $raw } else { "$raw" }) })
            if ($Definition.Kind -eq 'SidList') { return , $sids }
            if ($sids.Count) { return $sids[0] }
            return $null
        }
        'FileTime' { return (ConvertFrom-PSGPOAdFileTime -Value $Entry.GetFirst($attribute)) }
        'Time' { $time = ConvertFrom-PSGPOGeneralizedTime -Value $Entry.GetFirst($attribute); if ($time) { return $time.ToLocalTime() }; return $null }
        'Number' { $text = $Entry.GetFirst($attribute); if ($null -ne $text) { return [int]$text }; return $null }
        # A duration, "never" being zero, as the commands of HGPM and Microsoft's module give it
        'Interval' { $text = $Entry.GetFirst($attribute); if ($null -ne $text) { return (ConvertFrom-PSGPODirectoryInterval -Value $text) }; return $null }
        'Enum' {
            $text = $Entry.GetFirst($attribute)
            if ($null -eq $text) { return $null }
            return $(if ($script:PSGPOActiveDirectoryEnum[$attribute].Contains($text)) { $script:PSGPOActiveDirectoryEnum[$attribute][$text] } else { $text })
        }
        { $_ -in 'Setting', 'SettingFlag', 'Schedule', 'Place' } { return , (Get-PSGPOReplicationValue -Entry $Entry -Definition $Definition -Plan $Plan -Directory $Directory) }
        'Boolean' { $text = $Entry.GetFirst($attribute); if ($null -ne $text) { return $text -eq 'TRUE' }; return $null }
        'Flag' {
            $text = $Entry.GetFirst($attribute)
            if ($null -eq $text) { return $null }
            return ((([long]$text -band $Definition.Bit) -ne 0) -xor $Definition.Invert)
        }
        { $_ -in 'Scope', 'Category' } {
            $text = $Entry.GetFirst($attribute)
            if ($null -eq $text) { return $null }
            $number = [long]$text
            if ($Definition.Kind -eq 'Category') { return $(if ($number -band 0x80000000L) { 'Security' } else { 'Distribution' }) }
            return $(if ($number -band 8) { 'Universal' } elseif ($number -band 2) { 'Global' } else { 'DomainLocal' })
        }
        'Certificate' {
            return , @(foreach ($raw in $Entry.GetRaw($attribute)) {
                    if ($raw -isnot [byte[]]) { continue }
                    try { [System.Security.Cryptography.X509Certificates.X509Certificate]::new([byte[]]$raw) } catch { Write-Verbose "A certificate of $($Entry.DistinguishedName) is not read: $($_.Exception.Message)" }
                })
        }
    }
    # The computed ones.
    switch ($Definition.Name) {
        { $script:PSGPOComputedFlag.ContainsKey($_) } {
            $text = $Entry.GetFirst('msDS-User-Account-Control-Computed')
            if ($null -ne $text) { return ([long]$text -band $script:PSGPOComputedFlag[$_]) -ne 0 }
            if (-not $Entry.Has('userAccountControl') -and $Directory -is [GPOToolsLdapDirectory]) { return $null }
            # In memory: a lockout time; a password to change at the next logon.
            if ($_ -eq 'LockedOut') { return $null -ne (ConvertFrom-PSGPOAdFileTime -Value $Entry.GetFirst('lockoutTime')) }
            return $Entry.GetFirst('pwdLastSet') -eq '0'
        }
        'CanonicalName' {
            $text = $Entry.GetFirst('canonicalName')
            if ($text) { return $text }
            return (ConvertTo-PSGPOCanonicalName -DistinguishedName $Entry.DistinguishedName)
        }
        'ProtectedFromAccidentalDeletion' {
            if ($Directory -isnot [GPOToolsLdapDirectory]) { try { return $Directory.TestDeletionProtection($Directory.FindObject($Entry.DistinguishedName)) } catch { return $false } }
            $descriptor = Get-PSGPOActiveDirectoryDescriptor -Entry $Entry -Directory $Directory
            if ($descriptor) { return (Test-PSGPODeletionProtection -Descriptor $descriptor) }
            return $null
        }
        'CannotChangePassword' {
            $descriptor = Get-PSGPOActiveDirectoryDescriptor -Entry $Entry -Directory $Directory
            if ($descriptor) { return (Test-PSGPOCannotChangePassword -Descriptor $descriptor) }
            return $null
        }
        'PrimaryGroup' {
            $rid = $Entry.GetFirst('primaryGroupID')
            $raw = $Entry.GetRaw('objectSid')
            if (-not $rid -or -not $raw.Count) { return $null }
            $sid = $(if ($raw[0] -is [byte[]]) { ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$raw[0]) } else { "$($raw[0])" }) -replace '-\d+$', "-$rid"
            if (-not $Plan.PrimaryGroup.ContainsKey($sid)) { $Plan.PrimaryGroup[$sid] = $Directory.FindDistinguishedNameBySid($sid) }
            return $(if ($Plan.PrimaryGroup[$sid]) { $Plan.PrimaryGroup[$sid] } else { $null })
        }
        'LinkedGroupPolicyObjects' { return , [string[]]@([regex]::Matches("$($Entry.GetFirst('gPLink'))", '(?i)\[LDAP://(.+?);\d+\]') | ForEach-Object { $_.Groups[1].Value }) }
        'KerberosEncryptionType' {
            $text = $Entry.GetFirst($attribute)
            if ($null -eq $text) { return , [string[]]@() }
            $names = [string[]]@($script:PSGPOKerberosEncryption.Keys | Where-Object { [long]$text -band $script:PSGPOKerberosEncryption[$_] })
            # One value, as the enumeration of Microsoft's module writes it: 'AES128, AES256'
            return $(if ($names.Count) { $names -join ', ' } else { 'None' })
        }
        'CompoundIdentitySupported' { $text = $Entry.GetFirst($attribute); if ($null -ne $text) { return ([long]$text -band 0x20000) -ne 0 }; return $null }
        { $_ -in 'PrincipalsAllowedToDelegateToAccount', 'PrincipalsAllowedToRetrieveManagedPassword' } {
            $raw = $Entry.GetRaw($attribute)
            if (-not $raw.Count -or $raw[0] -isnot [byte[]]) { return , [string[]]@() }
            $sids = @([GPOToolsSecurityDescriptor]::Parse([byte[]]$raw[0]).Dacl | Where-Object { $_.IsKnown() -and -not $_.IsDeny() } | ForEach-Object { $_.Sid } | Select-Object -Unique)
            return , [string[]]@(foreach ($sid in $sids) { $dn = $Directory.FindDistinguishedNameBySid($sid); if ($dn) { $dn } else { $sid } })
        }
        { $_ -in 'ReplicatedNamingContexts', 'PartiallyReplicatedNamingContexts' } { return , (Get-PSGPOReplicationNamingContext -Entry $Entry -Directory $Directory -Partial:($_ -like 'Partially*')) }
        'FeatureScope' {
            $flags = [long]"0$($Entry.GetFirst($attribute))"
            return , [string[]]@(if ($flags -band 1) { 'ForestOrConfigurationSet' }; if ($flags -band 2) { 'Domain' })
        }
        'RequiredDomainMode' { return (Get-PSGPOFunctionalLevelName -Level $Entry.GetFirst($attribute) -Of 'Domain') }
        'RequiredForestMode' { return (Get-PSGPOFunctionalLevelName -Level $Entry.GetFirst($attribute) -Of 'Forest') }
        'Source' { return $Directory.Domain.DistinguishedName }
        # The bit that enables the delegation of the tickets, but where the one that forbids it is set
        'TGTDelegation' { $flags = [long]"0$($Entry.GetFirst($attribute))"; return ($flags -band 0x800) -ne 0 -and ($flags -band 0x200) -eq 0 }
        { $_ -in 'IPv4Address', 'IPv6Address' } {
            $name = $Entry.GetFirst('dNSHostName')
            if (-not $name -or $Directory -isnot [GPOToolsLdapDirectory]) { return $null }
            return (Resolve-PSGPOHostAddress -Name $name -Family $(if ($_ -eq 'IPv4Address') { 'InterNetwork' } else { 'InterNetworkV6' }))
        }
    }
    $null
}

# The first address of a computer in the DNS; $null when it has none, or in two seconds.
function Resolve-PSGPOHostAddress {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Name, [System.Net.Sockets.AddressFamily]$Family = 'InterNetwork')

    try {
        $task = [System.Net.Dns]::GetHostAddressesAsync($Name)
        if (-not $task.Wait(2000)) { return $null }
        $found = @($task.Result | Where-Object { $_.AddressFamily -eq $Family -and -not $_.IsIPv6LinkLocal })
        if ($found.Count) { return "$($found[0])" }
    } catch {
        Write-Verbose "$Name is not in the DNS: $($_.Exception.GetBaseException().Message)"
    }
    $null
}

# The canonical name of a DN: corp.contoso.com/Sites/Paris.
function ConvertTo-PSGPOCanonicalName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$DistinguishedName)

    $parts = @([regex]::Split($DistinguishedName, '(?<!\\),'))
    $domain = @($parts | Where-Object { $_ -match '^\s*DC=' } | ForEach-Object { [GPOToolsDirectory]::GetRdnValue($_.Trim()) }) -join '.'
    $names = @($parts | Where-Object { $_ -notmatch '^\s*DC=' } | ForEach-Object { [GPOToolsDirectory]::GetRdnValue($_.Trim()) -replace '/', '\/' })
    [Array]::Reverse($names)
    "$domain/$($names -join '/')"
}

# The user is denied to change its password: an entry that denies the right to Everyone or to
# itself, as "User cannot change password" of Active Directory Users and Computers sets it.
function Test-PSGPOCannotChangePassword {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsSecurityDescriptor]$Descriptor)

    foreach ($ace in @($Descriptor.Dacl)) {
        if ($ace.IsKnown() -and $ace.IsDeny() -and $ace.Sid -in 'S-1-1-0', 'S-1-5-10' -and $ace.ObjectType -eq [guid]$script:PSGPOChangePasswordGuid -and ($ace.Mask -band 0x100)) { return $true }
    }
    $false
}

# An object a command returns: its properties, in their order, the names of its types in Microsoft's
# module, and the text it is where a text is expected (its distinguished name when none is given).
function New-PSGPOActiveDirectoryEntity {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object made to be returned.')]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Property, [Parameter(Mandatory)] [string[]]$TypeName, [string]$Text)

    $object = [PSGPOActiveDirectoryEntity]::new()
    foreach ($name in $Property.Keys) { $object.PSObject.Properties.Add([psnoteproperty]::new($name, $Property[$name])) }
    $object.PSObject.TypeNames.Clear()
    foreach ($name in $TypeName) { $object.PSObject.TypeNames.Add("Microsoft.ActiveDirectory.Management.$name") }
    foreach ($name in 'HGPM.ActiveDirectoryEntity', 'System.Object') { $object.PSObject.TypeNames.Add($name) }
    if ($Text) {
        $method = [psscriptmethod]::new('ToString', [scriptblock]::Create("'$([System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($Text))'"))
        $object.PSObject.Members.Add($method, $true)
    }
    $object
}

# The value of a property as it is kept to see later whether it was changed: a list and a schedule
# can be changed in place.
function Copy-PSGPOActiveDirectoryValue {
    [CmdletBinding()]
    param([AllowNull()] [object]$Value)

    if ($Value -is [array]) { return , $Value.Clone() }
    # The list a script gave, or the one Import-Clixml makes of an array.
    if ($Value -is [System.Collections.IList]) { return , @($Value) }
    if ($Value -is [GPOToolsReplicationSchedule] -or ($null -ne $Value -and $Value.PSObject.Properties['RawSchedule'])) { return (ConvertTo-PSGPOReplicationScheduleText -Schedule $Value) }
    , $Value
}

# The object a command returns for an entry, as its plan says (New-PSGPOActiveDirectoryPlan). It keeps
# its values as they were read, for -Instance.
function ConvertTo-PSGPOActiveDirectoryObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry,
        [Parameter(Mandatory)] [hashtable]$Plan,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory
    )

    $definitions = $Plan.Property
    if ($Plan.All) {
        # Every attribute the object has, named and typed by the schema.
        $names = @($Entry.GetNames() | Where-Object { -not $definitions.ContainsKey($_) -and $_ -notin $script:PSGPOLapsSecretAttribute })
        if ($names.Count) {
            $definitions = [System.Collections.Generic.SortedDictionary[string, object]]::new($Plan.Property, [System.StringComparer]::OrdinalIgnoreCase)
            foreach ($schema in @(Get-PSGPOActiveDirectorySchema -Directory $Directory -Name $names)) { $definitions[$schema.Name] = @{ Name = $schema.Name; Kind = 'Raw'; Attribute = $schema.Name; Schema = $schema } }
        }
    }
    $values = [ordered]@{}
    foreach ($definition in $definitions.Values) { $values[$definition.Name] = Get-PSGPOActiveDirectoryValue -Entry $Entry -Definition $definition -Plan $Plan -Directory $Directory }
    $object = New-PSGPOActiveDirectoryEntity -Property $values -TypeName $Plan.TypeName
    foreach ($name in @($values.Keys)) { if ($null -ne $values[$name] -and $values[$name] -isnot [string]) { $values[$name] = Copy-PSGPOActiveDirectoryValue -Value $values[$name] } }
    $object.PSObject.Members.Add([System.Management.Automation.PSMemberSet]::new('PSGPOOriginal', [System.Management.Automation.PSMemberInfo[]]@([psnoteproperty]::new('Values', $values), [psnoteproperty]::new('Type', $Plan.Type))))
    $object
}

# The object a command returns for a DN or an -Identity (its -PassThru), with its default
# properties.
function Get-PSGPOActiveDirectoryObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Identity,
        [Parameter(Mandatory)] [string]$Type,
        [string[]]$Property = @()
    )

    $plan = New-PSGPOActiveDirectoryPlan -Directory $Directory -Type $Type -Property $Property
    $entry = Resolve-PSGPOActiveDirectoryIdentity -Directory $Directory -Identity $Identity -Type $Type -Attribute $plan.Attribute -Security:$plan.Security
    ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $Directory
}

# What Get-ADUser, Get-ADGroup, Get-ADComputer, Get-ADOrganizationalUnit and Get-ADObject do: the
# object of -Identity, or those of -Filter or -LDAPFilter, written to the pipeline as they are read.
function Invoke-PSGPOActiveDirectoryGet {
    [CmdletBinding()]
    param(
        # The command, and the parameters it was called with
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)] [string]$Type,
        [AllowNull()] [object]$Identity,
        # What an object found ($_) must be too, when the domain controller cannot search it
        [AllowNull()] [scriptblock]$Test
    )

    $search = $null
    $left = [int]$BoundParameters['ResultSetSize']
    try {
        $directory = Get-PSGPOActiveDirectory -BoundParameters $BoundParameters
        $plan = New-PSGPOActiveDirectoryPlan -Directory $directory -Type $Type -Property $BoundParameters['Properties']
        $deleted = [bool]$BoundParameters['IncludeDeletedObjects']
        if ($BoundParameters.ContainsKey('Identity')) {
            $entry = Find-PSGPOActiveDirectoryEntry -Directory $directory -Identity $Identity -Type $Type -Attribute $plan.Attribute -Partition $BoundParameters['Partition'] -Security:$plan.Security -Deleted:$deleted
            $results = if ($entry) { ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $directory }
        } else {
            $filter = if ($BoundParameters.ContainsKey('LDAPFilter')) { "$($BoundParameters['LDAPFilter'])".Trim() } else { ConvertTo-PSGPOLdapFilter -Filter $BoundParameters['Filter'] -Type $Type -SessionState $Cmdlet.SessionState -Directory $directory }
            if ($filter -and -not $filter.StartsWith('(')) { $filter = "($filter)" }
            $classFilter = $script:PSGPOActiveDirectoryClass[$Type].Filter
            $isDefault = -not $BoundParameters.ContainsKey('SearchBase') -and -not $BoundParameters['Partition']
            $base = if ($BoundParameters.ContainsKey('SearchBase')) { "$($BoundParameters['SearchBase'])" } elseif ($BoundParameters['Partition']) { $BoundParameters['Partition'] } else { Get-PSGPOActiveDirectorySearchBase -Directory $directory -Type $Type }
            # -SearchBase $variable, the variable being empty: found nothing would mean no such object.
            if (-not $base.Trim() -and $directory.Port -notin 3268, 3269) { throw [System.ArgumentException]::new('An empty SearchBase is only supported on a global catalog (-Server with the port 3268 or 3269).', 'SearchBase') }
            $scope = switch ("$($BoundParameters['SearchScope'])") { { $_ -in 'Base', '0' } { 'Base' } { $_ -in 'OneLevel', '1' } { 'OneLevel' } default { 'Subtree' } }
            $size = if ($BoundParameters['ResultPageSize'] -gt 0) { $BoundParameters['ResultPageSize'] } else { 500 }
            $search = New-PSGPOActiveDirectorySearch -Directory $directory -SearchBase $base -Scope $scope -Filter $(if (-not $filter) { $classFilter } elseif ($Type -eq 'Object') { $filter } else { "(&$classFilter$filter)" }) `
                -Attribute $plan.Attribute -PageSize $size -First $(if ($Test) { 0 } else { $left }) -Security:$plan.Security -Deleted:$deleted -AllowMissing:($isDefault -and $script:PSGPOActiveDirectoryClass[$Type].Base)
        }
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $Identity
        return
    }
    if (-not $search) {
        if ($results) { return $results }
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject (New-PSGPOIdentityNotFoundException -Directory $directory -Identity $Identity -Partition $BoundParameters['Partition'] -Type $Type) -TargetObject $Identity
        return
    }
    # What the next commands of the pipeline throw is theirs: the objects are written out of the try.
    try {
        while (-not $search.Done) {
            try {
                $results = @(foreach ($entry in (Read-PSGPOActiveDirectoryPage -Search $search)) { ConvertTo-PSGPOActiveDirectoryObject -Entry $entry -Plan $plan -Directory $directory })
            } catch {
                Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $search.SearchBase
                return
            }
            if ($Test) {
                # Counted once tested: the search has no limit of its own.
                $results = @($results | Where-Object $Test)
                if ($left -and $results.Count -ge $left) { return $results[0..($left - 1)] }
                if ($left) { $left -= $results.Count }
            }
            $results
        }
    } finally {
        Close-PSGPOActiveDirectorySearch -Search $search
    }
}
