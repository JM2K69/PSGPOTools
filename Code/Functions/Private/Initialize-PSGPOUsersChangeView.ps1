<#
    Delegate Control..., Move, Delete, Rename and Add to a group of the console of the users and computers
    (Start-PSGPOUsersWindow), as the menus of Active Directory Users and Computers, for the object of the row of the list or the
    container right-clicked in the tree (New-PSGPOObjectActionWindow): Delete asks to confirm, then
    again for a container that holds objects (deleted with them), and for an object protected from
    accidental deletion whether to clear its protection first; Rename asks the new name; Move the
    container, in the tree of the domain; Add to a group the groups for the objects of the rows
    selected (New-PSGPOSelectObjectWindow). Once done, the container is listed again (the one renamed
    or moved followed), the object selected; the list says it under it.

    The menus of the list and of the tree are set when they open (each view its items), their
    separators between what they show; a menu with nothing to show does not open.
#>

function Initialize-PSGPOUsersChangeView {
    # The object of Move, Delete, Rename of the list: the one of the row.
    function Get-ConsoleListChangeItem {
        $row = $objectGrid.SelectedItem
        if ($row -is [AvaloniaObjectRow]) { return $row.Item }
        $null
    }

    # Move, Delete and Rename of a menu (tree, object) for $Item: none for the domain and the builtin
    # domain, nor for a directory read only.
    function Update-ConsoleChangeMenu {
        param([Parameter(Mandatory)] [string]$Prefix, [AllowNull()] [object]$Item)
        $writable = $console.Directory -and -not $console.Directory.IsReadOnly
        $changes = [bool]($writable -and $Item -and -not ($Item -is [GPOToolsContainer] -and $Item.Kind -in [GPOToolsContainerKind]::Domain, [GPOToolsContainerKind]::Builtin))
        foreach ($name in 'Move', 'Delete', 'Rename') { (Get-Variable -Name "$($Prefix)$($name)MenuItem" -ValueOnly).IsVisible = $changes }
        if ($Prefix -eq 'object') { $objectAddToGroupMenuItem.IsVisible = [bool]($writable -and @(Get-ConsoleListMember).Count) }
    }

    # The objects of the rows selected a group can hold: users, groups, computers, contacts.
    function Get-ConsoleListMember {
        @($objectGrid.SelectedItems | Where-Object { $_ -is [AvaloniaObjectRow] -and ($_.Item -is [GPOToolsUser] -or $_.Item -is [GPOToolsGroup] -or $_.Item -is [GPOToolsComputer] -or $_.Item -is [GPOToolsContact]) } | ForEach-Object { $_.Item })
    }

    # Add to a group: the groups to add the objects of the rows selected to.
    function Show-ConsoleAddToGroup {
        $members = @(Get-ConsoleListMember)
        if (-not $members.Count) { return }
        $objectStatusTextBlock.Text = ''
        $names = (@($members.Name) | Select-Object -First 3) -join ', '
        if ($members.Count -gt 3) { $names += ', ...' }
        $select = New-PSGPOSelectObjectWindow -Directory $console.Directory -Type Group -Title (Get-PSGPOText 'Select Groups') `
            -Message (Get-PSGPOText 'The groups to add {0} to:' $names) -Context $members -OnAccept {
                param($Chosen, $Context)
                $problems = foreach ($group in $Chosen) {
                    try { $null = $console.Directory.AddGroupMember($group, @($Context)) } catch { $_.Exception.GetBaseException().Message }
                }
                if ($problems) { throw (@($problems) -join ' ') }
                $objectStatusTextBlock.Text = Get-PSGPOText 'The Add to Group operation was successfully completed.'
            }
        $console.SelectWindow = $select
        $select.add_Closed({ param($closed) if ([object]::ReferenceEquals($console.SelectWindow, $closed)) { $console.SelectWindow = $null } })
        $select.Show($window)
    }

    # Delegate a role and Delegate Control... of a menu (tree, object) for $Container: an
    # organizational unit, a container or the domain, not the builtin domain, for a directory that
    # can be changed. Delegate a role lists the roles of the domain (Delegation and Roles defines
    # them), or says there is none.
    function Update-ConsoleDelegateMenu {
        param([Parameter(Mandatory)] [string]$Prefix, [AllowNull()] [object]$Container)
        $writable = $console.Directory -and -not $console.Directory.IsReadOnly
        $shown = [bool]($writable -and $Container -is [GPOToolsContainer] -and $Container.Kind -ne [GPOToolsContainerKind]::Builtin)
        (Get-Variable -Name "$($Prefix)DelegateMenuItem" -ValueOnly).IsVisible = $shown
        $roleMenu = Get-Variable -Name "$($Prefix)DelegateRoleMenuItem" -ValueOnly
        $roleMenu.IsVisible = $shown
        $roleMenu.Items.Clear()
        if (-not $shown) { return }
        $roles = @(try { Get-PSGPODelegationRoleList } catch { Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message 'The roles of the domain cannot be read.' -ErrorRecord $_ })
        foreach ($role in $roles) {
            $item = [Avalonia.Controls.MenuItem]::new()
            $item.Header = $role.Name
            if ($role.Description) { [Avalonia.Controls.ToolTip]::SetTip($item, $role.Description) }
            $item.Tag = @{ Prefix = $Prefix; Role = $role.Name }
            # No closure: the click runs while the console runs, and finds its functions.
            $item.Add_Click({
                    param($control)
                    $target = if ($control.Tag.Prefix -eq 'tree') { Get-ConsoleTreeNewContainer } else { Get-ConsoleListDelegateContainer }
                    if ($target) { Show-ConsoleDelegation -Container $target -Role @($control.Tag.Role) }
                })
            $null = $roleMenu.Items.Add($item)
        }
        if (-not $roles.Count) {
            $none = [Avalonia.Controls.MenuItem]::new()
            $none.Header = Get-PSGPOText 'No role is defined in the domain: Delegation and Roles defines them.'
            $none.IsEnabled = $false
            $null = $roleMenu.Items.Add($none)
        }
    }

    # The container of a row of the list, for Delegate Control...: the row of a container only.
    function Get-ConsoleListDelegateContainer {
        $row = $objectGrid.SelectedItem
        if ($row -is [AvaloniaObjectRow] -and $row.IsContainer) { return $row.Item }
        $null
    }

    # Delegate Control... (or a role of Delegate a role, checked): the window of the delegation of
    # the control of $Container, beside the console; once done, the list says it and the shields are
    # read again.
    function Show-ConsoleDelegation {
        param([Parameter(Mandatory)] [GPOToolsContainer]$Container, [string[]]$Role = @())
        $objectStatusTextBlock.Text = ''
        $delegation = New-PSGPODelegationWindow -Directory $console.Directory -Container $Container -Context $Container -CheckedRole $Role -OnDone {
            param($Context)
            $objectStatusTextBlock.Text = Get-PSGPOText 'The control of {0} is delegated.' $Context.Name
            Update-ConsoleDelegation
        }
        $console.DelegationWindow = $delegation
        $delegation.add_Closed({ param($closed) if ([object]::ReferenceEquals($console.DelegationWindow, $closed)) { $console.DelegationWindow = $null } })
        $delegation.Show($window)
    }

    # The menu of the list as it opens; $false when it has nothing to show.
    function Update-ConsoleObjectMenu {
        Update-ConsoleDelegateMenu -Prefix 'object' -Container (Get-ConsoleListDelegateContainer)
        Update-ConsolePropertiesMenu
        Update-ConsoleAccountMenu
        Update-ConsoleNewMenu -Prefix 'object' -Container (Get-ConsoleListNewContainer)
        Update-ConsoleChangeMenu -Prefix 'object' -Item (Get-ConsoleListChangeItem)
        Hide-ConsoleUnmanagedMenu -Prefix 'object' -Item (Get-ConsoleListChangeItem)
        Update-PSGPOMenuSeparator -Menu $objectContextMenu
    }

    # What the account does not manage is read only: the changes of its menu hidden. Of what it
    # manages, those its rights do not give (Allowed, as the DACLs say them): the delegation without
    # modify the permissions, Move and Delete without delete, Rename without write the name.
    function Hide-ConsoleUnmanagedMenu {
        param([Parameter(Mandatory)] [string]$Prefix, [AllowNull()] [object]$Item)
        if (-not $Item) { return }
        $names = if (-not $Item.IsManaged) {
            @('Delegate', 'DelegateRole', 'Move', 'Delete', 'Rename') + @(if ($Prefix -eq 'object') { 'AddToGroup', 'Enable', 'Disable', 'ResetPassword' })
        } else {
            $allowed = @($Item.Allowed)
            @(
                if ($allowed -notcontains 'Delegate') { 'Delegate', 'DelegateRole' }
                if ($allowed -notcontains 'Delete') { 'Move', 'Delete' }
                if ($allowed -notcontains 'Rename') { 'Rename' }
            )
        }
        foreach ($name in $names) { (Get-Variable -Name "$($Prefix)$($name)MenuItem" -ValueOnly).IsVisible = $false }
    }

    # The menu of the tree as it opens, for the container right-clicked; $false when it has nothing
    # to show.
    function Update-ConsoleTreeMenu {
        $container = Get-ConsoleTreeNewContainer
        Update-ConsoleDelegateMenu -Prefix 'tree' -Container $container
        Update-ConsoleNewMenu -Prefix 'tree' -Container $container
        Update-ConsoleChangeMenu -Prefix 'tree' -Item $container
        Hide-ConsoleUnmanagedMenu -Prefix 'tree' -Item $container
        $treePropertiesMenuItem.IsVisible = [bool]$container
        Update-PSGPOMenuSeparator -Menu $treeContextMenu
    }

    # A window of an action for $Item, beside the console: $OnAccept finds the item in
    # $console.ActionItem (no closure).
    function Open-ConsoleAction {
        param(
            [Parameter(Mandatory)] [string]$Kind,
            [Parameter(Mandatory)] [string]$Message,
            [string]$Title,
            [string]$Icon = 'info',
            [string]$Name,
            [Parameter(Mandatory)] [object]$Item,
            [Parameter(Mandatory)] [scriptblock]$OnAccept
        )
        $console.ActionItem = $Item
        $action = New-PSGPOObjectActionWindow -Kind $Kind -Message $Message -Title $Title -Icon $Icon -Name $Name -Directory $console.Directory -Advanced:$console.Advanced -OnAccept $OnAccept `
            -FormName $(if ($Kind -eq 'Rename') { 'RenameObject' }) -DistinguishedName "$($Item.DistinguishedName)"
        $console.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($console.ActionWindow, $closed)) { $console.ActionWindow = $null } })
        $action.Show($window)
    }

    # The console once a change is made: the search done again, or the container listed again (the
    # one renamed or moved followed, the parent of one deleted), $Select selected, $Message said.
    function Update-ConsoleAfterChange {
        param([string]$Old, [string]$New, [string]$Select, [string]$Message)
        # A container that delegates, or holds one, renamed, moved or deleted: its shields read again.
        if ($Old -and $console.Delegation -and @($console.Delegation.Keys | Where-Object { [string]::Equals($_, $Old, [System.StringComparison]::OrdinalIgnoreCase) -or $_.EndsWith(",$Old", [System.StringComparison]::OrdinalIgnoreCase) }).Count) {
            $console.Delegation = $null
        }
        if ($console.Mode -eq 'Search') {
            Start-ConsoleSearch
            $objectStatusTextBlock.Text = $Message
            return
        }
        $container = if ($console.Container) { $console.Container.DistinguishedName }
        if ($container -and $Old -and -not $New -and ([string]::Equals($container, $Old, [System.StringComparison]::OrdinalIgnoreCase) -or $container.EndsWith(",$Old", [System.StringComparison]::OrdinalIgnoreCase))) {
            $container = [GPOToolsDirectory]::GetParentDistinguishedName($Old)
        }
        $console.SelectAfterRead = $Select
        $console.StatusAfterRead = $Message
        Update-ConsoleTree -Select $container
    }

    # Deletes $Item, its protection cleared first when asked, with what it holds when asked.
    function Remove-ConsoleItem {
        param([Parameter(Mandatory)] [object]$Item, [bool]$Recursive)
        try {
            $console.Directory.RemoveObject($Item, $Recursive)
        } catch {
            if (-not $Recursive -and $_.Exception.GetBaseException().Message -like '*contains other objects*') {
                Open-ConsoleAction -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Delete') -Item $Item `
                    -Message (Get-PSGPOText 'Object {0} contains other objects. Are you sure you want to delete object {0} and all of the objects it contains?' $Item.Name) `
                    -OnAccept { param($Answer) Remove-ConsoleItem -Item $console.ActionItem -Recursive $true }
                return
            }
            throw
        }
        Update-ConsoleAfterChange -Old $Item.DistinguishedName -Message (Get-PSGPOText 'Object {0} has been deleted.' $Item.Name)
    }

    # Delete: to confirm; for an object protected from accidental deletion, whether to clear its
    # protection first.
    function Show-ConsoleDelete {
        param([Parameter(Mandatory)] [object]$Item)
        $objectStatusTextBlock.Text = ''
        $protected = $false
        try { $protected = $console.Directory.TestDeletionProtection($Item) } catch { Write-Verbose "The protection of $($Item.DistinguishedName) is not read: $($_.Exception.GetBaseException().Message)" }
        if ($protected) {
            Open-ConsoleAction -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Delete') -Item $Item `
                -Message (Get-PSGPOText '{0} is protected from accidental deletion. Clear its protection and delete it?' $Item.Name) `
                -OnAccept { param($Answer) $console.Directory.SetDeletionProtection($console.ActionItem, $false); Show-ConsoleDelete -Item $console.ActionItem }
            return
        }
        $type = Get-PSGPOObjectTypeText -Item $Item
        Open-ConsoleAction -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Delete') -Item $Item `
            -Message (Get-PSGPOText "Are you sure you want to delete the object '{1}' ({0})?" $type $Item.Name) `
            -OnAccept { param($Answer) Remove-ConsoleItem -Item $console.ActionItem -Recursive $false }
    }

    # Rename: the new name of $Item.
    function Show-ConsoleRename {
        param([Parameter(Mandatory)] [object]$Item)
        $objectStatusTextBlock.Text = ''
        Open-ConsoleAction -Kind Rename -Icon 'rename' -Title (Get-PSGPOText 'Rename') -Item $Item -Name $Item.Name `
            -Message (Get-PSGPOText 'The new name of {0}:' $Item.Name) `
            -OnAccept {
                param($Answer)
                $item = $console.ActionItem
                $old = $item.DistinguishedName
                $null = $console.Directory.RenameObject($item, $Answer)
                Update-ConsoleAfterChange -Old $old -New $item.DistinguishedName -Select $item.DistinguishedName -Message (Get-PSGPOText 'Object {0} has been renamed.' $item.Name)
            }
    }

    # Move: the container of the tree to move $Item to.
    function Show-ConsoleMove {
        param([Parameter(Mandatory)] [object]$Item)
        $objectStatusTextBlock.Text = ''
        Open-ConsoleAction -Kind Move -Icon 'folder' -Title (Get-PSGPOText 'Move') -Item $Item `
            -Message (Get-PSGPOText 'Move {0} to:' $Item.Name) `
            -OnAccept {
                param($Answer)
                $item = $console.ActionItem
                $old = $item.DistinguishedName
                $null = $console.Directory.MoveObject($item, $Answer)
                Update-ConsoleAfterChange -Old $old -New $item.DistinguishedName -Message (Get-PSGPOText 'Object {0} has been moved.' $item.Name)
            }
    }

    $objectMoveMenuItem.Add_Click({ $item = Get-ConsoleListChangeItem; if ($item) { Show-ConsoleMove -Item $item } })
    $objectDeleteMenuItem.Add_Click({ $item = Get-ConsoleListChangeItem; if ($item) { Show-ConsoleDelete -Item $item } })
    $objectRenameMenuItem.Add_Click({ $item = Get-ConsoleListChangeItem; if ($item) { Show-ConsoleRename -Item $item } })
    $objectAddToGroupMenuItem.Add_Click({ Show-ConsoleAddToGroup })
    $objectDelegateMenuItem.Add_Click({ $container = Get-ConsoleListDelegateContainer; if ($container) { Show-ConsoleDelegation -Container $container } })
    $treeDelegateMenuItem.Add_Click({ $container = Get-ConsoleTreeNewContainer; if ($container) { Show-ConsoleDelegation -Container $container } })
    $treeMoveMenuItem.Add_Click({ $item = Get-ConsoleTreeNewContainer; if ($item) { Show-ConsoleMove -Item $item } })
    $treeDeleteMenuItem.Add_Click({ $item = Get-ConsoleTreeNewContainer; if ($item) { Show-ConsoleDelete -Item $item } })
    $treeRenameMenuItem.Add_Click({ $item = Get-ConsoleTreeNewContainer; if ($item) { Show-ConsoleRename -Item $item } })
    $treePropertiesMenuItem.Add_Click({
            $container = Get-ConsoleTreeNewContainer
            if ($container) { Show-ConsolePropertySheet -Row @(New-PSGPOObjectRow -Container @($container) -Advanced)[0] }
        })
    $objectContextMenu.add_Opening({ param($menu, $e) if (-not (Update-ConsoleObjectMenu)) { $e.Cancel = $true } })
    $treeContextMenu.add_Opening({ param($menu, $e) if (-not (Update-ConsoleTreeMenu)) { $e.Cancel = $true } })
}

# The separators of a menu between the items it shows: one where items come before it and after it
# (up to the next one), none twice. $true when the menu shows an item.
function Update-PSGPOMenuSeparator {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] $Menu)

    $items = @($Menu.Items)
    $seen = $false
    $any = $false
    for ($i = 0; $i -lt $items.Count; $i++) {
        $item = $items[$i]
        if ($item -is [Avalonia.Controls.Separator]) {
            $after = $false
            for ($j = $i + 1; $j -lt $items.Count -and $items[$j] -isnot [Avalonia.Controls.Separator]; $j++) { if ($items[$j].IsVisible) { $after = $true; break } }
            $item.IsVisible = $seen -and $after
            if ($item.IsVisible) { $seen = $false }
        } elseif ($item.IsVisible) {
            $seen = $true
            $any = $true
        }
    }
    $any
}
