<#
    The Security page of the properties of an object (New-PSGPOPropertiesWindow), in the advanced
    view, as the Security tab and Advanced Security Settings of Active Directory Users and
    Computers: its owner, whether it inherits the permissions of its container, and its entries in
    words (ConvertTo-PSGPOObjectSecurity), read when the page is first shown and again after each
    change. With a directory that can be changed, the menu of a right-click on the list: Add...,
    Edit... and Remove (the entries set on the object; an inherited one is changed on the container
    it comes from), Change owner..., Disable inheritance (its inherited entries converted into its
    own, or removed) and Enable inheritance; each change through the directory (the add-ons, the
    audit log), a refusal said in the window that asked it.
#>

# The controls of the Security page, added to $Panel; their state in $State.Security.
function Add-PSGPOPropertiesSecurityPanel {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$State,
        [Parameter(Mandatory)] $Panel,
        [bool]$Editable
    )

    $secondary = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($State.Window, 'SecondaryTextBrush', $null)
    $security = @{ Editable = $Editable; Loaded = $false; Read = $null; EntryWindow = $null; ActionWindow = $null }
    $fields = [Avalonia.Controls.Grid]::new()
    $fields.ColumnDefinitions = [Avalonia.Controls.ColumnDefinitions]::new('Auto,*')
    $row = 0
    foreach ($field in @(@('Owner', 'Owner'), @('Inheritance', 'Inheritance'))) {
        $fields.RowDefinitions.Add([Avalonia.Controls.RowDefinition]::new([Avalonia.Controls.GridLength]::Auto))
        $name = [Avalonia.Controls.TextBlock]::new()
        $name.Text = Get-PSGPOText '{0}:' (Get-PSGPOText $field[1])
        $name.Margin = [Avalonia.Thickness]::new(0, 4, 16, 4)
        $null = $name.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
        [Avalonia.Controls.Grid]::SetRow($name, $row)
        $fields.Children.Add($name)
        $value = [Avalonia.Controls.SelectableTextBlock]::new()
        $value.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
        $value.Margin = [Avalonia.Thickness]::new(0, 4, 0, 4)
        [Avalonia.Controls.Grid]::SetRow($value, $row)
        [Avalonia.Controls.Grid]::SetColumn($value, 1)
        $fields.Children.Add($value)
        $security[$field[0]] = $value
        $row++
    }
    $Panel.Children.Add($fields)

    $grid = [Avalonia.Controls.DataGrid]::new()
    $grid.IsReadOnly = $true
    $grid.SelectionMode = [Avalonia.Controls.DataGridSelectionMode]::Extended
    $grid.HeadersVisibility = [Avalonia.Controls.DataGridHeadersVisibility]::Column
    $grid.GridLinesVisibility = [Avalonia.Controls.DataGridGridLinesVisibility]::Horizontal
    $grid.MinHeight = 200
    $grid.MaxHeight = 420
    foreach ($column in @(@('Type', 'Type', 0.6), @('Principal', 'Principal', 1.4), @('Access', 'Access', 1.6), @('Inherited from', 'InheritedFrom', 1.4), @('Applies to', 'AppliesTo', 1.4))) {
        $gridColumn = [Avalonia.Controls.DataGridTextColumn]::new()
        $gridColumn.Header = Get-PSGPOText $column[0]
        $gridColumn.Binding = [Avalonia.Data.Binding]::new($column[1])
        $gridColumn.Width = [Avalonia.Controls.DataGridLength]::new($column[2], [Avalonia.Controls.DataGridLengthUnitType]::Star)
        $grid.Columns.Add($gridColumn)
    }
    $security.Grid = $grid

    # The menu of a right-click on the list: what the account may do there, set when it opens.
    $menu = [Avalonia.Controls.ContextMenu]::new()
    $menu.Tag = $State
    $items = [ordered]@{
        Add = @('Add...', 'add'); Edit = @('Edit...', 'edit'); Remove = @('Remove', 'delete'); OwnerSeparator = $null
        Owner = @('Change owner...', 'person'); Disable = @('Disable inheritance', 'lock-closed'); Enable = @('Enable inheritance', 'shield')
    }
    foreach ($key in $items.Keys) {
        if (-not $items[$key]) { $menu.Items.Add([Avalonia.Controls.Separator]::new()) | Out-Null; continue }
        $item = [Avalonia.Controls.MenuItem]::new()
        $item.Header = Get-PSGPOText $items[$key][0]
        $data = Get-PSGPOIconData -Name $items[$key][1]
        if ($data) { $icon = [Avalonia.Controls.PathIcon]::new(); $icon.Data = [Avalonia.Media.Geometry]::Parse($data); $item.Icon = $icon }
        $item.Tag = $State
        $security["$($key)MenuItem"] = $item
        $null = $menu.Items.Add($item)
    }
    # Disable inheritance: what becomes of the entries it inherits, as Active Directory Users and Computers asks.
    foreach ($pair in @(@('Convert', 'Convert inherited permissions into explicit permissions on this object'), @('RemoveInherited', 'Remove all inherited permissions from this object'))) {
        $item = [Avalonia.Controls.MenuItem]::new()
        $item.Header = Get-PSGPOText $pair[1]
        $item.Tag = $State
        $security["$($pair[0])MenuItem"] = $item
        $null = $security.DisableMenuItem.Items.Add($item)
    }
    $security.AddMenuItem.Add_Click({ param($control) Show-PSGPOPermissionEntry -State $control.Tag })
    $security.EditMenuItem.Add_Click({ param($control) Show-PSGPOPermissionEntry -State $control.Tag -Edit })
    $security.RemoveMenuItem.Add_Click({ param($control) Show-PSGPOPermissionRemove -State $control.Tag })
    $security.OwnerMenuItem.Add_Click({ param($control) Show-PSGPOPermissionOwner -State $control.Tag })
    $security.ConvertMenuItem.Add_Click({ param($control) Show-PSGPOPermissionInheritance -State $control.Tag -Enabled $false -KeepInherited $true })
    $security.RemoveInheritedMenuItem.Add_Click({ param($control) Show-PSGPOPermissionInheritance -State $control.Tag -Enabled $false -KeepInherited $false })
    $security.EnableMenuItem.Add_Click({ param($control) Show-PSGPOPermissionInheritance -State $control.Tag -Enabled $true -KeepInherited $false })
    $menu.add_Opening({ param($opening, $e) if (-not (Update-PSGPOPropertiesSecurityMenu -State $opening.Tag)) { $e.Cancel = $true } })
    $grid.ContextMenu = $menu
    $security.ContextMenu = $menu
    $Panel.Children.Add($grid)
    $State.Security = $security
}

# A container as the console names its folders: corp.contoso.com/Sites/Paris, the domain by its name.
function Get-PSGPOContainerPath {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$DistinguishedName, [Parameter(Mandatory)] [string]$DomainName)

    # The DNS: its partitions, CN=MicrosoftDNS, its zones and their nodes, as folders of the domain.
    if ($DistinguishedName -match '^(?:(?<below>.+?),)?(?<dns>CN=MicrosoftDNS,(?:DC=(?<partition>DomainDnsZones|ForestDnsZones)|CN=System)),DC=') {
        $path = @($DomainName, $(if ($Matches['partition']) { $Matches['partition'] } else { 'System' }), 'MicrosoftDNS')
        if ($Matches['below']) {
            $below = @($Matches['below'] -split ',(?=(?:DC|CN)=)' | ForEach-Object { [GPOToolsDirectory]::GetRdnValue($_) })
            [array]::Reverse($below)
            $path += $below
        }
        return $path -join '/'
    }
    if ($DistinguishedName -match '^DC=(DomainDnsZones|ForestDnsZones),DC=') { return "$DomainName/$($Matches[1])" }
    if ($DistinguishedName -match '^DC=') { return $DomainName }
    (Get-PSGPOObjectFolder -DistinguishedName $DistinguishedName -DomainName $DomainName) + '/' + [GPOToolsDirectory]::GetRdnValue($DistinguishedName)
}

# The permissions read the first time their page is shown.
function Update-PSGPOPropertiesSecurityShown {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $tab = $State.Ui.propertyTabs.SelectedItem
    if ($State.Security -and -not $State.Security.Loaded -and $tab -and $tab.Tag -and $tab.Tag.Name -eq 'Security') { Update-PSGPOPropertiesSecurity -State $State }
}

# The permissions of the object read again and shown: its owner, its inheritance, its entries;
# why they cannot be read under the pages.
function Update-PSGPOPropertiesSecurity {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $security = $State.Security
    Set-PSGPOPropertiesError -State $State -Text ''
    try {
        $read = ConvertTo-PSGPOObjectSecurity -Directory $State.Directory -DistinguishedName $State.DistinguishedName -Source
    } catch {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The permissions of {0} cannot be read: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The permissions of $($State.DistinguishedName) cannot be read." -ErrorRecord $_
        return
    }
    $security.Read = $read
    $security.Loaded = $true
    $security.Owner.Text = $read.Owner
    $security.Inheritance.Text = Get-PSGPOText $(if ($read.InheritanceEnabled) { 'The permissions of its container apply to it' } else { 'Disabled: only the permissions set on it apply' })
    $security.Grid.ItemsSource = [object[]]@(foreach ($permission in $read.Permissions) {
            [AvaloniaSecurityRow]@{
                Type = Get-PSGPOText $permission.Type; Principal = $permission.Principal; Access = $permission.Access; AppliesTo = $permission.AppliesTo; Permission = $permission
                InheritedFrom = if (-not $permission.IsInherited) { Get-PSGPOText 'None' }
                elseif ($permission.InheritedFrom) { Get-PSGPOContainerPath -DistinguishedName $permission.InheritedFrom -DomainName $State.Directory.DomainName }
                else { Get-PSGPOText 'Parent object' }
            }
        })
}

# The menu of the list as it opens: Add, Edit and Remove of the entries set on the object, the
# owner, the inheritance (not for the domain), for a directory that can be changed. $true when it
# shows an item.
function Update-PSGPOPropertiesSecurityMenu {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $security = $State.Security
    $editable = $security.Editable -and $security.Read
    $rows = @($security.Grid.SelectedItems | Where-Object { $_ -is [AvaloniaSecurityRow] })
    $own = @($rows | Where-Object { -not $_.Permission.IsInherited })
    $domain = [string]::Equals($State.DistinguishedName, $State.Directory.Domain.DistinguishedName, [System.StringComparison]::OrdinalIgnoreCase)
    $security.AddMenuItem.IsVisible = [bool]$editable
    $security.EditMenuItem.IsVisible = [bool]($editable -and $rows.Count -eq 1 -and $own.Count -eq 1)
    $security.RemoveMenuItem.IsVisible = [bool]($editable -and $rows.Count -and $own.Count -eq $rows.Count)
    $security.OwnerMenuItem.IsVisible = [bool]$editable
    $security.DisableMenuItem.IsVisible = [bool]($editable -and -not $domain -and $security.Read.InheritanceEnabled)
    $security.EnableMenuItem.IsVisible = [bool]($editable -and -not $domain -and -not $security.Read.InheritanceEnabled)
    Update-PSGPOMenuSeparator -Menu $security.ContextMenu
}

# Add... or Edit...: the window of an entry, owned by the window of the properties; OK adds it (or
# replaces the one edited) and reads the page again.
function Show-PSGPOPermissionEntry {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [switch]$Edit)

    $security = $State.Security
    $old = if ($Edit) { @($security.Grid.SelectedItems | Where-Object { $_ -is [AvaloniaSecurityRow] })[0].Permission.Ace }
    $entry = New-PSGPOPermissionEntryWindow -Directory $State.Directory -Name $State.Name -Ace $old -Context @{ State = $State; Old = $old } -OnAccept {
        param($Ace, $Context)
        $directory = $Context.State.Directory
        $item = $directory.FindObject($Context.State.DistinguishedName)
        if ($Context.Old) {
            if (Test-PSGPOSameAce -Left $Context.Old -Right $Ace) { return }
            $null = $directory.RemovePermission($item, @($Context.Old))
        }
        $null = $directory.AddPermission($item, @($Ace))
        Update-PSGPOPropertiesSecurity -State $Context.State
    }
    $security.EntryWindow = $entry
    $entry.Show($State.Window)
}

# Remove: the entries selected, once confirmed.
function Show-PSGPOPermissionRemove {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $aces = @($State.Security.Grid.SelectedItems | Where-Object { $_ -is [AvaloniaSecurityRow] -and -not $_.Permission.IsInherited } | ForEach-Object { $_.Permission.Ace })
    if (-not $aces.Count) { return }
    $confirm = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Remove') -Message (Get-PSGPOText 'Do you want to remove the selected permission(s) from {0}?' $State.Name) `
        -Context @{ State = $State; Aces = $aces } -OnAccept {
            param($Answer, $Context)
            $directory = $Context.State.Directory
            $null = $directory.RemovePermission($directory.FindObject($Context.State.DistinguishedName), @($Context.Aces))
            Update-PSGPOPropertiesSecurity -State $Context.State
        }
    $State.Security.ActionWindow = $confirm
    $confirm.Show($State.Window)
}

# Change owner...: the name of the new owner (an account, DOMAIN\name, a well-known name).
function Show-PSGPOPermissionOwner {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $owner = New-PSGPOObjectActionWindow -Kind Rename -Icon 'person' -Title (Get-PSGPOText 'Change owner') -Name $State.Security.Read.Owner `
        -Message (Get-PSGPOText 'The new owner of {0}: an account (its name, or DOMAIN\name) or a well-known name (BUILTIN\Administrators...):' $State.Name) `
        -Context @{ State = $State } -OnAccept {
            param($Answer, $Context)
            $directory = $Context.State.Directory
            $sid = Resolve-PSGPOPrincipalSid -Directory $directory -Principal $Answer
            $directory.SetOwner($directory.FindObject($Context.State.DistinguishedName), $sid)
            Update-PSGPOPropertiesSecurity -State $Context.State
        }
    $State.Security.ActionWindow = $owner
    $owner.Show($State.Window)
}

# Disable inheritance (its inherited entries converted into its own, or removed) or Enable
# inheritance, once confirmed.
function Show-PSGPOPermissionInheritance {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [bool]$Enabled, [bool]$KeepInherited)

    $message = if ($Enabled) { Get-PSGPOText 'The permissions of its container will apply to {0} again. Continue?' $State.Name }
    elseif ($KeepInherited) { Get-PSGPOText 'The permissions of its container will no longer apply to {0}: those it inherits now become its own. Continue?' $State.Name }
    else { Get-PSGPOText 'The permissions of its container will no longer apply to {0}, and those it inherits are removed: only the permissions set on it will apply. Continue?' $State.Name }
    $confirm = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'lock-closed' -Title (Get-PSGPOText $(if ($Enabled) { 'Enable inheritance' } else { 'Disable inheritance' })) -Message $message `
        -Context @{ State = $State; Enabled = $Enabled; KeepInherited = $KeepInherited } -OnAccept {
            param($Answer, $Context)
            $directory = $Context.State.Directory
            $directory.SetInheritance($directory.FindObject($Context.State.DistinguishedName), $Context.Enabled, $Context.KeepInherited)
            Update-PSGPOPropertiesSecurity -State $Context.State
        }
    $State.Security.ActionWindow = $confirm
    $confirm.Show($State.Window)
}
