<#
    The Delegation page of the properties of an organizational unit, a container or the domain
    (New-PSGPOPropertiesWindow): what it delegates and to whom, as the shield of the console says it
    (Get-PSGPODelegationMarker): the roles of the domain, the tasks of the Delegation of Control
    Wizard and the other permissions set on it for an account, each granted or partial; read when
    the page is first shown and again after each change. With a directory that can be changed, the
    menu of a right-click on the list: Grant the missing entries again (a partial role or task) and
    Take back... for a container the account manages, Delegate Control... anywhere; each change
    through the directory (the add-ons, the audit log), a refusal said under the pages, the console
    told (its shields read again).
#>

# The controls of the Delegation page, added to $Panel; their state in $State.Delegation.
function Add-PSGPOPropertiesDelegationPanel {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$State,
        [Parameter(Mandatory)] $Panel,
        [bool]$Editable
    )

    $secondary = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($State.Window, 'SecondaryTextBrush', $null)
    $delegation = @{ Editable = $Editable; Loaded = $false; Container = $null; ActionWindow = $null; DelegationWindow = $null }
    $intro = [Avalonia.Controls.TextBlock]::new()
    $intro.Text = Get-PSGPOText 'The roles, tasks and other permissions this container gives to accounts.'
    $intro.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
    $null = $intro.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
    $Panel.Children.Add($intro)

    # The list: its texts on several lines when they are long (a role, a task, an account, in French).
    $cell = { param([string]$Name) "<DataTemplate><TextBlock Text='{Binding $Name}' TextWrapping='Wrap' Margin='10,6' VerticalAlignment='Center'/></DataTemplate>" }
    $names = @('Account', 'Granted', 'Kind', 'State')
    $widths = @(1.1, 1.9, 0.55, 1.2)
    $columns = for ($index = 0; $index -lt $names.Count; $index++) {
        "<DataGridTemplateColumn Width='$($widths[$index])*'><DataGridTemplateColumn.CellTemplate>$(& $cell $names[$index])</DataGridTemplateColumn.CellTemplate></DataGridTemplateColumn>"
    }
    $xaml = "<DataGrid xmlns='https://github.com/avaloniaui' IsReadOnly='True' SelectionMode='Single' HeadersVisibility='Column' GridLinesVisibility='Horizontal' MinHeight='200' MaxHeight='460' FontSize='12'><DataGrid.Columns>$($columns -join '')</DataGrid.Columns></DataGrid>"
    $grid = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse($xaml)
    for ($index = 0; $index -lt $names.Count; $index++) { $grid.Columns[$index].Header = Get-PSGPOText $names[$index] }
    # The rows greyed where the account does not manage the container, as in the console of the delegation.
    $grid.add_LoadingRow({ param($list, $e) if ($e.Row.DataContext -is [AvaloniaAccessRow]) { $e.Row.Opacity = $e.Row.DataContext.Opacity } })
    $delegation.Grid = $grid
    $none = [Avalonia.Controls.TextBlock]::new()
    $none.Text = Get-PSGPOText 'This container delegates nothing.'
    $none.IsVisible = $false
    $null = $none.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
    $delegation.None = $none

    # The menu of a right-click on the list: what the account may do there, set when it opens.
    $menu = [Avalonia.Controls.ContextMenu]::new()
    $menu.Tag = $State
    $items = [ordered]@{ Repair = @('Grant the missing entries again', 'arrow-sync'); Revoke = @('Take back...', 'delete'); DelegateSeparator = $null; Delegate = @('Delegate Control...', 'shield') }
    foreach ($key in $items.Keys) {
        if (-not $items[$key]) { $null = $menu.Items.Add([Avalonia.Controls.Separator]::new()); continue }
        $item = [Avalonia.Controls.MenuItem]::new()
        $item.Header = Get-PSGPOText $items[$key][0]
        $icon = [Avalonia.Controls.PathIcon]::new()
        $icon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $items[$key][1]))
        $item.Icon = $icon
        $item.Tag = $State
        $delegation["$($key)MenuItem"] = $item
        $null = $menu.Items.Add($item)
    }
    $delegation.RepairMenuItem.Add_Click({ param($control) Invoke-PSGPOPropertiesDelegationRepair -State $control.Tag })
    $delegation.RevokeMenuItem.Add_Click({ param($control) Show-PSGPOPropertiesDelegationRevoke -State $control.Tag })
    $delegation.DelegateMenuItem.Add_Click({ param($control) Show-PSGPOPropertiesDelegationWindow -State $control.Tag })
    $menu.add_Opening({ param($opening, $e) if (-not (Update-PSGPOPropertiesDelegationMenu -State $opening.Tag)) { $e.Cancel = $true } })
    $grid.ContextMenu = $menu
    $delegation.ContextMenu = $menu
    $Panel.Children.Add($grid)
    $Panel.Children.Add($none)
    $State.Delegation = $delegation
}

# What the container delegates read the first time its page is shown.
function Update-PSGPOPropertiesDelegationShown {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $tab = $State.Ui.propertyTabs.SelectedItem
    if ($State.Delegation -and -not $State.Delegation.Loaded -and $tab -and $tab.Tag -and $tab.Tag.Name -eq 'Delegation') { Update-PSGPOPropertiesDelegation -State $State }
}

# What the container delegates read again and shown; why it cannot be read under the pages.
function Update-PSGPOPropertiesDelegation {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $delegation = $State.Delegation
    Set-PSGPOPropertiesError -State $State -Text ''
    try {
        $container = $State.Directory.FindObject($State.DistinguishedName)
        $marker = (Get-PSGPODelegationMarker -Directory $State.Directory -Container @($container))[$State.DistinguishedName]
    } catch {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'What {0} delegates cannot be read: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "What $($State.DistinguishedName) delegates cannot be read." -ErrorRecord $_
        return
    }
    $delegation.Container = $container
    $delegation.Loaded = $true
    $rows = [object[]]@(if ($marker) { foreach ($entry in $marker.Entries) { ConvertTo-PSGPOAccessRow -Directory $State.Directory -Entry $entry } })
    $delegation.Grid.ItemsSource = $rows
    $delegation.None.IsVisible = -not $rows.Count
}

# The menu of the list as it opens: Grant the missing entries again (a partial role or task) and Take
# back... on the row clicked, and Delegate Control..., for a directory that can be changed and a
# container whose permissions the account may change. $true when it shows an item.
function Update-PSGPOPropertiesDelegationMenu {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $delegation = $State.Delegation
    $editable = [bool]($delegation.Editable -and $delegation.Container)
    $row = $delegation.Grid.SelectedItem
    $entry = if ($row -is [AvaloniaAccessRow]) { $row.Entry }
    $delegation.RepairMenuItem.IsVisible = [bool]($editable -and $entry -and $entry.CanDelegate -and $entry.State -eq 'Partial' -and $entry.Kind -ne 'Other')
    $delegation.RevokeMenuItem.IsVisible = [bool]($editable -and $entry -and $entry.CanDelegate)
    $delegation.DelegateMenuItem.IsVisible = $editable -and (Test-PSGPODelegationAllowed -Item $delegation.Container)
    Update-PSGPOMenuSeparator -Menu $delegation.ContextMenu
}

# The console that opened the window told a delegation changed (its shields read again).
function Invoke-PSGPOPropertiesDelegationChanged {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    if ($State.OnDelegationChanged) {
        try { & $State.OnDelegationChanged } catch { Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message 'The console is not told the delegation changed.' -ErrorRecord $_ }
    }
}

# Grant the missing entries again: those of the role or task of the row the container has not.
function Invoke-PSGPOPropertiesDelegationRepair {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $row = $State.Delegation.Grid.SelectedItem
    if ($row -isnot [AvaloniaAccessRow]) { return }
    $entry = $row.Entry
    try {
        $null = $State.Directory.AddPermission($State.Delegation.Container, @(Get-PSGPODelegationEntryAce -Directory $State.Directory -Entry $entry))
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "$($entry.Text) is not granted again on $($entry.DistinguishedName)." -ErrorRecord $_
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText '{0} is not granted again: {1}' $entry.Text $_.Exception.GetBaseException().Message)
        return
    }
    Update-PSGPOPropertiesDelegation -State $State
    Invoke-PSGPOPropertiesDelegationChanged -State $State
}

# Take back..., once confirmed: the entries of the role, the task or the other permissions of the
# row, for its account, out of the container.
function Show-PSGPOPropertiesDelegationRevoke {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $row = $State.Delegation.Grid.SelectedItem
    if ($row -isnot [AvaloniaAccessRow]) { return }
    $entry = $row.Entry
    Set-PSGPOPropertiesError -State $State -Text ''
    $confirm = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Take back') -Context @{ State = $State; Entry = $entry } `
        -Message (Get-PSGPOText 'Take back {0} from {1} on {2}? Its entries are removed from the container.' $entry.Text $entry.Principal (Get-PSGPOContainerPath -DistinguishedName $entry.DistinguishedName -DomainName $State.Directory.DomainName)) -OnAccept {
            param($Answer, $Context)
            $directory = $Context.State.Directory
            $null = $directory.RemovePermission($Context.State.Delegation.Container, @(Get-PSGPODelegationEntryAce -Directory $directory -Entry $Context.Entry))
            Update-PSGPOPropertiesDelegation -State $Context.State
            Invoke-PSGPOPropertiesDelegationChanged -State $Context.State
        }
    $State.Delegation.ActionWindow = $confirm
    $confirm.Show($State.Window)
}

# Delegate Control...: the window of the delegation of the control of the container, owned by the
# window of the properties; once done, the page read again.
function Show-PSGPOPropertiesDelegationWindow {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    Set-PSGPOPropertiesError -State $State -Text ''
    $window = New-PSGPODelegationWindow -Directory $State.Directory -Container $State.Delegation.Container -Context $State -OnDone {
        param($Context)
        Update-PSGPOPropertiesDelegation -State $Context
        Invoke-PSGPOPropertiesDelegationChanged -State $Context
    }
    $State.Delegation.DelegationWindow = $window
    $window.Show($State.Window)
}
