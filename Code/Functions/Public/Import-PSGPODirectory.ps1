function Import-PSGPODirectory {
    <#
    .SYNOPSIS
        Reads a domain, its OUs, GPOs, GPO links and objects from a JSON description.
    .DESCRIPTION
        The directory is described in a JSON file instead of being read from Active Directory: for
        the tests, a demonstration of the consoles, a domain not reachable. The changes made in the
        consoles (new GPOs, new links, new objects) stay in memory.

        JSON format:
            domain               DNS name of the domain (required)
            netBiosName          NetBIOS name of the domain (CORP)
            domainSid            SID of the domain: the SIDs of the objects given by their rid
            description          description of the domain
            gpos                 [ { name (required), id, userVersion, computerVersion,
                                 userEnabled, computerEnabled } ]
            links                links of the domain, by link order (1 first): either the GPO name
                                 or { gpo, enabled, enforced }
            containers           containers below the domain: [ { name (required), kind
                                 (Container, the default, or Builtin), description, advanced,
                                 objects } ]
            organizationalUnits  [ { name (required), description, blockInheritance, links,
                                 organizationalUnits, objects } ]
            objects              the objects of a container: [ { class (required: user, group,
                                 computer or contact), name (required), description, rid or sid,
                                 advanced, and by class:
                                 user: samAccountName, userPrincipalName, displayName, givenName,
                                 surname, mail, disabled, locked, passwordNeverExpires, memberOf;
                                 group: samAccountName, scope (Global, DomainLocal, Universal),
                                 security (true by default), builtin, mail, managedBy, memberOf;
                                 computer: samAccountName, dnsHostName, operatingSystem,
                                 operatingSystemVersion, disabled, domainController, memberOf,
                                 laps: { kind (Windows, the default, or Legacy), account,
                                 password, updated, expiration (ISO 8601 times), encrypted,
                                 history (the passwords kept before: [ { password, updated } ]) };
                                 contact: displayName, givenName, surname, mail, memberOf } ]
            passwordPolicy       the password policy of the domain: { minPasswordLength,
                                 passwordHistoryCount, complexityEnabled,
                                 reversibleEncryptionEnabled, minPasswordAgeDays,
                                 maxPasswordAgeDays, lockoutThreshold, lockoutDurationMinutes,
                                 lockoutObservationWindowMinutes }; those of a new domain by default
            passwordPolicies     the fine-grained password policies (PSO): [ { name (required),
                                 precedence (required), id, the settings of passwordPolicy,
                                 description, protectedFromAccidentalDeletion, appliesTo (account
                                 names or distinguished names of users and groups) } ]
            lapsSchema           the LAPS the schema has: [ Windows, Legacy ]; none by default
            dns                  the DNS zones integrated in Active Directory: { zones: [ { name,
                                 partition (Domain, the default, Forest or Legacy), dynamicUpdate
                                 (None, NonsecureAndSecure, Secure: the default), aging { enabled,
                                 noRefreshHours, refreshHours }, records: [ { name (@ for the
                                 zone), type (A, AAAA, CNAME, MX, NS, PTR, SRV, TXT, SOA...), data
                                 (the address or the host), ttl, timestamp (ISO 8601: a dynamic
                                 record; static without), preference (MX), priority, weight, port
                                 (SRV), text (TXT), and for the SOA serial, primaryServer,
                                 responsiblePerson, refresh, retry, expire, minimumTtl } ] } ] }
            sites                the topology of the replication, as Active Directory Sites and
                                 Services shows it: { sites: [ { name, description, location,
                                 universalGroupCaching, servers: [ { name, computer (the name of its
                                 computer object), dnsHostName, description, domainController (true
                                 by default), globalCatalog, readOnly, bridgehead (IP, SMTP),
                                 connections: [ { name, from (a server), generated, enabled (true
                                 by default), description, schedule } ] } ] } ], subnets: [ { name
                                 (10.1.0.0/16), site, description, location } ], transports: { IP:
                                 { bridgeAllSiteLinks, ignoreSchedules }, SMTP: {...} }, siteLinks:
                                 [ { name, transport (IP, the default, or SMTP), sites, cost (100),
                                 replicationInterval (minutes: 180), changeNotification,
                                 description, schedule } ], siteLinkBridges: [ { name, transport,
                                 siteLinks, description } ] }; a schedule is { default (the
                                 quarters of each hour it replicates in, 0 to 15: 15), hours: [ {
                                 days (0 Sunday to 6 Saturday), from, to (hours UTC), value } ] }.
                                 Without it, one site, Default-First-Site-Name, with the domain
                                 controllers, in the site link DEFAULTIPSITELINK. A site takes
                                 links as well, as those of the domain: read only. The sites
                                 alone are a list: [ { name (required), links } ]
            owner, permissions, inheritanceDisabled
                                 the permissions of the domain (at the top), of a container, an
                                 organizational unit or an object (in its entry): its owner (an
                                 account; Domain Admins by default), whether it does not inherit
                                 those of its container, and its own entries: [ { principal (an
                                 account name, DOMAIN\name, a well-known name or a SID), type
                                 (Allow, the default, or Deny), rights (GenericAll, GenericRead,
                                 GenericWrite, CreateChild, DeleteChild, ListChildren, Self,
                                 ReadProperty, WriteProperty, DeleteTree, ListObject,
                                 ControlAccess, Delete, ReadControl, WriteDacl, WriteOwner),
                                 objectType (a class, attribute, property set, extended right or
                                 validated write: its name or GUID), appliesTo (This, the
                                 default, ThisAndDescendants, Descendants, Children,
                                 ThisAndChildren), inheritedObjectType (the class of the
                                 descendants it applies to) } ]; the entries of the containers
                                 above are inherited as a domain controller does

        Three samples are shipped with the module, in Samples: Directory.sample.json (the GPOs),
        UsersAndComputers.sample.json (the objects, the DNS, the DHCP, the sites) and
        PasswordPolicy.sample.json (the password policies).
    .PARAMETER Path
        Path of the JSON file.
    .EXAMPLE
        $Directory = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HGPM).Path) 'Samples' 'Directory.sample.json')
        Show-GPOManagerAvalonia -Directory $Directory
    .EXAMPLE
        $Directory = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HGPM).Path) 'Samples' 'UsersAndComputers.sample.json')
        Show-UsersAndComputersAvalonia -Directory $Directory
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/import-psgpodirectory/
    #>
    [CmdletBinding()]
    [OutputType([GPOToolsDirectory])]
    Param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $data = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable -ErrorAction Stop
    if (-not $data.domain) { throw "'$Path': the 'domain' property is required." }
    $directory = [GPOToolsDirectory]::new($data.domain)
    $directory.Source = "JSON file $((Resolve-Path -LiteralPath $Path).Path), changes in memory"
    $directory.NetBiosName = "$($data.netBiosName)"
    $root = $directory.GetRootContainer()
    $root.Description = "$($data.description)"
    $root.MemorySecurity = ConvertFrom-PSGPOMemorySecurityEntry -Entry $data

    foreach ($entry in @($data.gpos)) {
        if ($null -eq $entry) { continue }
        if (-not $entry.name) { throw "'$Path': every GPO needs a 'name'." }
        $gpo = $directory.AddGpo($entry.name, $(if ($entry.id) { [guid]$entry.id } else { [guid]::Empty }))
        $gpo.Version = ([int]$entry.userVersion -shl 16) -bor ([int]$entry.computerVersion -band 0xFFFF)
        if ($entry.userEnabled -eq $false) { $gpo.Flags = $gpo.Flags -bor 1 }
        if ($entry.computerEnabled -eq $false) { $gpo.Flags = $gpo.Flags -bor 2 }
    }

    # The links of the domain or of an organizational unit.
    $addLinks = {
        param([GPOToolsSom]$Som, $Entries)
        foreach ($entry in @($Entries)) {
            if ($null -eq $entry) { continue }
            $name = if ($entry -is [string]) { $entry } else { $entry.gpo }
            $gpo = $directory.FindGpo($name)
            if (-not $gpo) { throw "'$Path': $($Som.Name) is linked to '$name', which is not in 'gpos'." }
            $link = $directory.NewLink($Som, $gpo)
            if ($entry -isnot [string]) {
                if ($entry.enabled -eq $false) { $link.Enabled = $false }
                if ($entry.enforced) { $link.Enforced = $true }
            }
        }
    }

    # An object of a container, as Get-PSGPODirectory reads one: its GUID from its DN (the same at
    # each import), its SID from the SID of the domain and its rid.
    $addObjects = {
        param($Parent, $Entries)
        foreach ($entry in @($Entries)) {
            if (-not $entry) { continue }
            if (-not $entry.name) { throw "'$Path': an object of $($Parent.DistinguishedName) has no name." }
            $class = "$($entry.class)"
            $object = switch ($class) {
                'user' { [GPOToolsUser]::new() }
                'group' { [GPOToolsGroup]::new() }
                'computer' { [GPOToolsComputer]::new() }
                'contact' { [GPOToolsContact]::new() }
                default { throw "'$Path': the object '$($entry.name)' is of class '$class': user, group, computer or contact." }
            }
            $object.Name = $entry.name
            $object.ObjectClass = $class
            $object.DistinguishedName = 'CN={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($entry.name), $Parent.DistinguishedName
            $object.Description = "$($entry.description)"
            $object.IsAdvanced = [bool]$entry.advanced
            $object.ObjectGuid = [guid]::new([System.Security.Cryptography.MD5]::HashData([System.Text.Encoding]::UTF8.GetBytes($object.DistinguishedName.ToLowerInvariant()))).ToString()
            if ($entry.sid) { $object.ObjectSid = "$($entry.sid)" } elseif ($entry.rid -and $data.domainSid) { $object.ObjectSid = "$($data.domainSid)-$($entry.rid)" }
            # The keys of the file are those of the properties, in camel case (displayName): the
            # table of ConvertFrom-Json -AsHashtable tells the case apart.
            if ($object -is [GPOToolsContact]) {
                foreach ($name in 'DisplayName', 'GivenName', 'Surname', 'Mail') { $object.$name = "$($entry[$name.Substring(0, 1).ToLowerInvariant() + $name.Substring(1)])" }
            } else {
                $object.SamAccountName = if ($entry.samAccountName) { "$($entry.samAccountName)" } else { $entry.name }
            }
            $object.MemberOf = [string[]]@($entry.memberOf | Where-Object { $_ })
            $object.MemorySecurity = ConvertFrom-PSGPOMemorySecurityEntry -Entry $entry
            if ($object -is [GPOToolsUser]) {
                foreach ($name in 'UserPrincipalName', 'DisplayName', 'GivenName', 'Surname', 'Mail') { $object.$name = "$($entry[$name.Substring(0, 1).ToLowerInvariant() + $name.Substring(1)])" }
                # NORMAL_ACCOUNT, ACCOUNTDISABLE, DONT_EXPIRE_PASSWORD
                $object.UserAccountControl = 0x200 -bor $(if ($entry.disabled) { 0x2 } else { 0 }) -bor $(if ($entry.passwordNeverExpires) { 0x10000 } else { 0 })
                $object.IsDisabled = [bool]$entry.disabled
                $object.PasswordNeverExpires = [bool]$entry.passwordNeverExpires
                if ($entry.locked) { $object.LockoutTime = [datetime]::UtcNow.AddMinutes(-5) }
                $object.PrimaryGroupId = 513
            } elseif ($object -is [GPOToolsComputer]) {
                foreach ($name in 'DnsHostName', 'OperatingSystem', 'OperatingSystemVersion') { $object.$name = "$($entry[$name.Substring(0, 1).ToLowerInvariant() + $name.Substring(1)])" }
                # WORKSTATION_TRUST_ACCOUNT, or SERVER_TRUST_ACCOUNT and TRUSTED_FOR_DELEGATION for a domain controller
                $object.UserAccountControl = $(if ($entry.domainController) { 0x82000 } else { 0x1000 }) -bor $(if ($entry.disabled) { 0x2 } else { 0 })
                $object.IsDisabled = [bool]$entry.disabled
                $object.IsDomainController = [bool]$entry.domainController
                $object.PrimaryGroupId = if ($entry.domainController) { 516 } else { 515 }
                # Its LAPS password, kept in memory as a domain controller keeps it.
                if ($entry.laps) {
                    $laps = $entry.laps
                    $kind = if ($laps.kind) { "$($laps.kind)" } else { 'Windows' }
                    if ($kind -notin 'Windows', 'Legacy') { throw "'$Path': the LAPS of the computer '$($entry.name)' is of kind ${kind}: Windows or Legacy." }
                    $object.LapsKind = $kind
                    $object.LapsExpirationTime = if ($laps.expiration) { ([datetime]$laps.expiration).ToUniversalTime() }
                    $object.LapsData = @{
                        Account = "$($laps.account)"; Password = "$($laps.password)"; Encrypted = [bool]$laps.encrypted
                        History = @(foreach ($old in @($laps.history | Where-Object { $_ })) { @{ Password = "$($old.password)"; Updated = $(if ($old.updated) { ([datetime]$old.updated).ToUniversalTime() }) } })
                        Updated = if ($laps.updated) { ([datetime]$laps.updated).ToUniversalTime() }
                    }
                }
            } elseif ($object -is [GPOToolsGroup]) {
                $scope = if ($entry.scope) { "$($entry.scope)" } else { 'Global' }
                $type = switch ($scope) {
                    'Global' { 0x2 }
                    'DomainLocal' { 0x4 }
                    'Universal' { 0x8 }
                    default { throw "'$Path': the group '$($entry.name)' has the scope '$scope': Global, DomainLocal or Universal." }
                }
                if ($entry.security -ne $false) { $type = $type -bor 0x80000000 }
                if ($entry.builtin) { $type = $type -bor 0x1 }
                $object.SetGroupType([int]$type)
                $object.Mail = "$($entry.mail)"
                $object.ManagedBy = "$($entry.managedBy)"
            }
            $null = $directory.AddObject($object)
        }
    }

    foreach ($entry in @($data.containers)) {
        if (-not $entry) { continue }
        if (-not $entry.name) { throw "'$Path': a container has no name." }
        $kind = if ($entry.kind) { [GPOToolsContainerKind]$entry.kind } else { [GPOToolsContainerKind]::Container }
        if ($kind -notin [GPOToolsContainerKind]::Container, [GPOToolsContainerKind]::Builtin) { throw "'$Path': the container '$($entry.name)' is of kind ${kind}: Container or Builtin." }
        $container = $directory.AddContainer($root, $entry.name, ('CN={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($entry.name), $root.DistinguishedName), $kind)
        $container.Description = "$($entry.description)"
        $container.IsAdvanced = [bool]$entry.advanced
        $container.MemorySecurity = ConvertFrom-PSGPOMemorySecurityEntry -Entry $entry
        & $addObjects $container $entry.objects
    }
    # The OUs and the OUs below them: each one a container of Users and Computers, and a container
    # the GPOs are linked to.
    $add = {
        param([GPOToolsContainer]$Parent, [GPOToolsSom]$ParentSom, $Entries)
        foreach ($entry in @($Entries)) {
            if (-not $entry) { continue }
            if (-not $entry.name) { throw "'$Path': every organizational unit needs a 'name'." }
            $unit = $directory.AddOrganizationalUnit($Parent, $entry.name)
            $unit.Description = "$($entry.description)"
            $unit.MemorySecurity = ConvertFrom-PSGPOMemorySecurityEntry -Entry $entry
            $som = $directory.AddOrganizationalUnit($ParentSom, $entry.name)
            $som.BlockInheritance = [bool]$entry.blockInheritance
            & $addLinks $som $entry.links
            & $addObjects $unit $entry.objects
            & $add $unit $som $entry.organizationalUnits
        }
    }
    & $addLinks $directory.Domain $data.links
    & $add $root $directory.Domain $data.organizationalUnits
    $directory.SortContainers()
    # The password policy of the domain and its PSOs, read when they are asked for
    # (Get-PSGPOPasswordPolicyStore): once the accounts they apply to are there.
    if ($data.passwordPolicy -or $data.passwordPolicies) {
        $directory.PasswordPolicyData = @{ Domain = $data.passwordPolicy; Policies = @($data.passwordPolicies) }
    }
    try { Import-PSGPOMemoryDnsData -Directory $directory -Data $data.dns } catch { throw "'$Path': $($_.Exception.Message)" }
    try { Import-PSGPOMemoryDhcpData -Directory $directory -Data $data.dhcp } catch { throw "'$Path': $($_.Exception.Message)" }
    # The sites: those of the GPO view, read only, their links set as a domain controller gives them,
    # and the topology of the replication. A list alone names the sites: the other parts of the
    # topology are those of a new forest.
    $topology = $data.sites
    $sites = @(if ($topology -is [System.Collections.IDictionary]) { $topology.sites } else { $topology } )
    foreach ($entry in $sites) {
        if ($null -eq $entry) { continue }
        if (-not $entry.name) { throw "'$Path': every site needs a 'name'." }
        $site = $directory.AddSite($entry.name, "CN=$($entry.name),CN=Sites,CN=Configuration,$($root.DistinguishedName)")
        foreach ($linkEntry in @($entry.links)) {
            if ($null -eq $linkEntry) { continue }
            $name = if ($linkEntry -is [string]) { $linkEntry } else { $linkEntry.gpo }
            $gpo = $directory.FindGpo($name)
            if (-not $gpo) { throw "'$Path': the site $($entry.name) is linked to '$name', which is not in 'gpos'." }
            $link = [GPOToolsGpoLink]::new()
            $link.GpoDistinguishedName = $gpo.DistinguishedName
            $link.Gpo = $gpo
            $link.Order = $site.Links.Count + 1
            if ($linkEntry -isnot [string]) { $link.Enabled = $linkEntry.enabled -ne $false; $link.Enforced = [bool]$linkEntry.enforced }
            $site.Links.Add($link)
        }
    }
    if ($topology -and $topology -isnot [System.Collections.IDictionary]) {
        $names = @($sites | Where-Object { $_ } | ForEach-Object { $_.name })
        $topology = @{ sites = $sites; siteLinks = @(@{ name = 'DEFAULTIPSITELINK'; sites = $names }) }
    }
    try { Import-PSGPOMemorySiteData -Directory $directory -Data $topology } catch { throw "'$Path': $($_.Exception.Message)" }
    $directory.LapsSchema = [string[]]@($data.lapsSchema | Where-Object { $_ } | ForEach-Object { "$_" })
    foreach ($kind in $directory.LapsSchema) { if ($kind -notin 'Windows', 'Legacy') { throw "'$Path': the LAPS of the schema is of kind ${kind}: Windows or Legacy." } }
    # A directory in memory has no configuration of its own: the defaults.
    Use-PSGPODomainConfiguration -Directory $directory
    $directory
}
