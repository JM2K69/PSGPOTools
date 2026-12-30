<#
    What the console of the DNS shows, as the DNS Manager of Windows (dnsmgmt.msc): the tree (the
    domain, its forward and reverse lookup zones, the folders of a zone) and the rows of the list
    (the zones of a group, the folders and records of a zone or of a folder). A zone keeps its
    records under nodes whose names have several labels (_ldap._tcp.Default-First-Site-Name._sites):
    the console shows them as folders from the right (_sites, Default-First-Site-Name, _tcp) and the
    record by its first label (_ldap); a node another one is below is a folder, its own records in
    it as (same as parent folder). Kept free of Avalonia types but the rows and nodes, so that it is
    tested without a window.
#>

# Where each record of a zone shows: its folder (a relative name: '' for the zone) and its name in
# the list; the folders, each after its parent.
function Get-PSGPODnsFolderLayout {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowEmptyCollection()] [GPOToolsDnsRecord[]]$Record = @())

    $names = @($Record | ForEach-Object { if ($_.Name -eq '@') { '' } else { $_.Name } } | Select-Object -Unique)
    $folders = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($name in $names) {
        $labels = @($name -split '\.')
        for ($i = 1; $i -lt $labels.Count; $i++) { $null = $folders.Add(($labels[$i..($labels.Count - 1)] -join '.')) }
    }
    $placed = foreach ($each in $Record) {
        $name = if ($each.Name -eq '@') { '' } else { $each.Name }
        if (-not $name) { @{ Record = $each; Folder = ''; Name = '' } }
        elseif ($folders.Contains($name)) { @{ Record = $each; Folder = $name; Name = '' } }
        else {
            $labels = @($name -split '\.')
            @{ Record = $each; Folder = $(if ($labels.Count -gt 1) { $labels[1..($labels.Count - 1)] -join '.' } else { '' }); Name = $labels[0] }
        }
    }
    # Each folder after its parent: by the labels from the right.
    $sorted = @($folders | Sort-Object @{ Expression = { $labels = @($_ -split '\.'); [array]::Reverse($labels); $labels -join "`u{1}" } })
    @{ Folders = [string[]]$sorted; Placed = @($placed) }
}

# The parent of a folder of a zone: the folder of its labels but the first; '' for the zone.
function Get-PSGPODnsParentFolder {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()] [string]$Folder)

    $labels = @($Folder -split '\.')
    if ($labels.Count -le 1) { return '' }
    $labels[1..($labels.Count - 1)] -join '.'
}

# How the DNS Manager names a zone by its type and where it is: Active Directory-Integrated Primary.
function Get-PSGPODnsZoneTypeText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsZone]$Zone)

    if (-not $Zone.IsDsIntegrated) { return (Get-PSGPOText $(switch ($Zone.ZoneType) { 'Primary' { 'Primary' } 'Secondary' { 'Secondary' } 'Stub' { 'Stub' } 'Forwarder' { 'Conditional Forwarder' } default { 'Cache' } })) }
    Get-PSGPOText $(switch ($Zone.ZoneType) {
            'Primary' { 'Active Directory-Integrated Primary' }
            'Stub' { 'Active Directory-Integrated Stub' }
            'Forwarder' { 'Active Directory-Integrated Conditional Forwarder' }
            'Secondary' { 'Secondary' }
            default { 'Cache' }
        })
}

# To which servers a zone is replicated, by its partition.
function Get-PSGPODnsPartitionText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Partition)

    Get-PSGPOText $(switch ($Partition) {
            'Forest' { 'All DNS servers in this forest' }
            'Legacy' { 'All domain controllers in this domain (for Windows 2000 compatibility)' }
            default { 'All DNS servers in this domain' }
        })
}

# Where a zone is: to which servers it is replicated, or the server and the file that have it.
function Get-PSGPODnsPlaceText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsZone]$Zone)

    if ($Zone.IsDsIntegrated) { return (Get-PSGPODnsPartitionText -Partition $Zone.Partition) }
    if ($Zone.ZoneFile) { return (Get-PSGPOText 'File {0} of {1}, not replicated' $Zone.ZoneFile $Zone.DnsServer) }
    Get-PSGPOText 'On {0} only, not replicated' $Zone.DnsServer
}

# The dynamic updates of a zone, as its properties name them.
function Get-PSGPODnsUpdateText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$DynamicUpdate)

    Get-PSGPOText $(switch ($DynamicUpdate) { 'Secure' { 'Secure only' } 'NonsecureAndSecure' { 'Nonsecure and secure' } default { 'None' } })
}

# A zone in one line: its type, where it is replicated, its dynamic updates, its aging.
function Get-PSGPODnsZoneSummary {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsZone]$Zone)

    @(
        Get-PSGPODnsZoneTypeText -Zone $Zone
        Get-PSGPODnsPlaceText -Zone $Zone
        Get-PSGPOText 'Dynamic updates: {0}' (Get-PSGPODnsUpdateText -DynamicUpdate $Zone.DynamicUpdate)
        $(if ($Zone.AgingEnabled) { Get-PSGPOText 'Aging: no-refresh {0} h, refresh {1} h' $Zone.NoRefreshInterval $Zone.RefreshInterval } else { Get-PSGPOText 'Aging: off' })
    ) -join ' - '
}

# The name of a zone; with its place when another one of $Among has the same name (two partitions, or
# Active Directory and a file).
function Get-PSGPODnsZoneLabel {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDnsZone]$Zone, [AllowEmptyCollection()] [GPOToolsDnsZone[]]$Among = @())

    if (@($Among | Where-Object Name -EQ $Zone.Name).Count -lt 2) { return $Zone.Name }
    "$($Zone.Name) ($(switch ($Zone.Partition) { 'Domain' { 'DomainDnsZones' } 'Forest' { 'ForestDnsZones' } 'Legacy' { 'System' } default { $Zone.ZoneFile } }))"
}

# The tree of the DNS of a domain: the domain, its forward and reverse lookup zones (each node its
# Tag: Kind Root, Group, Zone; Zones; Zone).
function New-PSGPODnsTree {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode])]
    param([Parameter(Mandatory)] [string]$DomainName, [AllowEmptyCollection()] [GPOToolsDnsZone[]]$Zone = @())

    $root = [AvaloniaTreeNode]@{ Header = $DomainName; IsExpanded = $true; Tag = @{ Kind = 'Root'; Zones = @($Zone) } }
    Set-PSGPOTreeNodeIcon -Node $root -Name 'server'
    foreach ($group in @(@('Forward', 'Forward Lookup Zones'), @('Reverse', 'Reverse Lookup Zones'))) {
        $zones = @($Zone | Where-Object Kind -EQ $group[0])
        $node = [AvaloniaTreeNode]@{ Header = Get-PSGPOText $group[1]; IsExpanded = $true; Parent = $root; Tag = @{ Kind = 'Group'; Group = $group[0]; Zones = $zones } }
        Set-PSGPOTreeNodeIcon -Node $node -Name 'folder'
        foreach ($each in $zones) {
            $child = [AvaloniaTreeNode]@{ Header = Get-PSGPODnsZoneLabel -Zone $each -Among $zones; Parent = $node; ToolTip = Get-PSGPODnsZoneSummary -Zone $each; Tag = @{ Kind = 'Zone'; Zone = $each; Folder = '' } }
            Set-PSGPOTreeNodeIcon -Node $child -Name 'globe'
            $node.Children.Add($child)
        }
        $root.Children.Add($node)
    }
    $root
}

# The folders of a zone added below its node, once its records are read: each one its Tag (Kind
# Folder, Zone, Folder: its relative name).
function Add-PSGPODnsFolderNode {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The nodes of a tree.')]
    param([Parameter(Mandatory)] [AvaloniaTreeNode]$ZoneNode, [Parameter(Mandatory)] [hashtable]$Layout)

    $ZoneNode.Children.Clear()
    $nodes = @{ '' = $ZoneNode }
    foreach ($folder in $Layout.Folders) {
        $parent = $nodes[(Get-PSGPODnsParentFolder -Folder $folder)]
        if (-not $parent) { $parent = $ZoneNode }
        $node = [AvaloniaTreeNode]@{ Header = @($folder -split '\.')[0]; Parent = $parent; ToolTip = "$folder.$($ZoneNode.Tag.Zone.Name)"; Tag = @{ Kind = 'Folder'; Zone = $ZoneNode.Tag.Zone; Folder = $folder } }
        Set-PSGPOTreeNodeIcon -Node $node -Name 'folder'
        $parent.Children.Add($node)
        $nodes[$folder] = $node
    }
}

# The rows of the list for a node of the tree: the zones of a group (or of the domain), or the
# folders and records of a zone or of a folder.
function Get-PSGPODnsRow {
    [CmdletBinding()]
    [OutputType([AvaloniaDnsRow])]
    param([Parameter(Mandatory)] [hashtable]$Tag, [hashtable]$Layout)

    $folderData = Get-PSGPOIconData -Name 'folder'
    switch ($Tag.Kind) {
        { $_ -in 'Root', 'Group' } {
            foreach ($zone in @($Tag.Zones)) {
                [AvaloniaDnsRow]@{ IconData = Get-PSGPOIconData -Name 'globe'; IconBrush = $script:PSGPOIconBrush['globe']; Name = $zone.Name; Type = Get-PSGPODnsZoneTypeText -Zone $zone; Data = Get-PSGPODnsPlaceText -Zone $zone; Kind = 'Zone'; Item = $zone }
            }
        }
        default {
            if (-not $Layout) { return }
            $here = "$($Tag.Folder)"
            foreach ($folder in @($Layout.Folders | Where-Object { (Get-PSGPODnsParentFolder -Folder $_) -eq $here })) {
                [AvaloniaDnsRow]@{ IconData = $folderData; IconBrush = $script:PSGPOIconBrush['folder']; Name = @($folder -split '\.')[0]; Kind = 'Folder'; Item = $folder }
            }
            $static = Get-PSGPOText 'static'
            foreach ($placed in @($Layout.Placed | Where-Object { $_.Folder -eq $here })) {
                $record = $placed.Record
                [AvaloniaDnsRow]@{
                    IconData = Get-PSGPOIconData -Name 'document'; IconBrush = $script:PSGPOIconBrush['document']
                    Name = $(if ($placed.Name) { $placed.Name } else { Get-PSGPOText '(same as parent folder)' })
                    Type = $(if ($script:PSGPODnsTypeText.ContainsKey($record.Type)) { Get-PSGPOText $script:PSGPODnsTypeText[$record.Type] } else { $record.Type })
                    Data = $record.Data
                    TimeStamp = $(if ($record.TimeStamp) { ([datetime]$record.TimeStamp).ToLocalTime().ToString('g') } else { $static })
                    Kind = 'Record'; Item = $record
                }
            }
        }
    }
}
