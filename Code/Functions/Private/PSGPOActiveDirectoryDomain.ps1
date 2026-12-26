<#
    What Get-ADRootDSE, Get-ADDomain, Get-ADForest and Get-ADDomainController of HGPM say of the
    domain: the rootDSE of its domain controller, its containers, its operations masters, its
    functional levels, the domain controllers the configuration of the forest names. All read over
    LDAP; a directory in memory answers what it knows.
#>

# The functional levels, as Microsoft's module names them: Windows2016Domain, Windows2016Forest,
# Windows2016 (a domain controller).
$script:PSGPOFunctionalLevel = @{ 0 = 'Windows2000'; 1 = 'Windows2003Interim'; 2 = 'Windows2003'; 3 = 'Windows2008'; 4 = 'Windows2008R2'; 5 = 'Windows2012'; 6 = 'Windows2012R2'; 7 = 'Windows2016'; 10 = 'Windows2025' }
# The names of the attributes of the rootDSE as Microsoft writes them: they are not in the schema, and
# some domain controllers answer in lower case.
$script:PSGPORootDseAttribute = @(
    'configurationNamingContext', 'currentTime', 'defaultNamingContext', 'dnsHostName', 'domainControllerFunctionality', 'domainFunctionality', 'dsServiceName', 'forestFunctionality',
    'highestCommittedUSN', 'isGlobalCatalogReady', 'isSynchronized', 'ldapServiceName', 'namingContexts', 'rootDomainNamingContext', 'schemaNamingContext', 'serverName', 'subschemaSubentry',
    'supportedCapabilities', 'supportedControl', 'supportedExtension', 'supportedLDAPPolicies', 'supportedLDAPVersion', 'supportedSASLMechanisms', 'vendorName'
)
# The containers of a domain, by their GUID in wellKnownObjects, and their name in memory.
$script:PSGPOWellKnownContainer = [ordered]@{
    ComputersContainer = 'AA312825768811D1ADED00C04FD8D5CD', 'CN=Computers'
    DeletedObjectsContainer = '18E2EA80684F11D2B9AA00C04F79F805', 'CN=Deleted Objects'
    DomainControllersContainer = 'A361B2FFFFD211D1AA4B00C04FD7D83A', 'OU=Domain Controllers'
    ForeignSecurityPrincipalsContainer = '22B70C67D56E4EFB91E9300FCA3DC1AA', 'CN=ForeignSecurityPrincipals'
    LostAndFoundContainer = 'AB8153B7768811D1ADED00C04FD8D5CD', 'CN=LostAndFound'
    QuotasContainer = '6227F0AF1FC2410D8E3BB10615BB5B0F', 'CN=NTDS Quotas'
    SystemsContainer = 'AB1D30F3768811D1ADED00C04FD8D5CD', 'CN=System'
    UsersContainer = 'A9D1CA15768811D1ADED00C04FD8D5CD', 'CN=Users'
}

# The name of a functional level; its number for one HGPM does not know, nothing without one.
function Get-PSGPOFunctionalLevelName {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [AllowEmptyString()] [string]$Level, [ValidateSet('Domain', 'Forest', '')] [string]$Of = '')

    if ($Level -notmatch '^\d+$') { return $null }
    if ($script:PSGPOFunctionalLevel.ContainsKey([int]$Level)) { return "$($script:PSGPOFunctionalLevel[[int]$Level])$Of" }
    $Level
}

# An object of the ActiveDirectory module that is not one entry of the directory: its properties by
# name, its type names, and the text it is where a text is expected.
function New-PSGPOActiveDirectoryResult {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object made to be returned.')]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Property, [Parameter(Mandatory)] [string[]]$TypeName, [string]$Text)

    $sorted = [ordered]@{}
    foreach ($name in @($Property.Keys | Sort-Object)) { $sorted[$name] = $Property[$name] }
    New-PSGPOActiveDirectoryEntity -Property $sorted -TypeName $TypeName -Text $Text
}

# The rootDSE of the domain controller of a directory, as an entry; in memory, what the directory
# knows of it.
function Read-PSGPOActiveDirectoryRootDse {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    if ($Directory -is [GPOToolsLdapDirectory]) {
        return @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase '' -Scope Base -Attribute '*', 'domainFunctionality', 'forestFunctionality', 'domainControllerFunctionality', 'supportedCapabilities', 'supportedControl', 'supportedSASLMechanisms', 'supportedLDAPPolicies', 'supportedLDAPVersion')[0]
    }
    $contexts = $Directory.GetNamingContexts()
    $entry = [PSGPOActiveDirectoryEntry]::new('')
    $entry.Values['defaultNamingContext'] = [object[]]@($contexts.Default)
    $entry.Values['configurationNamingContext'] = [object[]]@($contexts.Configuration)
    $entry.Values['schemaNamingContext'] = [object[]]@($contexts.Schema)
    $entry.Values['rootDomainNamingContext'] = [object[]]@($contexts.RootDomain)
    $entry.Values['namingContexts'] = [object[]]@($contexts.All)
    $entry.Values['currentTime'] = [object[]]@([datetime]::UtcNow.ToString('yyyyMMddHHmmss.0Z', [cultureinfo]::InvariantCulture))
    $entry
}

# The DNS name of the operations master an object names (fSMORoleOwner: the NTDS Settings of a
# domain controller); $null when it cannot be read.
function Get-PSGPOActiveDirectoryRoleOwner {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$DistinguishedName)

    $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $DistinguishedName -Scope Base -Attribute 'fSMORoleOwner' -AllowMissing)[0]
    $owner = if ($entry) { $entry.GetFirst('fSMORoleOwner') }
    if (-not $owner) { return $null }
    $server = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase ([GPOToolsDirectory]::GetParentDistinguishedName($owner)) -Scope Base -Attribute 'dNSHostName' -AllowMissing)[0]
    if ($server) { return $server.GetFirst('dNSHostName') }
    $null
}

# The operations masters of a domain and of its forest: the DNS name of each, by its role.
function Get-PSGPOActiveDirectoryRole {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [string[]]$Role = @('SchemaMaster', 'DomainNamingMaster', 'PDCEmulator', 'RIDMaster', 'InfrastructureMaster'))

    $domain = $Directory.Domain.DistinguishedName
    $contexts = $Directory.GetNamingContexts()
    $holder = @{
        SchemaMaster = $contexts.Schema; DomainNamingMaster = "CN=Partitions,$($contexts.Configuration)"; PDCEmulator = $domain
        RIDMaster = "CN=RID Manager`$,CN=System,$domain"; InfrastructureMaster = "CN=Infrastructure,$domain"
    }
    $found = [ordered]@{}
    foreach ($each in $Role) { $found[$each] = Get-PSGPOActiveDirectoryRoleOwner -Directory $Directory -DistinguishedName $holder[$each] }
    $found
}

# The partitions of the forest (crossRef): DistinguishedName, Name (nCName), DnsRoot, NetBiosName,
# IsDomain, Parent (trustParent).
function Get-PSGPOActiveDirectoryPartition {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $contexts = $Directory.GetNamingContexts()
    $entries = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase "CN=Partitions,$($contexts.Configuration)" -Scope OneLevel -Filter '(objectClass=crossRef)' `
            -Attribute 'nCName', 'dnsRoot', 'nETBIOSName', 'systemFlags', 'trustParent' -AllowMissing)
    foreach ($entry in $entries) {
        [pscustomobject]@{
            DistinguishedName = $entry.DistinguishedName; Name = $entry.GetFirst('nCName'); DnsRoot = $entry.GetFirst('dnsRoot'); NetBiosName = $entry.GetFirst('nETBIOSName')
            # FLAG_CR_NTDS_DOMAIN: a domain; else the configuration, the schema or an application partition
            IsDomain = ([long]"0$($entry.GetFirst('systemFlags'))" -band 2) -ne 0; Parent = $entry.GetFirst('trustParent')
        }
    }
    if (-not $entries.Count) {
        foreach ($name in $contexts.All) {
            [pscustomobject]@{ DistinguishedName = ''; Name = $name; DnsRoot = (ConvertTo-PSGPOCanonicalName -DistinguishedName $name).TrimEnd('/'); NetBiosName = $(if ($name -eq $contexts.Default) { $Directory.NetBiosName }); IsDomain = $name -eq $contexts.Default; Parent = $null }
        }
    }
}

# The domain controllers of the domain of a directory, as Get-ADDomainController returns them, from
# the servers of the sites of the forest that have NTDS Settings.
function Get-PSGPOActiveDirectoryController {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $domain = $Directory.Domain.DistinguishedName
    $contexts = $Directory.GetNamingContexts()
    $sites = "CN=Sites,$($contexts.Configuration)"
    $roles = Get-PSGPOActiveDirectoryRole -Directory $Directory
    $forest = (ConvertTo-PSGPOCanonicalName -DistinguishedName $contexts.RootDomain).TrimEnd('/')
    $settings = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $sites -Filter '(|(objectClass=nTDSDSA)(objectClass=nTDSDSARO))' -AllowMissing `
            -Attribute 'objectClass', 'objectCategory', 'options', 'invocationId', 'hasMasterNCs', 'msDS-hasMasterNCs', 'msDS-hasFullReplicaNCs')
    $servers = @{}
    foreach ($entry in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $sites -Filter '(objectClass=server)' -Attribute 'name', 'dNSHostName', 'serverReference', 'objectGUID' -AllowMissing)) { $servers[$entry.DistinguishedName] = $entry }
    foreach ($setting in $settings) {
        $server = $servers[[GPOToolsDirectory]::GetParentDistinguishedName($setting.DistinguishedName)]
        if (-not $server) { continue }
        $partitions = @($setting.GetText('msDS-hasMasterNCs') + $setting.GetText('hasMasterNCs') + $setting.GetText('msDS-hasFullReplicaNCs') | Select-Object -Unique)
        $computerDn = $server.GetFirst('serverReference')
        # Another domain of the forest: its own domain controllers say it.
        if ($partitions.Count -and $domain -notin $partitions) { continue }
        if (-not $partitions.Count -and $computerDn -and -not $computerDn.EndsWith(",$domain", [System.StringComparison]::OrdinalIgnoreCase)) { continue }
        $computer = if ($computerDn) { @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $computerDn -Scope Base -AllowMissing -Attribute 'userAccountControl', 'operatingSystem', 'operatingSystemVersion', 'operatingSystemServicePack', 'operatingSystemHotfix')[0] }
        $hostName = $server.GetFirst('dNSHostName')
        $control = if ($computer) { [long]"0$($computer.GetFirst('userAccountControl'))" } else { 0 }
        $isLdap = $hostName -and $Directory -is [GPOToolsLdapDirectory]
        $guid = { param($Entry, [string]$Name) $raw = $Entry.GetRaw($Name); if (-not $raw.Count) { return $null }; if ($raw[0] -is [byte[]]) { [guid]::new([byte[]]$raw[0]) } else { "$($raw[0])" -as [guid] } }
        New-PSGPOActiveDirectoryResult -TypeName 'ADDomainController', 'ADDirectoryServer', 'ADEntity' -Text $server.GetFirst('name') -Property @{
            ComputerObjectDN = $computerDn
            DefaultPartition = $domain
            Domain = $Directory.DomainName
            Enabled = -not ($control -band 2)
            Forest = $forest
            HostName = $hostName
            InvocationId = & $guid $setting 'invocationId'
            IPv4Address = $(if ($isLdap) { Resolve-PSGPOHostAddress -Name $hostName })
            IPv6Address = $(if ($isLdap) { Resolve-PSGPOHostAddress -Name $hostName -Family InterNetworkV6 })
            IsGlobalCatalog = ([long]"0$($setting.GetFirst('options'))" -band 1) -ne 0
            IsReadOnly = $setting.GetText('objectClass') -contains 'nTDSDSARO' -or "$($setting.GetFirst('objectCategory'))" -like 'CN=NTDS-DSA-RO,*' -or ($control -band 0x4000000) -ne 0
            LdapPort = 389
            Name = $server.GetFirst('name')
            NTDSSettingsObjectDN = $setting.DistinguishedName
            OperatingSystem = $(if ($computer) { $computer.GetFirst('operatingSystem') })
            OperatingSystemHotfix = $(if ($computer) { $computer.GetFirst('operatingSystemHotfix') })
            OperatingSystemServicePack = $(if ($computer) { $computer.GetFirst('operatingSystemServicePack') })
            OperatingSystemVersion = $(if ($computer) { $computer.GetFirst('operatingSystemVersion') })
            OperationMasterRoles = [string[]]@($roles.Keys | Where-Object { $roles[$_] -and $roles[$_] -eq $hostName })
            Partitions = [string[]]$partitions
            ServerObjectDN = $server.DistinguishedName
            ServerObjectGuid = & $guid $server 'objectGUID'
            # CN=<server>,CN=Servers,CN=<site>,CN=Sites
            Site = [GPOToolsDirectory]::GetRdnValue([GPOToolsDirectory]::GetParentDistinguishedName([GPOToolsDirectory]::GetParentDistinguishedName($server.DistinguishedName)))
            SslPort = 636
        }
    }
}

# The domain controller Get-ADDomainController -Discover chooses among those of the domain, the one
# HGPM works with first. An ADIdentityNotFoundException when none has what is asked.
function Find-PSGPOActiveDirectoryController {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Controller,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory
    )

    $found = $Controller
    $services = @($BoundParameters['Service'])
    if (@($services | Where-Object { $_ -in 'PrimaryDC', '1' }).Count) { $found = @($found | Where-Object { $_.OperationMasterRoles -contains 'PDCEmulator' }) }
    if (@($services | Where-Object { $_ -in 'GlobalCatalog', '2' }).Count) { $found = @($found | Where-Object IsGlobalCatalog) }
    if ($BoundParameters['Writable']) { $found = @($found | Where-Object { -not $_.IsReadOnly }) }
    if ($BoundParameters['AvoidSelf']) {
        $own = @([System.Net.Dns]::GetHostName(), (Get-PSGPOPlatform).DomainControllerName)
        $found = @($found | Where-Object { $_.Name -notin $own -and $_.HostName -notin $own })
    }
    if ($BoundParameters['MinimumDirectoryServiceVersion']) {
        # The version asked, as the functional level of a domain controller
        $needed = switch ("$($BoundParameters['MinimumDirectoryServiceVersion'])") { { $_ -in 'Windows2000', '1' } { 0 } { $_ -in 'Windows2008', '2' } { 3 } { $_ -in 'Windows2012', '3' } { 5 } default { 6 } }
        $level = (Read-PSGPOActiveDirectoryRootDse -Directory $Directory).GetFirst('domainControllerFunctionality')
        if ($null -ne $level -and [int]$level -lt $needed) { $found = @() }
    }
    $site = $BoundParameters['SiteName']
    if ($site) {
        $near = @($found | Where-Object Site -EQ $site)
        if ($near.Count -or -not $BoundParameters['NextClosestSite']) { $found = $near }
    }
    if (-not $found.Count) { throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "No domain controller of $($Directory.DomainName) has what is asked for.") }
    $found[0]
}

# The properties of a domain, as Get-ADDomain returns them.
function Get-PSGPOActiveDirectoryDomain {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $dn = $Directory.Domain.DistinguishedName
    $contexts = $Directory.GetNamingContexts()
    $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $dn -Scope Base -Attribute '*', 'msDS-Behavior-Version', 'wellKnownObjects')[0]
    $partitions = @(Get-PSGPOActiveDirectoryPartition -Directory $Directory)
    $own = @($partitions | Where-Object { $_.Name -eq $dn })[0]
    $parent = if ($own -and $own.Parent) { @($partitions | Where-Object { $_.DistinguishedName -eq $own.Parent })[0] }
    $level = $entry.GetFirst('msDS-Behavior-Version')
    if ($null -eq $level) { $level = (Read-PSGPOActiveDirectoryRootDse -Directory $Directory).GetFirst('domainFunctionality') }
    $roles = Get-PSGPOActiveDirectoryRole -Directory $Directory -Role 'PDCEmulator', 'RIDMaster', 'InfrastructureMaster'
    $controllers = @(Get-PSGPOActiveDirectoryController -Directory $Directory)
    $sid = $entry.GetRaw('objectSid')
    # In memory, the domain is the one of the SIDs of its accounts.
    $sidText = if ($sid.Count) { if ($sid[0] -is [byte[]]) { ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$sid[0]) } else { "$($sid[0])" } }
    else {
        $account = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $dn -Filter '(&(objectSid=S-1-5-21-*)(primaryGroupID=*))' -First 1 -AllowMissing)[0]
        if ($account) { "$($account.GetFirst('objectSid'))" -replace '-\d+$', '' }
    }
    $guid = $entry.GetRaw('objectGUID')
    $interval = $entry.GetFirst('msDS-LogonTimeSyncInterval')
    $values = @{
        AllowedDNSSuffixes = [string[]]$entry.GetText('msDS-AllowedDNSSuffixes')
        ChildDomains = [string[]]@(if ($own) { $partitions | Where-Object { $_.IsDomain -and $_.Parent -and $_.Parent -eq $own.DistinguishedName } | ForEach-Object { $_.DnsRoot } })
        DistinguishedName = $dn
        DNSRoot = $(if ($own -and $own.DnsRoot) { $own.DnsRoot } else { $Directory.DomainName })
        DomainMode = Get-PSGPOFunctionalLevelName -Level $level -Of 'Domain'
        DomainSID = $(if ($sidText) { ConvertTo-PSGPOSecurityIdentifier -Sid $sidText })
        Forest = (ConvertTo-PSGPOCanonicalName -DistinguishedName $contexts.RootDomain).TrimEnd('/')
        InfrastructureMaster = $roles.InfrastructureMaster
        LastLogonReplicationInterval = $(if ($interval) { [timespan]::FromDays([int]$interval) })
        LinkedGroupPolicyObjects = [string[]]@([regex]::Matches("$($entry.GetFirst('gPLink'))", '(?i)\[LDAP://(.+?);\d+\]') | ForEach-Object { $_.Groups[1].Value })
        ManagedBy = $entry.GetFirst('managedBy')
        Name = $(if ($entry.Has('dc')) { $entry.GetFirst('dc') } else { [GPOToolsDirectory]::GetRdnValue($dn) })
        NetBIOSName = $(if ($own -and $own.NetBiosName) { $own.NetBiosName } else { $Directory.NetBiosName })
        ObjectClass = 'domainDNS'
        ObjectGUID = $(if ($guid.Count) { if ($guid[0] -is [byte[]]) { [guid]::new([byte[]]$guid[0]) } else { "$($guid[0])" -as [guid] } })
        ParentDomain = $(if ($parent) { $parent.DnsRoot })
        PDCEmulator = $roles.PDCEmulator
        PublicKeyRequiredPasswordRolling = $(if ($entry.Has('msDS-ExpirePasswordsOnSmartCardOnlyAccounts')) { $entry.GetFirst('msDS-ExpirePasswordsOnSmartCardOnlyAccounts') -eq 'TRUE' })
        ReadOnlyReplicaDirectoryServers = [string[]]@($controllers | Where-Object IsReadOnly | ForEach-Object { $_.HostName })
        ReplicaDirectoryServers = [string[]]@($controllers | Where-Object { -not $_.IsReadOnly } | ForEach-Object { $_.HostName })
        RIDMaster = $roles.RIDMaster
        SubordinateReferences = [string[]]$entry.GetText('subRefs')
    }
    $known = $entry.GetText('wellKnownObjects')
    foreach ($name in $script:PSGPOWellKnownContainer.Keys) {
        $id, $rdn = $script:PSGPOWellKnownContainer[$name]
        $match = @($known | Where-Object { $_ -like "B:32:${id}:*" })[0]
        $values[$name] = if ($match) { ($match -split ':', 4)[3] } else { "$rdn,$dn" }
    }
    New-PSGPOActiveDirectoryResult -Property $values -TypeName 'ADDomain', 'ADPartition', 'ADObject', 'ADEntity' -Text $dn
}

# The properties of a forest, as Get-ADForest returns them.
function Get-PSGPOActiveDirectoryForest {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $contexts = $Directory.GetNamingContexts()
    $container = "CN=Partitions,$($contexts.Configuration)"
    $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $container -Scope Base -Attribute 'msDS-Behavior-Version', 'uPNSuffixes', 'msDS-SPNSuffixes' -AllowMissing)[0]
    if (-not $entry) { $entry = [PSGPOActiveDirectoryEntry]::new($container) }
    $partitions = @(Get-PSGPOActiveDirectoryPartition -Directory $Directory)
    $level = $entry.GetFirst('msDS-Behavior-Version')
    if ($null -eq $level) { $level = (Read-PSGPOActiveDirectoryRootDse -Directory $Directory).GetFirst('forestFunctionality') }
    $roles = Get-PSGPOActiveDirectoryRole -Directory $Directory -Role 'SchemaMaster', 'DomainNamingMaster'
    $sitesDn = "CN=Sites,$($contexts.Configuration)"
    $servers = @{}
    foreach ($server in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $sitesDn -Filter '(objectClass=server)' -Attribute 'dNSHostName' -AllowMissing)) { $servers[$server.DistinguishedName] = $server.GetFirst('dNSHostName') }
    $catalogs = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $sitesDn -Filter "(&(|(objectClass=nTDSDSA)(objectClass=nTDSDSARO))(options:$($script:PSGPOFilterRule.band):=1))" -Attribute 'options' -AllowMissing)
    $root = (ConvertTo-PSGPOCanonicalName -DistinguishedName $contexts.RootDomain).TrimEnd('/')
    New-PSGPOActiveDirectoryResult -TypeName 'ADForest', 'ADEntity' -Text $root -Property @{
        ApplicationPartitions = [string[]]@($partitions | Where-Object { -not $_.IsDomain -and $_.Name -notin $contexts.Configuration, $contexts.Schema } | ForEach-Object { $_.Name })
        CrossForestReferences = [string[]]@()
        DomainNamingMaster = $roles.DomainNamingMaster
        Domains = [string[]]@($partitions | Where-Object IsDomain | ForEach-Object { $_.DnsRoot })
        ForestMode = Get-PSGPOFunctionalLevelName -Level $level -Of 'Forest'
        GlobalCatalogs = [string[]]@($catalogs | ForEach-Object { $servers[[GPOToolsDirectory]::GetParentDistinguishedName($_.DistinguishedName)] } | Where-Object { $_ })
        Name = $root
        PartitionsContainer = $container
        RootDomain = $root
        SchemaMaster = $roles.SchemaMaster
        Sites = [string[]]@(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $sitesDn -Scope OneLevel -Filter '(objectClass=site)' -AllowMissing | ForEach-Object { $_.GetFirst('name') })
        SPNSuffixes = [string[]]$entry.GetText('msDS-SPNSuffixes')
        UPNSuffixes = [string[]]$entry.GetText('uPNSuffixes')
    }
}

# The directory of the domain an -Identity names: the one of -Server when it is this domain, another
# domain by its DNS name. An ADIdentityNotFoundException when there is none.
function Resolve-PSGPOActiveDirectoryDomain {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectory])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters, [AllowNull()] [object]$Identity, [switch]$Forest)

    $text = if ($null -ne $Identity) { ConvertTo-PSGPOFilterText -Value $Identity }
    # A domain given by its name, and nothing to say where: it is where to ask.
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'AuthType') { if ($BoundParameters.ContainsKey($name)) { $parameters[$name] = $BoundParameters[$name] } }
    $directory = Get-PSGPOActiveDirectory -BoundParameters $parameters
    if (-not $text) { return $directory }
    $root = $directory.GetNamingContexts().RootDomain
    if ($Forest) { if ($text -in $root, (ConvertTo-PSGPOCanonicalName -DistinguishedName $root).TrimEnd('/')) { return $directory } }
    else {
        if ($text -in $directory.DomainName, $directory.Domain.DistinguishedName, $directory.NetBiosName) { return $directory }
        if ($text -match '^S-1-5-21-|^\{?[0-9A-Fa-f]{8}-') {
            $domain = @(Search-PSGPOActiveDirectoryEntry -Directory $directory -SearchBase $directory.Domain.DistinguishedName -Scope Base -Attribute 'objectSid', 'objectGUID')[0]
            $sid = $domain.GetRaw('objectSid')
            $guid = $domain.GetRaw('objectGUID')
            if ($sid.Count -and $sid[0] -is [byte[]] -and (ConvertFrom-PSGPOBinarySid -Bytes ([byte[]]$sid[0])) -eq $text) { return $directory }
            if ($guid.Count -and $guid[0] -is [byte[]] -and [guid]::new([byte[]]$guid[0]) -eq ($text -as [guid])) { return $directory }
        }
        # Another domain of the forest, by any of its names.
        $other = @(Get-PSGPOActiveDirectoryPartition -Directory $directory | Where-Object { $_.IsDomain -and $text -in $_.Name, $_.DnsRoot, $_.NetBiosName })[0]
        if ($other -and $other.DnsRoot) { $text = $other.DnsRoot }
    }
    if ($text -match '^[\w-]+(\.[\w-]+)+$' -and -not $parameters.ContainsKey('Server')) {
        try { $found = Get-PSGPOActiveDirectory -BoundParameters (@{ Server = $text } + $parameters) } catch { $found = $null; Write-Verbose "$text is not reached: $($_.Exception.Message)" }
        if ($found -and ($Forest -or $found.DomainName -eq $text)) { return $found }
    }
    throw (New-PSGPOActiveDirectoryException -Type 'ADIdentityNotFoundException' -Message "Cannot find an object with identity: '$text' under: '$($directory.Domain.DistinguishedName)'.")
}
