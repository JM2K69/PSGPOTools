<#
    The tree of the console of the users and computers (Start-PSGPOUsersWindow): the domain and its
    containers (New-PSGPOContainerTree), built again after Refresh, Advanced Features and Delegated
    OUs with the containers open and the one selected kept. The containers that delegate have a
    shield (Get-PSGPODelegationMarker, read once for the directory shown and again after a
    delegation changes). The selected container is listed (Show-ContainerObject, the list view).
#>

function Initialize-PSGPOUsersTreeView {
    # What the containers delegate: read once for the directory shown, kept in $console.Delegation
    # until a delegation changes; no shield when it cannot be read.
    function Get-ConsoleDelegation {
        if ($null -eq $console.Delegation -and $console.Directory) {
            try {
                $console.Delegation = Get-PSGPODelegationMarker -Directory $console.Directory
            } catch {
                Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message 'What the containers delegate cannot be read: no shield is shown.' -ErrorRecord $_
                $console.Delegation = @{}
            }
        }
        $console.Delegation
    }

    # A delegation changed: what the containers delegate read again, the tree built again (the
    # container selected kept).
    function Update-ConsoleDelegation {
        $console.Delegation = $null
        $console.StatusAfterRead = $objectStatusTextBlock.Text
        Update-ConsoleTree -Select $(if ($console.Container) { $console.Container.DistinguishedName })
    }

    # The DNs of the containers open in the tree.
    function Get-OpenContainer {
        $open = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        if (-not $console.Tree) { return , $open }
        $stack = [System.Collections.Generic.Stack[AvaloniaTreeNode]]::new()
        $stack.Push($console.Tree)
        while ($stack.Count) {
            $node = $stack.Pop()
            if ($node.IsExpanded) { $null = $open.Add($node.Tag.DistinguishedName) }
            foreach ($child in $node.Children) { $stack.Push($child) }
        }
        , $open
    }

    # The tree built again, the containers open kept, $Select selected (else the domain) and its
    # parents opened.
    function Update-ConsoleTree {
        param([string]$Select)
        if (-not $console.Directory) {
            $console.Tree = $null
            $domainTreeView.ItemsSource = $null
            $domainTreeView.IsVisible = $false
            $treeEmptyTextBlock.Text = Get-PSGPOText 'The domain could not be read: {0}' $console.DirectoryError
            $treeEmptyTextBlock.IsVisible = $true
            $treeTitleTextBlock.Text = Get-PSGPOText 'Active Directory'
            Show-ContainerObject -Container $null
            return
        }
        $open = Get-OpenContainer
        # What the account manages: the containers greyed, or hidden, read once.
        try { $console.Directory.ReadManagedState(@($console.Directory.GetContainers())) }
        catch { Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message 'What the account manages cannot be read: nothing is greyed.' -ErrorRecord $_ }
        $root = New-PSGPOContainerTree -Directory $console.Directory -Advanced:$console.Advanced -HideUnmanaged:(Test-ConsoleHideUnmanaged) -Delegation (Get-ConsoleDelegation) -DelegatedOnly:$console.DelegatedOnly
        $stack = [System.Collections.Generic.Stack[AvaloniaTreeNode]]::new()
        $stack.Push($root)
        while ($stack.Count) {
            $node = $stack.Pop()
            if ($open.Contains($node.Tag.DistinguishedName)) { $node.IsExpanded = $true }
            foreach ($child in $node.Children) { $stack.Push($child) }
        }
        $target = Find-PSGPOTreeNode -Root $root -DistinguishedName $Select
        if (-not $target) { $target = $root }
        for ($parent = $target.Parent; $parent; $parent = $parent.Parent) { $parent.IsExpanded = $true }
        $console.Tree = $root
        $treeEmptyTextBlock.IsVisible = $false
        $domainTreeView.IsVisible = $true
        $domainTreeView.ItemsSource = @($root)
        $treeTitleTextBlock.Text = $console.Directory.DomainName
        $domainTreeView.SelectedItem = $target
        # The selection listed it, unless it did not change: its objects read again all the same.
        if (-not (Test-ContainerReading -Container $target.Tag)) { Show-ContainerObject -Container $target.Tag }
    }

    # The objects of this container are being read already (posted, not done).
    function Test-ContainerReading {
        param([AllowNull()] [GPOToolsContainer]$Container)
        [bool]($Container -and $console.Container -eq $Container -and $console.Reading -and -not $console.Reading.Done)
    }

    # A container opened from the list, or from the tests: selected in the tree, its parents open.
    # The tree is built again: its nodes, PowerShell classes, do not tell the window they changed
    # (a node opened once it is drawn would stay closed).
    function Open-ConsoleContainer {
        param([Parameter(Mandatory)] [string]$DistinguishedName)
        if (-not (Find-PSGPOTreeNode -Root $console.Tree -DistinguishedName $DistinguishedName)) { return }
        Update-ConsoleTree -Select $DistinguishedName
    }

    $domainTreeView.add_SelectionChanged({
            $node = $domainTreeView.SelectedItem
            # The tree built again clears the selection first: nothing to list until the new one.
            if ($node -isnot [AvaloniaTreeNode]) { return }
            if (Test-ContainerReading -Container $node.Tag) { return }
            Show-ContainerObject -Container $node.Tag
        })
}
