<#
    New of the console of the users and computers (Start-PSGPOUsersWindow), as the menu New of
    Active Directory Users and Computers: in the menu of the tree, the container right-clicked; in
    the menu of the list, the container of the row (an organizational unit listed), else the
    container listed. It lists User, Group, Computer, Contact and Organizational unit, those the
    account may create in the container (allowedChildClassesEffective: none in Builtin), none for a
    directory read only (New-PSGPONewObjectWindow). Once made, the container is listed, the object
    selected; the list says it under it.
#>

function Initialize-PSGPOUsersNewView {
    # The items of New, by the end of their names, and the class each one makes.
    $newKinds = [ordered]@{ User = 'user'; Group = 'group'; Computer = 'computer'; Contact = 'contact'; Unit = 'organizationalUnit' }

    # The container New of the list makes objects in: the one of the row, else the one listed.
    function Get-ConsoleListNewContainer {
        $row = $objectGrid.SelectedItem
        if ($row -is [AvaloniaObjectRow] -and $row.IsContainer) { return $row.Item }
        if ($console.Mode -eq 'Container') { return $console.Container }
        $null
    }

    # The container New of the tree makes objects in: the one right-clicked, selected.
    function Get-ConsoleTreeNewContainer {
        $node = $domainTreeView.SelectedItem
        if ($node -is [AvaloniaTreeNode]) { return $node.Tag }
        $null
    }

    # The items of New of a menu (tree, object): those the account may create in $Container.
    function Update-ConsoleNewMenu {
        param([Parameter(Mandatory)] [string]$Prefix, [AllowNull()] [GPOToolsContainer]$Container)
        $writable = $console.Directory -and -not $console.Directory.IsReadOnly
        $any = $false
        foreach ($name in $newKinds.Keys) {
            $item = Get-Variable -Name "$($Prefix)New$($name)MenuItem" -ValueOnly
            $item.IsVisible = [bool]($writable -and $Container -and $Container.CanCreate($newKinds[$name]))
            if ($item.IsVisible) { $any = $true }
        }
        (Get-Variable -Name "$($Prefix)NewMenuItem" -ValueOnly).IsVisible = $any
    }

    # The window New Object of $Kind in $Container.
    function Show-ConsoleNewObject {
        param(
            [Parameter(Mandatory)] [ValidateSet('User', 'Group', 'Computer', 'Contact', 'OrganizationalUnit')] [string]$Kind,
            [AllowNull()] [GPOToolsContainer]$Container
        )
        if (-not $console.Directory -or $console.Directory.IsReadOnly) { return }
        if (-not $Container) {
            $objectStatusTextBlock.Text = Get-PSGPOText 'Select the container to create the object in, in the tree.'
            return
        }
        $objectStatusTextBlock.Text = ''
        $console.NewObjectContainer = $Container.DistinguishedName
        # Not a closure: it runs from the loop of the console, where $console and the controls are.
        $onCreated = {
            param($Made)
            $console.SelectAfterRead = $Made.DistinguishedName
            $console.StatusAfterRead = Get-PSGPOText 'Object {0} has been created.' $Made.Name
            Update-ConsoleTree -Select $console.NewObjectContainer
        }
        $new = New-PSGPONewObjectWindow -Directory $console.Directory -Kind $Kind -Container $Container.DistinguishedName -OnCreated $onCreated
        $console.NewObjectWindow = $new
        $new.add_Closed({ $console.NewObjectWindow = $null })
        $new.Show($window)
    }

    foreach ($name in $newKinds.Keys) {
        $kind = if ($name -eq 'Unit') { 'OrganizationalUnit' } else { $name }
        # The kind in the Tag of the item: its handler runs once this loop is done.
        (Get-Variable -Name "objectNew$($name)MenuItem" -ValueOnly).Tag = $kind
        (Get-Variable -Name "treeNew$($name)MenuItem" -ValueOnly).Tag = $kind
        (Get-Variable -Name "objectNew$($name)MenuItem" -ValueOnly).Add_Click({ param($item) Show-ConsoleNewObject -Kind $item.Tag -Container (Get-ConsoleListNewContainer) })
        (Get-Variable -Name "treeNew$($name)MenuItem" -ValueOnly).Add_Click({ param($item) Show-ConsoleNewObject -Kind $item.Tag -Container (Get-ConsoleTreeNewContainer) })
    }
}
