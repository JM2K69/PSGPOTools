<#
    What the Directory Editor shows, as ADSI Edit (adsiedit.msc): the naming contexts of the forest
    as the roots of the tree (the domain, Configuration, Schema, the application partitions), the
    children of a node read when it is opened (one level, paged), and the list of the children of
    the node selected: Name (its RDN), Class, Distinguished Name. Kept free of Avalonia types but
    the rows and nodes, so that it is tested without a window.
#>

# The icon of an entry by its class, as the consoles show them.
function Get-PSGPODirectoryEntryIcon {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()] [string]$ObjectClass)

    switch -Regex ($ObjectClass) {
        '^(domainDNS|domain|configuration|dMD)$' { return 'organization' }
        '^(organizationalUnit|container|builtinDomain|lostAndFound|sitesContainer|subnetContainer|serversContainer|interSiteTransportContainer|msDS-QuotaContainer)$' { return 'folder' }
        '^(computer)$' { return 'desktop' }
        '^(user|inetOrgPerson|contact)$' { return 'person' }
        '^(group)$' { return 'people' }
        '^(site)$' { return 'location' }
        '^(server)$' { return 'server' }
        '^(subnet)$' { return 'globe' }
        '^(siteLink|crossRef)$' { return 'link' }
        '^(nTDSDSA|nTDSDSARO|nTDSSiteSettings)$' { return 'settings' }
        '^(classSchema|attributeSchema)$' { return 'code' }
        '^(dnsZone|dnsNode)$' { return 'globe' }
        '^(groupPolicyContainer)$' { return 'document-settings' }
        '^(msDS-PasswordSettings)$' { return 'key' }
    }
    'document'
}

# A node of the tree for an entry: its children read when it is opened (a node of a placeholder
# until then, so that it can be opened).
function New-PSGPODirectoryEditorNode {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode])]
    param(
        [Parameter(Mandatory)] [string]$Header,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$DistinguishedName,
        [AllowEmptyString()] [string]$ObjectClass = '',
        [AvaloniaTreeNode]$Parent,
        [string]$Icon,
        [string]$Context = ''
    )

    $node = [AvaloniaTreeNode]@{ Header = $Header; Parent = $Parent; ToolTip = $DistinguishedName }
    $node.Tag = @{ Kind = 'Entry'; DistinguishedName = $DistinguishedName; ObjectClass = $ObjectClass; Loaded = $false; Context = $Context; Key = $DistinguishedName.ToLowerInvariant() }
    Set-PSGPOTreeNodeIcon -Node $node -Name $(if ($Icon) { $Icon } else { Get-PSGPODirectoryEntryIcon -ObjectClass $ObjectClass })
    $node.Children.Add([AvaloniaTreeNode]@{ Header = Get-PSGPOText 'Reading...'; Parent = $node; Tag = @{ Kind = 'Placeholder' } })
    $node
}

# The roots of the tree: the naming contexts of the forest, those ADSI Edit names first.
function New-PSGPODirectoryEditorTree {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode[]])]
    param([Parameter(Mandatory)] [hashtable]$NamingContexts, [string]$Server)

    $roots = [System.Collections.Generic.List[AvaloniaTreeNode]]::new()
    $suffix = if ($Server) { " [$Server]" } else { '' }
    $named = @(
        @{ Dn = $NamingContexts.Default; Title = 'Default naming context'; Context = 'Default'; Icon = 'organization' }
        @{ Dn = $NamingContexts.Configuration; Title = 'Configuration'; Context = 'Configuration'; Icon = 'settings' }
        @{ Dn = $NamingContexts.Schema; Title = 'Schema'; Context = 'Schema'; Icon = 'code' }
    )
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($each in $named) {
        if (-not $each.Dn) { continue }
        $null = $seen.Add($each.Dn)
        $node = New-PSGPODirectoryEditorNode -Header ((Get-PSGPOText $each.Title) + $suffix) -DistinguishedName $each.Dn -Icon $each.Icon -Context $each.Context
        $node.ToolTip = $each.Dn
        $roots.Add($node)
    }
    # The application partitions (DomainDnsZones, ForestDnsZones...): by their DN.
    foreach ($dn in @($NamingContexts.All | Sort-Object)) {
        if (-not $dn -or -not $seen.Add($dn)) { continue }
        $roots.Add((New-PSGPODirectoryEditorNode -Header $dn -DistinguishedName $dn -Icon 'library' -Context 'Application'))
    }
    , [AvaloniaTreeNode[]]$roots.ToArray()
}

# The children of an entry, one level, by name: what its node and the list show.
function Get-PSGPODirectoryEditorChild {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectoryEntry[]])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$DistinguishedName)

    $entries = @($Directory.SearchEntries($DistinguishedName, 'OneLevel', '(objectClass=*)', [string[]]@('name', 'objectClass', 'distinguishedName'), [string[]]@()))
    , [GPOToolsDirectoryEntry[]]@($entries | Sort-Object { Get-PSGPORelativeDistinguishedName -DistinguishedName $_.DistinguishedName })
}

# The children of a node read into it, once: the placeholder replaced; its entries kept for the
# list.
function Read-PSGPODirectoryEditorNode {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectoryEntry[]])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [AvaloniaTreeNode]$Node, [switch]$Force)

    if ($Node.Tag.Kind -ne 'Entry') { return , [GPOToolsDirectoryEntry[]]@() }
    if ($Node.Tag.Loaded -and -not $Force) { return , [GPOToolsDirectoryEntry[]]$Node.Tag.Entries }
    $entries = Get-PSGPODirectoryEditorChild -Directory $Directory -DistinguishedName $Node.Tag.DistinguishedName
    $Node.Children.Clear()
    foreach ($entry in $entries) {
        $Node.Children.Add((New-PSGPODirectoryEditorNode -Header (Get-PSGPORelativeDistinguishedName -DistinguishedName $entry.DistinguishedName) -DistinguishedName $entry.DistinguishedName -ObjectClass $entry.ObjectClass -Parent $Node -Context $Node.Tag.Context))
    }
    $Node.Tag.Entries = $entries
    $Node.Tag.Loaded = $true
    , $entries
}

# The rows of the list for the children of a node.
function Get-PSGPODirectoryEditorRow {
    [CmdletBinding()]
    [OutputType([AvaloniaDirectoryEntryRow])]
    param([GPOToolsDirectoryEntry[]]$Entry = @(), [string]$Context = '')

    foreach ($each in $Entry) {
        $icon = Get-PSGPODirectoryEntryIcon -ObjectClass $each.ObjectClass
        [AvaloniaDirectoryEntryRow]@{
            IconData = Get-PSGPOIconData -Name $icon; IconBrush = $script:PSGPOIconBrush[$icon]; Name = Get-PSGPORelativeDistinguishedName -DistinguishedName $each.DistinguishedName
            Class = $each.ObjectClass; DistinguishedName = $each.DistinguishedName; Entry = $each; Context = $Context
        }
    }
}

# The properties of an entry, as ADSI Edit shows them: its Attribute Editor (every attribute that
# has a value) and its Security.
function New-PSGPODirectoryEntrySheet {
    [CmdletBinding()]
    [OutputType([GPOToolsPropertySheet])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$DistinguishedName)

    $attributes = $Directory.ReadAttributes($DistinguishedName)
    $sheet = [GPOToolsPropertySheet]::new()
    $sheet.DistinguishedName = $DistinguishedName
    $sheet.Name = if ($attributes.ContainsKey('name') -and $attributes['name'].Count) { "$($attributes['name'][0])" } else { [GPOToolsDirectory]::GetRdnValue($DistinguishedName) }
    $sheet.ObjectClass = if ($attributes.ContainsKey('objectClass') -and $attributes['objectClass'].Count) { "$(@($attributes['objectClass'])[-1])" } else { '' }
    $sheet.Attributes = $attributes
    $pages = @(New-PSGPOPropertyPage -Attributes $attributes -DomainName $Directory.DomainName -NetBiosName $Directory.NetBiosName -Advanced)
    $sheet.Pages = [GPOToolsPropertyPage[]]@(foreach ($name in 'Attributes', 'Security') { $pages | Where-Object Name -EQ $name })
    $sheet
}
