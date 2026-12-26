<#
    The changes of the topology of the replication, as Active Directory Sites and Services makes
    them: each one a plan, the changes of the entries of CN=Sites (New-PSGPOEntryChange) checked
    against the topology read, then written at once by the directory (ChangeReplicationTopology:
    the add-ons, the audit log), those done undone when one is refused.
#>

# What each kind of object of the topology is called in a message.
$script:PSGPOReplicationKindText = @{
    Site = 'site'; Subnet = 'subnet'; Transport = 'inter-site transport'; SiteLink = 'site link'; SiteLinkBridge = 'site link bridge'; Server = 'server'
    Connection = 'connection'
}

# An object of the topology: itself (found again by its DN), its DN or its name; refused when there
# is none, or more than one ($ReplicatingServer: the server of a connection, its names repeated).
function Resolve-PSGPOReplicationItem {
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [Parameter(Mandatory)] [ValidateSet('Site', 'Subnet', 'Transport', 'SiteLink', 'SiteLinkBridge', 'Server', 'Connection')] [string]$Kind,
        [Parameter(Mandatory)] [object]$Identity,
        [string]$ReplicatingServer
    )

    $list = switch ($Kind) {
        'Site' { $Topology.Sites } 'Subnet' { $Topology.Subnets } 'Transport' { $Topology.Transports } 'SiteLink' { $Topology.SiteLinks }
        'SiteLinkBridge' { $Topology.SiteLinkBridges } 'Server' { $Topology.Servers } 'Connection' { $Topology.Connections }
    }
    $text = if ($Identity -is [string]) { $Identity } elseif ($Identity.PSObject.Properties['DistinguishedName'] -and $Identity.DistinguishedName) { $Identity.DistinguishedName } else { "$Identity" }
    $text = $text.Trim()
    if ($Kind -eq 'Subnet' -and $text -notmatch '^\w+=') { try { $text = ConvertTo-PSGPOSubnetName -Name $text } catch { $null = $_ } }
    $found = @($list | Where-Object { [string]::Equals($_.DistinguishedName, $text, [System.StringComparison]::OrdinalIgnoreCase) -or [string]::Equals($_.Name, $text, [System.StringComparison]::OrdinalIgnoreCase) })
    if ($ReplicatingServer) { $found = @($found | Where-Object { [string]::Equals($_.Server, $ReplicatingServer, [System.StringComparison]::OrdinalIgnoreCase) }) }
    $what = $script:PSGPOReplicationKindText[$Kind]
    if (-not $found.Count) { throw "There is no $what '$text' in the forest." }
    if ($found.Count -gt 1) { throw "'$text' names $($found.Count) objects of the kind ${what}: give its distinguished name." }
    $found[0]
}

# A name of a site: a label of the DNS, as the domain controllers register it (_ldap._tcp.<site>._sites).
function Test-PSGPOReplicationSiteName {
    [CmdletBinding()]
    param([AllowEmptyString()] [string]$Name)

    if ([string]::IsNullOrWhiteSpace($Name)) { throw 'The name of the site is required.' }
    if ($Name -notmatch '^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$' -or $Name -match '^\d+$') {
        throw "'$Name' is not a name of a site: letters, digits and hyphens, 63 at most, not only digits, as a name of the DNS (the domain controllers register it)."
    }
}

# A name of a site link, a bridge or a connection: 64 characters at most, no space first or last.
function Test-PSGPOReplicationName {
    [CmdletBinding()]
    param([AllowEmptyString()] [string]$Name, [Parameter(Mandatory)] [string]$Kind)

    $what = $script:PSGPOReplicationKindText[$Kind]
    if ([string]::IsNullOrWhiteSpace($Name)) { throw "The name of the $what is required." }
    if ($Name.Length -gt 64 -or $Name.Trim() -ne $Name) { throw "'$Name' is not a name of a ${what}: 64 characters at most, no space first or last." }
}

# A schedule given to a command: an GPOToolsReplicationSchedule, a number (the quarters of every hour
# that replicate, 0 to 15), its JSON description (a hashtable: default, hours), its 188 bytes.
function Resolve-PSGPOReplicationSchedule {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationSchedule])]
    param([AllowNull()] [object]$Schedule)

    if ($null -eq $Schedule) { return $null }
    if ($Schedule -is [psobject]) { $Schedule = $Schedule.PSObject.BaseObject }
    if ($Schedule -is [GPOToolsReplicationSchedule]) { return $Schedule }
    if ($Schedule -is [byte[]]) { return [GPOToolsReplicationSchedule]::FromBytes($Schedule) }
    if ($Schedule -is [int] -or $Schedule -is [long] -or $Schedule -is [byte]) {
        if ([long]$Schedule -lt 0 -or [long]$Schedule -gt 15) { throw "A schedule of one number is the quarters of each hour that replicate, 0 to 15, not $Schedule." }
        return [GPOToolsReplicationSchedule]::new([byte][int]$Schedule)
    }
    if ($Schedule -is [System.Collections.IDictionary]) { return ConvertFrom-PSGPOScheduleData -Data $Schedule }
    throw "A schedule is an GPOToolsReplicationSchedule, a number of 0 to 15, or a hashtable (default, hours), not '$Schedule'."
}

# A change of an entry, and what undoes it.
function New-PSGPOUndoableChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$Change, [hashtable]$Undo)

    $Change.Undo = $Undo
    $Change
}

# The values of attributes replaced by a change, and those they had: the change and its undo.
function New-PSGPOReplaceChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$DistinguishedName, [Parameter(Mandatory)] [System.Collections.IDictionary]$Replace, [Parameter(Mandatory)] [System.Collections.IDictionary]$Before)

    New-PSGPOEntryChange -Kind Modify -DistinguishedName $DistinguishedName -Replace $Replace -Undo (New-PSGPOEntryChange -Kind Modify -DistinguishedName $DistinguishedName -Replace $Before)
}

# An object renamed in its container (the last change of a plan: the others name it by its DN).
function New-PSGPORenameChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [string]$DistinguishedName, [Parameter(Mandatory)] [string]$NewName)

    $new = "CN=$([GPOToolsDirectory]::EscapeRdnValue($NewName)),$([GPOToolsDirectory]::GetParentDistinguishedName($DistinguishedName))"
    New-PSGPOEntryChange -Kind Move -DistinguishedName $DistinguishedName -NewDistinguishedName $new -Undo (New-PSGPOEntryChange -Kind Move -DistinguishedName $new -NewDistinguishedName $DistinguishedName)
}

# A name not taken by another object of the same list (a rename that only changes the case is one).
function Assert-PSGPOReplicationNameFree {
    [CmdletBinding()]
    param([object[]]$List, [Parameter(Mandatory)] [string]$Name, [string]$Except, [Parameter(Mandatory)] [string]$Kind, [string]$Where)

    $taken = @($List | Where-Object { [string]::Equals($_.Name, $Name, [System.StringComparison]::OrdinalIgnoreCase) -and $_.DistinguishedName -ne $Except })
    # The site links and the bridges of a transport share its container: the name is that of either.
    if ($taken.Count) { $Kind = $taken[0].GetType().Name -replace '^GPOToolsReplication' }
    if ($taken.Count) { throw "The $($script:PSGPOReplicationKindText[$Kind]) $Name exists already$(if ($Where) { " in $Where" })." }
}

# The site links and the bridges of a transport: the objects of its container.
function Get-PSGPOTransportChild {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [string]$Transport)

    , [object[]]@(@($Topology.SiteLinks | Where-Object Transport -EQ $Transport) + @($Topology.SiteLinkBridges | Where-Object Transport -EQ $Transport))
}

# The plan of a change: what the audit log says of it, and the changes of the entries.
function New-PSGPOReplicationPlan {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [string]$Action,
        [Parameter(Mandatory)] [string]$Target,
        [Parameter(Mandatory)] [string]$ObjectClass,
        [Parameter(Mandatory)] [string]$ObjectName,
        [AllowEmptyCollection()] [hashtable[]]$Changes = @(),
        [System.Collections.IDictionary]$Details = [ordered]@{}
    )

    @{ Action = $Action; Target = $Target; ObjectClass = $ObjectClass; ObjectName = $ObjectName; Changes = [hashtable[]]@($Changes | Where-Object { $_ }); Details = $Details }
}

# A plan written by the directory: nothing when it changes nothing.
function Invoke-PSGPOReplicationPlan {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [hashtable]$Plan)

    if (-not $Plan.Changes.Count) { return }
    $Directory.ChangeReplicationTopology($Plan.Action, $Plan.Target, $Plan.ObjectClass, $Plan.ObjectName, $Plan.Changes, $Plan.Details)
}

# The DN of the object a plan makes or changes, once written: where its last move or rename puts
# it, else its target.
function Get-PSGPOReplicationPlanResult {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Plan)

    $moves = @($Plan.Changes | Where-Object { $_.Kind -eq 'Move' -and $_.DistinguishedName -eq $Plan.Target })
    if ($moves.Count) { return $moves[-1].NewDistinguishedName }
    $Plan.Target
}

# The values of the options of an object with a bit set or cleared.
function Set-PSGPOOptionBit {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A number computed.')]
    [OutputType([int])]
    param([int]$Options, [int]$Bit, [bool]$Value)

    if ($Value) { $Options -bor $Bit } else { $Options -band (-bnot $Bit) }
}

# A site: its NTDS Site Settings and its Servers made with it, as the domain controllers expect
# them; in the site links given.
function Get-PSGPONewReplicationSitePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Name,
        [string]$Description,
        [string]$Location,
        [object[]]$SiteLink = @()
    )

    Test-PSGPOReplicationSiteName -Name $Name
    Assert-PSGPOReplicationNameFree -List $Topology.Sites -Name $Name -Kind Site
    $links = @(foreach ($each in @($SiteLink | Where-Object { $_ })) { Resolve-PSGPOReplicationItem -Topology $Topology -Kind SiteLink -Identity $each })
    $dn = "CN=$([GPOToolsDirectory]::EscapeRdnValue($Name)),$($Topology.SitesDistinguishedName)"
    $attributes = [ordered]@{ objectClass = 'site' }
    if ($Description) { $attributes.description = $Description }
    if ($Location) { $attributes.location = $Location }
    $changes = @(
        New-PSGPOEntryChange -Kind Add -DistinguishedName $dn -Attributes $attributes -Undo (New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn -Recursive $true)
        New-PSGPOEntryChange -Kind Add -DistinguishedName "CN=NTDS Site Settings,$dn" -Attributes ([ordered]@{ objectClass = 'nTDSSiteSettings' })
        New-PSGPOEntryChange -Kind Add -DistinguishedName "CN=Servers,$dn" -Attributes ([ordered]@{ objectClass = 'serversContainer' })
        foreach ($link in $links) {
            New-PSGPOEntryChange -Kind Modify -DistinguishedName $link.DistinguishedName -Add @{ siteList = $dn } -Undo (New-PSGPOEntryChange -Kind Modify -DistinguishedName $link.DistinguishedName -Remove @{ siteList = $dn })
        }
    )
    New-PSGPOReplicationPlan -Action NewReplicationSite -Target $dn -ObjectClass site -ObjectName $Name -Changes $changes -Details ([ordered]@{
            Name = $Name; Description = $Description; Location = $Location; SiteLinks = [string[]]@($links.Name)
        })
}

# A site changed: its description, its location, the caching of the universal groups of its NTDS
# Site Settings, its name ($Setting: NewName, Description, Location, UniversalGroupCaching).
function Get-PSGPOSetReplicationSitePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationSite]$Site, [Parameter(Mandatory)] [hashtable]$Setting)

    $replace = [ordered]@{}
    $before = [ordered]@{}
    $details = [ordered]@{ Site = $Site.Name }
    foreach ($key in 'Description', 'Location') {
        if ($Setting.ContainsKey($key) -and "$($Setting[$key])" -cne $Site.$key) {
            $replace[$key.ToLowerInvariant()] = "$($Setting[$key])"
            $before[$key.ToLowerInvariant()] = $Site.$key
            $details[$key] = "$($Setting[$key])"
        }
    }
    $changes = [System.Collections.Generic.List[hashtable]]::new()
    if ($replace.Count) { $changes.Add((New-PSGPOReplaceChange -DistinguishedName $Site.DistinguishedName -Replace $replace -Before $before)) }
    if ($Setting.ContainsKey('UniversalGroupCaching') -and [bool]$Setting.UniversalGroupCaching -ne $Site.UniversalGroupCaching) {
        if (-not $Site.SiteSettingsDistinguishedName) { throw "The site $($Site.Name) has no NTDS Site Settings: the caching of the universal groups is not set." }
        $options = Set-PSGPOOptionBit -Options $Site.SiteSettingsOptions -Bit 0x20 -Value ([bool]$Setting.UniversalGroupCaching)
        $changes.Add((New-PSGPOReplaceChange -DistinguishedName $Site.SiteSettingsDistinguishedName -Replace @{ options = "$options" } -Before @{ options = "$($Site.SiteSettingsOptions)" }))
        $details.UniversalGroupCaching = [bool]$Setting.UniversalGroupCaching
    }
    if ($Setting.NewName -and $Setting.NewName -cne $Site.Name) {
        Test-PSGPOReplicationSiteName -Name $Setting.NewName
        Assert-PSGPOReplicationNameFree -List $Topology.Sites -Name $Setting.NewName -Except $Site.DistinguishedName -Kind Site
        $changes.Add((New-PSGPORenameChange -DistinguishedName $Site.DistinguishedName -NewName $Setting.NewName))
        $details.NewName = $Setting.NewName
    }
    New-PSGPOReplicationPlan -Action SetReplicationSite -Target $Site.DistinguishedName -ObjectClass site -ObjectName $Site.Name -Changes $changes.ToArray() -Details $details
}

# A site deleted with its NTDS Site Settings and Servers, out of its site links, its subnets in no
# site: refused while domain controllers are in it, and for the last site of the forest.
function Get-PSGPORemoveReplicationSitePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationSite]$Site)

    $controllers = @($Topology.Servers | Where-Object { $_.SiteDistinguishedName -eq $Site.DistinguishedName -and $_.IsDomainController })
    if ($controllers.Count) { throw "The site $($Site.Name) has domain controllers ($(@($controllers.Name) -join ', ')): move them to another site first." }
    if (@($Topology.Sites).Count -le 1) { throw "The site $($Site.Name) is the last site of the forest: it is not deleted." }
    $changes = @(
        foreach ($link in @($Topology.SiteLinks | Where-Object { $_.SiteDistinguishedNames -contains $Site.DistinguishedName })) {
            New-PSGPOEntryChange -Kind Modify -DistinguishedName $link.DistinguishedName -Remove @{ siteList = $Site.DistinguishedName } -Undo (New-PSGPOEntryChange -Kind Modify -DistinguishedName $link.DistinguishedName -Add @{ siteList = $Site.DistinguishedName })
        }
        foreach ($subnet in @($Topology.Subnets | Where-Object { $_.SiteDistinguishedName -eq $Site.DistinguishedName })) {
            New-PSGPOReplaceChange -DistinguishedName $subnet.DistinguishedName -Replace @{ siteObject = $null } -Before @{ siteObject = $Site.DistinguishedName }
        }
        New-PSGPOEntryChange -Kind Delete -DistinguishedName $Site.DistinguishedName -Recursive $true
    )
    New-PSGPOReplicationPlan -Action RemoveReplicationSite -Target $Site.DistinguishedName -ObjectClass site -ObjectName $Site.Name -Changes $changes -Details ([ordered]@{
            Site = $Site.Name; SiteLinks = [string[]]@($Site.SiteLinks); Subnets = [string[]]@($Site.Subnets)
        })
}

# A subnet, in a site or in none.
function Get-PSGPONewReplicationSubnetPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Name,
        [object]$Site,
        [string]$Description,
        [string]$Location
    )

    $subnetName = ConvertTo-PSGPOSubnetName -Name $Name
    Assert-PSGPOReplicationNameFree -List $Topology.Subnets -Name $subnetName -Kind Subnet
    $found = if ($Site) { Resolve-PSGPOReplicationItem -Topology $Topology -Kind Site -Identity $Site }
    $dn = "CN=$([GPOToolsDirectory]::EscapeRdnValue($subnetName)),CN=Subnets,$($Topology.SitesDistinguishedName)"
    $attributes = [ordered]@{ objectClass = 'subnet' }
    if ($found) { $attributes.siteObject = $found.DistinguishedName }
    if ($Description) { $attributes.description = $Description }
    if ($Location) { $attributes.location = $Location }
    New-PSGPOReplicationPlan -Action NewReplicationSubnet -Target $dn -ObjectClass subnet -ObjectName $subnetName -Changes @(
        New-PSGPOEntryChange -Kind Add -DistinguishedName $dn -Attributes $attributes -Undo (New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn)
    ) -Details ([ordered]@{ Name = $subnetName; Site = $(if ($found) { $found.Name } else { '' }); Description = $Description; Location = $Location })
}

# A subnet changed ($Setting: Site, '' or $null for none; Description; Location).
function Get-PSGPOSetReplicationSubnetPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationSubnet]$Subnet, [Parameter(Mandatory)] [hashtable]$Setting)

    $replace = [ordered]@{}
    $before = [ordered]@{}
    $details = [ordered]@{ Subnet = $Subnet.Name }
    if ($Setting.ContainsKey('Site')) {
        $found = if ($Setting.Site) { Resolve-PSGPOReplicationItem -Topology $Topology -Kind Site -Identity $Setting.Site }
        $siteDn = if ($found) { $found.DistinguishedName } else { '' }
        if ($siteDn -ne $Subnet.SiteDistinguishedName) {
            $replace.siteObject = $(if ($siteDn) { $siteDn } else { $null })
            $before.siteObject = $(if ($Subnet.SiteDistinguishedName) { $Subnet.SiteDistinguishedName } else { $null })
            $details.Site = $(if ($found) { $found.Name } else { '' })
        }
    }
    foreach ($key in 'Description', 'Location') {
        if ($Setting.ContainsKey($key) -and "$($Setting[$key])" -cne $Subnet.$key) {
            $replace[$key.ToLowerInvariant()] = "$($Setting[$key])"
            $before[$key.ToLowerInvariant()] = $Subnet.$key
            $details[$key] = "$($Setting[$key])"
        }
    }
    $changes = if ($replace.Count) { @(New-PSGPOReplaceChange -DistinguishedName $Subnet.DistinguishedName -Replace $replace -Before $before) } else { @() }
    New-PSGPOReplicationPlan -Action SetReplicationSubnet -Target $Subnet.DistinguishedName -ObjectClass subnet -ObjectName $Subnet.Name -Changes $changes -Details $details
}

# A subnet deleted.
function Get-PSGPORemoveReplicationSubnetPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationSubnet]$Subnet)

    New-PSGPOReplicationPlan -Action RemoveReplicationSubnet -Target $Subnet.DistinguishedName -ObjectClass subnet -ObjectName $Subnet.Name -Changes @(
        New-PSGPOEntryChange -Kind Delete -DistinguishedName $Subnet.DistinguishedName
    ) -Details ([ordered]@{ Subnet = $Subnet.Name; Site = $Subnet.Site })
}

# The sites of a site link: two at least, as Active Directory Sites and Services asks. $Minimum 1:
# as LDAP and the ActiveDirectory module accept it (the DEFAULTIPSITELINK of a forest of one site).
function Resolve-PSGPOSiteLinkSite {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationSite[]])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [object[]]$Site = @(), [ValidateRange(1, 2)] [int]$Minimum = 2)

    $found = [System.Collections.Generic.List[GPOToolsReplicationSite]]::new()
    foreach ($each in @($Site | Where-Object { $_ })) {
        $one = Resolve-PSGPOReplicationItem -Topology $Topology -Kind Site -Identity $each
        if (-not @($found | Where-Object DistinguishedName -EQ $one.DistinguishedName).Count) { $found.Add($one) }
    }
    if ($found.Count -lt $Minimum) { throw $(if ($Minimum -eq 1) { 'A site link has one site at least.' } else { 'A site link joins two sites at least.' }) }
    , [GPOToolsReplicationSite[]]$found.ToArray()
}

# The cost and the interval of a site link, as Active Directory Sites and Services accepts them.
function Test-PSGPOSiteLinkSetting {
    [CmdletBinding()]
    param([hashtable]$Setting)

    if ($Setting.ContainsKey('Cost') -and ([int]$Setting.Cost -lt 1 -or [int]$Setting.Cost -gt 32767)) { throw "The cost of a site link is 1 to 32767, not $($Setting.Cost)." }
    if ($Setting.ContainsKey('ReplicationInterval') -and ([int]$Setting.ReplicationInterval -lt 15 -or [int]$Setting.ReplicationInterval -gt 10080 -or [int]$Setting.ReplicationInterval % 15)) {
        throw "A site link replicates every 15 to 10080 minutes, by 15, not $($Setting.ReplicationInterval)."
    }
}

# A transport by its name (IP, SMTP) or itself.
function Resolve-PSGPOReplicationTransportName {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationTransport])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [AllowNull()] [object]$Transport)

    Resolve-PSGPOReplicationItem -Topology $Topology -Kind Transport -Identity $(if ($Transport) { $Transport } else { 'IP' })
}

# A site link of a transport between sites ($Setting: Cost, ReplicationInterval, ChangeNotification,
# Schedule, Description).
function Get-PSGPONewReplicationSiteLinkPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Name,
        [object]$Transport,
        [object[]]$Site = @(),
        [hashtable]$Setting = @{},
        [int]$MinimumSite = 2
    )

    Test-PSGPOReplicationName -Name $Name -Kind SiteLink
    $foundTransport = Resolve-PSGPOReplicationTransportName -Topology $Topology -Transport $Transport
    Assert-PSGPOReplicationNameFree -List (Get-PSGPOTransportChild -Topology $Topology -Transport $foundTransport.Name) -Name $Name -Kind SiteLink -Where $foundTransport.Name
    $sites = Resolve-PSGPOSiteLinkSite -Topology $Topology -Site $Site -Minimum $MinimumSite
    Test-PSGPOSiteLinkSetting -Setting $Setting
    $dn = "CN=$([GPOToolsDirectory]::EscapeRdnValue($Name)),$($foundTransport.DistinguishedName)"
    $cost = if ($Setting.ContainsKey('Cost')) { [int]$Setting.Cost } else { 100 }
    $interval = if ($Setting.ContainsKey('ReplicationInterval')) { [int]$Setting.ReplicationInterval } else { 180 }
    $attributes = [ordered]@{ objectClass = 'siteLink'; siteList = [string[]]@($sites.DistinguishedName); cost = "$cost"; replInterval = "$interval" }
    if ($Setting.ChangeNotification) { $attributes.options = '1' }
    $schedule = Resolve-PSGPOReplicationSchedule -Schedule $Setting.Schedule
    if ($schedule -and -not $schedule.IsAlways()) { $bytes = $schedule.ToBytes(); $attributes.schedule = $bytes }
    if ($Setting.Description) { $attributes.description = "$($Setting.Description)" }
    New-PSGPOReplicationPlan -Action NewReplicationSiteLink -Target $dn -ObjectClass siteLink -ObjectName $Name -Changes @(
        New-PSGPOEntryChange -Kind Add -DistinguishedName $dn -Attributes $attributes -Undo (New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn)
    ) -Details ([ordered]@{
            Name = $Name; Transport = $foundTransport.Name; Sites = [string[]]@($sites.Name); Cost = $cost; ReplicationInterval = $interval; ChangeNotification = [bool]$Setting.ChangeNotification
            Schedule = $(if ($schedule) { "$schedule" } else { 'Always' }); Description = "$($Setting.Description)"
        })
}

# A site link changed ($Setting: NewName, Site, Cost, ReplicationInterval, ChangeNotification,
# Schedule: $null always, Description).
function Get-PSGPOSetReplicationSiteLinkPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationSiteLink]$SiteLink, [Parameter(Mandatory)] [hashtable]$Setting, [int]$MinimumSite = 2)

    Test-PSGPOSiteLinkSetting -Setting $Setting
    $replace = [ordered]@{}
    $before = [ordered]@{}
    $details = [ordered]@{ SiteLink = $SiteLink.Name }
    if ($Setting.ContainsKey('Site')) {
        $sites = Resolve-PSGPOSiteLinkSite -Topology $Topology -Site $Setting.Site -Minimum $MinimumSite
        $dns = [string[]]@($sites.DistinguishedName)
        if (@(Compare-Object @($dns | ForEach-Object { $_.ToLowerInvariant() }) @($SiteLink.SiteDistinguishedNames | ForEach-Object { $_.ToLowerInvariant() })).Count) {
            $replace.siteList = $dns
            $before.siteList = [string[]]$SiteLink.SiteDistinguishedNames
            $details.Sites = [string[]]@($sites.Name)
        }
    }
    foreach ($pair in @(@('Cost', 'cost'), @('ReplicationInterval', 'replInterval'))) {
        if ($Setting.ContainsKey($pair[0]) -and [int]$Setting[$pair[0]] -ne $SiteLink.($pair[0])) {
            $replace[$pair[1]] = "$([int]$Setting[$pair[0]])"
            $before[$pair[1]] = "$($SiteLink.($pair[0]))"
            $details[$pair[0]] = [int]$Setting[$pair[0]]
        }
    }
    if ($Setting.ContainsKey('ChangeNotification') -and [bool]$Setting.ChangeNotification -ne $SiteLink.ChangeNotification) {
        $options = Set-PSGPOOptionBit -Options $SiteLink.Options -Bit 0x1 -Value ([bool]$Setting.ChangeNotification)
        $replace.options = $(if ($options) { "$options" } else { $null })
        $before.options = $(if ($SiteLink.Options) { "$($SiteLink.Options)" } else { $null })
        $details.ChangeNotification = [bool]$Setting.ChangeNotification
    }
    if ($Setting.ContainsKey('Schedule')) {
        $schedule = Resolve-PSGPOReplicationSchedule -Schedule $Setting.Schedule
        if ($schedule -and $schedule.IsAlways()) { $schedule = $null }
        $now = if ($SiteLink.Schedule -and -not $SiteLink.Schedule.IsAlways()) { $SiteLink.Schedule } else { $null }
        $same = if ($schedule -and $now) { [System.Linq.Enumerable]::SequenceEqual($schedule.Hours, $now.Hours) } else { -not $schedule -and -not $now }
        if (-not $same) {
            # Assigned apart: an if as a value would unroll the bytes.
            $bytes = $null
            if ($schedule) { $bytes = $schedule.ToBytes() }
            $replace.schedule = $bytes
            $old = $null
            if ($SiteLink.Schedule) { $old = $SiteLink.Schedule.ToBytes() }
            $before.schedule = $old
            $details.Schedule = $(if ($schedule) { "$schedule" } else { 'Always' })
        }
    }
    if ($Setting.ContainsKey('Description') -and "$($Setting.Description)" -cne $SiteLink.Description) {
        $replace.description = "$($Setting.Description)"
        $before.description = $SiteLink.Description
        $details.Description = "$($Setting.Description)"
    }
    $changes = [System.Collections.Generic.List[hashtable]]::new()
    if ($replace.Count) { $changes.Add((New-PSGPOReplaceChange -DistinguishedName $SiteLink.DistinguishedName -Replace $replace -Before $before)) }
    if ($Setting.NewName -and $Setting.NewName -cne $SiteLink.Name) {
        Test-PSGPOReplicationName -Name $Setting.NewName -Kind SiteLink
        Assert-PSGPOReplicationNameFree -List (Get-PSGPOTransportChild -Topology $Topology -Transport $SiteLink.Transport) -Name $Setting.NewName -Except $SiteLink.DistinguishedName -Kind SiteLink -Where $SiteLink.Transport
        $changes.Add((New-PSGPORenameChange -DistinguishedName $SiteLink.DistinguishedName -NewName $Setting.NewName))
        $details.NewName = $Setting.NewName
    }
    New-PSGPOReplicationPlan -Action SetReplicationSiteLink -Target $SiteLink.DistinguishedName -ObjectClass siteLink -ObjectName $SiteLink.Name -Changes $changes.ToArray() -Details $details
}

# A site link deleted, out of its bridges first.
function Get-PSGPORemoveReplicationSiteLinkPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationSiteLink]$SiteLink)

    $dn = $SiteLink.DistinguishedName
    $changes = @(
        foreach ($bridge in @($Topology.SiteLinkBridges | Where-Object { $_.SiteLinkDistinguishedNames -contains $dn })) {
            New-PSGPOEntryChange -Kind Modify -DistinguishedName $bridge.DistinguishedName -Remove @{ siteLinkList = $dn } -Undo (New-PSGPOEntryChange -Kind Modify -DistinguishedName $bridge.DistinguishedName -Add @{ siteLinkList = $dn })
        }
        New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn
    )
    New-PSGPOReplicationPlan -Action RemoveReplicationSiteLink -Target $dn -ObjectClass siteLink -ObjectName $SiteLink.Name -Changes $changes -Details ([ordered]@{
            SiteLink = $SiteLink.Name; Transport = $SiteLink.Transport; Sites = [string[]]@($SiteLink.Sites)
        })
}

# The site links of a bridge: two at least ($Minimum), of its transport.
function Resolve-PSGPOBridgeSiteLink {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationSiteLink[]])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [string]$Transport, [object[]]$SiteLink = @(), [ValidateRange(1, 2)] [int]$Minimum = 2)

    $found = [System.Collections.Generic.List[GPOToolsReplicationSiteLink]]::new()
    $ofTransport = [GPOToolsReplicationTopology]@{ SiteLinks = [GPOToolsReplicationSiteLink[]]@($Topology.SiteLinks | Where-Object Transport -EQ $Transport) }
    foreach ($each in @($SiteLink | Where-Object { $_ })) {
        $one = Resolve-PSGPOReplicationItem -Topology $ofTransport -Kind SiteLink -Identity $each
        if (-not @($found | Where-Object DistinguishedName -EQ $one.DistinguishedName).Count) { $found.Add($one) }
    }
    if ($found.Count -lt $Minimum) { throw "A site link bridge joins $(if ($Minimum -eq 1) { 'one site link' } else { 'two site links' }) of the transport $Transport at least." }
    , [GPOToolsReplicationSiteLink[]]$found.ToArray()
}

# A site link bridge of a transport.
function Get-PSGPONewReplicationSiteLinkBridgePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Name,
        [object]$Transport,
        [object[]]$SiteLink = @(),
        [string]$Description,
        [int]$MinimumSiteLink = 2
    )

    Test-PSGPOReplicationName -Name $Name -Kind SiteLinkBridge
    $foundTransport = Resolve-PSGPOReplicationTransportName -Topology $Topology -Transport $Transport
    Assert-PSGPOReplicationNameFree -List (Get-PSGPOTransportChild -Topology $Topology -Transport $foundTransport.Name) -Name $Name -Kind SiteLinkBridge -Where $foundTransport.Name
    $links = Resolve-PSGPOBridgeSiteLink -Topology $Topology -Transport $foundTransport.Name -SiteLink $SiteLink -Minimum $MinimumSiteLink
    $dn = "CN=$([GPOToolsDirectory]::EscapeRdnValue($Name)),$($foundTransport.DistinguishedName)"
    $attributes = [ordered]@{ objectClass = 'siteLinkBridge'; siteLinkList = [string[]]@($links.DistinguishedName) }
    if ($Description) { $attributes.description = $Description }
    New-PSGPOReplicationPlan -Action NewReplicationSiteLinkBridge -Target $dn -ObjectClass siteLinkBridge -ObjectName $Name -Changes @(
        New-PSGPOEntryChange -Kind Add -DistinguishedName $dn -Attributes $attributes -Undo (New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn)
    ) -Details ([ordered]@{ Name = $Name; Transport = $foundTransport.Name; SiteLinks = [string[]]@($links.Name); Description = $Description })
}

# A site link bridge changed ($Setting: NewName, SiteLink, Description).
function Get-PSGPOSetReplicationSiteLinkBridgePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationSiteLinkBridge]$SiteLinkBridge, [Parameter(Mandatory)] [hashtable]$Setting, [int]$MinimumSiteLink = 2)

    $bridge = $SiteLinkBridge
    $replace = [ordered]@{}
    $before = [ordered]@{}
    $details = [ordered]@{ SiteLinkBridge = $bridge.Name }
    if ($Setting.ContainsKey('SiteLink')) {
        $links = Resolve-PSGPOBridgeSiteLink -Topology $Topology -Transport $bridge.Transport -SiteLink $Setting.SiteLink -Minimum $MinimumSiteLink
        $dns = [string[]]@($links.DistinguishedName)
        if (@(Compare-Object @($dns | ForEach-Object { $_.ToLowerInvariant() }) @($bridge.SiteLinkDistinguishedNames | ForEach-Object { $_.ToLowerInvariant() })).Count) {
            $replace.siteLinkList = $dns
            $before.siteLinkList = [string[]]$bridge.SiteLinkDistinguishedNames
            $details.SiteLinks = [string[]]@($links.Name)
        }
    }
    if ($Setting.ContainsKey('Description') -and "$($Setting.Description)" -cne $bridge.Description) {
        $replace.description = "$($Setting.Description)"
        $before.description = $bridge.Description
        $details.Description = "$($Setting.Description)"
    }
    $changes = [System.Collections.Generic.List[hashtable]]::new()
    if ($replace.Count) { $changes.Add((New-PSGPOReplaceChange -DistinguishedName $bridge.DistinguishedName -Replace $replace -Before $before)) }
    if ($Setting.NewName -and $Setting.NewName -cne $bridge.Name) {
        Test-PSGPOReplicationName -Name $Setting.NewName -Kind SiteLinkBridge
        Assert-PSGPOReplicationNameFree -List (Get-PSGPOTransportChild -Topology $Topology -Transport $bridge.Transport) -Name $Setting.NewName -Except $bridge.DistinguishedName -Kind SiteLinkBridge -Where $bridge.Transport
        $changes.Add((New-PSGPORenameChange -DistinguishedName $bridge.DistinguishedName -NewName $Setting.NewName))
        $details.NewName = $Setting.NewName
    }
    New-PSGPOReplicationPlan -Action SetReplicationSiteLinkBridge -Target $bridge.DistinguishedName -ObjectClass siteLinkBridge -ObjectName $bridge.Name -Changes $changes.ToArray() -Details $details
}

# A site link bridge deleted.
function Get-PSGPORemoveReplicationSiteLinkBridgePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationSiteLinkBridge]$SiteLinkBridge)

    New-PSGPOReplicationPlan -Action RemoveReplicationSiteLinkBridge -Target $SiteLinkBridge.DistinguishedName -ObjectClass siteLinkBridge -ObjectName $SiteLinkBridge.Name -Changes @(
        New-PSGPOEntryChange -Kind Delete -DistinguishedName $SiteLinkBridge.DistinguishedName
    ) -Details ([ordered]@{ SiteLinkBridge = $SiteLinkBridge.Name; Transport = $SiteLinkBridge.Transport; SiteLinks = [string[]]@($SiteLinkBridge.SiteLinks) })
}

# An inter-site transport changed ($Setting: BridgeAllSiteLinks, IgnoreSchedules).
function Get-PSGPOSetReplicationTransportPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTransport]$Transport, [Parameter(Mandatory)] [hashtable]$Setting)

    $options = $Transport.Options
    $details = [ordered]@{ Transport = $Transport.Name }
    if ($Setting.ContainsKey('IgnoreSchedules') -and [bool]$Setting.IgnoreSchedules -ne $Transport.IgnoreSchedules) {
        $options = Set-PSGPOOptionBit -Options $options -Bit 0x1 -Value ([bool]$Setting.IgnoreSchedules)
        $details.IgnoreSchedules = [bool]$Setting.IgnoreSchedules
    }
    if ($Setting.ContainsKey('BridgeAllSiteLinks') -and [bool]$Setting.BridgeAllSiteLinks -ne $Transport.BridgeAllSiteLinks) {
        # The bit says that the bridges are required: the site links are not all bridged.
        $options = Set-PSGPOOptionBit -Options $options -Bit 0x2 -Value (-not [bool]$Setting.BridgeAllSiteLinks)
        $details.BridgeAllSiteLinks = [bool]$Setting.BridgeAllSiteLinks
    }
    $changes = if ($options -ne $Transport.Options) {
        @(New-PSGPOReplaceChange -DistinguishedName $Transport.DistinguishedName -Replace @{ options = "$options" } -Before @{ options = "$($Transport.Options)" })
    } else { @() }
    New-PSGPOReplicationPlan -Action SetReplicationTransport -Target $Transport.DistinguishedName -ObjectClass interSiteTransport -ObjectName $Transport.Name -Changes $changes -Details $details
}

# A server changed ($Setting: Description; GlobalCatalog, the option of its NTDS Settings;
# BridgeheadTransport, the transports it is a preferred bridgehead server for).
function Get-PSGPOSetReplicationServerPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationServer]$Server, [Parameter(Mandatory)] [hashtable]$Setting)

    $replace = [ordered]@{}
    $before = [ordered]@{}
    $details = [ordered]@{ Server = $Server.Name; Site = $Server.Site }
    if ($Setting.ContainsKey('Description') -and "$($Setting.Description)" -cne $Server.Description) {
        $replace.description = "$($Setting.Description)"
        $before.description = $Server.Description
        $details.Description = "$($Setting.Description)"
    }
    if ($Setting.ContainsKey('BridgeheadTransport')) {
        $transports = @(foreach ($each in @($Setting.BridgeheadTransport | Where-Object { $_ })) { Resolve-PSGPOReplicationTransportName -Topology $Topology -Transport $each })
        $names = [string[]]@($transports.Name | Sort-Object -Unique)
        if (@(Compare-Object @($names) @($Server.BridgeheadTransports | Sort-Object -Unique)).Count) {
            $replace.bridgeheadTransportList = $(if ($transports.Count) { [string[]]@($transports.DistinguishedName | Sort-Object -Unique) } else { $null })
            $before.bridgeheadTransportList = [string[]]@(foreach ($name in $Server.BridgeheadTransports) { (Resolve-PSGPOReplicationTransportName -Topology $Topology -Transport $name).DistinguishedName })
            $details.BridgeheadTransports = $names
        }
    }
    $changes = [System.Collections.Generic.List[hashtable]]::new()
    if ($replace.Count) { $changes.Add((New-PSGPOReplaceChange -DistinguishedName $Server.DistinguishedName -Replace $replace -Before $before)) }
    if ($Setting.ContainsKey('GlobalCatalog') -and [bool]$Setting.GlobalCatalog -ne $Server.IsGlobalCatalog) {
        if (-not $Server.IsDomainController) { throw "$($Server.Name) is not a domain controller: it has no NTDS Settings, and is no global catalog." }
        $options = Set-PSGPOOptionBit -Options $Server.NtdsSettingsOptions -Bit 0x1 -Value ([bool]$Setting.GlobalCatalog)
        $changes.Add((New-PSGPOReplaceChange -DistinguishedName $Server.NtdsSettingsDistinguishedName -Replace @{ options = "$options" } -Before @{ options = "$($Server.NtdsSettingsOptions)" }))
        $details.GlobalCatalog = [bool]$Setting.GlobalCatalog
    }
    New-PSGPOReplicationPlan -Action SetReplicationServer -Target $Server.DistinguishedName -ObjectClass server -ObjectName $Server.Name -Changes $changes.ToArray() -Details $details
}

# A server moved to another site, with its NTDS Settings and connections.
function Get-PSGPOMoveReplicationServerPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationServer]$Server, [Parameter(Mandatory)] [object]$Site)

    $found = Resolve-PSGPOReplicationItem -Topology $Topology -Kind Site -Identity $Site
    if ($found.DistinguishedName -eq $Server.SiteDistinguishedName) { throw "$($Server.Name) is in the site $($found.Name) already." }
    $new = "CN=$([GPOToolsDirectory]::EscapeRdnValue($Server.Name)),CN=Servers,$($found.DistinguishedName)"
    New-PSGPOReplicationPlan -Action MoveReplicationServer -Target $Server.DistinguishedName -ObjectClass server -ObjectName $Server.Name -Changes @(
        New-PSGPOEntryChange -Kind Move -DistinguishedName $Server.DistinguishedName -NewDistinguishedName $new -Undo (New-PSGPOEntryChange -Kind Move -DistinguishedName $new -NewDistinguishedName $Server.DistinguishedName)
    ) -Details ([ordered]@{ Server = $Server.Name; From = $Server.Site; To = $found.Name })
}

# A domain controller of the topology: its NTDS Settings replicate.
function Resolve-PSGPOReplicationDomainController {
    [CmdletBinding()]
    [OutputType([GPOToolsReplicationServer])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [object]$Identity)

    $server = Resolve-PSGPOReplicationItem -Topology $Topology -Kind Server -Identity $Identity
    if (-not $server.IsDomainController) { throw "$($server.Name) is not a domain controller: it has no NTDS Settings, and does not replicate." }
    $server
}

# A connection made by hand: $Server replicates from $FromServer ($Setting: Enabled, Schedule (once
# per hour by default), Description). Named as the server it replicates from by default.
function Get-PSGPONewReplicationConnectionPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology,
        [Parameter(Mandatory)] [object]$Server,
        [Parameter(Mandatory)] [object]$FromServer,
        [string]$Name,
        [hashtable]$Setting = @{}
    )

    $to = Resolve-PSGPOReplicationDomainController -Topology $Topology -Identity $Server
    $from = Resolve-PSGPOReplicationDomainController -Topology $Topology -Identity $FromServer
    if ($to.DistinguishedName -eq $from.DistinguishedName) { throw "A domain controller does not replicate from itself ($($to.Name))." }
    $existing = @($Topology.Connections | Where-Object { $_.Server -eq $to.Name -and $_.Site -eq $to.Site -and $_.FromServerDistinguishedName -eq $from.NtdsSettingsDistinguishedName })
    if ($existing.Count) { throw "$($to.Name) replicates from $($from.Name) already, by the connection $($existing[0].Name)." }
    if (-not $Name) { $Name = $from.Name }
    Test-PSGPOReplicationName -Name $Name -Kind Connection
    Assert-PSGPOReplicationNameFree -List @($Topology.Connections | Where-Object { $_.Server -eq $to.Name -and $_.Site -eq $to.Site }) -Name $Name -Kind Connection -Where "the NTDS Settings of $($to.Name)"
    $dn = "CN=$([GPOToolsDirectory]::EscapeRdnValue($Name)),$($to.NtdsSettingsDistinguishedName)"
    $enabled = if ($Setting.ContainsKey('Enabled')) { [bool]$Setting.Enabled } else { $true }
    $schedule = if ($Setting.ContainsKey('Schedule') -and $null -ne $Setting.Schedule) { Resolve-PSGPOReplicationSchedule -Schedule $Setting.Schedule } else { [GPOToolsReplicationSchedule]::new([byte]1) }
    $bytes = $schedule.ToBytes()
    $attributes = [ordered]@{
        objectClass = 'nTDSConnection'; fromServer = $from.NtdsSettingsDistinguishedName; enabledConnection = $(if ($enabled) { 'TRUE' } else { 'FALSE' }); options = '0'; schedule = $bytes
    }
    $transport = ''
    if ($from.SiteDistinguishedName -ne $to.SiteDistinguishedName) {
        $ip = Resolve-PSGPOReplicationTransportName -Topology $Topology -Transport 'IP'
        $attributes.transportType = $ip.DistinguishedName
        $transport = $ip.Name
    }
    if ($Setting.Description) { $attributes.description = "$($Setting.Description)" }
    New-PSGPOReplicationPlan -Action NewReplicationConnection -Target $dn -ObjectClass nTDSConnection -ObjectName $Name -Changes @(
        New-PSGPOEntryChange -Kind Add -DistinguishedName $dn -Attributes $attributes -Undo (New-PSGPOEntryChange -Kind Delete -DistinguishedName $dn)
    ) -Details ([ordered]@{ Name = $Name; Server = $to.Name; FromServer = $from.Name; FromSite = $from.Site; Transport = $transport; Enabled = $enabled; Schedule = "$schedule" })
}

# A connection changed ($Setting: NewName, FromServer, Enabled, Schedule, Description). One the KCC
# made becomes one made by hand: the KCC would make it again as it wants it.
function Get-PSGPOSetReplicationConnectionPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology, [Parameter(Mandatory)] [GPOToolsReplicationConnection]$Connection, [Parameter(Mandatory)] [hashtable]$Setting)

    $replace = [ordered]@{}
    $before = [ordered]@{}
    $details = [ordered]@{ Connection = $Connection.Name; Server = $Connection.Server }
    $to = Resolve-PSGPOReplicationItem -Topology $Topology -Kind Server -Identity "$([GPOToolsDirectory]::GetParentDistinguishedName([GPOToolsDirectory]::GetParentDistinguishedName($Connection.DistinguishedName)))"
    if ($Setting.ContainsKey('FromServer') -and $Setting.FromServer) {
        $from = Resolve-PSGPOReplicationDomainController -Topology $Topology -Identity $Setting.FromServer
        if ($from.DistinguishedName -eq $to.DistinguishedName) { throw "A domain controller does not replicate from itself ($($to.Name))." }
        if ($from.NtdsSettingsDistinguishedName -ne $Connection.FromServerDistinguishedName) {
            $replace.fromServer = $from.NtdsSettingsDistinguishedName
            $before.fromServer = $Connection.FromServerDistinguishedName
            $transport = if ($from.SiteDistinguishedName -ne $to.SiteDistinguishedName) { (Resolve-PSGPOReplicationTransportName -Topology $Topology -Transport 'IP').DistinguishedName } else { $null }
            $now = @($Topology.Transports | Where-Object Name -EQ $Connection.Transport | ForEach-Object { $_.DistinguishedName })[0]
            if ("$transport" -ne "$now") { $replace.transportType = $transport; $before.transportType = $now }
            $details.FromServer = $from.Name
        }
    }
    if ($Setting.ContainsKey('Enabled') -and [bool]$Setting.Enabled -ne $Connection.Enabled) {
        $replace.enabledConnection = $(if ($Setting.Enabled) { 'TRUE' } else { 'FALSE' })
        $before.enabledConnection = $(if ($Connection.Enabled) { 'TRUE' } else { 'FALSE' })
        $details.Enabled = [bool]$Setting.Enabled
    }
    if ($Setting.ContainsKey('Schedule')) {
        $schedule = Resolve-PSGPOReplicationSchedule -Schedule $(if ($null -ne $Setting.Schedule) { $Setting.Schedule } else { 15 })
        if (-not $Connection.Schedule -or -not [System.Linq.Enumerable]::SequenceEqual($schedule.Hours, $Connection.Schedule.Hours)) {
            $bytes = $schedule.ToBytes()
            $replace.schedule = $bytes
            $old = $null
            if ($Connection.Schedule) { $old = $Connection.Schedule.ToBytes() }
            $before.schedule = $old
            $details.Schedule = "$schedule"
        }
    }
    if ($Setting.ContainsKey('Description') -and "$($Setting.Description)" -cne $Connection.Description) {
        $replace.description = "$($Setting.Description)"
        $before.description = $Connection.Description
        $details.Description = "$($Setting.Description)"
    }
    if ($replace.Count -and $Connection.IsGenerated) {
        $replace.options = "$(Set-PSGPOOptionBit -Options $Connection.Options -Bit 0x1 -Value $false)"
        $before.options = "$($Connection.Options)"
        $details.MadeByHand = $true
    }
    $changes = [System.Collections.Generic.List[hashtable]]::new()
    if ($replace.Count) { $changes.Add((New-PSGPOReplaceChange -DistinguishedName $Connection.DistinguishedName -Replace $replace -Before $before)) }
    if ($Setting.NewName -and $Setting.NewName -cne $Connection.Name) {
        Test-PSGPOReplicationName -Name $Setting.NewName -Kind Connection
        Assert-PSGPOReplicationNameFree -List @($Topology.Connections | Where-Object { $_.Server -eq $Connection.Server -and $_.Site -eq $Connection.Site }) -Name $Setting.NewName -Except $Connection.DistinguishedName -Kind Connection -Where "the NTDS Settings of $($Connection.Server)"
        $changes.Add((New-PSGPORenameChange -DistinguishedName $Connection.DistinguishedName -NewName $Setting.NewName))
        $details.NewName = $Setting.NewName
    }
    New-PSGPOReplicationPlan -Action SetReplicationConnection -Target $Connection.DistinguishedName -ObjectClass nTDSConnection -ObjectName $Connection.Name -Changes $changes.ToArray() -Details $details
}

# A connection deleted (one the KCC made, it makes again when it needs it).
function Get-PSGPORemoveReplicationConnectionPlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsReplicationConnection]$Connection)

    New-PSGPOReplicationPlan -Action RemoveReplicationConnection -Target $Connection.DistinguishedName -ObjectClass nTDSConnection -ObjectName $Connection.Name -Changes @(
        New-PSGPOEntryChange -Kind Delete -DistinguishedName $Connection.DistinguishedName
    ) -Details ([ordered]@{ Connection = $Connection.Name; Server = $Connection.Server; FromServer = $Connection.FromServer; Generated = $Connection.IsGenerated })
}
