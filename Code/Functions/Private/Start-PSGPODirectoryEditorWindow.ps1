<#
    Private implementation of Show-DirectoryEditorAvalonia: the Directory Editor, the equivalent of
    ADSI Edit (adsiedit.msc), over LDAP. The tree: the naming contexts of the forest (the domain,
    Configuration, Schema, the application partitions), the children of an entry read when it is
    opened; the list: the children of the node selected (Name, Class, Distinguished Name; a
    double-click opens a container, the properties of the others). Properties: the Attribute
    Editor and the Security of the entry, as the properties of an object.

    The editor opens read only: Allow changes in the header unlocks it for the session. Then the
    menus give New Object, Rename, Move and Delete (a tree delete says how many entries go with
    it); never in the schema, and not for an entry the system protects (systemFlags,
    isCriticalSystemObject) nor for the head of a naming context (PSGPODirectoryEditorChange.ps1).

    The functions and handlers live in the scope of this function, its state in the hashtable
    $editor (a handler that assigns a variable changes only its own copy of it). Its variables have
    names of their own ($editorUi, $editorWindow): the blocks the windows of the console call back
    run under their functions, whose variables ($ui, $state...) would hide those of the console.

    -OnShown exists for the GUI tests, as for the other windows.
#>

function Start-PSGPODirectoryEditorWindow {
    [CmdletBinding()]
    param(
        [AllowNull()] [GPOToolsDirectory]$Directory,
        [string]$DirectoryError,
        [hashtable]$DomainParameters = @{},
        # An entry to open on: its DN.
        [string]$Path,
        [string]$Language = 'en-US',
        [scriptblock]$OnShown
    )

    # HMAD has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language
    if ($Directory) { Use-PSGPODomainConfiguration -Directory $Directory }

    $xaml = Get-PSGPODirectoryEditorWindowXaml
    $editorWindow = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml $xaml)
    Set-PSGPOWindowIcon -Window $editorWindow
    $editorUi = Get-PSGPOAvaloniaNamedControl -Root $editorWindow -Xaml $xaml
    $editorUi.logoImage.Source = New-PSGPOLogoBitmap
    $editorRed = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    $editorGreen = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#107C10'))

    # Contexts: the naming contexts read (ReadError: why not); Roots: the roots of the tree; Node:
    # the node shown; AllowChanges: the lock of the header opened.
    $editor = @{
        Directory = $Directory; DirectoryError = $DirectoryError; DomainParameters = $DomainParameters; Contexts = $null; ReadError = $null
        Roots = @(); Node = $null; AllowChanges = $false; VersionItems = @(Get-PSGPOVersionStatusItem); EditorWindow = $null; ActionWindow = $null
    }

    # The naming contexts of the forest read again, or why not.
    function Read-EditorContext {
        $editor.Contexts = $null
        $editor.ReadError = $null
        if (-not $editor.Directory) { $editor.ReadError = $editor.DirectoryError; return }
        try {
            $editor.Directory.NamingContexts = $null
            $editor.Contexts = $editor.Directory.GetNamingContexts()
        } catch {
            $editor.ReadError = $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'DirectoryEditor' -Message "The naming contexts of $($editor.Directory.DomainName) cannot be read." -ErrorRecord $_
        }
    }

    # What the list says above it: done (green), or why not (red).
    function Show-EditorStatus {
        param([string]$Text, [switch]$Problem)
        $editorUi.errorBanner.IsVisible = [bool]$Text
        $editorUi.errorBannerTextBlock.Text = $Text
        $editorUi.errorBannerTextBlock.Foreground = if ($Problem) { $editorRed } else { $editorGreen }
    }

    # The children of a node read into it, once (or again with -Force); $null and why when they
    # cannot be read.
    function Read-EditorNode {
        param([AvaloniaTreeNode]$Node, [switch]$Force)
        if (-not $Node -or $Node.Tag.Kind -ne 'Entry') { return $null }
        try {
            return , (Read-PSGPODirectoryEditorNode -Directory $editor.Directory -Node $Node -Force:$Force)
        } catch {
            Show-EditorStatus -Text (Get-PSGPOText '{0} cannot be read: {1}' $Node.Tag.DistinguishedName $_.Exception.GetBaseException().Message) -Problem
            Write-PSGPOLogEntry -Level Error -Source 'DirectoryEditor' -Message "The children of $($Node.Tag.DistinguishedName) cannot be read." -ErrorRecord $_
            return $null
        }
    }

    # The node selected in the list: its children.
    function Show-EditorNode {
        param([AvaloniaTreeNode]$Node, [switch]$Force)
        $editor.Node = $Node
        Show-EditorStatus -Text ''
        if (-not $Node -or $Node.Tag.Kind -ne 'Entry') {
            $editorUi.entryGrid.ItemsSource = @()
            $editorUi.nodeTitleTextBlock.Text = ''
            $editorUi.nodePathTextBlock.Text = ''
            $editorUi.rowCountTextBlock.Text = ''
            $editorUi.rowEmptyTextBlock.IsVisible = $false
            return
        }
        $entries = Read-EditorNode -Node $Node -Force:$Force
        $rows = [AvaloniaDirectoryEntryRow[]]@(if ($null -ne $entries) { Get-PSGPODirectoryEditorRow -Entry $entries -Context $Node.Tag.Context })
        $editorUi.entryGrid.ItemsSource = $rows
        $editorUi.nodeTitleTextBlock.Text = $Node.Header
        $editorUi.nodePathTextBlock.Text = $Node.Tag.DistinguishedName
        $editorUi.rowCountTextBlock.Text = Get-PSGPOText '{0} item(s)' $rows.Count
        $editorUi.rowEmptyTextBlock.IsVisible = $null -ne $entries -and -not $rows.Count
        $editorUi.rowEmptyTextBlock.Text = Get-PSGPOText 'This entry has no child.'
    }

    # The nodes above a node opened in the tree, from the top: their containers opened.
    function Expand-EditorTreeNode {
        param([AvaloniaTreeNode]$Node)
        $path = [System.Collections.Generic.List[AvaloniaTreeNode]]::new()
        for ($walk = $Node; $walk; $walk = $walk.Parent) { $path.Insert(0, $walk) }
        foreach ($each in $path) {
            $each.IsExpanded = $true
            $container = try { $editorUi.entryTreeView.TreeContainerFromItem($each) } catch { $null }
            if ($container) { $container.IsExpanded = $true; $container.UpdateLayout() }
        }
    }

    # The node of an entry, its parents read and opened from the root of its naming context; $null
    # when the tree has none.
    function Select-EditorEntry {
        param([string]$DistinguishedName)
        if (-not $DistinguishedName) { return $null }
        $target = $DistinguishedName.ToLowerInvariant()
        # The root of its naming context: the longest one it ends with.
        $root = @($editor.Roots | Where-Object { $target -eq $_.Tag.Key -or $target.EndsWith(",$($_.Tag.Key)") } | Sort-Object { $_.Tag.Key.Length } -Descending)[0]
        if (-not $root) { return $null }
        $node = $root
        while ($node.Tag.Key -ne $target) {
            if ($null -eq (Read-EditorNode -Node $node)) { return $null }
            $next = @($node.Children | Where-Object { $_.Tag.Kind -eq 'Entry' -and ($target -eq $_.Tag.Key -or $target.EndsWith(",$($_.Tag.Key)")) })[0]
            if (-not $next) { return $null }
            $node = $next
        }
        if ($node.Parent) { Expand-EditorTreeNode -Node $node.Parent }
        $editorUi.entryTreeView.SelectedItem = $node
        $node
    }

    # The tree built again from the naming contexts read; the entry shown selected again, else the
    # domain.
    function Update-EditorTree {
        param([string]$DistinguishedName)
        $server = if ($editor.Directory -is [GPOToolsLdapDirectory]) { $editor.Directory.Server } else { '' }
        $editor.Roots = if ($editor.Contexts) { New-PSGPODirectoryEditorTree -NamingContexts $editor.Contexts -Server $server } else { @() }
        $editorUi.entryTreeView.ItemsSource = [AvaloniaTreeNode[]]@($editor.Roots)
        $editorUi.treeEmptyTextBlock.IsVisible = -not @($editor.Roots).Count
        $editorUi.treeEmptyTextBlock.Text = if ($editor.ReadError) { Get-PSGPOText 'The naming contexts could not be read: {0}' $editor.ReadError } else { '' }
        if (-not @($editor.Roots).Count) { Show-EditorNode -Node $null; return }
        if ($DistinguishedName -and (Select-EditorEntry -DistinguishedName $DistinguishedName)) { return }
        $editorUi.entryTreeView.SelectedItem = $editor.Roots[0]
    }

    # A double-click on a row: a container opened in the tree, the properties of the others.
    function Open-EditorRow {
        param([AvaloniaDirectoryEntryRow]$Row)
        if (-not $Row) { return }
        if ((Get-PSGPODirectoryEntryIcon -ObjectClass $Row.Class) -in 'folder', 'organization', 'location', 'server', 'settings', 'library') {
            $null = Select-EditorEntry -DistinguishedName $Row.DistinguishedName
        } else { Open-EditorProperty -DistinguishedName $Row.DistinguishedName -ObjectClass $Row.Class }
    }

    # Whether an entry is of the schema: never written.
    function Test-EditorSchema {
        param([string]$DistinguishedName)
        $schema = if ($editor.Contexts) { $editor.Contexts.Schema }
        [bool]($schema -and ([string]::Equals($DistinguishedName, $schema, [System.StringComparison]::OrdinalIgnoreCase) -or $DistinguishedName.EndsWith(",$schema", [System.StringComparison]::OrdinalIgnoreCase)))
    }

    # The properties of an entry: its Attribute Editor and its Security; read only while the
    # changes are locked, and for the schema.
    function Open-EditorProperty {
        param([string]$DistinguishedName, [string]$ObjectClass)
        if (-not $editor.Directory -or -not $DistinguishedName) { return }
        if ($editor.EditorWindow -and $editor.EditorWindow.IsVisible) { $editor.EditorWindow.Activate(); return }
        Show-EditorStatus -Text ''
        try {
            $sheet = New-PSGPODirectoryEntrySheet -Directory $editor.Directory -DistinguishedName $DistinguishedName
        } catch {
            Show-EditorStatus -Text (Get-PSGPOText '{0} cannot be read: {1}' $DistinguishedName $_.Exception.GetBaseException().Message) -Problem
            return
        }
        $icon = Get-PSGPODirectoryEntryIcon -ObjectClass $sheet.ObjectClass
        $locked = -not $editor.AllowChanges -or (Test-EditorSchema -DistinguishedName $DistinguishedName)
        $window = New-PSGPOPropertiesWindow -Sheet $sheet -Type $sheet.ObjectClass -IconData (Get-PSGPOIconData -Name $icon) -IconBrush $script:PSGPOIconBrush[$icon] -Directory $editor.Directory -ReadOnly:$locked
        $editor.EditorWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($editor.EditorWindow, $closed)) { $editor.EditorWindow = $null } })
        $window.Show($editorWindow)
    }

    # The lock of the changes, as the header shows it.
    function Update-EditorLock {
        $editorUi.allowChangesToggle.IsChecked = $editor.AllowChanges
        $editorUi.allowChangesToggle.IsEnabled = [bool]($editor.Directory -and -not $editor.Directory.IsReadOnly)
        $editorUi.allowChangesText.Text = Get-PSGPOText $(if ($editor.AllowChanges) { 'Changes allowed' } else { 'Allow changes' })
        $editorUi.allowChangesIcon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $(if ($editor.AllowChanges) { 'edit' } else { 'lock-closed' })))
    }

    # The subtitle, the banners and the status bar, for the domain shown.
    function Update-EditorHeader {
        $directory = $editor.Directory
        $editorUi.subtitleTextBlock.Text = if (-not $directory) { Get-PSGPOText 'The domain could not be read: {0}' $editor.DirectoryError }
        elseif ($directory.IsDemonstration) { Get-PSGPOText 'Demonstration: the sample domain {0}' $directory.DomainName }
        elseif ($directory -is [GPOToolsLdapDirectory]) {
            (Get-PSGPOText '{0} - {1} ({2})' $directory.DomainName $directory.Server $directory.ServerType) + $(if ($directory.Account) { ' - ' + (Get-PSGPOText 'Connected as {0}' $directory.Account) })
        } else { Get-PSGPOText '{0} - read from a file' $directory.DomainName }
        $editorUi.demoBanner.IsVisible = [bool]($directory -and $directory.IsDemonstration)
        $editorUi.refreshButton.IsEnabled = [bool]($directory -or $editor.DomainParameters.Count -or (Get-PSGPOPlatform).DomainName)
        $editorUi.statusBarList.ItemsSource = @(Get-PSGPOStatusBarItem -Platform (Get-PSGPOPlatform) -Directory $directory -DirectoryError $editor.DirectoryError) + @($editor.VersionItems)
        Update-EditorLock
    }

    # Refresh (F5): the domain read again from its domain controller, then the tree; the entry
    # shown stays.
    function Invoke-EditorRefresh {
        $dn = if ($editor.Node) { $editor.Node.Tag.DistinguishedName }
        $directory = $editor.Directory
        if (-not $directory -or $directory -is [GPOToolsLdapDirectory]) {
            $read = @{}
            if ($directory) {
                $read.Server = $directory.Server
                if ($directory.Credential) { $read.Credential = $directory.Credential }
                if ($directory.UseSsl) { $read.UseSsl = $true }
                if ($directory.Port) { $read.Port = $directory.Port }
            } else {
                foreach ($name in $editor.DomainParameters.Keys) { $read[$name] = $editor.DomainParameters[$name] }
            }
            try {
                $editor.Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop -WarningAction SilentlyContinue
                $editor.DirectoryError = $null
                Use-PSGPODomainConfiguration -Directory $editor.Directory
            } catch {
                $message = $_.Exception.GetBaseException().Message
                Write-PSGPOLogEntry -Level Error -Source 'DirectoryEditor' -Message 'The domain cannot be read again.' -ErrorRecord $_
                if (-not $directory) { $editor.DirectoryError = $message; Read-EditorContext; Update-EditorHeader; Update-EditorTree; return }
                Show-EditorStatus -Text (Get-PSGPOText 'The domain could not be read again: {0}' $message) -Problem
                return
            }
        }
        Read-EditorContext
        Update-EditorHeader
        Update-EditorTree -DistinguishedName $dn
        if (-not $editor.ReadError) {
            Show-EditorStatus -Text (Get-PSGPOText 'The domain is read again from {0}, at {1}.' $(if ($editor.Directory -is [GPOToolsLdapDirectory]) { $editor.Directory.Server } else { $editor.Directory.Source }) (Get-Date).ToString('T'))
        }
    }

    # What a menu acts on: the entry clicked (a row, else the node), its class.
    function Get-EditorMenuTarget {
        param([string]$Prefix)
        $rows = if ($Prefix -eq 'row') { @($editorUi.entryGrid.SelectedItems | Where-Object { $_ -is [AvaloniaDirectoryEntryRow] }) } else { @() }
        if ($rows.Count -eq 1) { return @{ DistinguishedName = $rows[0].DistinguishedName; ObjectClass = $rows[0].Class; Rows = $rows; Node = $editor.Node } }
        $node = if ($Prefix -eq 'tree') { $editorUi.entryTreeView.SelectedItem } else { $editor.Node }
        if ($Prefix -eq 'row' -and $rows.Count) { return @{ DistinguishedName = ''; ObjectClass = ''; Rows = $rows; Node = $node } }
        if ($node -is [AvaloniaTreeNode] -and $node.Tag.Kind -eq 'Entry') { return @{ DistinguishedName = $node.Tag.DistinguishedName; ObjectClass = $node.Tag.ObjectClass; Rows = @(); Node = $node } }
        @{ DistinguishedName = ''; ObjectClass = ''; Rows = $rows; Node = $node }
    }

    # Whether the changes are allowed: the lock opened, a directory that can be changed.
    function Test-EditorWritable {
        [bool]($editor.AllowChanges -and $editor.Directory -and -not $editor.Directory.IsReadOnly)
    }

    # The items of a menu for where it is opened; $false when it has nothing to show.
    function Update-EditorMenu {
        param([string]$Prefix)
        $target = Get-EditorMenuTarget -Prefix $Prefix
        $one = [bool]$target.DistinguishedName
        foreach ($name in 'NewObject', 'Move', 'Rename', 'Delete') { $editorUi["$Prefix$($name)MenuItem"].IsVisible = $false }
        if ($one -and (Test-EditorWritable)) {
            $guard = try { Get-PSGPODirectoryEntryGuard -Directory $editor.Directory -DistinguishedName $target.DistinguishedName } catch { $null }
            $editorUi["$($Prefix)NewObjectMenuItem"].IsVisible = -not (Test-EditorSchema -DistinguishedName $target.DistinguishedName)
            if ($guard) {
                $editorUi["$($Prefix)MoveMenuItem"].IsVisible = $guard.Move
                $editorUi["$($Prefix)RenameMenuItem"].IsVisible = $guard.Rename
                $editorUi["$($Prefix)DeleteMenuItem"].IsVisible = $guard.Delete
            }
        }
        $editorUi["$($Prefix)RefreshMenuItem"].IsVisible = $Prefix -eq 'tree' -and $one
        $editorUi["$($Prefix)CopyMenuItem"].IsVisible = $one
        $editorUi["$($Prefix)PropertiesMenuItem"].IsVisible = $one
        Update-PSGPOMenuSeparator -Menu $editorUi["$($Prefix)ContextMenu"]
    }

    # The distinguished name of an entry in the clipboard.
    function Copy-EditorName {
        param([string]$DistinguishedName)
        $clipboard = [Avalonia.Controls.TopLevel]::GetTopLevel($editorWindow).Clipboard
        if ($clipboard) { $null = $clipboard.SetTextAsync($DistinguishedName) }
        Show-EditorStatus -Text (Get-PSGPOText 'Copied: {0}' $DistinguishedName)
    }

    # The tree read again after a change, the entry $DistinguishedName shown; what was done said.
    function Update-EditorAfterChange {
        param([string]$DistinguishedName, [string]$Text)
        Update-EditorTree -DistinguishedName $DistinguishedName
        Show-EditorStatus -Text $Text
    }

    # The entry shown after a change of $Old (now $New, or deleted): the same, unless it was $Old
    # or below it.
    function Get-EditorShownAfter {
        param([string]$Old, [string]$New)
        $shown = if ($editor.Node) { $editor.Node.Tag.DistinguishedName } else { '' }
        if (-not $shown) { return $New }
        if ([string]::Equals($shown, $Old, [System.StringComparison]::OrdinalIgnoreCase) -or $shown.EndsWith(",$Old", [System.StringComparison]::OrdinalIgnoreCase)) {
            if ($New) { return $shown.Substring(0, $shown.Length - $Old.Length) + $New }
            return [GPOToolsDirectory]::GetParentDistinguishedName($Old)
        }
        $shown
    }

    # New Object below an entry: its class, its name, what its class must have.
    function Show-EditorNew {
        param([string]$Parent)
        Show-EditorStatus -Text ''
        $window = New-PSGPODirectoryEntryWindow -Directory $editor.Directory -Parent $Parent -Context @{ Parent = $Parent } -OnCreated {
            param($DistinguishedName, $Context)
            Update-EditorAfterChange -DistinguishedName $Context.Parent -Text (Get-PSGPOText 'Created: {0}.' $DistinguishedName)
        }
        $editor.ActionWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($editor.ActionWindow, $closed)) { $editor.ActionWindow = $null } })
        $window.Show($editorWindow)
    }

    # Rename of an entry: the value of its RDN.
    function Show-EditorRename {
        param([string]$DistinguishedName)
        Show-EditorStatus -Text ''
        $name = [GPOToolsDirectory]::GetRdnValue($DistinguishedName)
        $action = New-PSGPOObjectActionWindow -Kind Rename -Icon 'rename' -Title (Get-PSGPOText 'Rename') -Name $name -Message (Get-PSGPOText 'The new name of {0}:' $name) -Directory $editor.Directory -FormName 'RenameObject' -DistinguishedName $DistinguishedName -Context @{ DistinguishedName = $DistinguishedName } -OnAccept {
            param($Answer, $Context)
            $new = Rename-PSGPODirectoryEditorEntry -Directory $editor.Directory -DistinguishedName $Context.DistinguishedName -NewName $Answer
            Update-EditorAfterChange -DistinguishedName (Get-EditorShownAfter -Old $Context.DistinguishedName -New $new) -Text (Get-PSGPOText 'Renamed: {0}.' $Answer)
        }
        $editor.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($editor.ActionWindow, $closed)) { $editor.ActionWindow = $null } })
        $action.Show($editorWindow)
    }

    # Move of an entry: the DN of the entry to move it below, in its naming context.
    function Show-EditorMove {
        param([string]$DistinguishedName)
        Show-EditorStatus -Text ''
        $name = [GPOToolsDirectory]::GetRdnValue($DistinguishedName)
        $action = New-PSGPOObjectActionWindow -Kind Rename -Icon 'folder' -Title (Get-PSGPOText 'Move') -Name ([GPOToolsDirectory]::GetParentDistinguishedName($DistinguishedName)) -Message (Get-PSGPOText 'The distinguished name of the container to move {0} to:' $name) -Context @{ DistinguishedName = $DistinguishedName } -OnAccept {
            param($Answer, $Context)
            $new = Move-PSGPODirectoryEditorEntry -Directory $editor.Directory -DistinguishedName $Context.DistinguishedName -Target $Answer
            Update-EditorAfterChange -DistinguishedName (Get-EditorShownAfter -Old $Context.DistinguishedName -New $new) -Text (Get-PSGPOText 'Moved: {0}.' $new)
        }
        $editor.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($editor.ActionWindow, $closed)) { $editor.ActionWindow = $null } })
        $action.Show($editorWindow)
    }

    # Delete of an entry once confirmed; a tree delete says how many entries go with it.
    function Show-EditorDelete {
        param([string]$DistinguishedName)
        Show-EditorStatus -Text ''
        $name = [GPOToolsDirectory]::GetRdnValue($DistinguishedName)
        $below = 0
        try { $below = Get-PSGPODirectoryEntryChildCount -Directory $editor.Directory -DistinguishedName $DistinguishedName }
        catch { Show-EditorStatus -Text (Get-PSGPOText '{0} cannot be read: {1}' $DistinguishedName $_.Exception.GetBaseException().Message) -Problem; return }
        $message = if ($below) { Get-PSGPOText 'Do you want to delete {0} and the {1} entries below it? They are deleted with it.' $name $below } else { Get-PSGPOText 'Do you want to delete {0}?' $name }
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Directory Editor') -Message $message -Context @{ DistinguishedName = $DistinguishedName; Name = $name } -OnAccept {
            param($Answer, $Context)
            Remove-PSGPODirectoryEditorEntry -Directory $editor.Directory -DistinguishedName $Context.DistinguishedName
            Update-EditorAfterChange -DistinguishedName (Get-EditorShownAfter -Old $Context.DistinguishedName) -Text (Get-PSGPOText 'Deleted: {0}.' $Context.Name)
        }
        $editor.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($editor.ActionWindow, $closed)) { $editor.ActionWindow = $null } })
        $action.Show($editorWindow)
    }

    # A click on an item of a menu: what it does where the menu was opened.
    function Invoke-EditorMenu {
        param([string]$Prefix, [string]$Action)
        $target = Get-EditorMenuTarget -Prefix $Prefix
        switch ($Action) {
            'NewObject' { Show-EditorNew -Parent $target.DistinguishedName }
            'Rename' { Show-EditorRename -DistinguishedName $target.DistinguishedName }
            'Move' { Show-EditorMove -DistinguishedName $target.DistinguishedName }
            'Delete' { Show-EditorDelete -DistinguishedName $target.DistinguishedName }
            'Refresh' { if ($target.Node) { Show-EditorNode -Node $target.Node -Force } }
            'Copy' { Copy-EditorName -DistinguishedName $target.DistinguishedName }
            'Properties' { Open-EditorProperty -DistinguishedName $target.DistinguishedName -ObjectClass $target.ObjectClass }
        }
    }

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $editorWindow -ToggleText $editorUi.themeToggleText -ToggleIcon $editorUi.themeToggleIcon
    $editorUi.themeToggleButton.Add_Click({ Switch-PSGPOTheme })
    $editorUi.refreshButton.Add_Click({ Invoke-EditorRefresh })
    $editorUi.allowChangesToggle.add_IsCheckedChanged({
            if ([bool]$editorUi.allowChangesToggle.IsChecked -eq $editor.AllowChanges) { return }
            $editor.AllowChanges = [bool]$editorUi.allowChangesToggle.IsChecked
            Update-EditorLock
            Show-EditorStatus -Text $(if ($editor.AllowChanges) { Get-PSGPOText 'The changes are allowed for this session: the schema stays read only.' } else { Get-PSGPOText 'The editor is read only.' })
        })
    (Get-PSGPOKeyTarget -Window $editorWindow).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F5) { Invoke-EditorRefresh; $e.Handled = $true }
        })
    $editorUi.entryTreeView.add_SelectionChanged({ Show-EditorNode -Node $editorUi.entryTreeView.SelectedItem })
    # A node opened: its children read then.
    $editorUi.entryTreeView.AddHandler([Avalonia.Controls.TreeViewItem]::ExpandedEvent, [System.EventHandler[Avalonia.Interactivity.RoutedEventArgs]] {
            param($control, $e)
            $node = $e.Source.DataContext
            if ($node -is [AvaloniaTreeNode] -and -not $node.Tag.Loaded) { $null = Read-EditorNode -Node $node }
        })
    $editorUi.entryGrid.add_DoubleTapped({ Open-EditorRow -Row $editorUi.entryGrid.SelectedItem })
    foreach ($prefix in 'tree', 'row') {
        $editorUi["$($prefix)ContextMenu"].Tag = $prefix
        $editorUi["$($prefix)ContextMenu"].add_Opening({ param($menu, $e) if (-not (Update-EditorMenu -Prefix $menu.Tag)) { $e.Cancel = $true } })
        foreach ($action in 'NewObject', 'Move', 'Rename', 'Delete', 'Refresh', 'Copy', 'Properties') {
            $item = $editorUi["$prefix$($action)MenuItem"]
            $item.Tag = @{ Prefix = $prefix; Action = $action }
            $item.Add_Click({ param($control) Invoke-EditorMenu -Prefix $control.Tag.Prefix -Action $control.Tag.Action })
        }
    }

    Read-EditorContext
    Update-EditorHeader
    Update-EditorTree -DistinguishedName $Path
    Show-PSGPOWindow -Window $editorWindow

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{
            Window = $editorWindow; Editor = $editor; Refresh = ${function:Invoke-EditorRefresh}; SelectEntry = ${function:Select-EditorEntry}; OpenRow = ${function:Open-EditorRow}
            ShowNode = ${function:Show-EditorNode}; UpdateMenu = ${function:Update-EditorMenu}; InvokeMenu = ${function:Invoke-EditorMenu}; ReadNode = ${function:Read-EditorNode}
        }
        foreach ($controlName in $editorUi.Keys) { $controls[$controlName] = $editorUi[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally { $editorWindow.Close() }
            })
    }

    Invoke-PSGPOWindowLoop -Window $editorWindow -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
