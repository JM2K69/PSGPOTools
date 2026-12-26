<#
    The search of the console of the users and computers (Start-PSGPOUsersWindow), as Find Users,
    Contacts, and Groups of Active Directory Users and Computers: the objects of the selected
    container and of those below it whose name begins with the text (FindObjects of the directory:
    ambiguous name resolution on the domain controller), of the type chosen, listed with their
    folder; read once the window drew the search, the first $console.SearchLimit only. Open the
    folder, in the menu of the list, opens the container of an object found, the object selected.
    Enter finds, Escape and Clear go back to the container, Ctrl+F goes to the text.
#>

function Initialize-PSGPOUsersSearchView {
    # The objects of the search listed: the column of their folder, the button to go back.
    function Start-ConsoleSearch {
        if (-not $console.Directory) { return }
        $base = if ($console.Container) { $console.Container } else { $console.Directory.GetRootContainer() }
        $text = "$($searchTextBox.Text)".Trim()
        $types = @(switch ($searchTypeComboBox.SelectedIndex) { 1 { 'User' } 2 { 'Group' } 3 { 'Computer' } 4 { 'Contact' } })
        $console.Mode = 'Search'
        $console.Reading = $null
        $console.Search = @{ Base = $base; Text = $text; Type = $types; Done = $false }
        $containerTitleTextBlock.Text = Get-PSGPOText 'Search results'
        $containerPathTextBlock.Text = if ($text) { Get-PSGPOText 'Like "{0}" in {1} and below' $text $base.Name } else { Get-PSGPOText 'Every object in {0} and below' $base.Name }
        $objectGrid.ItemsSource = $null
        $objectGrid.IsVisible = $false
        $objectGrid.Columns[3].IsVisible = $true
        $searchClearButton.IsVisible = $true
        $objectCountTextBlock.Text = ''
        $objectStatusTextBlock.Text = ''
        $objectEmptyTextBlock.Text = Get-PSGPOText 'Searching...'
        $objectEmptyTextBlock.IsVisible = $true
        # In $console: the posted action runs once this function has returned.
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] { Read-ConsoleSearch }, [Avalonia.Threading.DispatcherPriority]::Background)
    }

    # The search of $console.Search made, its objects listed; left when another search or a
    # container was asked for meanwhile.
    function Read-ConsoleSearch {
        $search = $console.Search
        if (-not $search -or $search.Done -or $console.Mode -ne 'Search') { return }
        $search.Done = $true
        $found = @()
        $problem = ''
        try {
            $found = @($console.Directory.FindObjects($search.Base.DistinguishedName, $search.Text, [string[]]@($search.Type), $console.Advanced, $console.SearchLimit))
        } catch {
            $problem = Get-PSGPOText 'The search cannot be made: {0}' $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The objects like '$($search.Text)' cannot be searched in $($search.Base.DistinguishedName)." -ErrorRecord $_
        }
        if ($console.Search -ne $search) { return }
        Read-ConsoleManagedState -Item $found
        $rows = [object[]]@(New-PSGPOObjectRow -Object $found -DomainName $console.Directory.DomainName -HideUnmanaged:(Test-ConsoleHideUnmanaged))
        $objectGrid.ItemsSource = $rows
        $objectGrid.IsVisible = $rows.Count -gt 0
        # The widths of the columns given again: a column of star width shown after the grid was
        # laid out keeps a few pixels (the folder).
        foreach ($column in $objectGrid.Columns) { $column.Width = [Avalonia.Controls.DataGridLength]::new($column.Width.Value, $column.Width.UnitType) }
        $objectEmptyTextBlock.Text = Get-PSGPOText 'No object found.'
        $objectEmptyTextBlock.IsVisible = $rows.Count -eq 0
        $objectCountTextBlock.Text = if ($found.Count -ge $console.SearchLimit) { Get-PSGPOText 'The first {0} objects found: refine the search' $found.Count } else { Get-PSGPOText '{0} object(s) found' $found.Count }
        $objectStatusTextBlock.Text = $problem
    }

    # Back to the objects of the container selected.
    function Stop-ConsoleSearch {
        $searchTextBox.Text = ''
        Show-ContainerObject -Container $console.Container
    }

    $searchButton.Add_Click({ Start-ConsoleSearch })
    $searchClearButton.Add_Click({ Stop-ConsoleSearch })
    $searchTextBox.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Enter) { Start-ConsoleSearch; $e.Handled = $true }
            elseif ($e.Key -eq [Avalonia.Input.Key]::Escape -and $console.Mode -eq 'Search') { Stop-ConsoleSearch; $e.Handled = $true }
        })
    (Get-PSGPOKeyTarget -Window $window).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F -and ($e.KeyModifiers -band [Avalonia.Input.KeyModifiers]::Control)) {
                $null = $searchTextBox.Focus()
                $searchTextBox.SelectAll()
                $e.Handled = $true
            }
        })
}
