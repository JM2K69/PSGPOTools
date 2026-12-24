<#
    The properties of the objects of the console of the users and computers
    (Start-PSGPOUsersWindow): a double-click on an object, or Properties in the menu of the list,
    opens the window of its properties (New-PSGPOPropertySheet, New-PSGPOPropertiesWindow), owned by
    the console; Open the folder opens the container of an object found by a search, the object
    selected. The properties are read when they are asked for, the page of every attribute in the
    advanced view. LAPS Password..., for a computer that has a LAPS password, opens its properties on
    the LAPS page. Resultant Password Settings, for a user or a group, opens the window of what
    applies to it of the password policies and why (New-PSGPOResultantPasswordWindow), as "View
    resultant password settings" of the Active Directory Administrative Center; a directory read only
    shows it too.
#>

function Initialize-PSGPOUsersPropertiesView {
    # The window of the properties of the object of $Row, beside the console, on the page $SelectPage
    # (the first one by default); why it cannot be read under the list.
    function Show-ConsolePropertySheet {
        param([Parameter(Mandatory)] [AvaloniaObjectRow]$Row, [string]$SelectPage)
        try {
            $sheet = New-PSGPOPropertySheet -Directory $console.Directory -DistinguishedName $Row.Item.DistinguishedName -Advanced:$console.Advanced
        } catch {
            $objectStatusTextBlock.Text = Get-PSGPOText 'The properties of {0} cannot be read: {1}' $Row.Name $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The properties of $($Row.Item.DistinguishedName) cannot be read." -ErrorRecord $_
            return
        }
        # A delegation changed from the page Delegation: the shields read again (no closure: run
        # while the console runs, it finds its functions).
        $properties = New-PSGPOPropertiesWindow -Sheet $sheet -Type $Row.Type -IconData $Row.IconData -IconBrush $Row.IconBrush -Directory $console.Directory -SelectPage $SelectPage `
            -OnDelegationChanged { Update-ConsoleDelegation }
        $console.PropertyWindows.Add($properties)
        # Not a closure: a handler that runs once this function has returned finds $console in
        # the scope of the window.
        $properties.add_Closed({ param($closed) $null = $console.PropertyWindows.Remove($closed) })
        $properties.Show($window)
    }

    # The window of the resultant password settings of the user or the group of $Row, beside the
    # console; why they cannot be read under the list. In memory, the accounts are read again: a
    # member added since counts.
    function Show-ConsoleResultantPassword {
        param([Parameter(Mandatory)] [AvaloniaObjectRow]$Row)
        try {
            $store = Get-PSGPOPasswordPolicyStore -Directory $console.Directory
            if ($store -isnot [GPOToolsLdapPasswordPolicyStore]) { $store.Refresh() }
            $account = $store.GetAccount($Row.Item.DistinguishedName)
            if (-not $account) { throw (Get-PSGPOText '{0} is not in the directory.' $Row.Name) }
            $resultant = New-PSGPOResultantPasswordWindow -Store $store -Account $account
        } catch {
            $objectStatusTextBlock.Text = Get-PSGPOText 'The resultant password settings of {0} cannot be read: {1}' $Row.Name $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The resultant password settings of $($Row.Item.DistinguishedName) cannot be read." -ErrorRecord $_
            return
        }
        $console.ResultantWindows.Add($resultant)
        $resultant.add_Closed({ param($closed) $null = $console.ResultantWindows.Remove($closed) })
        $resultant.Show($window)
    }

    # The container of an object found by a search, opened, the object selected once listed.
    function Open-ConsoleFolder {
        param([Parameter(Mandatory)] [AvaloniaObjectRow]$Row)
        $console.SelectAfterRead = $Row.Item.DistinguishedName
        Open-ConsoleContainer -DistinguishedName $Row.Item.GetParentDistinguishedName()
    }

    $objectPropertiesMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow]) { Show-ConsolePropertySheet -Row $objectGrid.SelectedItem }
        })
    $objectOpenFolderMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow]) { Open-ConsoleFolder -Row $objectGrid.SelectedItem }
        })
    $objectLapsMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow]) { Show-ConsolePropertySheet -Row $objectGrid.SelectedItem -SelectPage 'LAPS' }
        })
    $objectResultantPasswordMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow]) { Show-ConsoleResultantPassword -Row $objectGrid.SelectedItem }
        })
    # Properties for a row of the list; Open the folder for an object found by a search; Resultant
    # Password Settings for one user or one group; LAPS Password... for one computer that has LAPS
    # (the menu of the list is set when it opens: the changes view).
    function Update-ConsolePropertiesMenu {
        $row = $objectGrid.SelectedItem -is [AvaloniaObjectRow]
        $objectPropertiesMenuItem.IsVisible = $row
        $objectOpenFolderMenuItem.IsVisible = $row -and $console.Mode -eq 'Search'
        $objectLapsMenuItem.IsVisible = $row -and @($objectGrid.SelectedItems).Count -eq 1 -and
            $objectGrid.SelectedItem.Item -is [GPOToolsComputer] -and [bool]$objectGrid.SelectedItem.Item.LapsKind
        $objectResultantPasswordMenuItem.IsVisible = $row -and @($objectGrid.SelectedItems).Count -eq 1 -and
            ($objectGrid.SelectedItem.Item -is [GPOToolsUser] -or $objectGrid.SelectedItem.Item -is [GPOToolsGroup])
    }
}
