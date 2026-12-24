<#
    The list of the console of the users and computers (Start-PSGPOUsersWindow): the containers and
    the objects of the selected container (New-PSGPOObjectRow), its name and DN above them, their
    number. The objects are read once the window drew the selection (posted): a domain controller
    far away does not hold the click; a reading another selection made useless is left.
    A double-click on a container opens it; on an object, the window of its properties (the
    properties view).
#>

function Initialize-PSGPOUsersListView {
    # $Container listed: its title and DN at once, its objects read after (Read-ContainerObject).
    function Show-ContainerObject {
        param([AllowNull()] [GPOToolsContainer]$Container)
        $console.Container = $Container
        # The objects of the container, not those of a search.
        $console.Mode = 'Container'
        $console.Search = $null
        $objectGrid.Columns[3].IsVisible = $false
        $searchClearButton.IsVisible = $false
        $objectStatusTextBlock.Text = ''
        $objectGrid.ItemsSource = $null
        $objectGrid.IsVisible = $false
        $objectCountTextBlock.Text = ''
        if (-not $Container) {
            $console.Reading = $null
            $containerTitleTextBlock.Text = ''
            $containerPathTextBlock.Text = ''
            $objectEmptyTextBlock.Text = ''
            $objectEmptyTextBlock.IsVisible = $false
            return
        }
        $containerTitleTextBlock.Text = $Container.Name
        $containerPathTextBlock.Text = $Container.DistinguishedName
        $objectEmptyTextBlock.Text = Get-PSGPOText 'Reading the objects of {0}...' $Container.Name
        $objectEmptyTextBlock.IsVisible = $true
        # In $console: the posted action runs once this function has returned.
        $console.Reading = @{ Container = $Container; Done = $false }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] { Read-ContainerObject }, [Avalonia.Threading.DispatcherPriority]::Background)
    }

    # What the account manages of these objects, read once; nothing greyed when it cannot be read.
    function Read-ConsoleManagedState {
        param([AllowEmptyCollection()] [object[]]$Item)
        try { $console.Directory.ReadManagedState(@($Item)) }
        catch { Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message 'What the account manages cannot be read: nothing is greyed.' -ErrorRecord $_ }
    }

    # Only what the account manages is shown, for an account that is not an administrator of the
    # domain: the configuration of the domain hides the rest for it (View.ShowUnmanaged,
    # View.HideUnmanagedFor, read with the domain), or What I manage is pressed.
    function Test-ConsoleHideUnmanaged {
        [bool]($console.Directory -and $null -ne $console.Directory.ManagerSids -and ($console.ManagedImposed -or $console.ManagedOnly))
    }

    # The objects of the container of $console.Reading read, and listed after its containers;
    # left when another container was selected meanwhile.
    function Read-ContainerObject {
        $reading = $console.Reading
        if (-not $reading -or $reading.Done) { return }
        $reading.Done = $true
        $container = $reading.Container
        $objects = @()
        $problem = ''
        try {
            $objects = @($console.Directory.GetObjects($container.DistinguishedName, $console.Advanced))
        } catch {
            $problem = Get-PSGPOText 'The objects of {0} cannot be read: {1}' $container.Name $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The objects of $($container.DistinguishedName) cannot be read." -ErrorRecord $_
        }
        if ($console.Container -ne $container) { return }
        Read-ConsoleManagedState -Item $objects
        $rows = [object[]]@(New-PSGPOObjectRow -Container @($container.Children) -Object $objects -Advanced:$console.Advanced -HideUnmanaged:(Test-ConsoleHideUnmanaged) -Delegation $console.Delegation)
        $objectGrid.ItemsSource = $rows
        $objectGrid.IsVisible = $rows.Count -gt 0
        # The widths of the columns given again: those of star width keep the room the column of
        # the folder of a search had.
        foreach ($column in $objectGrid.Columns) { $column.Width = [Avalonia.Controls.DataGridLength]::new($column.Width.Value, $column.Width.UnitType) }
        $objectEmptyTextBlock.Text = Get-PSGPOText 'There are no items to show in this view.'
        $objectEmptyTextBlock.IsVisible = $rows.Count -eq 0
        $objectCountTextBlock.Text = Get-PSGPOText '{0} object(s)' $rows.Count
        # What a change said (an object made), once its container is read again.
        $objectStatusTextBlock.Text = if ($problem) { $problem } else { "$($console.StatusAfterRead)" }
        $console.StatusAfterRead = $null
        # The object found by a search, opened from its results: selected in the list.
        if ($console.SelectAfterRead) {
            $chosen = @($rows | Where-Object { [string]::Equals($_.Item.DistinguishedName, $console.SelectAfterRead, [System.StringComparison]::OrdinalIgnoreCase) })
            $console.SelectAfterRead = $null
            if ($chosen.Count) {
                $objectGrid.SelectedItem = $chosen[0]
                $objectGrid.ScrollIntoView($chosen[0], $null)
            }
        }
    }

    # A double-click on a container opens it in the tree; on an object, its properties.
    $objectGrid.add_DoubleTapped({
            $row = $objectGrid.SelectedItem
            if ($row -isnot [AvaloniaObjectRow]) { return }
            if ($row.IsContainer) { Open-ConsoleContainer -DistinguishedName $row.Item.DistinguishedName; return }
            Show-ConsolePropertySheet -Row $row
        })
}
