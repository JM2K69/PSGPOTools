<#
    The sites, the subnets, the site links, the bridges and the connections of the replication for
    the commands of the ActiveDirectory module of HGPM: what their properties read beside their own
    entry (the NTDS Site Settings of a site, where the object is), and their changes.

    A change is a plan of HGPM (Get-PSGPOSetReplicationSitePlan...): checked against the topology,
    written in order, undone when a part is refused, asked to the add-ons and in the audit log. What
    Microsoft's parameters change and HGPM's do not (the options of a site, an attribute given by
    its LDAP name) is added to that plan. The class tables are in PSGPOActiveDirectoryObject.ps1.
#>

# The attributes of the NTDS Site Settings of a site the commands read and change
$script:PSGPOSiteSettingAttribute = @('objectClass', 'options', 'interSiteTopologyGenerator', 'schedule', 'msDS-Preferred-GC-Site')

# A schedule as HGPM has it, from what a script gives: the one another command returned, an
# ActiveDirectorySchedule of .NET (Windows), a number, a hashtable or bytes.
function ConvertTo-PSGPOReplicationSchedule {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationSchedule])]
    param([AllowNull()] [object]$Schedule)

    if ($null -eq $Schedule) { return $null }
    # 7 days, 24 hours, 4 quarters: the array itself, or the object of .NET that has it
    if ($Schedule -is [bool[, , ]]) { $raw = $Schedule }
    else {
        $property = $Schedule.PSObject.Properties['RawSchedule']
        if (-not $property) { return (Resolve-PSGPOReplicationSchedule -Schedule $Schedule) }
        $raw = $property.Value
    }
    $converted = [GPOToolsReplicationSchedule]::new([byte]0)
    if ($null -eq $raw) { return $converted }
    for ($day = 0; $day -lt 7; $day++) {
        for ($hour = 0; $hour -lt 24; $hour++) {
            $value = 0
            for ($quarter = 0; $quarter -lt 4; $quarter++) { if ($raw[$day, $hour, $quarter]) { $value = $value -bor (1 -shl $quarter) } }
            $converted.SetHour($day, $hour, [byte]$value)
        }
    }
    $converted
}

# The schedule a command returns, from the value of its attribute: Microsoft's type on Windows, the
# one of HGPM elsewhere (.NET has none there). $null for one that cannot be read, said in a warning.
function ConvertFrom-PSGPOReplicationSchedule {
    [CmdletBinding()]
    param([AllowNull()] [object]$Value, [string]$DistinguishedName)

    if ($Value -isnot [byte[]]) { return $null }
    try { $schedule = [GPOToolsReplicationSchedule]::FromBytes($Value) }
    catch {
        Write-Warning "The schedule of $DistinguishedName is not read: $($_.Exception.GetBaseException().Message)"
        return $null
    }
    if (-not $IsWindows) { return $schedule }
    $raw = [bool[, , ]]::new(7, 24, 4)
    for ($day = 0; $day -lt 7; $day++) {
        for ($hour = 0; $hour -lt 24; $hour++) { for ($quarter = 0; $quarter -lt 4; $quarter++) { $raw[$day, $hour, $quarter] = ($schedule.GetHour($day, $hour) -band (1 -shl $quarter)) -ne 0 } }
    }
    $converted = [System.DirectoryServices.ActiveDirectory.ActiveDirectorySchedule]::new()
    $converted.RawSchedule = $raw
    $converted
}

# A schedule as a text that two equal schedules share, to know whether one was changed.
function ConvertTo-PSGPOReplicationScheduleText {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [object]$Schedule)

    if ($null -eq $Schedule) { return '' }
    [Convert]::ToHexString((ConvertTo-PSGPOReplicationSchedule -Schedule $Schedule).Hours)
}

# The value of a property that is not in the entry itself: Setting, SettingFlag (the NTDS Site
# Settings of a site, all read once for a command), Schedule, Place (from the DN of the object).
function Get-PSGPOReplicationValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry,
        [Parameter(Mandatory)] [hashtable]$Definition,
        [Parameter(Mandatory)] [hashtable]$Plan,
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory
    )

    $dn = $Entry.DistinguishedName
    if ($Definition.Kind -eq 'Place') {
        if ($Definition.Name -eq 'ReplicateToDirectoryServer') { return [GPOToolsDirectory]::GetParentDistinguishedName([GPOToolsDirectory]::GetParentDistinguishedName($dn)) }
        # A connection names its transport, but within a site; a site link is in the container of its own.
        $transport = if ($Definition.Attribute -ne '-') { $Entry.GetFirst($Definition.Attribute) } else { [GPOToolsDirectory]::GetParentDistinguishedName($dn) }
        return $(if ($transport) { [GPOToolsDirectory]::GetRdnValue($transport) })
    }
    $source = $Entry
    if ($Plan.Type -eq 'ReplicationSite') {
        if ($null -eq $Plan.SiteSetting) {
            $Plan.SiteSetting = @{}
            foreach ($setting in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase (Get-PSGPOActiveDirectorySearchBase -Directory $Directory -Type ReplicationSite) -Filter '(objectClass=nTDSSiteSettings)' -Attribute $script:PSGPOSiteSettingAttribute -AllowMissing)) {
                $Plan.SiteSetting[[GPOToolsDirectory]::GetParentDistinguishedName($setting.DistinguishedName)] = $setting
            }
        }
        $source = $Plan.SiteSetting[$dn]
    }
    switch ($Definition.Kind) {
        'SettingFlag' {
            $options = if ($source) { [long]"0$($source.GetFirst($Definition.Attribute))" } else { 0 }
            return ((($options -band $Definition.Bit) -ne 0) -xor $Definition.Invert)
        }
        'Setting' { return $(if ($source) { $source.GetFirst($Definition.Attribute) }) }
        'Schedule' {
            if (-not $source) { return $null }
            $raw = $source.GetRaw($Definition.Attribute)
            if (-not $raw.Count) { return $null }
            return (ConvertFrom-PSGPOReplicationSchedule -Value $raw[0] -DistinguishedName $dn)
        }
    }
}

# The naming contexts a connection replicates (mS-DS-ReplicatesNCReason, a count of reasons and a
# DN): all of them, or those the destination has a partial copy of (a global catalog).
function Get-PSGPOReplicationNamingContext {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry, [Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [switch]$Partial)

    # B:8:00000001:DC=example,DC=com
    $contexts = [string[]]@($Entry.GetText('mS-DS-ReplicatesNCReason') | ForEach-Object { $_ -replace '^B:\d+:[0-9A-Fa-f]*:' } | Sort-Object -Unique)
    if (-not $Partial -or -not $contexts.Count) { return , $contexts }
    $settings = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase ([GPOToolsDirectory]::GetParentDistinguishedName($Entry.DistinguishedName)) -Scope Base -Attribute 'hasPartialReplicaNCs' -AllowMissing)[0]
    $partials = @(if ($settings) { $settings.GetText('hasPartialReplicaNCs') })
    , [string[]]@($contexts | Where-Object { $_ -in $partials })
}

# A comparison of a filter with a property that is not in the entry itself: the objects of the type
# are read, compared here, and the filter names those found.
function ConvertTo-PSGPOReplicationComparison {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [hashtable]$Node,
        [Parameter(Mandatory)] [hashtable]$Definition,
        [Parameter(Mandatory)] [string]$Type,
        [AllowNull()] [GPOToolsDirectory]$Directory,
        [string]$Filter
    )

    if (-not $Directory) { throw (New-PSGPOFilterException -Filter $Filter -Message "The property $($Definition.Name) is searched in a directory" -Position $Node.Position) }
    if ($Node.Operator -notin 'eq', 'ne', 'like', 'notlike') { throw (New-PSGPOFilterException -Filter $Filter -Message "$($Definition.Name) is compared by -eq, -ne or -like, not by -$($Node.Operator)" -Position $Node.Position) }
    $test = @{} + $Node
    $text = ConvertTo-PSGPOFilterText -Value $Node.Value
    if ($Definition.Kind -eq 'SettingFlag') { $test.Value = ConvertTo-PSGPOFilterBoolean -Node $Node -Filter $Filter }
    elseif ($text -and $text -notmatch '\*' -and $Definition.Name -ne 'InterSiteTransportProtocol') {
        $reference = if ($Definition.Kind -eq 'Place') { 'Server' } else { $Definition.Reference }
        $test.Value = Resolve-PSGPOFilterDistinguishedName -Node $Node -Text $text -Directory $Directory -Filter $Filter -Type $reference
        # A connection is of a server, a generator is the NTDS Settings of one.
        if ($Definition.Kind -eq 'Place') { $test.Value = $test.Value -replace '^CN=NTDS Settings,' }
    }
    $plan = New-PSGPOActiveDirectoryPlan -Directory $Directory -Type $Type -Property $Definition.Name
    $found = foreach ($entry in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase (Get-PSGPOActiveDirectorySearchBase -Directory $Directory -Type $Type) -Filter $script:PSGPOActiveDirectoryClass[$Type].Filter -Attribute $plan.Attribute -AllowMissing)) {
        $value = [pscustomobject]@{ $Definition.Name = Get-PSGPOReplicationValue -Entry $entry -Definition $Definition -Plan $plan -Directory $Directory }
        if (Test-PSGPOActiveDirectoryFilter -Tree $test -InputObject $value -Filter $Filter) { "(distinguishedName=$(ConvertTo-PSGPOLdapFilterValue -Value $entry.DistinguishedName))" }
    }
    # None: a filter nothing answers to.
    if (-not @($found).Count) { return '(!(objectClass=*))' }
    "(|$(-join $found))"
}

# The server object of a domain controller, wherever in the forest: by its name, its DNS name, the
# DN or the GUID of its server object, of its NTDS Settings or of its computer, or what
# Get-ADDomainController returned. $null when there is none.
function Find-PSGPOReplicationServer {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Identity)

    $common = @{ Directory = $Directory; Attribute = @('objectClass', 'name', 'objectGUID', 'dNSHostName', 'serverReference'); AllowMissing = $true }
    $value = $Identity
    if ($Identity -isnot [string] -and $Identity -isnot [guid]) {
        foreach ($name in 'ServerObjectDN', 'DistinguishedName', 'NTDSSettingsObjectDN', 'HostName', 'Name') {
            $property = $Identity.PSObject.Properties[$name]
            if ($property -and "$($property.Value)") { $value = "$($property.Value)"; break }
        }
    }
    $text = "$value".Trim()
    if (-not $text) { return $null }
    $sites = Get-PSGPOActiveDirectorySearchBase -Directory $Directory -Type ReplicationSite
    if ($text -match '^[A-Za-z][\w-]*\s*=.+') {
        $text = $text -replace '^\s*CN\s*=\s*NTDS Settings\s*,\s*'
        if ($text.EndsWith(",$sites", [System.StringComparison]::OrdinalIgnoreCase)) { return @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $text -Scope Base -Filter '(objectClass=server)')[0] }
        return @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $sites -Filter "(&(objectClass=server)(serverReference=$(ConvertTo-PSGPOLdapFilterValue -Value $text)))")[0]
    }
    $guid = [guid]::Empty
    if ($text -match '^\{?[0-9A-Fa-f]{8}-' -and [guid]::TryParse($text, [ref]$guid)) {
        $found = @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $sites -Filter "(&(|(objectClass=server)(objectClass=nTDSDSA))(objectGUID=$(ConvertTo-PSGPOLdapIdentifier -Kind Guid -Value $text -Directory $Directory)))")[0]
        if ($found -and $found.GetText('objectClass') -contains 'nTDSDSA') { return (Find-PSGPOReplicationServer -Directory $Directory -Identity $found.DistinguishedName) }
        return $found
    }
    $name = ConvertTo-PSGPOLdapFilterValue -Value ($text -replace '\$$')
    $found = @(Search-PSGPOActiveDirectoryEntry @common -SearchBase $sites -Filter "(&(objectClass=server)(|(name=$name)(dNSHostName=$name)))")
    if ($found.Count -gt 1) { throw (New-PSGPOActiveDirectoryException -Type 'ADMultipleMatchingIdentitiesException' -Message "'$text' names $($found.Count) servers: give a distinguished name ($(@($found | ForEach-Object { $_.DistinguishedName }) -join ' ; ')).") }
    $found[0]
}

# The same, an ADIdentityNotFoundException when there is none.
function Resolve-PSGPOReplicationServer {
    [CmdletBinding()]
    [OutputType([PSGPOActiveDirectoryEntry])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [object]$Identity)

    $found = Find-PSGPOReplicationServer -Directory $Directory -Identity $Identity
    if ($found) { return $found }
    throw (New-PSGPOIdentityNotFoundException -Directory $Directory -Identity $Identity -Type ReplicationSite)
}

# The site of this computer: the one of the smallest subnet that has one of its addresses; without
# one, the site of the domain controller that answers.
function Get-PSGPOLocalSite {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [System.Net.IPAddress[]]$Address)

    if (-not $PSBoundParameters.ContainsKey('Address')) {
        $Address = @(foreach ($interface in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
                if ($interface.OperationalStatus -ne 'Up' -or $interface.NetworkInterfaceType -eq 'Loopback') { continue }
                foreach ($unicast in $interface.GetIPProperties().UnicastAddresses) { if (-not $unicast.Address.IsIPv6LinkLocal) { $unicast.Address } }
            })
    }
    $best = $null
    foreach ($subnet in @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase (Get-PSGPOActiveDirectorySearchBase -Directory $Directory -Type ReplicationSubnet) -Filter '(&(objectClass=subnet)(siteObject=*))' -Attribute 'name', 'siteObject' -AllowMissing)) {
        $network = [System.Net.IPNetwork]::new([System.Net.IPAddress]::Any, 0)
        if (-not [System.Net.IPNetwork]::TryParse("$($subnet.GetFirst('name'))", [ref]$network)) { continue }
        if ($best -and $best.Length -ge $network.PrefixLength) { continue }
        if (@($Address | Where-Object { $_.AddressFamily -eq $network.BaseAddress.AddressFamily -and $network.Contains($_) }).Count) { $best = @{ Length = $network.PrefixLength; Site = $subnet.GetFirst('siteObject') } }
    }
    if ($best) { return $best.Site }
    # CN=<server>,CN=Servers,CN=<site>,CN=Sites
    $server = (Read-PSGPOActiveDirectoryRootDse -Directory $Directory).GetFirst('serverName')
    if (-not $server) { $server = @(Get-PSGPOActiveDirectoryController -Directory $Directory | ForEach-Object { $_.ServerObjectDN })[0] }
    if ($server) { return [GPOToolsDirectory]::GetParentDistinguishedName([GPOToolsDirectory]::GetParentDistinguishedName($server)) }
    throw (New-PSGPOActiveDirectoryException -Type 'ADException' -Message 'The site of this computer is not known: no subnet has its address, and the domain controller does not say its own. Give -Identity or -Filter.')
}

# The list of DNs a parameter leaves (SitesIncluded, SiteLinksIncluded): what is given (an array),
# or @{Add; Remove; Replace} applied to the ones there are.
function Resolve-PSGPOReplicationList {
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string]$Type,
        [AllowNull()] [object]$Value,
        [string[]]$Current = @(),
        # The container of the transport: a site link of another one has the same name
        [string]$SearchBase
    )

    $resolve = { param($Item) foreach ($each in @($Item | Where-Object { $null -ne $_ -and "$_" -ne '' })) { (Resolve-PSGPOActiveDirectoryIdentity -Directory $Directory -Identity $each -Type $Type -Partition $SearchBase).DistinguishedName } }
    if ($Value -isnot [System.Collections.IDictionary]) { return , [string[]]@(& $resolve $Value) }
    $list = [System.Collections.Generic.List[string]]::new([string[]]@($Current | Where-Object { $_ }))
    foreach ($key in $Value.Keys) { if ($key -notin 'Add', 'Remove', 'Replace') { throw [System.ArgumentException]::new("-$Name takes @{Add=...}, @{Remove=...} or @{Replace=...}, not '$key'.", $Name) } }
    if ($Value.Contains('Replace')) { $list.Clear(); $list.AddRange([string[]]@(& $resolve $Value['Replace'])) }
    foreach ($dn in @(& $resolve $Value['Remove'])) { $null = $list.RemoveAll([Predicate[string]] { param($Each) $Each -eq $dn }) }
    foreach ($dn in @(& $resolve $Value['Add'])) { if ($dn -notin $list) { $list.Add($dn) } }
    , $list.ToArray()
}

# The properties of Microsoft's parameters shared out: Setting, what the plan of HGPM changes;
# Option, the attributes of the NTDS Site Settings of a site (their values, options computed from
# $Options); Protected; the others are added to $Change.
function Split-PSGPOReplicationProperty {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Type,
        [Parameter(Mandatory)] [hashtable]$Property,
        [Parameter(Mandatory)] [hashtable]$Change,
        # The object changed, for the lists it has; its transport, for the site links of a bridge
        [AllowNull()] [object]$Item,
        [string]$Transport,
        [long]$Options = 0
    )

    $split = @{ Setting = @{}; Option = [ordered]@{}; Protected = $null }
    $flags = $Options
    foreach ($name in $Property.Keys) {
        $value = $Property[$name]
        $definition = Get-PSGPOActiveDirectoryProperty -Name $name -Type $Type
        switch ($name) {
            'ProtectedFromAccidentalDeletion' { if ($null -ne $value) { $split.Protected = [bool]$value }; break }
            'Description' { $split.Setting.Description = "$value"; break }
            { $_ -eq 'Location' -and $Type -eq 'ReplicationSubnet' } { $split.Setting.Location = "$value"; break }
            { $_ -eq 'Site' -and $Type -eq 'ReplicationSubnet' } { $split.Setting.Site = $(if ($null -ne $value -and "$value" -ne '') { (Resolve-PSGPOActiveDirectoryIdentity -Directory $Directory -Identity $value -Type ReplicationSite).DistinguishedName }); break }
            'Cost' { $split.Setting.Cost = [int]$value; break }
            'ReplicationFrequencyInMinutes' { $split.Setting.ReplicationInterval = [int]$value; break }
            'SitesIncluded' { $split.Setting.Site = Resolve-PSGPOReplicationList -Directory $Directory -Name $name -Type ReplicationSite -Value $value -Current $(if ($Item) { $Item.SiteDistinguishedNames }); break }
            'SiteLinksIncluded' { $split.Setting.SiteLink = Resolve-PSGPOReplicationList -Directory $Directory -Name $name -Type ReplicationSiteLink -Value $value -Current $(if ($Item) { $Item.SiteLinkDistinguishedNames }) -SearchBase $Transport; break }
            'ReplicateFromDirectoryServer' {
                if ($null -eq $value -or "$value" -eq '') { throw [System.ArgumentException]::new('A connection replicates from a domain controller: ReplicateFromDirectoryServer cannot be empty.', $name) }
                $split.Setting.FromServer = (Resolve-PSGPOReplicationServer -Directory $Directory -Identity $value).DistinguishedName
                break
            }
            'ReplicationSchedule' {
                $schedule = ConvertTo-PSGPOReplicationSchedule -Schedule $value
                if ($Type -ne 'ReplicationSite') { $split.Setting.Schedule = $schedule; break }
                $bytes = $null
                if ($schedule) { $bytes = $schedule.ToBytes() }
                $split.Option[$definition.Attribute] = $bytes
                break
            }
            { $definition -and $definition.Kind -eq 'SettingFlag' } {
                if ($null -eq $value) { break }
                $flags = if ([bool]$value -xor $definition.Invert) { $flags -bor $definition.Bit } else { $flags -band -bnot $definition.Bit }
                break
            }
            { $definition -and $definition.Kind -eq 'Setting' } {
                $split.Option[$definition.Attribute] = $(
                    if ($null -eq $value -or "$value" -eq '') { $null }
                    elseif ($definition.Reference -eq 'Server') { "CN=NTDS Settings,$((Resolve-PSGPOReplicationServer -Directory $Directory -Identity $value).DistinguishedName)" }
                    else { (Resolve-PSGPOActiveDirectoryIdentity -Directory $Directory -Identity $value -Type $definition.Reference).DistinguishedName }
                )
                break
            }
            default { Add-PSGPOActiveDirectoryPropertyChange -Change $Change -Directory $Directory -Type $Type -Name $name -Value $value }
        }
    }
    if ($flags -ne $Options) { $split.Option['options'] = "$flags" }
    $split
}

# The attributes of a change as the plan of a new object takes them: name and value or values.
function Get-PSGPOReplicationNewAttribute {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param([Parameter(Mandatory)] [hashtable]$Change)

    $attributes = [ordered]@{}
    foreach ($name in $Change.Replace.Keys) {
        $values = [object[]]@($Change.Replace[$name])
        if ($values.Count -eq 1) { $attributes[$name] = $values[0] } elseif ($values.Count) { $attributes[$name] = $values }
    }
    $attributes
}

# What a Set-ADReplication* command changes: its target (Resolve-PSGPOActiveDirectoryTarget) with
# Plan (of HGPM, completed) and Protected. The error of the command, and nothing, when something is
# not found or not right.
function Resolve-PSGPOReplicationChange {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters,
        [AllowNull()] [object]$Identity,
        [Parameter(Mandatory)] [ValidateSet('ReplicationSite', 'ReplicationSubnet', 'ReplicationSiteLink', 'ReplicationSiteLinkBridge', 'ReplicationConnection')] [string]$Type
    )

    if ($null -ne $BoundParameters['Instance']) { $Identity = $BoundParameters['Instance'] }
    if ($null -eq $Identity) {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject ([System.ArgumentException]::new('Give -Identity or -Instance.', 'Identity'))
        return
    }
    $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $Cmdlet -BoundParameters $BoundParameters -Identity $Identity -Type $Type
    if (-not $target) { return }
    try {
        $directory = $target.Directory
        $dn = $target.DistinguishedName
        $given = Get-PSGPOActiveDirectoryGivenChange -Directory $directory -BoundParameters $BoundParameters -Type $Type
        $topology = $directory.ReadReplicationTopology()
        $item = Resolve-PSGPOReplicationItem -Topology $topology -Kind ($Type -replace '^Replication') -Identity $dn
        $settings = if ($Type -eq 'ReplicationSite') { @(Search-PSGPOActiveDirectoryEntry -Directory $directory -SearchBase "CN=NTDS Site Settings,$dn" -Scope Base -Attribute $script:PSGPOSiteSettingAttribute -AllowMissing)[0] }
        $options = if ($settings) { [long]"0$($settings.GetFirst('options'))" } else { 0 }
        $split = Split-PSGPOReplicationProperty -Directory $directory -Type $Type -Property $given.Property -Change $given.Change -Item $item -Options $options -Transport ([GPOToolsDirectory]::GetParentDistinguishedName($dn))
        $plan = switch ($Type) {
            'ReplicationSite' { Get-PSGPOSetReplicationSitePlan -Topology $topology -Site $item -Setting $split.Setting }
            'ReplicationSubnet' { Get-PSGPOSetReplicationSubnetPlan -Topology $topology -Subnet $item -Setting $split.Setting }
            'ReplicationSiteLink' { Get-PSGPOSetReplicationSiteLinkPlan -Topology $topology -SiteLink $item -Setting $split.Setting -MinimumSite 1 }
            'ReplicationSiteLinkBridge' { Get-PSGPOSetReplicationSiteLinkBridgePlan -Topology $topology -SiteLinkBridge $item -Setting $split.Setting -MinimumSiteLink 1 }
            'ReplicationConnection' { Get-PSGPOSetReplicationConnectionPlan -Topology $topology -Connection $item -Setting $split.Setting }
        }
        $changes = [System.Collections.Generic.List[hashtable]]::new([hashtable[]]@($plan.Changes))
        if ($split.Option.Count) { $changes.Add((New-PSGPOSiteSettingChange -DistinguishedName $dn -Entry $settings -Option $split.Option)); foreach ($name in $split.Option.Keys) { $plan.Details[$name] = ConvertTo-PSGPOReplicationDetail -Value $split.Option[$name] } }
        $attributes = New-PSGPOReplicationEntryChange -Directory $directory -DistinguishedName $dn -Change $given.Change
        if ($attributes) { $changes.Add($attributes); foreach ($name in @($attributes.Replace.Keys) + @($attributes.Add.Keys) + @($attributes.Remove.Keys)) { $plan.Details[$name] = 'changed' } }
        $plan.Changes = $changes.ToArray()
        $target.Plan = $plan
        $target.Protected = $split.Protected
        $target.Instance = $BoundParameters['Instance']
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $target.DistinguishedName
        return
    }
    $target
}

# A value of the NTDS Site Settings as the audit log says it.
function ConvertTo-PSGPOReplicationDetail {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [object]$Value)

    if ($Value -is [byte[]]) { return "$([GPOToolsReplicationSchedule]::FromBytes($Value))" }
    "$Value"
}

# The change of the NTDS Site Settings of a site, and what undoes it; made when the site has none.
function New-PSGPOSiteSettingChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$DistinguishedName, [AllowNull()] [PSGPOActiveDirectoryEntry]$Entry, [Parameter(Mandatory)] [System.Collections.IDictionary]$Option)

    $dn = "CN=NTDS Site Settings,$DistinguishedName"
    if (-not $Entry) {
        $attributes = [ordered]@{ objectClass = 'nTDSSiteSettings' }
        foreach ($name in $Option.Keys) { if ($null -ne $Option[$name]) { $attributes[$name] = $Option[$name] } }
        return (New-PSGPOEntryChange -Kind Add -DistinguishedName $dn -Attributes $attributes -Undo (New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn))
    }
    New-PSGPOReplaceChange -DistinguishedName $dn -Replace $Option -Before (Get-PSGPOReplicationBefore -Entry $Entry -Name @($Option.Keys))
}

# The values attributes have, to put them back; none: cleared.
function Get-PSGPOReplicationBefore {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param([Parameter(Mandatory)] [PSGPOActiveDirectoryEntry]$Entry, [Parameter(Mandatory)] [string[]]$Name)

    $before = [ordered]@{}
    foreach ($each in $Name) {
        $raw = $Entry.GetRaw($each)
        if ($raw.Count -eq 1) { $before[$each] = $raw[0] } elseif ($raw.Count) { $before[$each] = $raw } else { $before[$each] = $null }
    }
    $before
}

# The change of the attributes given by their LDAP names, or that HGPM's plan has no setting for
# (ManagedBy, DisplayName), and what undoes it; nothing when there is none.
function New-PSGPOReplicationEntryChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$DistinguishedName, [Parameter(Mandatory)] [hashtable]$Change)

    $names = @(@($Change.Replace.Keys) + @($Change.Add.Keys) + @($Change.Remove.Keys) | Select-Object -Unique)
    if (-not $names.Count) { return }
    foreach ($name in $names) {
        $refused = Test-PSGPOAttributeChangeable -Name $name
        if ($refused) { throw (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message $refused) }
    }
    $entry = @(Search-PSGPOActiveDirectoryEntry -Directory $Directory -SearchBase $DistinguishedName -Scope Base -Attribute $names)[0]
    New-PSGPOEntryChange -Kind Modify -DistinguishedName $DistinguishedName -Replace $Change.Replace -Add $Change.Add -Remove $Change.Remove `
        -Undo (New-PSGPOEntryChange -Kind Modify -DistinguishedName $DistinguishedName -Replace (Get-PSGPOReplicationBefore -Entry $entry -Name $names))
}

# Writes what Resolve-PSGPOReplicationChange found, by the plan of HGPM then the protection;
# nothing is asked here.
function Write-PSGPOReplicationChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it ask first.')]
    param([Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet, [Parameter(Mandatory)] [hashtable]$Target, [switch]$PassThru)

    Invoke-PSGPOActiveDirectoryCommand -Cmdlet $Cmdlet -Target $Target -PassThru:$PassThru -Command {
        param($Target)
        Invoke-PSGPOReplicationPlan -Directory $Target.Directory -Plan $Target.Plan
        if ($null -ne $Target.Protected) { Set-PSGPOObject -Identity $Target.DistinguishedName -Directory $Target.Directory -ProtectedFromAccidentalDeletion $Target.Protected -Confirm:$false -ErrorAction Stop }
    }
}

# What a New-ADReplication* command makes: a target whose object is not there yet, with Plan and
# Protected (Write-PSGPOReplicationChange writes it). The error of the command, and nothing, when
# something is not found or not right.
function Resolve-PSGPOReplicationNewObject {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)] [ValidateSet('ReplicationSite', 'ReplicationSubnet', 'ReplicationSiteLink', 'ReplicationSiteLinkBridge')] [string]$Type
    )

    $name = "$($BoundParameters['Name'])"
    try {
        $directory = Get-PSGPOActiveDirectory -BoundParameters $BoundParameters
        $properties = @{}
        if ($null -ne $BoundParameters['Instance']) { $properties = (Get-PSGPOActiveDirectoryInstanceChange -Instance $BoundParameters['Instance'] -Type $Type -Template).Property }
        foreach ($key in $BoundParameters.Keys) { if ($key -notin $script:PSGPOActiveDirectoryCommonParameter) { $properties[$key] = $BoundParameters[$key] } }
        # Of the template: Cost and the others are parameters, the transport too.
        $transport = 'IP'
        if ($BoundParameters['InterSiteTransportProtocol']) { $transport = $(if ("$($BoundParameters['InterSiteTransportProtocol'])" -in 'SMTP', '1') { 'SMTP' } else { 'IP' }) }
        elseif ($BoundParameters['Instance'] -and $BoundParameters['Instance'].PSObject.Properties['InterSiteTransportProtocol'] -and $BoundParameters['Instance'].InterSiteTransportProtocol) { $transport = "$($BoundParameters['Instance'].InterSiteTransportProtocol)" }
        $properties.Remove('InterSiteTransportProtocol')
        $change = New-PSGPOActiveDirectoryChange
        Add-PSGPOActiveDirectoryAttributeChange -Change $change -Directory $directory -Kind Replace -Value $BoundParameters['OtherAttributes']
        $topology = $directory.ReadReplicationTopology()
        $base = Get-PSGPOActiveDirectorySearchBase -Directory $directory -Type $Type
        $split = Split-PSGPOReplicationProperty -Directory $directory -Type $Type -Property $properties -Change $change -Transport "CN=$transport,$base"
        $setting = $split.Setting
        $plan = switch ($Type) {
            'ReplicationSite' { Get-PSGPONewReplicationSitePlan -Topology $topology -Name $name -Description $setting.Description }
            'ReplicationSubnet' { Get-PSGPONewReplicationSubnetPlan -Topology $topology -Name $name -Site $setting.Site -Description $setting.Description -Location $setting.Location }
            'ReplicationSiteLink' { Get-PSGPONewReplicationSiteLinkPlan -Topology $topology -Name $name -Transport $transport -Site @($setting.Site) -Setting $setting -MinimumSite 1 }
            'ReplicationSiteLinkBridge' { Get-PSGPONewReplicationSiteLinkBridgePlan -Topology $topology -Name $name -Transport $transport -SiteLink @($setting.SiteLink) -Description $setting.Description -MinimumSiteLink 1 }
        }
        $added = Get-PSGPOReplicationNewAttribute -Change $change
        foreach ($key in $added.Keys) { $plan.Changes[0].Attributes[$key] = $added[$key]; $plan.Details[$key] = 'set' }
        foreach ($key in $split.Option.Keys) { if ($null -ne $split.Option[$key]) { $plan.Changes[1].Attributes[$key] = $split.Option[$key]; $plan.Details[$key] = ConvertTo-PSGPOReplicationDetail -Value $split.Option[$key] } }
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $name
        return
    }
    @{ Directory = $directory; DistinguishedName = $plan.Target; Type = $Type; Name = $name; Class = $plan.ObjectClass; Guid = $null; Plan = $plan; Protected = $split.Protected }
}

# What Move-ADDirectoryServer moves, and where: the server object, with Site, the DN of the site.
function Resolve-PSGPOReplicationMove {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$BoundParameters,
        [Parameter(Mandatory)] [object]$Identity,
        [Parameter(Mandatory)] [object]$Site
    )

    try {
        $directory = Get-PSGPOActiveDirectory -BoundParameters $BoundParameters
        $target = New-PSGPOActiveDirectoryTarget -Directory $directory -Entry (Resolve-PSGPOReplicationServer -Directory $directory -Identity $Identity) -Type Object
        $target.Site = (Resolve-PSGPOActiveDirectoryIdentity -Directory $directory -Identity $Site -Type ReplicationSite).DistinguishedName
    } catch {
        Write-PSGPOActiveDirectoryError -Cmdlet $Cmdlet -ErrorObject $_ -TargetObject $Identity
        return
    }
    $target
}
