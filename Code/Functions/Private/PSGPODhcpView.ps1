<#
    What the console of the DHCP shows, as the DHCP console of Windows (dhcpmgmt.msc): the tree (the
    DHCP servers, their scopes, server options, policies, option definitions and classes; a scope
    its address pool, address leases, reservations, scope options and policies; a reservation and a
    policy their options) and the rows of the list of each node, its columns those of its kind. Kept free of Avalonia types but the rows and nodes, so
    that it is tested without a window.
#>

# The kind of a DHCP server, in words.
function Get-PSGPODhcpServerKindText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer)

    Get-PSGPOText $(switch ($DhcpServer.Kind) { 'Windows' { 'DHCP server of Windows' } 'Kea' { 'Kea' } 'Isc' { 'ISC dhcpd' } default { 'In memory' } })
}

# The kind of server a DHCP server behaves as: in memory, the kind it stands for (its description:
# kind), Windows when none is given.
function Get-PSGPODhcpServerBehavior {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer)

    if ($DhcpServer.Kind -ne 'Memory') { return $DhcpServer.Kind }
    if ($DhcpServer.MemoryKind) { $DhcpServer.MemoryKind } else { 'Windows' }
}

# A scope as the tree names it: Scope [10.0.1.0] Paris - Workstations.
function Get-PSGPODhcpScopeHeader {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    (Get-PSGPOText 'Scope [{0}] {1}' $Scope.ScopeId $Scope.Name).TrimEnd()
}

# The tree of the DHCP: its servers, below a root (Tag: Kind Root, Servers; a server Kind Server,
# Server). Their scopes are added once read (Add-PSGPODhcpScopeNode).
function New-PSGPODhcpTree {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode])]
    param([Parameter(Mandatory)] [string]$Title, [AllowEmptyCollection()] [GPOToolsDhcpServer[]]$DhcpServer = @())

    $root = [AvaloniaTreeNode]@{ Header = $Title; IsExpanded = $true; Tag = @{ Kind = 'Root'; Servers = @($DhcpServer) } }
    Set-PSGPOTreeNodeIcon -Node $root -Name 'globe'
    foreach ($each in $DhcpServer) {
        $node = [AvaloniaTreeNode]@{ Header = $each.Name; Parent = $root; ToolTip = "$(Get-PSGPODhcpServerKindText -DhcpServer $each) - $($each.Source)"; Tag = @{ Kind = 'Server'; Server = $each } }
        Set-PSGPOTreeNodeIcon -Node $node -Name 'server'
        $root.Children.Add($node)
    }
    $root
}

# A node below a node of the tree, of a kind of the DHCP, its tag with the server and the scope of
# its parent.
function New-PSGPODhcpNode {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A node of a tree.')]
    [OutputType([AvaloniaTreeNode])]
    param([Parameter(Mandatory)] [AvaloniaTreeNode]$Parent, [Parameter(Mandatory)] [string]$Kind, [Parameter(Mandatory)] [string]$Header, [string]$Icon = 'folder', [hashtable]$Tag = @{})

    $all = @{ Kind = $Kind; Server = $Parent.Tag.Server; Scope = $Parent.Tag.Scope }
    foreach ($key in $Tag.Keys) { $all[$key] = $Tag[$key] }
    $node = [AvaloniaTreeNode]@{ Header = $Header; Parent = $Parent; Tag = $all }
    Set-PSGPOTreeNodeIcon -Node $node -Name $Icon
    $Parent.Children.Add($node)
    $node
}

# The scopes of a server added below its node, each with its folders (Address Pool, Address
# Leases, Reservations, Scope Options, Policies), then its Server Options, Policies, Option
# Definitions and, for a server of Windows, its User and Vendor Classes.
function Add-PSGPODhcpScopeNode {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The nodes of a tree.')]
    param([Parameter(Mandatory)] [AvaloniaTreeNode]$ServerNode, [AllowEmptyCollection()] [GPOToolsDhcpScope[]]$Scope = @())

    $ServerNode.Children.Clear()
    foreach ($each in $Scope) {
        $node = New-PSGPODhcpNode -Parent $ServerNode -Kind 'Scope' -Header (Get-PSGPODhcpScopeHeader -Scope $each) -Tag @{ Scope = $each }
        $node.ToolTip = "$($each.ScopeId)/$($each.PrefixLength) - $($each.StartRange) - $($each.EndRange)"
        if ($each.State -eq 'Inactive') { $node.Opacity = 0.55; $node.ToolTip = "$($node.ToolTip) - $(Get-PSGPOText 'Inactive')" }
        $null = New-PSGPODhcpNode -Parent $node -Kind 'Pool' -Header (Get-PSGPOText 'Address Pool') -Icon 'library'
        $null = New-PSGPODhcpNode -Parent $node -Kind 'Leases' -Header (Get-PSGPOText 'Address Leases') -Icon 'desktop'
        $null = New-PSGPODhcpNode -Parent $node -Kind 'Reservations' -Header (Get-PSGPOText 'Reservations') -Icon 'lock-closed'
        $null = New-PSGPODhcpNode -Parent $node -Kind 'ScopeOptions' -Header (Get-PSGPOText 'Scope Options') -Icon 'settings'
        $null = New-PSGPODhcpNode -Parent $node -Kind 'Policies' -Header (Get-PSGPOText 'Policies') -Icon 'filter'
    }
    $null = New-PSGPODhcpNode -Parent $ServerNode -Kind 'ServerOptions' -Header (Get-PSGPOText 'Server Options') -Icon 'settings'
    $null = New-PSGPODhcpNode -Parent $ServerNode -Kind 'Policies' -Header (Get-PSGPOText 'Policies') -Icon 'filter'
    $null = New-PSGPODhcpNode -Parent $ServerNode -Kind 'Definitions' -Header (Get-PSGPOText 'Option Definitions') -Icon 'document-settings'
    if ((Get-PSGPODhcpServerBehavior -DhcpServer $ServerNode.Tag.Server) -eq 'Windows') {
        $null = New-PSGPODhcpNode -Parent $ServerNode -Kind 'Classes' -Header (Get-PSGPOText 'User and Vendor Classes') -Icon 'people'
    }
}

# The reservations of a scope added below its node Reservations: each one lists its options.
function Add-PSGPODhcpReservationNode {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The nodes of a tree.')]
    param([Parameter(Mandatory)] [AvaloniaTreeNode]$ReservationsNode, [AllowEmptyCollection()] [GPOToolsDhcpReservation[]]$Reservation = @())

    $ReservationsNode.Children.Clear()
    foreach ($each in $Reservation) {
        $node = New-PSGPODhcpNode -Parent $ReservationsNode -Kind 'Reservation' -Header "[$($each.IPAddress)] $($each.Name)".TrimEnd() -Icon 'desktop' -Tag @{ Reservation = $each }
        $node.ToolTip = "$($each.IPAddress) $($each.ClientId) $($each.Description)".TrimEnd()
    }
}

# The policies of a server or of a scope added below its node Policies: each one lists its options;
# a policy disabled is greyed.
function Add-PSGPODhcpPolicyNode {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The nodes of a tree.')]
    param([Parameter(Mandatory)] [AvaloniaTreeNode]$PoliciesNode, [AllowEmptyCollection()] [GPOToolsDhcpPolicy[]]$Policy = @())

    $PoliciesNode.Children.Clear()
    foreach ($each in $Policy) {
        $node = New-PSGPODhcpNode -Parent $PoliciesNode -Kind 'Policy' -Header $each.Name -Icon 'filter' -Tag @{ Policy = $each }
        $node.ToolTip = Format-PSGPODhcpPolicyCondition -Policy $each
        if (-not $each.Enabled) { $node.Opacity = 0.55; $node.ToolTip = "$($node.ToolTip) - $(Get-PSGPOText 'Disabled')" }
    }
}

# A kind of condition of a policy, in words, as the DHCP console of Windows names it.
function Get-PSGPODhcpPolicyConditionName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Type)

    switch ($Type) {
        'VendorClass' { Get-PSGPOText 'Vendor Class' }
        'UserClass' { Get-PSGPOText 'User Class' }
        'MacAddress' { Get-PSGPOText 'MAC Address' }
        'ClientId' { Get-PSGPOText 'Client Identifier' }
        'Fqdn' { Get-PSGPOText 'Fully Qualified Domain Name' }
        'RelayAgent' { Get-PSGPOText 'Relay Agent Information' }
        'CircuitId' { Get-PSGPOText 'Agent Circuit ID' }
        'RemoteId' { Get-PSGPOText 'Agent Remote ID' }
        'SubscriberId' { Get-PSGPOText 'Subscriber ID' }
        default { $Type }
    }
}

# The conditions of a policy in a line: Vendor Class = IP Phones AND MAC Address <> 00-15-5d*; the
# test of a client class of Kea not written by HGPM as Kea has it.
function Format-PSGPODhcpPolicyCondition {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpPolicy]$Policy)

    $parts = @(foreach ($each in @($Policy.Conditions)) {
            if (-not $each) { continue }
            $operator = if ($each.Operator -eq 'NE') { '<>' } else { '=' }
            "$(Get-PSGPODhcpPolicyConditionName -Type $each.Type) $operator $(@($each.Value) -join ', ')"
        })
    if (-not $parts.Count) { return "$($Policy.Expression)" }
    $parts -join " $(if ($Policy.Condition -eq 'OR') { Get-PSGPOText 'OR' } else { Get-PSGPOText 'AND' }) "
}

# The headers of the columns of the list for a kind of node: the name, then four (empty: hidden).
function Get-PSGPODhcpColumn {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)] [string]$Kind)

    $names = switch ($Kind) {
        'Root' { 'Name', 'Kind', 'Version', 'Source', '' }
        'Server' { 'Name', 'State', 'Address range', 'Description', '' }
        'Scope' { 'Contents of Scope', '', '', '', '' }
        'Pool' { 'Start IP Address', 'End IP Address', 'Description', '', '' }
        'Leases' { 'Client IP Address', 'Name', 'Lease Expiration', 'Unique ID', '' }
        'Reservations' { 'Reservation', 'Name', 'Unique ID', 'Description', '' }
        'Policies' { 'Policy Name', 'Processing Order', 'Status', 'Conditions', 'Description' }
        'Definitions' { 'Option Name', 'Data Type', 'Vendor Class', 'Origin', 'Description' }
        'Classes' { 'Class Name', 'Type', 'Data', 'Description', '' }
        default { 'Option Name', 'Vendor', 'Value', 'Class', 'Policy Name' }
    }
    , [string[]]@(foreach ($each in $names) { if ($each) { Get-PSGPOText $each } else { '' } })
}

# The rows of the list for a node of the tree, from what was read for it ($Data: Scopes, Leases,
# Reservations, Options, Policies, Definitions, Classes).
function Get-PSGPODhcpRow {
    [CmdletBinding()]
    [OutputType([AvaloniaDhcpRow])]
    param([Parameter(Mandatory)] [hashtable]$Tag, [hashtable]$Data = @{})

    $row = {
        param([string]$Icon, [string]$Name, [string]$Kind, [object]$Item, [string]$Column1, [string]$Column2, [string]$Column3, [string]$Column4)
        [AvaloniaDhcpRow]@{ IconData = Get-PSGPOIconData -Name $Icon; IconBrush = $script:PSGPOIconBrush[$Icon]; Name = $Name; Kind = $Kind; Item = $Item; Column1 = $Column1; Column2 = $Column2; Column3 = $Column3; Column4 = $Column4 }
    }
    switch ($Tag.Kind) {
        'Root' {
            foreach ($server in @($Tag.Servers)) { & $row 'server' $server.Name 'Server' $server (Get-PSGPODhcpServerKindText -DhcpServer $server) $server.Version $server.Source }
        }
        'Server' {
            foreach ($scope in @($Data.Scopes)) {
                $each = & $row 'folder' (Get-PSGPODhcpScopeHeader -Scope $scope) 'Scope' $scope (Get-PSGPOText $scope.State) "$($scope.StartRange) - $($scope.EndRange)" $scope.Description
                if ($scope.State -eq 'Inactive') { $each.Opacity = 0.55 }
                $each
            }
            & $row 'settings' (Get-PSGPOText 'Server Options') 'Folder' 'ServerOptions'
            & $row 'filter' (Get-PSGPOText 'Policies') 'Folder' 'Policies'
            & $row 'document-settings' (Get-PSGPOText 'Option Definitions') 'Folder' 'Definitions'
            if ($Tag.Server -and (Get-PSGPODhcpServerBehavior -DhcpServer $Tag.Server) -eq 'Windows') { & $row 'people' (Get-PSGPOText 'User and Vendor Classes') 'Folder' 'Classes' }
        }
        'Scope' {
            & $row 'library' (Get-PSGPOText 'Address Pool') 'Folder' 'Pool'
            & $row 'desktop' (Get-PSGPOText 'Address Leases') 'Folder' 'Leases'
            & $row 'lock-closed' (Get-PSGPOText 'Reservations') 'Folder' 'Reservations'
            & $row 'settings' (Get-PSGPOText 'Scope Options') 'Folder' 'ScopeOptions'
            & $row 'filter' (Get-PSGPOText 'Policies') 'Folder' 'Policies'
        }
        'Pool' {
            $scope = $Tag.Scope
            if ($scope.StartRange) { & $row 'library' $scope.StartRange 'Range' ([GPOToolsDhcpRange]::new($scope.StartRange, $scope.EndRange)) $scope.EndRange (Get-PSGPOText 'Address range for distribution') }
            foreach ($each in @($scope.Exclusions)) { & $row 'delete' $each.StartAddress 'Exclusion' $each $each.EndAddress (Get-PSGPOText 'IP addresses excluded from distribution') }
        }
        'Leases' {
            $now = [datetime]::Now
            foreach ($lease in @($Data.Leases)) {
                $expires = switch ($lease.State) {
                    'Reserved' { Get-PSGPOText 'Reservation (inactive)' }
                    'Declined' { Get-PSGPOText 'Declined (BAD_ADDRESS)' }
                    default {
                        if ($null -eq $lease.Expires) { Get-PSGPOText 'Unlimited' }
                        elseif ($lease.State -eq 'Expired' -or $lease.Expires -lt $now) { Get-PSGPOText '{0} (expired)' ([datetime]$lease.Expires).ToString('g') }
                        else { ([datetime]$lease.Expires).ToString('g') }
                    }
                }
                $each = & $row 'desktop' $lease.IPAddress 'Lease' $lease $lease.HostName $expires $lease.ClientId
                if ($lease.State -in 'Expired', 'Declined') { $each.Opacity = 0.55 }
                $each
            }
        }
        'Reservations' {
            foreach ($reservation in @($Data.Reservations)) { & $row 'desktop' $reservation.IPAddress 'Reservation' $reservation $reservation.Name $reservation.ClientId $reservation.Description }
        }
        'Policies' {
            foreach ($policy in @($Data.Policies)) {
                $status = if ($policy.Enabled) { Get-PSGPOText 'Enabled' } else { Get-PSGPOText 'Disabled' }
                $each = & $row 'filter' $policy.Name 'Policy' $policy "$($policy.ProcessingOrder)" $status (Format-PSGPODhcpPolicyCondition -Policy $policy) $policy.Description
                if (-not $policy.Enabled) { $each.Opacity = 0.55 }
                $each
            }
        }
        'Definitions' {
            foreach ($definition in @($Data.Definitions)) {
                $origin = if ($definition.IsStandard) { Get-PSGPOText 'Standard' } else { Get-PSGPOText 'Custom' }
                $vendor = if ($definition.VendorClass) { $definition.VendorClass } else { Get-PSGPOText 'Standard' }
                $icon = if ($definition.IsStandard) { 'document-settings' } else { 'edit' }
                & $row $icon ('{0:000} {1}' -f $definition.OptionId, (Get-PSGPOText $definition.Name)) 'Definition' $definition (Get-PSGPODhcpOptionTypeText -Definition $definition) $vendor $origin $definition.Description
            }
        }
        'Classes' {
            foreach ($class in @($Data.Classes)) {
                $type = if ($class.Type -eq 'Vendor') { Get-PSGPOText 'Vendor class' } else { Get-PSGPOText 'User class' }
                $sent = if ($class.Data) { $class.Data } else { $class.DataHex }
                & $row 'people' $class.Name 'Class' $class $type $sent $class.Description
            }
        }
        default {
            foreach ($option in @($Data.Options)) {
                $vendor = if ($option.VendorClass) { $option.VendorClass } else { Get-PSGPOText 'Standard' }
                & $row 'settings' ('{0:000} {1}' -f $option.OptionId, (Get-PSGPOText $option.Name)) 'Option' $option $vendor (@($option.Value) -join ', ') $option.UserClass $option.PolicyName
            }
        }
    }
}

# What the line under the title of the list says of a node: the server, its kind and version; a
# scope, its network and range; else where the node is.
function Get-PSGPODhcpNodeSummary {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Tag)

    switch ($Tag.Kind) {
        'Root' { Get-PSGPOText '{0} DHCP server(s)' @($Tag.Servers).Count }
        'Server' { (@((Get-PSGPODhcpServerKindText -DhcpServer $Tag.Server), $Tag.Server.Version, $Tag.Server.Source) | Where-Object { $_ }) -join ' - ' }
        'Reservation' { "$($Tag.Server.Name) - $(Get-PSGPODhcpScopeHeader -Scope $Tag.Scope) - $($Tag.Reservation.IPAddress) $($Tag.Reservation.ClientId)" }
        'Policy' {
            $where = if ($Tag.Scope) { "$($Tag.Server.Name) - $(Get-PSGPODhcpScopeHeader -Scope $Tag.Scope)" } else { $Tag.Server.Name }
            $text = "$where - $(Format-PSGPODhcpPolicyCondition -Policy $Tag.Policy)"
            if ($null -ne $Tag.Policy.LeaseDuration) { $text = "$text - $(Get-PSGPOText 'Lease duration: {0}' (Format-PSGPODhcpDuration -Duration ([timespan]$Tag.Policy.LeaseDuration)))" }
            if (-not $Tag.Policy.Enabled) { $text = "$text - $(Get-PSGPOText 'Disabled')" }
            $text
        }
        { $_ -in 'ServerOptions', 'Definitions', 'Classes' -or ($_ -eq 'Policies' -and -not $Tag.Scope) } { $Tag.Server.Name }
        default {
            $scope = $Tag.Scope
            $text = "$($Tag.Server.Name) - $($scope.ScopeId)/$($scope.PrefixLength)"
            if ($Tag.Kind -eq 'Scope') { $text = "$text - $(Get-PSGPOText 'Lease duration: {0}' (Format-PSGPODhcpDuration -Duration $scope.LeaseDuration)) - $(Get-PSGPOText $scope.State)" }
            $text
        }
    }
}

# A lease duration as the DHCP console writes it: 8 days, 4 hours, 30 minutes.
function Format-PSGPODhcpDuration {
    [CmdletBinding()]
    [OutputType([string])]
    param([timespan]$Duration)

    $parts = @(
        if ($Duration.Days) { Get-PSGPOText '{0} day(s)' $Duration.Days }
        if ($Duration.Hours) { Get-PSGPOText '{0} hour(s)' $Duration.Hours }
        if ($Duration.Minutes) { Get-PSGPOText '{0} minute(s)' $Duration.Minutes }
    )
    if (-not $parts.Count) { return Get-PSGPOText '{0} second(s)' ([int]$Duration.TotalSeconds) }
    $parts -join ', '
}
