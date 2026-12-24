<#
    The tree and the list of the console of the users and computers, as Active Directory Users and
    Computers shows them: the domain and its containers in the tree, the containers and the
    objects of the selected one in the list. Kept free of any Avalonia type, so that they can be
    tested without a window.
#>

# The tree of the domain: a node for the domain, each container below its parent, by name; the
# containers of the advanced view (and those below them) with -Advanced only. The Tag of a node is
# its GPOToolsContainer; the domain is expanded. A container the account does not manage is greyed;
# with -HideUnmanaged, shown only when it holds one it manages (the path to it). A container that
# delegates (its marker in -Delegation) has a shield, and says to whom in its tooltip; with
# -DelegatedOnly, a container is shown only when it delegates or holds one that does (the path to it).
function New-PSGPOContainerTree {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [switch]$Advanced,
        [switch]$HideUnmanaged,
        # The markers of the containers that delegate, by DN (Get-PSGPODelegationMarker)
        [hashtable]$Delegation,
        [switch]$DelegatedOnly
    )

    $path = if ($DelegatedOnly) { Get-PSGPODelegationPath -Marker $Delegation -DomainDistinguishedName $Directory.Domain.DistinguishedName }
    $newNode = {
        param([GPOToolsContainer]$Container, [AvaloniaTreeNode]$Parent)
        $node = [AvaloniaTreeNode]::new()
        $node.Header = $Container.Name
        $node.Tag = $Container
        $node.Parent = $Parent
        $node.ToolTip = $Container.DistinguishedName
        Set-PSGPOTreeNodeIcon -Node $node -Name (Get-PSGPOContainerIconName -Container $Container)
        if (-not $Container.IsManaged) { $node.Opacity = 0.45 }
        $marker = if ($Delegation) { $Delegation[$Container.DistinguishedName] }
        if ($marker) {
            $node.HasDelegation = $true
            $node.DelegationBrush = $script:PSGPODelegationBrush[$marker.State]
            $node.ToolTip = $Container.DistinguishedName + [System.Environment]::NewLine + [System.Environment]::NewLine + $marker.Text
        }
        foreach ($child in $Container.Children) {
            if ($child.IsAdvanced -and -not $Advanced) { continue }
            if ($HideUnmanaged -and -not (Test-PSGPOManagedBelow -Container $child)) { continue }
            if ($DelegatedOnly -and -not $path.Contains($child.DistinguishedName)) { continue }
            $node.Children.Add((& $newNode $child $node))
        }
        $node
    }
    $root = & $newNode $Directory.GetRootContainer() $null
    $root.IsExpanded = $true
    $root
}

# The icon of a container: the domain, an organizational unit, the builtin domain, a container.
function Get-PSGPOContainerIconName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsContainer]$Container)

    switch ($Container.Kind) {
        'Domain' { 'globe' }
        'OrganizationalUnit' { 'organization' }
        'Builtin' { 'library' }
        default { 'folder' }
    }
}

# The node of a container in the tree ($null when the tree does not show it).
function Find-PSGPOTreeNode {
    [CmdletBinding()]
    [OutputType([AvaloniaTreeNode])]
    param(
        [AllowNull()] [AvaloniaTreeNode]$Root,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$DistinguishedName
    )

    if (-not $Root -or -not $DistinguishedName) { return $null }
    $stack = [System.Collections.Generic.Stack[AvaloniaTreeNode]]::new()
    $stack.Push($Root)
    while ($stack.Count) {
        $node = $stack.Pop()
        if ([string]::Equals($node.Tag.DistinguishedName, $DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)) { return $node }
        foreach ($child in $node.Children) { $stack.Push($child) }
    }
    $null
}

# The type of an object as Active Directory Users and Computers names it, in the language of the
# interface: User, Computer, Contact, Security Group - Global, Distribution Group - Universal...
function Get-PSGPOObjectTypeText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [object]$Item)

    if ($Item -is [GPOToolsContainer]) {
        switch ($Item.Kind) {
            'OrganizationalUnit' { return Get-PSGPOText 'Organizational unit' }
            'Builtin' { return Get-PSGPOText 'Builtin domain' }
            'Domain' { return Get-PSGPOText 'Domain' }
            default { return Get-PSGPOText 'Container' }
        }
    }
    if ($Item -is [GPOToolsGroup]) {
        $scope = switch ($Item.Scope) { 'Global' { Get-PSGPOText 'Global' } 'Universal' { Get-PSGPOText 'Universal' } default { Get-PSGPOText 'Domain Local' } }
        return Get-PSGPOText $(if ($Item.IsSecurity) { 'Security Group - {0}' } else { 'Distribution Group - {0}' }) $scope
    }
    Get-PSGPOObjectClassText -ObjectClass $Item.ObjectClass
}

# The rows of the list of a container: its containers first, then its objects, each by name, its
# icon (a disabled account greyed), its type and its description; the containers of the advanced
# view with -Advanced only.
function New-PSGPOObjectRow {
    [CmdletBinding()]
    [OutputType([AvaloniaObjectRow])]
    param(
        [AllowEmptyCollection()] [GPOToolsContainer[]]$Container = @(),
        [AllowEmptyCollection()] [GPOToolsObject[]]$Object = @(),
        [switch]$Advanced,
        # Only what the account manages: the objects it manages, the containers that hold one.
        [switch]$HideUnmanaged,
        # The domain of the objects: each row gets its folder (the results of a search).
        [string]$DomainName,
        # The markers of the containers that delegate, by DN (Get-PSGPODelegationMarker): a shield
        # on their icon, to whom in their tooltip.
        [hashtable]$Delegation
    )

    foreach ($item in @($Container | Where-Object { $Advanced -or -not $_.IsAdvanced }) + @($Object)) {
        if ($HideUnmanaged -and -not $(if ($item -is [GPOToolsContainer]) { Test-PSGPOManagedBelow -Container $item } else { $item.IsManaged })) { continue }
        $row = [AvaloniaObjectRow]::new()
        if (-not $item.IsManaged) { $row.Opacity = 0.45 }
        $row.Item = $item
        $row.Name = $item.Name
        $row.Description = $item.Description
        $row.Type = Get-PSGPOObjectTypeText -Item $item
        $row.IsContainer = $item -is [GPOToolsContainer]
        if ($DomainName) { $row.Folder = Get-PSGPOObjectFolder -DistinguishedName $item.DistinguishedName -DomainName $DomainName }
        $icon = if ($row.IsContainer) { Get-PSGPOContainerIconName -Container $item }
        elseif ($item -is [GPOToolsComputer]) { if ($item.IsDomainController) { 'server' } else { 'desktop' } }
        elseif ($item -is [GPOToolsUser] -or $item -is [GPOToolsContact]) { 'person' }
        elseif ($item -is [GPOToolsGroup]) { 'people' }
        else { 'document' }
        $row.IconData = Get-PSGPOIconData -Name $icon
        $row.IconBrush = $script:PSGPOIconBrush[$icon]
        # A contact has no account: its own colour. A disabled account: grey.
        if ($item -is [GPOToolsContact]) { $row.IconBrush = '#038387' }
        if (($item -is [GPOToolsUser] -or $item -is [GPOToolsComputer]) -and $item.IsDisabled) { $row.IconBrush = '#8A8886' }
        $marker = if ($Delegation -and $row.IsContainer) { $Delegation[$item.DistinguishedName] }
        if ($marker) {
            $row.HasDelegation = $true
            $row.DelegationBrush = $script:PSGPODelegationBrush[$marker.State]
            $row.ToolTip = $marker.Text
        }
        $row
    }
}
