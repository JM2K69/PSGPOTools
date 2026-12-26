<#
    A domain controller for the tests of the commands of the ActiveDirectory module: entries in
    memory that answer the LDAP requests of System.DirectoryServices.Protocols, so that the commands
    go through the same code as with a real one. Nothing leaves the computer.

    Dot-sourced in InModuleScope HGPM. New-TestLdapServer makes it, with a small domain; its
    Requests are the changes it was sent, its Refuse the result code of the kinds of requests it
    refuses. Get-TestLdapDirectory is the GPOToolsLdapDirectory to give to the commands, and the
    connections (New-PSGPODirectoryConnection) are mocked by New-TestLdapConnection.
#>

# The values of an attribute as the server keeps them: texts and byte arrays, each one a value.
function ConvertTo-TestLdapValue {
    param([AllowNull()] [object]$Value)
    $List = [System.Collections.Generic.List[object]]::new()
    if ($Value -is [byte[]]) { $List.Add($Value) }
    else { foreach ($Each in $Value) { if ($Each -is [byte[]]) { $List.Add($Each) } elseif ($null -ne $Each) { $List.Add("$Each") } } }
    , $List
}

function Add-TestLdapEntry {
    param([hashtable]$Server, [string]$DistinguishedName, [System.Collections.IDictionary]$Attribute)
    $Entry = [System.Collections.Generic.Dictionary[string, object[]]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($Name in $Attribute.Keys) { $Values = ConvertTo-TestLdapValue $Attribute[$Name]; if ($Values.Count) { $Entry[$Name] = $Values.ToArray() } }
    if ($DistinguishedName) {
        # What a domain controller adds by itself
        $Entry['distinguishedName'] = [object[]]@($DistinguishedName)
        $Entry['name'] = [object[]]@([GPOToolsDirectory]::GetRdnValue($DistinguishedName))
        $Entry['whenCreated'] = [object[]]@('20260102030405.0Z')
        if (-not $Entry.ContainsKey('objectGUID')) { $Guid = [System.Collections.Generic.List[object]]::new(); $Guid.Add([guid]::NewGuid().ToByteArray()); $Entry['objectGUID'] = $Guid.ToArray() }
        $Class = @($Entry['objectClass'])[-1]
        if ($Class -eq 'computer') { $Entry['objectClass'] = [object[]]@('top', 'person', 'organizationalPerson', 'user', 'computer') }
        elseif ($Class -in 'user', 'inetOrgPerson') { $Entry['objectClass'] = [object[]](@('top', 'person', 'organizationalPerson', 'user') + @($Class | Where-Object { $_ -ne 'user' })) }
        elseif ($Class -in 'msDS-ManagedServiceAccount', 'msDS-GroupManagedServiceAccount') { $Entry['objectClass'] = [object[]]@('top', 'person', 'organizationalPerson', 'user', 'computer', $Class) }
        elseif ($Class -ne 'top') { $Entry['objectClass'] = [object[]]@('top', $Class) }
        if ($Class -in 'user', 'inetOrgPerson', 'computer', 'group' -and -not $Entry.ContainsKey('objectSid')) {
            $Sid = [System.Collections.Generic.List[object]]::new()
            $Sid.Add([GPOToolsSecurityDescriptor]::ConvertSidToBytes("$($Server.Sid)-$($Server.NextRid)"))
            $Server.NextRid++
            $Entry['objectSid'] = $Sid.ToArray()
        }
        if ($Class -in 'user', 'inetOrgPerson', 'computer') {
            if (-not $Entry.ContainsKey('userAccountControl')) { $Entry['userAccountControl'] = [object[]]@('512') }
            if (-not $Entry.ContainsKey('primaryGroupID')) { $Entry['primaryGroupID'] = [object[]]@($(if ($Class -eq 'computer') { '515' } else { '513' })) }
            if (-not $Entry.ContainsKey('pwdLastSet')) { $Entry['pwdLastSet'] = [object[]]@('0') }
        }
    }
    $Server.Entries[$DistinguishedName] = $Entry
}

# The small domain: Users, Computers, the partitions, one domain controller, a few accounts.
function New-TestLdapServer {
    $Domain = 'DC=corp,DC=contoso,DC=com'
    $Configuration = "CN=Configuration,$Domain"
    $Server = @{
        Domain = $Domain; Configuration = $Configuration; Sid = 'S-1-5-21-1-2-3'; NextRid = 1100
        Entries = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
        # The changes received: Kind, DistinguishedName, Attribute (values), Operation, NewDistinguishedName
        Requests = [System.Collections.Generic.List[object]]::new()
        Searches = [System.Collections.Generic.List[object]]::new()
        Refuse = @{}
    }
    Add-TestLdapEntry $Server '' @{
        objectClass = 'top'
        defaultNamingContext = $Domain; configurationNamingContext = $Configuration; schemaNamingContext = "CN=Schema,$Configuration"; rootDomainNamingContext = $Domain
        namingContexts = $Domain, $Configuration, "CN=Schema,$Configuration", "DC=DomainDnsZones,$Domain"; domainFunctionality = '7'; forestFunctionality = '7'; domainControllerFunctionality = '10'
        dnshostname = 'dc1.corp.contoso.com'; currentTime = '20261223120000.0Z'; highestCommittedUSN = '1234'; isSynchronized = 'TRUE'; supportedLDAPVersion = '2', '3'
    }
    Add-TestLdapEntry $Server $Domain @{
        objectClass = 'domainDNS'; dc = 'corp'; objectSid = [GPOToolsSecurityDescriptor]::ConvertSidToBytes($Server.Sid); 'msDS-Behavior-Version' = '7'; gPLink = "[LDAP://CN={1},CN=Policies,CN=System,$Domain;0]"
        fSMORoleOwner = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,CN=Sites,$Configuration"
        wellKnownObjects = "B:32:A9D1CA15768811D1ADED00C04FD8D5CD:OU=New Users,$Domain", "B:32:AA312825768811D1ADED00C04FD8D5CD:CN=Computers,$Domain"
    }
    foreach ($Name in "OU=New Users,$Domain", "OU=Sites,$Domain", "OU=Paris,OU=Sites,$Domain") { Add-TestLdapEntry $Server $Name @{ objectClass = 'organizationalUnit' } }
    foreach ($Name in "CN=Users,$Domain", "CN=Computers,$Domain", "CN=System,$Domain", "CN=Deleted Objects,$Domain") { Add-TestLdapEntry $Server $Name @{ objectClass = 'container' } }
    Add-TestLdapEntry $Server "CN=Infrastructure,$Domain" @{ objectClass = 'infrastructureUpdate'; fSMORoleOwner = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,CN=Sites,$Configuration" }
    Add-TestLdapEntry $Server "CN=RID Manager`$,CN=System,$Domain" @{ objectClass = 'rIDManager'; fSMORoleOwner = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,CN=Sites,$Configuration" }
    # The forest
    Add-TestLdapEntry $Server $Configuration @{ objectClass = 'configuration' }
    Add-TestLdapEntry $Server "CN=Schema,$Configuration" @{ objectClass = 'dMD'; fSMORoleOwner = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,CN=Sites,$Configuration" }
    Add-TestLdapEntry $Server "CN=Partitions,$Configuration" @{ objectClass = 'crossRefContainer'; 'msDS-Behavior-Version' = '7'; uPNSuffixes = 'contoso.com'; fSMORoleOwner = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,CN=Sites,$Configuration" }
    Add-TestLdapEntry $Server "CN=CORP,CN=Partitions,$Configuration" @{ objectClass = 'crossRef'; nCName = $Domain; dnsRoot = 'corp.contoso.com'; nETBIOSName = 'CORP'; systemFlags = '3' }
    Add-TestLdapEntry $Server "CN=Dns,CN=Partitions,$Configuration" @{ objectClass = 'crossRef'; nCName = "DC=DomainDnsZones,$Domain"; dnsRoot = 'DomainDnsZones.corp.contoso.com'; systemFlags = '5' }
    Add-TestLdapEntry $Server "CN=Sites,$Configuration" @{ objectClass = 'sitesContainer' }
    Add-TestLdapEntry $Server "CN=Paris,CN=Sites,$Configuration" @{ objectClass = 'site' }
    Add-TestLdapEntry $Server "CN=Servers,CN=Paris,CN=Sites,$Configuration" @{ objectClass = 'serversContainer' }
    foreach ($Name in 'DC1', 'DC2') {
        Add-TestLdapEntry $Server "CN=$Name,CN=Servers,CN=Paris,CN=Sites,$Configuration" @{ objectClass = 'server'; dNSHostName = "$($Name.ToLowerInvariant()).corp.contoso.com"; serverReference = "CN=$Name,OU=Sites,$Domain" }
        Add-TestLdapEntry $Server "CN=NTDS Settings,CN=$Name,CN=Servers,CN=Paris,CN=Sites,$Configuration" @{ objectClass = 'nTDSDSA'; options = $(if ($Name -eq 'DC1') { '1' } else { '0' }); invocationId = [guid]::NewGuid().ToByteArray(); hasMasterNCs = $Domain, $Configuration }
        Add-TestLdapEntry $Server "CN=$Name,OU=Sites,$Domain" @{ objectClass = 'computer'; sAMAccountName = "$Name`$"; userAccountControl = '532480'; primaryGroupID = '516'; operatingSystem = 'Windows Server 2025'; dNSHostName = "$($Name.ToLowerInvariant()).corp.contoso.com" }
    }
    # The schema: LDAP name, single valued, syntax
    foreach ($Line in @(
            'cn|TRUE|2.5.5.12', 'description|FALSE|2.5.5.12', 'displayName|TRUE|2.5.5.12', 'department|TRUE|2.5.5.12', 'title|TRUE|2.5.5.12', 'mail|TRUE|2.5.5.12', 'givenName|TRUE|2.5.5.12', 'sn|TRUE|2.5.5.12',
            'extensionAttribute1|TRUE|2.5.5.12', 'otherTelephone|FALSE|2.5.5.12', 'telephoneNumber|TRUE|2.5.5.12', 'servicePrincipalName|FALSE|2.5.5.12', 'sAMAccountName|TRUE|2.5.5.12', 'member|FALSE|2.5.5.1',
            'manager|TRUE|2.5.5.1', 'objectSid|TRUE|2.5.5.17', 'objectGUID|TRUE|2.5.5.10', 'thumbnailPhoto|TRUE|2.5.5.10', 'userCertificate|FALSE|2.5.5.10', 'userAccountControl|TRUE|2.5.5.9', 'primaryGroupID|TRUE|2.5.5.9',
            'pwdLastSet|TRUE|2.5.5.16', 'accountExpires|TRUE|2.5.5.16', 'lockoutTime|TRUE|2.5.5.16', 'whenCreated|TRUE|2.5.5.11', 'isDeleted|TRUE|2.5.5.8', 'objectClass|FALSE|2.5.5.2', 'name|TRUE|2.5.5.12', 'distinguishedName|TRUE|2.5.5.1',
            'nTSecurityDescriptor|TRUE|2.5.5.15', 'info|TRUE|2.5.5.12', 'msDS-AllowedToActOnBehalfOfOtherIdentity|TRUE|2.5.5.15', 'groupType|TRUE|2.5.5.9', 'mS-DS-ConsistencyGuid|TRUE|2.5.5.10')) {
        $Name, $Single, $Syntax = $Line -split '\|'
        Add-TestLdapEntry $Server "CN=$Name,CN=Schema,$Configuration" @{ objectClass = 'attributeSchema'; lDAPDisplayName = $Name; isSingleValued = $Single; attributeSyntax = $Syntax; systemOnly = 'FALSE' }
    }
    # The accounts
    $Paris = "OU=Paris,OU=Sites,$Domain"
    Add-TestLdapEntry $Server "CN=Domain Users,CN=Users,$Domain" @{ objectClass = 'group'; sAMAccountName = 'Domain Users'; groupType = '-2147483646'; objectSid = [GPOToolsSecurityDescriptor]::ConvertSidToBytes("$($Server.Sid)-513") }
    Add-TestLdapEntry $Server "CN=Alice Martin,$Paris" @{ objectClass = 'user'; sAMAccountName = 'amartin'; givenName = 'Alice'; sn = 'Martin'; mail = 'alice@contoso.com'; userPrincipalName = 'amartin@corp.contoso.com'; pwdLastSet = '134117966450000000'; lastLogonTimestamp = '134117966450000000'; accountExpires = '9223372036854775807'; department = 'IT' }
    Add-TestLdapEntry $Server "CN=Bob Durand,$Paris" @{ objectClass = 'user'; sAMAccountName = 'bdurand'; userAccountControl = '514'; 'msDS-User-Account-Control-Computed' = '16'; lockoutTime = '134117966450000000'; description = 'a (b) *' }
    Add-TestLdapEntry $Server "CN=PC1,$Paris" @{ objectClass = 'computer'; sAMAccountName = 'PC1$'; userAccountControl = '4096' }
    Add-TestLdapEntry $Server "CN=Ann Lee,$Paris" @{ objectClass = 'contact'; mail = 'ann@fabrikam.com' }
    Add-TestLdapEntry $Server "CN=Staff,$Paris" @{ objectClass = 'group'; sAMAccountName = 'Staff'; groupType = '-2147483646'; member = "CN=Alice Martin,$Paris", "CN=Ann Lee,$Paris" }
    Add-TestLdapEntry $Server "CN=Everybody,$Paris" @{ objectClass = 'group'; sAMAccountName = 'Everybody'; groupType = '-2147483644'; member = "CN=Staff,$Paris", "CN=PC1,$Paris" }
    $Server
}

# One value of repsFrom or repsTo (REPS_FROM, version 1), as a domain controller writes it.
function New-TestReplicationPartner {
    param([guid]$Partner, [guid]$Invocation, [int]$Failures, [long]$Success, [long]$Attempt, [int]$Result, [uint32]$Flags = 0x10000070, [long]$Usn = 4000, [string]$Address = 'partner._msdcs.corp.contoso.com')
    $Name = [System.Text.Encoding]::ASCII.GetBytes("$Address`0")
    $Bytes = [byte[]]::new(208 + 4 + $Name.Length)
    foreach ($Field in @(@(0, [uint32]1), @(8, [uint32]$Bytes.Length), @(12, [uint32]$Failures), @(16, $Success), @(24, $Attempt), @(32, [uint32]$Result), @(36, [uint32]208), @(40, [uint32](4 + $Name.Length)), @(44, $Flags), @(136, $Usn), @(152, $Usn), @(208, [uint32]$Name.Length))) {
        [BitConverter]::GetBytes($Field[1]).CopyTo($Bytes, $Field[0])
    }
    $Partner.ToByteArray().CopyTo($Bytes, 160)
    $Invocation.ToByteArray().CopyTo($Bytes, 176)
    $Name.CopyTo($Bytes, 212)
    , $Bytes
}

# What the policies, the sites, the trusts and the features need: added to the small domain.
function Add-TestLdapForest {
    param([hashtable]$Server)
    $Domain = $Server.Domain
    $Configuration = $Server.Configuration
    $Sites = "CN=Sites,$Configuration"
    foreach ($Line in @(
            'location|TRUE|2.5.5.12', 'managedBy|TRUE|2.5.5.1', 'options|TRUE|2.5.5.9', 'cost|TRUE|2.5.5.9', 'replInterval|TRUE|2.5.5.9', 'schedule|TRUE|2.5.5.10', 'siteList|FALSE|2.5.5.1', 'siteLinkList|FALSE|2.5.5.1',
            'siteObject|TRUE|2.5.5.1', 'fromServer|TRUE|2.5.5.1', 'enabledConnection|TRUE|2.5.5.8', 'uPNSuffixes|FALSE|2.5.5.12', 'msDS-PSOAppliesTo|FALSE|2.5.5.1', 'maxPwdAge|TRUE|2.5.5.16', 'trustAttributes|TRUE|2.5.5.9', 'msDS-HostServiceAccount|FALSE|2.5.5.1',
            'msDS-RevealOnDemandGroup|FALSE|2.5.5.1', 'msDS-NeverRevealGroup|FALSE|2.5.5.1', 'msDS-AllowedDNSSuffixes|FALSE|2.5.5.12')) {
        $Name, $Single, $Syntax = $Line -split '\|'
        Add-TestLdapEntry $Server "CN=$Name,CN=Schema,$Configuration" @{ objectClass = 'attributeSchema'; lDAPDisplayName = $Name; isSingleValued = $Single; attributeSyntax = $Syntax; systemOnly = 'FALSE' }
    }
    Add-TestLdapEntry $Server "DC=DomainDnsZones,$Domain" @{ objectClass = 'domainDNS' }
    # The password policies: the head of the domain (complexity, and a bit of its own), one PSO
    $Head = $Server.Entries[$Domain]
    foreach ($Pair in @(@('minPwdLength', '7'), @('pwdHistoryLength', '24'), @('pwdProperties', '9'), @('minPwdAge', '-864000000000'), @('maxPwdAge', '-36288000000000'), @('lockoutThreshold', '0'), @('lockoutDuration', '-18000000000'), @('lockOutObservationWindow', '-18000000000'))) {
        $Head[$Pair[0]] = [object[]]@($Pair[1])
    }
    $Container = "CN=Password Settings Container,CN=System,$Domain"
    Add-TestLdapEntry $Server $Container @{ objectClass = 'msDS-PasswordSettingsContainer'; allowedChildClassesEffective = 'msDS-PasswordSettings' }
    Add-TestLdapEntry $Server "CN=Admins,$Container" @{
        objectClass = 'msDS-PasswordSettings'; 'msDS-PasswordSettingsPrecedence' = '10'; 'msDS-MinimumPasswordLength' = '16'; 'msDS-PasswordHistoryLength' = '24'; 'msDS-PasswordComplexityEnabled' = 'TRUE'
        'msDS-PasswordReversibleEncryptionEnabled' = 'FALSE'; 'msDS-MinimumPasswordAge' = '-864000000000'; 'msDS-MaximumPasswordAge' = '-9223372036854775808'; 'msDS-LockoutThreshold' = '5'
        'msDS-LockoutDuration' = '-18000000000'; 'msDS-LockoutObservationWindow' = '-18000000000'; 'msDS-PSOAppliesTo' = "CN=Staff,OU=Paris,OU=Sites,$Domain"
    }
    # The sites: Paris has its settings (no topology between the sites, universal groups kept), Lyon has none
    $Settings = $Server.Entries["CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,$Sites"]
    Add-TestLdapEntry $Server "CN=NTDS Site Settings,CN=Paris,$Sites" @{ objectClass = 'nTDSSiteSettings'; options = '48'; interSiteTopologyGenerator = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,$Sites"; schedule = [GPOToolsReplicationSchedule]::new([byte]1).ToBytes() }
    Add-TestLdapEntry $Server "CN=Lyon,$Sites" @{ objectClass = 'site'; description = 'Lyon office' }
    Add-TestLdapEntry $Server "CN=Servers,CN=Lyon,$Sites" @{ objectClass = 'serversContainer' }
    Add-TestLdapEntry $Server "CN=Subnets,$Sites" @{ objectClass = 'subnetContainer' }
    Add-TestLdapEntry $Server "CN=10.1.0.0/16,CN=Subnets,$Sites" @{ objectClass = 'subnet'; siteObject = "CN=Paris,$Sites"; location = 'FR/Paris' }
    Add-TestLdapEntry $Server "CN=10.1.7.0/24,CN=Subnets,$Sites" @{ objectClass = 'subnet'; siteObject = "CN=Lyon,$Sites" }
    Add-TestLdapEntry $Server "CN=Inter-Site Transports,$Sites" @{ objectClass = 'interSiteTransportContainer' }
    foreach ($Name in 'IP', 'SMTP') { Add-TestLdapEntry $Server "CN=$Name,CN=Inter-Site Transports,$Sites" @{ objectClass = 'interSiteTransport'; options = '0' } }
    $Ip = "CN=IP,CN=Inter-Site Transports,$Sites"
    Add-TestLdapEntry $Server "CN=DEFAULTIPSITELINK,$Ip" @{ objectClass = 'siteLink'; siteList = "CN=Paris,$Sites"; cost = '100'; replInterval = '180'; options = '1' }
    Add-TestLdapEntry $Server "CN=Paris-Lyon,$Ip" @{ objectClass = 'siteLink'; siteList = "CN=Paris,$Sites", "CN=Lyon,$Sites"; cost = '200'; replInterval = '60' }
    Add-TestLdapEntry $Server "CN=Bridge,$Ip" @{ objectClass = 'siteLinkBridge'; siteLinkList = "CN=DEFAULTIPSITELINK,$Ip", "CN=Paris-Lyon,$Ip" }
    Add-TestLdapEntry $Server "CN=11111111-2222-3333-4444-555555555555,CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites" @{
        objectClass = 'nTDSConnection'; fromServer = "CN=NTDS Settings,CN=DC1,CN=Servers,CN=Paris,$Sites"; options = '1'; enabledConnection = 'TRUE'; schedule = [GPOToolsReplicationSchedule]::new([byte]1).ToBytes()
        'mS-DS-ReplicatesNCReason' = "B:8:00000001:$Domain", "B:8:00000002:$Configuration"
    }
    $Server.Entries["CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites"]['hasPartialReplicaNCs'] = [object[]]@($Configuration)
    # The state of the replication of the domain controller that answers: DC1, from DC2
    $Partner = [guid]::new([byte[]]$Server.Entries["CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites"]['objectGUID'][0])
    $Invocation = [guid]::new([byte[]]$Server.Entries["CN=NTDS Settings,CN=DC2,CN=Servers,CN=Paris,$Sites"]['invocationId'][0])
    # 2026-01-02 03:04:05 UTC, in seconds since 1601
    $Now = 13411796645
    $Head['repsFrom'] = ConvertTo-TestLdapValue (New-TestReplicationPartner -Partner $Partner -Invocation $Invocation -Failures 3 -Success $Now -Attempt ($Now + 60) -Result 8524)
    $Head['repsTo'] = ConvertTo-TestLdapValue (New-TestReplicationPartner -Partner ([guid]::NewGuid()) -Invocation ([guid]::Empty) -Failures 0 -Success 0 -Attempt 0 -Result 0 -Flags 0x10)
    $Vector = [System.Collections.Generic.List[byte]]::new()
    foreach ($Number in 2, 0, 1, 0) { $Vector.AddRange([BitConverter]::GetBytes([uint32]$Number)) }
    $Vector.AddRange($Invocation.ToByteArray())
    foreach ($Number in 5000, $Now) { $Vector.AddRange([BitConverter]::GetBytes([long]$Number)) }
    $Head['replUpToDateVector'] = ConvertTo-TestLdapValue $Vector.ToArray()
    # The recycle bin, enabled in the forest; a trust; two service accounts
    $Services = "CN=Services,$Configuration"
    foreach ($Name in $Services, "CN=Windows NT,$Services", "CN=Directory Service,CN=Windows NT,$Services", "CN=Optional Features,CN=Directory Service,CN=Windows NT,$Services") { Add-TestLdapEntry $Server $Name @{ objectClass = 'container' } }
    Add-TestLdapEntry $Server "CN=Recycle Bin Feature,CN=Optional Features,CN=Directory Service,CN=Windows NT,$Services" @{
        objectClass = 'msDS-OptionalFeature'; 'msDS-OptionalFeatureFlags' = '1'; 'msDS-OptionalFeatureGUID' = ([guid]'766ddcd8-acd0-445e-f3b9-a7f9b6744f2a').ToByteArray(); 'msDS-RequiredForestBehaviorVersion' = '4'
        'msDS-EnabledFeatureBL' = "CN=Partitions,$Configuration", $Settings['distinguishedName'][0]
    }
    Add-TestLdapEntry $Server "CN=fabrikam.com,CN=System,$Domain" @{ objectClass = 'trustedDomain'; trustPartner = 'fabrikam.com'; flatName = 'FABRIKAM'; trustDirection = '3'; trustType = '2'; trustAttributes = '24' }
    Add-TestLdapEntry $Server "CN=Managed Service Accounts,$Domain" @{ objectClass = 'container' }
    Add-TestLdapEntry $Server "CN=svc-web,CN=Managed Service Accounts,$Domain" @{ objectClass = 'msDS-GroupManagedServiceAccount'; sAMAccountName = 'svc-web$'; userAccountControl = '4096'; objectSid = [GPOToolsSecurityDescriptor]::ConvertSidToBytes("$($Server.Sid)-2001"); dNSHostName = 'web.corp.contoso.com'; 'msDS-ManagedPasswordInterval' = '30' }
    Add-TestLdapEntry $Server "CN=svc-old,CN=Managed Service Accounts,$Domain" @{ objectClass = 'msDS-ManagedServiceAccount'; sAMAccountName = 'svc-old$'; userAccountControl = '4096'; objectSid = [GPOToolsSecurityDescriptor]::ConvertSidToBytes("$($Server.Sid)-2002"); 'msDS-HostServiceAccountBL' = "CN=PC1,OU=Paris,OU=Sites,$Domain" }
    $Server.Entries["CN=PC1,OU=Paris,OU=Sites,$Domain"]['msDS-HostServiceAccount'] = [object[]]@("CN=svc-old,CN=Managed Service Accounts,$Domain")
}

# Everyone may read: owner BUILTIN\Administrators, one entry.
function New-TestLdapDescriptor {
    $Owner = [GPOToolsSecurityDescriptor]::ConvertSidToBytes('S-1-5-32-544')
    $Ace = [GPOToolsAce]::new([GPOToolsAce]::AccessAllowed, 0, 0x20094, 'S-1-5-11', [guid]::Empty).ToBytes()
    , [byte[]](@(1, 0, 4, 0x80) + [BitConverter]::GetBytes([uint32]20) + @(0, 0, 0, 0, 0, 0, 0, 0) + [BitConverter]::GetBytes([uint32](20 + $Owner.Length)) + $Owner + @(4, 0) + [BitConverter]::GetBytes([uint16](8 + $Ace.Length)) + @(1, 0, 0, 0) + $Ace)
}

function New-TestLdapError {
    param([string]$Code, [string]$Detail = 'test')
    $Problem = [System.Exception]::new($Code)
    $Problem | Add-Member -NotePropertyName Response -NotePropertyValue ([pscustomobject]@{ ResultCode = $Code; ErrorMessage = "0000052D: $Detail" })
    $Problem
}

# Answers a request as a domain controller would: a search from its entries, a change made to them.
function Invoke-TestLdapRequest {
    param([hashtable]$Server, [object]$Request)
    $Kind = $Request.GetType().Name -replace 'Request$', ''
    $Dn = "$($Request.DistinguishedName)"
    if ($Kind -eq 'Search') {
        $Server.Searches.Add([pscustomobject]@{ Base = $Dn; Scope = "$($Request.Scope)"; Filter = $Request.Filter; Attribute = @($Request.Attributes) })
        if (-not $Server.Entries.Contains($Dn)) { throw (New-TestLdapError 'NoSuchObject') }
        $Filter = [GPOToolsLdapFilter]::Parse($Request.Filter)
        $Asked = @($Request.Attributes)
        $Size = @($Request.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.PageResultRequestControl] } | ForEach-Object { $_.PageSize })
        $Found = @(foreach ($Name in @($Server.Entries.Keys)) {
                $In = switch ("$($Request.Scope)") {
                    'Base' { $Name -eq $Dn }
                    'OneLevel' { $Name -and [GPOToolsDirectory]::GetParentDistinguishedName($Name) -eq $Dn }
                    default { $Name -eq $Dn -or $Name.EndsWith(",$Dn", [System.StringComparison]::OrdinalIgnoreCase) }
                }
                if (-not $In) { continue }
                # Another naming context is not searched from the domain.
                if ("$($Request.Scope)" -ne 'Base' -and $Dn -eq $Server.Domain -and $Name.EndsWith($Server.Configuration, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                $Values = [System.Collections.Generic.Dictionary[string, object[]]]::new($Server.Entries[$Name], [System.StringComparer]::OrdinalIgnoreCase)
                $Groups = @(foreach ($Other in $Server.Entries.Keys) { if ($Server.Entries[$Other].ContainsKey('member') -and $Name -in $Server.Entries[$Other]['member']) { $Other } })
                if ($Groups.Count) { $Values['memberOf'] = [object[]]$Groups }
                if (-not $Filter.Test($Values)) { continue }
                if ($Name -and -not $Values.ContainsKey('nTSecurityDescriptor')) { $List = [System.Collections.Generic.List[object]]::new(); $List.Add((New-TestLdapDescriptor)); $Values['nTSecurityDescriptor'] = $List.ToArray() }
                # What the account of the connection may change: a policy is read only without it.
                if ($Values.ContainsKey('objectClass') -and $Values['objectClass'] -contains 'msDS-PasswordSettings') { $Values['allowedAttributesEffective'] = [object[]]@('msDS-MinimumPasswordLength', 'msDS-PSOAppliesTo', 'msDS-PasswordSettingsPrecedence') }
                $Attributes = @{}
                foreach ($Attribute in $Values.Keys) {
                    $IsHidden = $Attribute -in 'nTSecurityDescriptor', 'msDS-User-Account-Control-Computed'
                    if ($Attribute -in $Asked -or (-not $IsHidden -and ($Asked -contains '*' -or -not $Asked.Count))) { $Attributes[$Attribute] = [System.DirectoryServices.Protocols.DirectoryAttribute]::new($Attribute, [object[]]$Values[$Attribute]) }
                }
                $Attributes['AttributeNames'] = @($Attributes.Keys)
                [pscustomobject]@{ DistinguishedName = $Name; Attributes = $Attributes }
            })
        # One page after the other, by a cookie that is a position.
        $Controls = @()
        if ($Size.Count) {
            $Page = @($Request.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.PageResultRequestControl] })[0]
            $From = if ($Page.Cookie.Length) { [BitConverter]::ToInt32($Page.Cookie, 0) } else { 0 }
            $Left = $From + $Page.PageSize -lt $Found.Count
            $Found = @($Found | Select-Object -Skip $From -First $Page.PageSize)
            $Answer = [System.Runtime.CompilerServices.RuntimeHelpers]::GetUninitializedObject([System.DirectoryServices.Protocols.PageResultResponseControl])
            $Field = [System.DirectoryServices.Protocols.PageResultResponseControl].GetFields('NonPublic, Instance') | Where-Object { $_.FieldType -eq [byte[]] } | Select-Object -First 1
            $Field.SetValue($Answer, [byte[]]$(if ($Left) { [BitConverter]::GetBytes($From + $Page.PageSize) } else { @() }))
            $Controls = @($Answer)
        }
        return [pscustomobject]@{ Entries = $Found; Controls = $Controls }
    }
    $Change = [pscustomobject]@{ Kind = $Kind; DistinguishedName = $Dn; Attribute = [ordered]@{}; Operation = [ordered]@{}; NewDistinguishedName = ''; Recursive = $false }
    $Read = { param($Attribute) $List = [System.Collections.Generic.List[object]]::new(); for ($i = 0; $i -lt $Attribute.Count; $i++) { $List.Add($Attribute[$i]) }; , $List }
    if ($Kind -eq 'Add') { foreach ($Attribute in $Request.Attributes) { $Change.Attribute[$Attribute.Name] = (& $Read $Attribute).ToArray() } }
    if ($Kind -eq 'Modify') { foreach ($Attribute in $Request.Modifications) { $Change.Attribute[$Attribute.Name] = (& $Read $Attribute).ToArray(); $Change.Operation[$Attribute.Name] = "$($Change.Operation[$Attribute.Name])$($Attribute.Operation)" } }
    if ($Kind -eq 'ModifyDN') { $Change.NewDistinguishedName = "$($Request.NewName),$($Request.NewParentDistinguishedName)" }
    if ($Kind -eq 'Delete') { $Change.Recursive = @($Request.Controls | Where-Object { $_ -is [System.DirectoryServices.Protocols.TreeDeleteControl] }).Count -gt 0 }
    $Server.Requests.Add($Change)
    if ($Server.Refuse.ContainsKey($Kind)) { throw (New-TestLdapError $Server.Refuse[$Kind]) }
    if ($Kind -eq 'Add') {
        if ($Server.Entries.Contains($Dn)) { throw (New-TestLdapError 'EntryAlreadyExists') }
        if (-not $Server.Entries.Contains([GPOToolsDirectory]::GetParentDistinguishedName($Dn))) { throw (New-TestLdapError 'NoSuchObject') }
        Add-TestLdapEntry $Server $Dn $Change.Attribute
        return
    }
    if (-not $Server.Entries.Contains($Dn)) { throw (New-TestLdapError 'NoSuchObject') }
    if ($Kind -eq 'Modify') {
        foreach ($Attribute in $Request.Modifications) {
            $Values = & $Read $Attribute
            $Entry = $Server.Entries[$Dn]
            if ($Attribute.Name -eq 'unicodePwd') { continue }
            $Now = [System.Collections.Generic.List[object]]::new()
            if ("$($Attribute.Operation)" -ne 'Replace' -and $Entry.ContainsKey($Attribute.Name)) { foreach ($Value in $Entry[$Attribute.Name]) { $Now.Add($Value) } }
            if ("$($Attribute.Operation)" -eq 'Delete') {
                # No value: all of them. Bytes are compared byte for byte.
                if (-not $Values.Count) { $Now.Clear() }
                foreach ($Value in $Values) { $At = $Now.FindIndex([Predicate[object]] { param($Each) Test-PSGPOEntryValueEqual -Left $Each -Right $Value }); if ($At -lt 0) { throw (New-TestLdapError 'NoSuchAttribute') }; $Now.RemoveAt($At) }
            } else { foreach ($Value in $Values) { $Now.Add($Value) } }
            if ($Now.Count) { $Entry[$Attribute.Name] = $Now.ToArray() } else { $null = $Entry.Remove($Attribute.Name) }
        }
        return
    }
    $Below = @($Server.Entries.Keys | Where-Object { $_ -and $_.EndsWith(",$Dn", [System.StringComparison]::OrdinalIgnoreCase) })
    if ($Kind -eq 'Delete') {
        if ($Below.Count -and -not $Change.Recursive) { throw (New-TestLdapError 'NotAllowedOnNonLeaf') }
        foreach ($Name in @($Below) + $Dn) { $Server.Entries.Remove($Name) }
        return
    }
    foreach ($Name in @($Dn) + $Below) {
        $New = $Name.Substring(0, $Name.Length - $Dn.Length) + $Change.NewDistinguishedName
        $Entry = $Server.Entries[$Name]
        $Entry['distinguishedName'] = [object[]]@($New)
        $Entry['name'] = [object[]]@([GPOToolsDirectory]::GetRdnValue($New))
        $Server.Entries.Remove($Name)
        $Server.Entries[$New] = $Entry
        foreach ($Other in $Server.Entries.Values) { if ($Other.ContainsKey('member')) { $Other['member'] = [object[]][string[]]@(foreach ($Each in $Other['member']) { if ($Each -eq $Name) { $New } else { $Each } }) } }
    }
}

# A connection to the server: SendRequest and Dispose.
function New-TestLdapConnection {
    param([hashtable]$Server)
    $Connection = [pscustomobject]@{ Server = $Server }
    $Connection | Add-Member -MemberType ScriptMethod -Name Dispose -Value { }
    $Connection | Add-Member -MemberType ScriptMethod -Name SendRequest -Value { param($Request) Invoke-TestLdapRequest -Server $this.Server -Request $Request }
    $Connection
}

# The directory the commands work with: its containers were read before (ContainersRead), when the
# domain had none, as if all of them were made since.
function Get-TestLdapDirectory {
    param([hashtable]$Server)
    $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', $Server.Domain, 'dc1.corp.contoso.com', 'Samba AD')
    $Directory.NetBiosName = 'CORP'
    $Directory.ContainersRead = $true
    $Directory
}
