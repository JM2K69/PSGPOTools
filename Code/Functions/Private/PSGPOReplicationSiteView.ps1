<#
    What the console of the sites shows, as Active Directory Sites and Services (dssite.msc): the
    tree (the forest, Sites, Inter-Site Transports and its transports, Subnets, each site, its
    Servers, each server and its NTDS Settings) and the rows of the list of the node selected, its
    columns by the kind of the node. Kept free of Avalonia types but the rows and nodes, so that it
    is tested without a window.
#>

# A schedule in words, in the language of the interface; none: always (a site link without one
# replicates at any time).
function Get-PSGPOReplicationScheduleText {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [GPOToolsReplicationSchedule]$Schedule)

    if ($null -eq $Schedule) { return Get-PSGPOText 'Always' }
    $text = "$Schedule"
    switch -Regex ($text) {
        '^Always$' { return Get-PSGPOText 'Always' }
        '^Never$' { return Get-PSGPOText 'Never' }
        '^Once per hour$' { return Get-PSGPOText 'Once per hour' }
        '^Twice per hour$' { return Get-PSGPOText 'Twice per hour' }
        '^(\d+) times per hour$' { return Get-PSGPOText '{0} times per hour' $Matches[1] }
        '^(\d+) hours of 168$' { return Get-PSGPOText '{0} hours of 168 a week' $Matches[1] }
    }
    $text
}

# What a server is, as the list of the servers of a site says it.
function Get-PSGPOSiteServerTypeText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsReplicationServer]$Server)

    Get-PSGPOText $(if (-not $Server.IsDomainController) { 'Server' }
        elseif ($Server.IsReadOnly) { $(if ($Server.IsGlobalCatalog) { 'Read-only domain controller, global catalog' } else { 'Read-only domain controller' }) }
        elseif ($Server.IsGlobalCatalog) { 'Domain controller, global catalog' } else { 'Domain controller' })
}

# A yes or a no in the language of the interface.
function Get-PSGPOYesNoText {
    [CmdletBinding()]
    [OutputType([string])]
    param([bool]$Value)

    Get-PSGPOText $(if ($Value) { 'Yes' } else { 'No' })
}

# The tree of the sites of a forest: Kind of the Tag of each node: Root, Sites, Transports,
# Transport (Transport), Subnets, Site (Site), Servers (Site), Server (Server), NtdsSettings (Server).
function New-PSGPOSiteTree {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode])]
    param([Parameter(Mandatory)] [string]$Title, [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology)

    # Each Tag its Key: the kind of the node and the DN it shows, to find it again after a refresh.
    $node = {
        param([string]$Header, [AvaloniaTreeNode]$Parent, [string]$Icon, [hashtable]$Tag, [string]$ToolTip)
        $item = if ($Tag.Kind -in 'Servers', 'Site') { $Tag.Site } elseif ($Tag.Kind -in 'Server', 'NtdsSettings') { $Tag.Server } elseif ($Tag.Kind -eq 'Transport') { $Tag.Transport }
        $Tag.Key = if ($item) { "$($Tag.Kind)|$($item.DistinguishedName)".ToLowerInvariant() } else { $Tag.Kind }
        $made = [AvaloniaTreeNode]@{ Header = $Header; Parent = $Parent; Tag = $Tag; ToolTip = $ToolTip }
        Set-PSGPOTreeNodeIcon -Node $made -Name $Icon
        if ($Parent) { $Parent.Children.Add($made) }
        $made
    }
    $root = & $node $Title $null 'tree' @{ Kind = 'Root' } $Topology.ConfigurationNamingContext
    $root.IsExpanded = $true
    $sites = & $node (Get-PSGPOText 'Sites') $root 'folder' @{ Kind = 'Sites' } $Topology.SitesDistinguishedName
    $sites.IsExpanded = $true
    $transports = & $node (Get-PSGPOText 'Inter-Site Transports') $sites 'folder' @{ Kind = 'Transports' } ''
    foreach ($transport in $Topology.Transports) { $null = & $node $transport.Name $transports 'arrow-sync' @{ Kind = 'Transport'; Transport = $transport } $transport.DistinguishedName }
    $null = & $node (Get-PSGPOText 'Subnets') $sites 'folder' @{ Kind = 'Subnets' } ''
    foreach ($site in $Topology.Sites) {
        $siteNode = & $node $site.Name $sites 'location' @{ Kind = 'Site'; Site = $site } $(if ($site.Description) { "$($site.Name) - $($site.Description)" } else { $site.Name })
        $servers = & $node (Get-PSGPOText 'Servers') $siteNode 'folder' @{ Kind = 'Servers'; Site = $site } ''
        foreach ($server in @($Topology.Servers | Where-Object { $_.SiteDistinguishedName -eq $site.DistinguishedName })) {
            $serverNode = & $node $server.Name $servers $(if ($server.IsDomainController) { 'server' } else { 'desktop' }) @{ Kind = 'Server'; Server = $server } $server.DnsHostName
            if ($server.IsDomainController) { $null = & $node 'NTDS Settings' $serverNode 'settings' @{ Kind = 'NtdsSettings'; Server = $server } $server.NtdsSettingsDistinguishedName }
        }
    }
    $root
}

# The headers of the columns of the list after Name, by the kind of the node listed ('' a column
# not shown).
function Get-PSGPOSiteColumn {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)] [string]$Kind)

    $names = switch ($Kind) {
        'Sites' { 'Type', 'Location', 'Description', '' }
        'Transports' { 'Type', 'Bridge all site links', 'Ignore schedules', 'Description' }
        'Transport' { 'Type', 'Sites or site links', 'Cost', 'Replicate every' }
        'Subnets' { 'Site', 'Location', 'Description', '' }
        'Site' { 'Type', 'Description', '', '' }
        'Servers' { 'Type', 'DNS name', 'Bridgehead for', 'Description' }
        'Server' { 'Type', 'Global catalog', 'Description', '' }
        'NtdsSettings' { 'From Server', 'From Site', 'Transport', 'Schedule' }
        default { 'Type', '', '', '' }
    }
    , [string[]]@(foreach ($each in $names) { if ($each) { Get-PSGPOText $each } else { '' } })
}

# The rows of the list for a node of the tree: Kind of each row: Folder (Item: the kind of the node
# it opens), Site, Transport, SiteLink, SiteLinkBridge, Subnet, SiteSettings (Item: the site),
# Server, NtdsSettings (Item: the server), Connection.
function Get-PSGPOSiteRow {
    [CmdletBinding()]
    [OutputType([AvaloniaSiteRow])]
    param([Parameter(Mandatory)] [hashtable]$Tag, [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology)

    $row = {
        param([string]$Icon, [string]$Name, [string]$Kind, [object]$Item, [string[]]$Column, [double]$Opacity = 1.0)
        $made = [AvaloniaSiteRow]@{ IconData = Get-PSGPOIconData -Name $Icon; IconBrush = $script:PSGPOIconBrush[$Icon]; Name = $Name; Kind = $Kind; Item = $Item; Opacity = $Opacity }
        for ($i = 0; $i -lt [Math]::Min(4, @($Column).Count); $i++) { $made.PSObject.Properties["Column$($i + 1)"].Value = $Column[$i] }
        $made
    }
    $folder = Get-PSGPOText 'Folder'
    switch ($Tag.Kind) {
        'Root' { & $row 'folder' (Get-PSGPOText 'Sites') 'Folder' 'Sites' @($folder) }
        'Sites' {
            & $row 'folder' (Get-PSGPOText 'Inter-Site Transports') 'Folder' 'Transports' @($folder)
            & $row 'folder' (Get-PSGPOText 'Subnets') 'Folder' 'Subnets' @($folder)
            foreach ($site in $Topology.Sites) { & $row 'location' $site.Name 'Site' $site @((Get-PSGPOText 'Site'), $site.Location, $site.Description) }
        }
        'Transports' {
            foreach ($transport in $Topology.Transports) {
                & $row 'arrow-sync' $transport.Name 'Transport' $transport @((Get-PSGPOText 'Inter-Site Transport'), (Get-PSGPOYesNoText $transport.BridgeAllSiteLinks), (Get-PSGPOYesNoText $transport.IgnoreSchedules), $transport.Description)
            }
        }
        'Transport' {
            $name = $Tag.Transport.Name
            foreach ($link in @($Topology.SiteLinks | Where-Object Transport -EQ $name)) {
                & $row 'link' $link.Name 'SiteLink' $link @((Get-PSGPOText 'Site Link'), ($link.Sites -join ', '), "$($link.Cost)", (Get-PSGPOText '{0} min' $link.ReplicationInterval))
            }
            foreach ($bridge in @($Topology.SiteLinkBridges | Where-Object Transport -EQ $name)) {
                & $row 'organization' $bridge.Name 'SiteLinkBridge' $bridge @((Get-PSGPOText 'Site Link Bridge'), ($bridge.SiteLinks -join ', '))
            }
        }
        'Subnets' {
            foreach ($subnet in $Topology.Subnets) {
                & $row 'globe' $subnet.Name 'Subnet' $subnet @($(if ($subnet.Site) { $subnet.Site } else { Get-PSGPOText '(no site)' }), $subnet.Location, $subnet.Description) $(if ($subnet.Site) { 1.0 } else { 0.6 })
            }
        }
        'Site' {
            & $row 'folder' (Get-PSGPOText 'Servers') 'Folder' 'Servers' @($folder)
            if ($Tag.Site.SiteSettingsDistinguishedName) {
                & $row 'document-settings' 'NTDS Site Settings' 'SiteSettings' $Tag.Site @((Get-PSGPOText 'Site Settings'), (Get-PSGPOSiteSettingsText -Site $Tag.Site))
            }
        }
        'Servers' {
            foreach ($server in @($Topology.Servers | Where-Object { $_.SiteDistinguishedName -eq $Tag.Site.DistinguishedName })) {
                & $row $(if ($server.IsDomainController) { 'server' } else { 'desktop' }) $server.Name 'Server' $server @((Get-PSGPOSiteServerTypeText -Server $server), $server.DnsHostName, ($server.BridgeheadTransports -join ', '), $server.Description)
            }
        }
        'Server' {
            if ($Tag.Server.IsDomainController) { & $row 'settings' 'NTDS Settings' 'NtdsSettings' $Tag.Server @((Get-PSGPOText 'Domain Controller Settings'), (Get-PSGPOYesNoText $Tag.Server.IsGlobalCatalog)) }
        }
        'NtdsSettings' {
            foreach ($connection in @($Topology.Connections | Where-Object { $_.Server -eq $Tag.Server.Name -and $_.Site -eq $Tag.Server.Site })) {
                $name = if ($connection.IsGenerated) { Get-PSGPOText '<automatically generated>' } else { $connection.Name }
                $transport = if ($connection.Transport) { $connection.Transport } else { Get-PSGPOText '(same site)' }
                & $row 'arrow-import' $name 'Connection' $connection @($connection.FromServer, $connection.FromSite, $transport, (Get-PSGPOReplicationScheduleText -Schedule $connection.Schedule)) $(if ($connection.Enabled) { 1.0 } else { 0.6 })
            }
        }
    }
}

# What the NTDS Site Settings of a site say, in one line.
function Get-PSGPOSiteSettingsText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsReplicationSite]$Site)

    @(
        Get-PSGPOText 'Inter-site topology generator: {0}' $(if ($Site.InterSiteTopologyGenerator) { $Site.InterSiteTopologyGenerator } else { Get-PSGPOText '(none)' })
        Get-PSGPOText 'Universal group membership caching: {0}' (Get-PSGPOYesNoText $Site.UniversalGroupCaching)
    ) -join ' - '
}

# The line under the title of the list: what the node selected is.
function Get-PSGPOSiteNodeSummary {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Tag, [Parameter(Mandatory)] [GPOToolsReplicationTopology]$Topology)

    switch ($Tag.Kind) {
        'Root' { $Topology.ConfigurationNamingContext }
        'Sites' { Get-PSGPOText '{0} sites, {1} subnets, {2} site links, {3} servers' @($Topology.Sites).Count @($Topology.Subnets).Count @($Topology.SiteLinks).Count @($Topology.Servers).Count }
        'Transports' { Get-PSGPOText 'How the domain controllers of different sites replicate' }
        'Transport' {
            Get-PSGPOText 'Bridge all site links: {0} - Ignore schedules: {1}' (Get-PSGPOYesNoText $Tag.Transport.BridgeAllSiteLinks) (Get-PSGPOYesNoText $Tag.Transport.IgnoreSchedules)
        }
        'Subnets' { Get-PSGPOText 'The computers of a subnet belong to its site' }
        'Site' {
            @(
                $(if ($Tag.Site.Description) { $Tag.Site.Description })
                $(if ($Tag.Site.Location) { Get-PSGPOText 'Location: {0}' $Tag.Site.Location })
                Get-PSGPOText 'Subnets: {0}' $(if ($Tag.Site.Subnets.Count) { $Tag.Site.Subnets -join ', ' } else { Get-PSGPOText '(none)' })
                Get-PSGPOText 'Site links: {0}' $(if ($Tag.Site.SiteLinks.Count) { $Tag.Site.SiteLinks -join ', ' } else { Get-PSGPOText '(none)' })
            ) -join ' - '
        }
        'Servers' { Get-PSGPOText 'The servers of the site {0}' $Tag.Site.Name }
        { $_ -in 'Server', 'NtdsSettings' } {
            @($Tag.Server.DnsHostName, (Get-PSGPOSiteServerTypeText -Server $Tag.Server), $(if ($Tag.Server.Computer) { Get-PSGPOText 'Computer: {0}' $Tag.Server.Computer })) -join ' - '
        }
        default { '' }
    }
}
