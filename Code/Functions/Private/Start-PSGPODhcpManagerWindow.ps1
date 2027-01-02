<#
    Private implementation of Show-DhcpManagerAvalonia: the console of the DHCP servers of a domain, as
    the DHCP console of Windows (dhcpmgmt.msc), for the DHCP servers of Windows (authorized in the
    domain), Kea and ISC dhcpd (Dhcp.Servers of the configuration of the domain). The tree: the
    servers, their scopes (read when the server is selected), server options, policies, option
    definitions and user and vendor classes (Windows); a scope its address pool, address leases,
    reservations (each with its options), scope options and policies (each with its options). The
    list: what the node selected holds, its columns those of its kind (a double-click on a server, a
    scope, a folder, a reservation or a policy opens it). A right-click gives what can be done where
    it is clicked: New Scope, New Exclusion Range, New Reservation, Add to Reservation, New Policy,
    New Option Definition, New Class, Configure Options, Activate, Deactivate, Enable, Disable, Move
    Up, Move Down, Credentials, Authorize, Unauthorize, Delete, Properties. Refresh (F5) reads the
    servers again.

    The functions and handlers live in the scope of this function, its state in the hashtable $dhcp
    (a handler that assigns a variable changes only its own copy of it). Its variables have names of
    their own ($dhcpUi, $dhcpWindow): the blocks the windows of the console call back run under their
    functions, whose variables ($ui, $state...) would hide those of the console.

    -OnShown exists for the GUI tests, as for the other windows: the scriptblock receives a
    hashtable of the named controls and of the state, runs inside the loop once the window is
    shown, and the window is then closed.
#>

function Start-PSGPODhcpManagerWindow {
    [CmdletBinding()]
    param(
        # The domain (Get-PSGPODirectory, Import-PSGPODirectory); $null when it could not be read.
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Why the domain could not be read.
        [string]$DirectoryError,

        # Parameters of Get-PSGPODirectory (Server, Credential, UseSsl): what Refresh reads again
        # when the domain could not be read.
        [hashtable]$DomainParameters = @{},

        # The DHCP servers to show instead of those of the domain (Get-PSGPODhcpServer).
        [AllowEmptyCollection()] [GPOToolsDhcpServer[]]$DhcpServer = @(),

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Show-DhcpManagerAvalonia gives the one of the session.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    # HMAD has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language
    if ($Directory) { Use-PSGPODomainConfiguration -Directory $Directory }

    $xaml = Get-PSGPODhcpManagerWindowXaml
    $dhcpWindow = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml $xaml)
    Set-PSGPOWindowIcon -Window $dhcpWindow
    $dhcpUi = Get-PSGPOAvaloniaNamedControl -Root $dhcpWindow -Xaml $xaml
    $dhcpUi.logoImage.Source = New-PSGPOLogoBitmap
    $dhcpRed = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    $dhcpGreen = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#107C10'))

    # Directory: the domain; Given: the servers given instead of those of the domain; Servers: the
    # servers shown (ReadError: why not; OaducProblem: why not those of OADUC); Cache: what each node
    # lists, read once (Data of Get-PSGPODhcpRow), by its path (Get-DhcpNodeKey); Root: the root of
    # the tree; Node: the node shown; EditorServer: the server of the window of a reservation open.
    $dhcp = @{
        Directory = $Directory; DirectoryError = $DirectoryError; DomainParameters = $DomainParameters; Given = @($DhcpServer)
        Servers = @(); ReadError = $null; OaducProblem = $null; Cache = @{}; Root = $null; Node = $null; EditorServer = $null; VersionItems = @(Get-PSGPOVersionStatusItem)
    }

    # The DHCP servers shown: those given, else those of the domain, or why not.
    function Read-DhcpServerList {
        $dhcp.Servers = @()
        $dhcp.ReadError = $null
        $dhcp.OaducProblem = $null
        $dhcp.Cache = @{}
        if ($dhcp.Given.Count) { $dhcp.Servers = @($dhcp.Given); return }
        if (-not $dhcp.Directory) { $dhcp.ReadError = $dhcp.DirectoryError; return }
        try {
            $dhcp.Servers = @(Get-PSGPODhcpServerList -Directory $dhcp.Directory)
        } catch {
            $dhcp.ReadError = $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "The DHCP servers of $($dhcp.Directory.DomainName) cannot be read." -ErrorRecord $_
        }
        # Those OADUC left in the domain are among them, else why not (said on the root of the tree).
        $dhcp.OaducProblem = (Get-PSGPOOaducConfiguration).Problem
    }

    # What the list says above it: done (green), or why not (red).
    function Show-DhcpStatus {
        param([string]$Text, [switch]$Problem)
        $dhcpUi.errorBanner.IsVisible = [bool]$Text
        $dhcpUi.errorBannerTextBlock.Text = $Text
        $dhcpUi.errorBannerTextBlock.Foreground = if ($Problem) { $dhcpRed } else { $dhcpGreen }
    }

    # The path of a node: its kind, its server, its scope, its reservation, its policy.
    function Get-DhcpNodePath {
        param([AvaloniaTreeNode]$Node)
        if (-not $Node) { return $null }
        @{ Kind = $Node.Tag.Kind; Server = $Node.Tag.Server.Name; ScopeId = $Node.Tag.Scope.ScopeId; Reservation = $Node.Tag.Reservation.IPAddress; Policy = $Node.Tag.Policy.Name }
    }

    function Get-DhcpNodeKey {
        param([hashtable]$Tag)
        "$($Tag.Kind)|$($Tag.Server.Name)|$($Tag.Scope.ScopeId)|$($Tag.Reservation.IPAddress)|$($Tag.Policy.Name)"
    }

    # What a node lists, read from its server once: the scopes of a server (added below its node),
    # the leases, reservations (added below their node) or options of a scope, the options of the
    # server or of a reservation, the policies of the server or of a scope (added below their node),
    # the options of a policy, the definitions of the options and the classes of the server.
    function Read-DhcpNodeData {
        param([AvaloniaTreeNode]$Node)
        $tag = $Node.Tag
        $key = Get-DhcpNodeKey -Tag $tag
        if ($dhcp.Cache.ContainsKey($key)) { return $dhcp.Cache[$key] }
        $server = $tag.Server
        $data = @{}
        if ($server -is [GPOToolsKeaDhcpServer]) {
            $missing = Get-PSGPODhcpMissingCredential -DhcpServer $server
            if ($missing) { throw (Get-PSGPOText 'The API of {0} needs the password of {1}: Credentials... in the menu of the server.' $server.Name $missing) }
        }
        switch ($tag.Kind) {
            'Server' {
                $data.Scopes = @($server.GetScopes())
                Add-PSGPODhcpScopeNode -ServerNode $Node -Scope $data.Scopes
            }
            'Leases' { $data.Leases = @($server.ReadLeases($tag.Scope)) }
            'Reservations' {
                $data.Reservations = @($server.ReadReservations($tag.Scope))
                Add-PSGPODhcpReservationNode -ReservationsNode $Node -Reservation $data.Reservations
            }
            'ScopeOptions' { $data.Options = @($server.ReadOptions($tag.Scope, '')) }
            'ServerOptions' { $data.Options = @($server.ReadOptions($null, '')) }
            'Reservation' { $data.Options = @($server.ReadOptions($tag.Scope, $tag.Reservation.IPAddress)) }
            'Policies' {
                $data.Policies = @($server.ReadPolicies($tag.Scope))
                Add-PSGPODhcpPolicyNode -PoliciesNode $Node -Policy $data.Policies
            }
            'Policy' { $data.Options = @($server.ReadOptions($tag.Scope, '') | Where-Object { $_.PolicyName -eq $tag.Policy.Name }) }
            'Definitions' { $data.Definitions = @($server.ReadOptionDefinitions()) }
            'Classes' { $data.Classes = @($server.ReadClasses()) }
        }
        $dhcp.Cache[$key] = $data
        $data
    }

    # The node selected in the list: what it holds, under the columns of its kind.
    function Show-DhcpNode {
        param([AvaloniaTreeNode]$Node)
        $dhcp.Node = $Node
        Show-DhcpStatus -Text ''
        if (-not $Node) {
            $dhcpUi.dhcpGrid.ItemsSource = @()
            $dhcpUi.nodeTitleTextBlock.Text = ''
            $dhcpUi.nodePathTextBlock.Text = ''
            $dhcpUi.rowCountTextBlock.Text = ''
            $dhcpUi.rowEmptyTextBlock.IsVisible = $false
            return
        }
        if ($Node.Tag.Kind -eq 'Root' -and $dhcp.OaducProblem) { Show-DhcpStatus -Text (Get-PSGPOText 'The DHCP servers of OADUC are left out, its configuration cannot be used: {0}' $dhcp.OaducProblem) -Problem }
        $data = @{}
        $failed = $false
        try {
            $data = Read-DhcpNodeData -Node $Node
        } catch {
            $failed = $true
            Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message "$($Node.Header) of $($Node.Tag.Server.Name) cannot be read." -ErrorRecord $_
            Show-DhcpStatus -Text (Get-PSGPOText '{0} cannot be read: {1}' $Node.Header $_.Exception.GetBaseException().Message) -Problem
        }
        # The columns of the kind, the widest where the longest texts are; a star column shown again
        # gets its width again.
        $headers = Get-PSGPODhcpColumn -Kind $Node.Tag.Kind
        $widths = switch ($Node.Tag.Kind) {
            'Root' { @(2.2, 1.2, 1.6, 1.6, 1) }
            'Server' { @(2.6, 1, 1.6, 1.6, 1) }
            'Pool' { @(1.4, 1.4, 2.6, 1, 1) }
            'Leases' { @(1.1, 2.2, 1.7, 1.4, 1) }
            'Reservations' { @(1.1, 1.6, 1.4, 2.2, 1) }
            'Policies' { @(1.3, 1.4, 0.8, 2.3, 1.5) }
            'Definitions' { @(2.3, 2.1, 1.5, 1.1, 1.5) }
            'Classes' { @(1.8, 1, 1.6, 2.6, 1) }
            { $_ -in 'ServerOptions', 'ScopeOptions', 'Reservation', 'Policy' } { @(2, 1, 2.4, 1, 1.2) }
            default { @(1.6, 1.4, 1.4, 1.6, 1) }
        }
        for ($index = 0; $index -lt 5; $index++) {
            $column = $dhcpUi.dhcpGrid.Columns[$index]
            $column.Header = $headers[$index]
            $column.IsVisible = [bool]$headers[$index]
            $column.Width = [Avalonia.Controls.DataGridLength]::new($widths[$index], [Avalonia.Controls.DataGridLengthUnitType]::Star)
        }
        $rows = [AvaloniaDhcpRow[]]@(Get-PSGPODhcpRow -Tag $Node.Tag -Data $data)
        $dhcpUi.dhcpGrid.ItemsSource = $rows
        $dhcpUi.nodeTitleTextBlock.Text = $Node.Header
        $dhcpUi.nodePathTextBlock.Text = Get-PSGPODhcpNodeSummary -Tag $Node.Tag
        $dhcpUi.rowCountTextBlock.Text = Get-PSGPOText '{0} item(s)' $rows.Count
        $dhcpUi.rowEmptyTextBlock.IsVisible = -not $rows.Count -and -not $failed
        $dhcpUi.rowEmptyTextBlock.Text = switch ($Node.Tag.Kind) {
            'Root' { Get-PSGPOText 'No DHCP server here: authorize one in the domain (Authorize a DHCP Server... in the menu), or add one to Dhcp.Servers of the configuration of the domain (Register-PSGPODhcpServer).' }
            'Server' { Get-PSGPOText 'No scope on this server: New Scope... in its menu.' }
            'Pool' { Get-PSGPOText 'No address range in this scope.' }
            'Leases' { Get-PSGPOText 'No client holds an address of this scope.' }
            'Reservations' { Get-PSGPOText 'No reservation in this scope: New Reservation... in the menu.' }
            'Policies' { Get-PSGPOText 'No policy here: New Policy... in the menu.' }
            'Definitions' { Get-PSGPOText 'No option definition on this server.' }
            'Classes' { Get-PSGPOText 'No class on this server: New Class... in the menu.' }
            default { Get-PSGPOText 'No option set here: Configure Options... in the menu.' }
        }
    }

    # The tree built again from the servers read; the node of $Path selected again.
    function Update-DhcpTree {
        param([hashtable]$Path)
        $title = if ($dhcp.Directory -and -not $dhcp.Given.Count) { Get-PSGPOText 'DHCP - {0}' $dhcp.Directory.DomainName } else { Get-PSGPOText 'DHCP' }
        $dhcp.Root = if (-not $dhcp.ReadError -and ($dhcp.Directory -or $dhcp.Given.Count)) { New-PSGPODhcpTree -Title $title -DhcpServer @($dhcp.Servers) }
        # Typed: a node that went through a pipeline is wrapped (a PSObject), which the tree cannot bind.
        $dhcpUi.dhcpTreeView.ItemsSource = [AvaloniaTreeNode[]]@(if ($dhcp.Root) { $dhcp.Root })
        $dhcpUi.treeEmptyTextBlock.IsVisible = -not $dhcp.Root
        $dhcpUi.treeEmptyTextBlock.Text = if ($dhcp.ReadError) { Get-PSGPOText 'The DHCP servers could not be read: {0}' $dhcp.ReadError } else { '' }
        if ($dhcp.Root) { $null = Select-DhcpPath -Path $Path } else { Show-DhcpNode -Node $null }
    }

    # The nodes above a node opened in the tree, from the top: their containers opened (the nodes,
    # PowerShell classes, do not tell the tree they changed).
    function Expand-DhcpTreeNode {
        param([AvaloniaTreeNode]$Node)
        $path = [System.Collections.Generic.List[AvaloniaTreeNode]]::new()
        for ($walk = $Node; $walk; $walk = $walk.Parent) { $path.Insert(0, $walk) }
        foreach ($each in $path) {
            $each.IsExpanded = $true
            $container = try { $dhcpUi.dhcpTreeView.TreeContainerFromItem($each) } catch { $null }
            if ($container) { $container.IsExpanded = $true; $container.UpdateLayout() }
        }
    }

    # The child of a node of a kind (and of a scope, of a reservation, of a policy); $null when it
    # has none.
    function Find-DhcpChild {
        param([AvaloniaTreeNode]$Node, [string]$Kind, [string]$ScopeId, [string]$Reservation, [string]$Policy)
        if (-not $Node) { return $null }
        foreach ($child in $Node.Children) {
            if ($child.Tag.Kind -ne $Kind) { continue }
            if ($ScopeId -and $child.Tag.Scope.ScopeId -ne $ScopeId) { continue }
            if ($Reservation -and $child.Tag.Reservation.IPAddress -ne $Reservation) { continue }
            if ($Policy -and $child.Tag.Policy.Name -ne $Policy) { continue }
            return $child
        }
        $null
    }

    # The node of a path selected in the tree, its containers read and opened; the nearest node the
    # tree has when it has not that one.
    function Select-DhcpPath {
        param([hashtable]$Path)
        if (-not $dhcp.Root) { return $null }
        $target = $dhcp.Root
        $server = if ($Path -and $Path.Server) { @($dhcp.Root.Children | Where-Object { $_.Tag.Server.Name -eq $Path.Server })[0] }
        if ($server) {
            $target = $server
            if ($Path.Kind -ne 'Server') {
                try { $null = Read-DhcpNodeData -Node $server } catch { $null = $_ }
                # The folders of a scope below its node, those of the server below the server.
                $parent = if ($Path.ScopeId) { Find-DhcpChild -Node $server -Kind 'Scope' -ScopeId $Path.ScopeId } else { $server }
                if ($parent) { $target = $parent }
                $kind = switch ($Path.Kind) { 'Reservation' { 'Reservations' } 'Policy' { 'Policies' } default { $Path.Kind } }
                $folder = if ($parent -and $kind -ne 'Scope') { Find-DhcpChild -Node $parent -Kind $kind }
                if ($folder) { $target = $folder }
                if ($folder -and $Path.Kind -in 'Reservation', 'Policy') {
                    try { $null = Read-DhcpNodeData -Node $folder } catch { $null = $_ }
                    $leaf = Find-DhcpChild -Node $folder -Kind $Path.Kind -Reservation $Path.Reservation -Policy $Path.Policy
                    if ($leaf) { $target = $leaf }
                }
            }
        }
        if ($target.Parent) { Expand-DhcpTreeNode -Node $target.Parent }
        $dhcpUi.dhcpTreeView.SelectedItem = $target
        $target
    }

    # A double-click on a row: a server, a scope, a folder, a reservation or a policy opened in the
    # tree; the properties of an option, of the range of a scope, of a definition or of a class.
    function Open-DhcpRow {
        param([AvaloniaDhcpRow]$Row)
        if (-not $Row -or -not $dhcp.Node) { return }
        $path = Get-DhcpNodePath -Node $dhcp.Node
        switch ($Row.Kind) {
            'Server' { $null = Select-DhcpPath -Path @{ Kind = 'Server'; Server = $Row.Item.Name } }
            'Scope' { $null = Select-DhcpPath -Path @{ Kind = 'Scope'; Server = $path.Server; ScopeId = $Row.Item.ScopeId } }
            'Folder' { $path.Kind = $Row.Item; $null = Select-DhcpPath -Path $path }
            'Reservation' { $null = Select-DhcpPath -Path @{ Kind = 'Reservation'; Server = $path.Server; ScopeId = $path.ScopeId; Reservation = $Row.Item.IPAddress } }
            'Policy' { $null = Select-DhcpPath -Path @{ Kind = 'Policy'; Server = $path.Server; ScopeId = $path.ScopeId; Policy = $Row.Item.Name } }
            'Option' { Open-DhcpOptionWindow -Target (Get-DhcpMenuTarget -Prefix 'row') -Option $Row.Item }
            'Range' { Open-DhcpScopeWindow -Server $dhcp.Node.Tag.Server -Scope $dhcp.Node.Tag.Scope }
            'Definition' { Open-DhcpDefinitionWindow -Server $dhcp.Node.Tag.Server -Definition $Row.Item }
            'Class' { Open-DhcpClassWindow -Server $dhcp.Node.Tag.Server -Class $Row.Item }
        }
    }

    # The subtitle, the banners and the status bar, for the domain shown.
    function Update-DhcpHeader {
        $directory = $dhcp.Directory
        $dhcpUi.subtitleTextBlock.Text = if ($dhcp.Given.Count) { Get-PSGPOText '{0} DHCP server(s) given' $dhcp.Given.Count }
        elseif (-not $directory) { Get-PSGPOText 'The domain could not be read: {0}' $dhcp.DirectoryError }
        elseif ($directory.IsDemonstration) { Get-PSGPOText 'Demonstration: the sample domain {0}' $directory.DomainName }
        elseif ($directory -is [GPOToolsLdapDirectory]) {
            (Get-PSGPOText '{0} - {1} ({2})' $directory.DomainName $directory.Server $directory.ServerType) + $(if ($directory.Account) { ' - ' + (Get-PSGPOText 'Connected as {0}' $directory.Account) })
        } else { Get-PSGPOText '{0} - read from a file' $directory.DomainName }
        $dhcpUi.demoBanner.IsVisible = [bool]($directory -and $directory.IsDemonstration -and -not $dhcp.Given.Count)
        $dhcpUi.statusBarList.ItemsSource = @(Get-PSGPOStatusBarItem -Platform (Get-PSGPOPlatform) -Directory $directory -DirectoryError $dhcp.DirectoryError) + @($dhcp.VersionItems)
    }

    # Refresh (F5): the domain read again from its domain controller, then its DHCP servers; the
    # node shown stays.
    function Invoke-DhcpRefresh {
        $path = Get-DhcpNodePath -Node $dhcp.Node
        $directory = $dhcp.Directory
        if (-not $dhcp.Given.Count -and (-not $directory -or $directory -is [GPOToolsLdapDirectory])) {
            $read = @{}
            if ($directory) {
                $read.Server = $directory.Server
                if ($directory.Credential) { $read.Credential = $directory.Credential }
                if ($directory.UseSsl) { $read.UseSsl = $true }
                if ($directory.Port) { $read.Port = $directory.Port }
            } else {
                foreach ($name in $dhcp.DomainParameters.Keys) { $read[$name] = $dhcp.DomainParameters[$name] }
            }
            try {
                $dhcp.Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop -WarningAction SilentlyContinue
                $dhcp.DirectoryError = $null
                Use-PSGPODomainConfiguration -Directory $dhcp.Directory
            } catch {
                $message = $_.Exception.GetBaseException().Message
                Write-PSGPOLogEntry -Level Error -Source 'DHCP' -Message 'The domain cannot be read again.' -ErrorRecord $_
                if (-not $directory) { $dhcp.DirectoryError = $message; Read-DhcpServerList; Update-DhcpHeader; Update-DhcpTree; return }
                Show-DhcpStatus -Text (Get-PSGPOText 'The domain could not be read again: {0}' $message) -Problem
                return
            }
        }
        Read-DhcpServerList
        Update-DhcpHeader
        Update-DhcpTree -Path $path
        if (-not $dhcp.ReadError -and -not $dhcpUi.errorBanner.IsVisible) {
            Show-DhcpStatus -Text (Get-PSGPOText 'The DHCP servers are read again, at {0}.' (Get-Date).ToString('T'))
        }
    }

    # A server can change this part (Scopes, Reservations, Leases, Options, Policies,
    # OptionDefinitions, Classes).
    function Test-DhcpWritable {
        param([GPOToolsDhcpServer]$Server, [string]$Part)
        [bool]($Server -and -not $Server.IsReadOnly -and $Server.ReadOnlyParts -notcontains $Part)
    }

    # What a menu acts on: the node of the tree (Prefix tree), or the node listed and its rows
    # selected (Prefix row). A single row of a server, a scope or a folder stands for that node; the
    # other rows are the objects acted on (Items), a single reservation or policy its object too.
    function Get-DhcpMenuTarget {
        param([string]$Prefix)
        $node = if ($Prefix -eq 'tree') { $dhcpUi.dhcpTreeView.SelectedItem } else { $dhcp.Node }
        $target = @{ Node = $node; Kind = $null; Server = $null; Scope = $null; Reservation = $null; Policy = $null; Items = @() }
        if ($node -is [AvaloniaTreeNode]) {
            $target.Kind = $node.Tag.Kind; $target.Server = $node.Tag.Server; $target.Scope = $node.Tag.Scope; $target.Reservation = $node.Tag.Reservation; $target.Policy = $node.Tag.Policy
        }
        $rows = @(if ($Prefix -eq 'row') { $dhcpUi.dhcpGrid.SelectedItems | Where-Object { $_ -is [AvaloniaDhcpRow] } })
        if ($rows.Count -eq 1 -and $rows[0].Kind -in 'Server', 'Scope', 'Folder') {
            switch ($rows[0].Kind) {
                'Server' { $target.Kind = 'Server'; $target.Server = $rows[0].Item }
                'Scope' { $target.Kind = 'Scope'; $target.Scope = $rows[0].Item }
                'Folder' { $target.Kind = $rows[0].Item }
            }
        } elseif ($rows.Count -eq 1 -and $rows[0].Kind -eq 'Reservation') {
            $target.Items = $rows
            $target.Reservation = $rows[0].Item
        } elseif ($rows.Count -eq 1 -and $rows[0].Kind -eq 'Policy') {
            $target.Items = $rows
            $target.Policy = $rows[0].Item
        } else {
            $target.Items = $rows
        }
        $target
    }

    # The items of a menu for where it is opened. $false when it has nothing to show.
    function Update-DhcpMenu {
        param([string]$Prefix)
        $t = Get-DhcpMenuTarget -Prefix $Prefix
        $items = @($t.Items | Where-Object { $_ })
        $kinds = @($items | ForEach-Object { $_.Kind } | Select-Object -Unique)
        $only = if ($kinds.Count -eq 1) { $kinds[0] }
        $set = @{}
        $set.NewScope = $t.Kind -eq 'Server' -and -not $items.Count -and (Test-DhcpWritable -Server $t.Server -Part 'Scopes')
        $set.NewExclusion = $t.Kind -eq 'Pool' -and (-not $items.Count -or $only -in 'Range', 'Exclusion') -and (Test-DhcpWritable -Server $t.Server -Part 'Scopes')
        $set.NewReservation = $t.Kind -in 'Reservations', 'Scope' -and (-not $items.Count -or $only -eq 'Reservation') -and (Test-DhcpWritable -Server $t.Server -Part 'Reservations')
        $set.AddReservation = $items.Count -eq 1 -and $only -eq 'Lease' -and $items[0].Item.State -ne 'Reserved' -and (Test-DhcpWritable -Server $t.Server -Part 'Reservations')
        $set.Options = (($t.Kind -in 'ServerOptions', 'ScopeOptions', 'Reservation', 'Policy' -and -not $items.Count) -or ($items.Count -eq 1 -and $only -in 'Reservation', 'Policy', 'Option')) -and (Test-DhcpWritable -Server $t.Server -Part 'Options')
        $set.NewPolicy = $t.Kind -eq 'Policies' -and (-not $items.Count -or $only -eq 'Policy') -and (Test-DhcpWritable -Server $t.Server -Part 'Policies')
        $set.NewDefinition = $t.Kind -eq 'Definitions' -and (-not $items.Count -or $only -eq 'Definition') -and (Test-DhcpWritable -Server $t.Server -Part 'OptionDefinitions')
        $set.NewClass = $t.Kind -eq 'Classes' -and (-not $items.Count -or $only -eq 'Class') -and (Test-DhcpWritable -Server $t.Server -Part 'Classes')
        # A policy: from its node in the tree, or its row; enabled or disabled, moved among those of
        # its level (the nodes of its folder).
        $policy = if ($items.Count -eq 1 -and $only -eq 'Policy') { $items[0].Item } elseif (-not $items.Count -and $t.Kind -eq 'Policy' -and $Prefix -eq 'tree') { $t.Policy }
        $policyWritable = $policy -and (Test-DhcpWritable -Server $t.Server -Part 'Policies')
        $folder = if ($t.Node -is [AvaloniaTreeNode] -and $t.Node.Tag.Kind -eq 'Policy') { $t.Node.Parent } else { $t.Node }
        $others = @(if ($policy -and $folder -is [AvaloniaTreeNode]) { foreach ($child in $folder.Children) { if ($child.Tag.Policy -and $child.Tag.Policy.Name -ne $policy.Name) { $child.Tag.Policy } } })
        $set.EnablePolicy = $policyWritable -and -not $policy.Enabled
        $set.DisablePolicy = $policyWritable -and $policy.Enabled
        $set.MoveUp = $policyWritable -and @($others | Where-Object { $_.ProcessingOrder -lt $policy.ProcessingOrder }).Count
        $set.MoveDown = $policyWritable -and @($others | Where-Object { $_.ProcessingOrder -gt $policy.ProcessingOrder }).Count
        $windows = $t.Server -and (Get-PSGPODhcpServerBehavior -DhcpServer $t.Server) -eq 'Windows'
        $scopeAlone = $t.Kind -eq 'Scope' -and -not $items.Count -and $t.Scope -and $windows -and (Test-DhcpWritable -Server $t.Server -Part 'Scopes')
        $set.Activate = $scopeAlone -and $t.Scope.State -eq 'Inactive'
        $set.Deactivate = $scopeAlone -and $t.Scope.State -ne 'Inactive'
        $set.Credential = $t.Kind -eq 'Server' -and -not $items.Count -and ($t.Server -is [GPOToolsKeaDhcpServer] -or $t.Server -is [GPOToolsIscDhcpServer])
        $writableDomain = $dhcp.Directory -and -not $dhcp.Directory.IsReadOnly -and -not $dhcp.Given.Count
        $set.Authorize = $writableDomain -and $t.Kind -eq 'Root' -and -not $items.Count
        $set.Unauthorize = $writableDomain -and $t.Kind -eq 'Server' -and -not $items.Count -and $windows
        $part = @{ Lease = 'Leases'; Reservation = 'Reservations'; Option = 'Options'; Exclusion = 'Scopes'; Policy = 'Policies'; Definition = 'OptionDefinitions'; Class = 'Classes' }
        # A standard option keeps its definition.
        $standard = @($items | Where-Object { $_.Kind -eq 'Definition' -and $_.Item.IsStandard }).Count
        $set.Delete = if ($items.Count) { $only -and $part.ContainsKey($only) -and -not $standard -and (Test-DhcpWritable -Server $t.Server -Part $part[$only]) }
        else {
            ($t.Kind -eq 'Scope' -and (Test-DhcpWritable -Server $t.Server -Part 'Scopes')) -or
            ($Prefix -eq 'tree' -and $t.Kind -eq 'Reservation' -and (Test-DhcpWritable -Server $t.Server -Part 'Reservations')) -or
            ($Prefix -eq 'tree' -and $t.Kind -eq 'Policy' -and (Test-DhcpWritable -Server $t.Server -Part 'Policies'))
        }
        $set.Properties = if ($items.Count) { $items.Count -eq 1 -and $only -in 'Reservation', 'Option', 'Range', 'Policy', 'Definition', 'Class' } else { $t.Kind -eq 'Scope' -or ($t.Kind -in 'Reservation', 'Policy' -and $Prefix -eq 'tree') }
        foreach ($name in $set.Keys) { $dhcpUi["$Prefix$($name)MenuItem"].IsVisible = [bool]$set[$name] }
        Update-PSGPOMenuSeparator -Menu $dhcpUi["$($Prefix)ContextMenu"]
    }

    # The node shown and the servers read again after a change ($Servers: the list of the servers
    # too); what was done said.
    function Update-DhcpAfterChange {
        param([string]$ServerName, [string]$Text, [hashtable]$Path, [switch]$Servers)
        if (-not $Path) { $Path = Get-DhcpNodePath -Node $dhcp.Node }
        if ($Servers) {
            Read-DhcpServerList
            Update-DhcpTree -Path $Path
        } else {
            foreach ($key in @($dhcp.Cache.Keys)) { if (($key -split '\|')[1] -eq $ServerName) { $dhcp.Cache.Remove($key) } }
            $serverNode = if ($dhcp.Root) { @($dhcp.Root.Children | Where-Object { $_.Tag.Server.Name -eq $ServerName })[0] }
            if ($serverNode) { try { $null = Read-DhcpNodeData -Node $serverNode } catch { $null = $_ } }
            Show-DhcpNode -Node (Select-DhcpPath -Path $Path)
        }
        Show-DhcpStatus -Text $Text
    }

    # A window of the console owned by it, one at a time; what makes it fails is said.
    function Show-DhcpEditor {
        param([scriptblock]$Create)
        if ($dhcp.EditorWindow -and $dhcp.EditorWindow.IsVisible) { $dhcp.EditorWindow.Activate(); return }
        Show-DhcpStatus -Text ''
        try { $window = & $Create }
        catch { Show-DhcpStatus -Text $_.Exception.GetBaseException().Message -Problem; return }
        $dhcp.EditorWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($dhcp.EditorWindow, $closed)) { $dhcp.EditorWindow = $null } })
        $window.Show($dhcpWindow)
    }

    # New Scope on $Server, or the properties of $Scope.
    function Open-DhcpScopeWindow {
        param([GPOToolsDhcpServer]$Server, [GPOToolsDhcpScope]$Scope)
        Show-DhcpEditor -Create {
            New-PSGPODhcpScopeWindow -DhcpServer $Server -Scope $Scope -OnSaved {
                param($Saved)
                if (-not $Saved) { return }
                Update-DhcpAfterChange -ServerName $Saved.Server -Text (Get-PSGPOText 'Saved: {0}.' (Get-PSGPODhcpScopeHeader -Scope $Saved)) -Path @{ Kind = 'Scope'; Server = $Saved.Server; ScopeId = $Saved.ScopeId }
            }
        }
    }

    # New Reservation in $Scope (from $Lease: Add to Reservation), or the properties of $Reservation.
    function Open-DhcpReservationWindow {
        param([GPOToolsDhcpServer]$Server, [GPOToolsDhcpScope]$Scope, [GPOToolsDhcpReservation]$Reservation, [GPOToolsDhcpLease]$Lease)
        $dhcp.EditorServer = $Server.Name
        Show-DhcpEditor -Create {
            New-PSGPODhcpReservationWindow -Scope $Scope -Reservation $Reservation -Lease $Lease -OnSaved {
                param($Saved)
                Update-DhcpAfterChange -ServerName $dhcp.EditorServer -Text (Get-PSGPOText 'Saved: {0}.' "[$($Saved.IPAddress)] $($Saved.Name)".TrimEnd())
            }
        }
    }

    # Configure Options of the level of $Target (the server, a scope, a reservation, a policy), or
    # the properties of $Option.
    function Open-DhcpOptionWindow {
        param([hashtable]$Target, [GPOToolsDhcpOption]$Option, [GPOToolsDhcpPolicy]$Policy)
        $server = $Target.Server
        $scope = $Target.Scope
        $reservation = $Target.Reservation
        if ($Option) {
            $scope = if ($Option.Level -ne 'Server') { $Target.Scope }
            if ($Option.Level -eq 'Reservation' -and -not $reservation) { $reservation = @($server.ReadReservations($scope) | Where-Object IPAddress -EQ $Option.ReservationAddress)[0] }
            if ($Option.Level -ne 'Reservation') { $reservation = $null }
            $Policy = if ($Option.PolicyName -and $Target.Policy -and $Target.Policy.Name -eq $Option.PolicyName) { $Target.Policy }
        } elseif ($Policy) { $scope = if ($Policy.ScopeId) { $Target.Scope }; $reservation = $null }
        elseif ($Target.Kind -eq 'ServerOptions') { $scope = $null; $reservation = $null }
        elseif ($Target.Kind -eq 'ScopeOptions') { $reservation = $null }
        Show-DhcpEditor -Create {
            # The policy of an option shown from the options of its scope or of the server.
            $policyOf = $Policy
            if ($Option -and $Option.PolicyName -and -not $policyOf) { $policyOf = @($server.ReadPolicies($scope) | Where-Object Name -EQ $Option.PolicyName)[0] }
            $current = @($server.ReadOptions($scope, $(if ($reservation) { $reservation.IPAddress } else { '' })))
            New-PSGPODhcpOptionWindow -DhcpServer $server -Scope $scope -Reservation $reservation -Policy $policyOf -Option $Option -Current $current -OnSaved {
                param($Saved)
                Update-DhcpAfterChange -ServerName $Saved.Server -Text (Get-PSGPOText 'Saved: {0}.' ('{0:000} {1}' -f $Saved.OptionId, (Get-PSGPOText $Saved.Name)))
            }
        }
    }

    # New Policy of the server or of $Scope, or the properties of $Policy; the node of the policy
    # shown again when it was.
    function Open-DhcpPolicyWindow {
        param([GPOToolsDhcpServer]$Server, [GPOToolsDhcpScope]$Scope, [GPOToolsDhcpPolicy]$Policy)
        Show-DhcpEditor -Create {
            New-PSGPODhcpPolicyWindow -DhcpServer $Server -Scope $Scope -Policy $Policy -OnSaved {
                param($Saved)
                $path = Get-DhcpNodePath -Node $dhcp.Node
                if ($path -and $path.Kind -eq 'Policy') { $path.Policy = $Saved.Name }
                Update-DhcpAfterChange -ServerName $Saved.Server -Text (Get-PSGPOText 'Saved: {0}.' $Saved.Name) -Path $path
            }
        }
    }

    # New Option Definition of a server, or the properties of $Definition.
    function Open-DhcpDefinitionWindow {
        param([GPOToolsDhcpServer]$Server, [GPOToolsDhcpOptionDefinition]$Definition)
        Show-DhcpEditor -Create {
            New-PSGPODhcpDefinitionWindow -DhcpServer $Server -Definition $Definition -OnSaved {
                param($Saved)
                Update-DhcpAfterChange -ServerName $Saved.Server -Text (Get-PSGPOText 'Saved: {0}.' ('{0:000} {1}' -f $Saved.OptionId, (Get-PSGPOText $Saved.Name)))
            }
        }
    }

    # New Class of a server of Windows, or the properties of $Class.
    function Open-DhcpClassWindow {
        param([GPOToolsDhcpServer]$Server, [GPOToolsDhcpClass]$Class)
        Show-DhcpEditor -Create {
            New-PSGPODhcpClassWindow -DhcpServer $Server -Class $Class -OnSaved {
                param($Saved)
                Update-DhcpAfterChange -ServerName $Saved.Server -Text (Get-PSGPOText 'Saved: {0}.' $Saved.Name)
            }
        }
    }

    # New Exclusion Range of a scope: its first and last address.
    function Open-DhcpExclusionWindow {
        param([GPOToolsDhcpScope]$Scope)
        $prefix = $Scope.ScopeId -replace '\.0$', '.'
        Show-DhcpEditor -Create {
            New-PSGPODhcpFieldWindow -Title (Get-PSGPOText 'Add Exclusion') -Icon 'delete' -Context $Scope -FormName 'DhcpExclusion' -Directory $dhcp.Directory `
                -Message (Get-PSGPOText 'The addresses of {0} the server does not give: from the start address to the end address (the same address for one).' (Get-PSGPODhcpScopeHeader -Scope $Scope)) `
                -Field @(@{ Label = (Get-PSGPOText 'Start IP address:'); Text = $prefix }, @{ Label = (Get-PSGPOText 'End IP address:'); Text = $prefix }) `
                -OnAccept {
                    param($Values, $Context)
                    $end = if ($Values[1] -and $Values[1] -ne ($Context.ScopeId -replace '\.0$', '.')) { $Values[1] } else { $Values[0] }
                    $ranges = @($Context.Exclusions | ForEach-Object { "$($_.StartAddress)-$($_.EndAddress)" }) + "$($Values[0])-$end"
                    $null = Set-PSGPODhcpScope -Scope $Context -Exclusion $ranges -ErrorAction Stop -Confirm:$false
                    Update-DhcpAfterChange -ServerName $Context.Server -Text (Get-PSGPOText 'Excluded: {0} - {1}.' $Values[0] $end)
                }
        }
    }

    # The secret of a server of Kea (the user and the password of its API) or of ISC dhcpd (the name
    # and the secret of its key of OMAPI), for the session.
    function Open-DhcpCredentialWindow {
        param([GPOToolsDhcpServer]$Server)
        $isc = $Server -is [GPOToolsIscDhcpServer]
        $missing = Get-PSGPODhcpMissingCredential -DhcpServer $Server
        $name = if ($missing) { $missing } elseif ($isc -and $Server.OmapiKey) { $Server.OmapiKey.UserName } elseif (-not $isc -and $Server.Credential) { $Server.Credential.UserName } elseif ($isc) { 'omapi_key' } else { '' }
        Show-DhcpEditor -Create {
            New-PSGPODhcpFieldWindow -Title (Get-PSGPOText 'Credentials') -Icon 'key' -Context $Server `
                -Message $(if ($isc) { Get-PSGPOText 'The key of OMAPI of {0} (its name and its secret in Base64, as dhcpd.conf has them), kept for this session only.' $Server.Name } else { Get-PSGPOText 'The user and the password of the API of {0}, kept for this session only.' $Server.Name }) `
                -Field @(@{ Label = $(if ($isc) { Get-PSGPOText 'Key name:' } else { Get-PSGPOText 'User name:' }); Text = $name }, @{ Label = $(if ($isc) { Get-PSGPOText 'Secret:' } else { Get-PSGPOText 'Password:' }); Secret = $true }) `
                -OnAccept {
                    param($Values, $Context)
                    if (-not $Values[0]) { throw (Get-PSGPOText 'Give the name.') }
                    Set-PSGPODhcpServerCredential -DhcpServer $Context -Credential ([pscredential]::new($Values[0], $Values[1]))
                    Update-DhcpAfterChange -ServerName $Context.Name -Text (Get-PSGPOText 'The credentials of {0} are kept for this session.' $Context.Name)
                }
        }
    }

    # Authorize a DHCP Server: its DNS name and its address, in the domain.
    function Open-DhcpAuthorizeWindow {
        Show-DhcpEditor -Create {
            New-PSGPODhcpFieldWindow -Title (Get-PSGPOText 'Authorize a DHCP Server') -Icon 'shield' -Context $dhcp.Directory -FormName 'DhcpServer' -Directory $dhcp.Directory `
                -Message (Get-PSGPOText 'The DHCP servers of Windows give addresses in {0} once authorized in its Active Directory (CN=NetServices of the configuration of the forest).' $dhcp.Directory.DomainName) `
                -Field @(@{ Label = (Get-PSGPOText 'DNS name of the server:'); Watermark = 'dhcp1.contoso.com' }, @{ Label = (Get-PSGPOText 'IP address:'); Watermark = '10.0.0.20' }) `
                -OnAccept {
                    param($Values, $Context)
                    $null = Add-PSGPODhcpAuthorizedServer -Directory $Context -DnsName $Values[0] -IPAddress $Values[1] -ErrorAction Stop -Confirm:$false
                    Update-DhcpAfterChange -Servers -Text (Get-PSGPOText 'Authorized: {0} ({1}).' $Values[0] $Values[1]) -Path @{ Kind = 'Server'; Server = $Values[0].Trim().TrimEnd('.').ToLowerInvariant() }
                }
        }
    }

    # A confirmation, then what it acts on: Delete, Unauthorize.
    function Show-DhcpConfirm {
        param([string]$Message, [hashtable]$Context, [scriptblock]$OnAccept)
        Show-DhcpStatus -Text ''
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'DHCP') -Message $Message -Context $Context -OnAccept $OnAccept
        $dhcp.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($dhcp.ActionWindow, $closed)) { $dhcp.ActionWindow = $null } })
        $action.Show($dhcpWindow)
    }

    # Delete: a scope (with all it holds), the reservations, leases, options, exclusion ranges,
    # policies, option definitions or classes selected, once confirmed.
    function Show-DhcpDelete {
        param([hashtable]$Target)
        $items = @($Target.Items | Where-Object { $_ })
        if (-not $items.Count) {
            if ($Target.Kind -eq 'Scope') {
                Show-DhcpConfirm -Context @{ Scope = $Target.Scope } -Message (Get-PSGPOText 'Do you want to delete the scope {0}? Its reservations, leases and options are deleted with it, and its clients get no address from it anymore.' (Get-PSGPODhcpScopeHeader -Scope $Target.Scope)) -OnAccept {
                    param($Answer, $Context)
                    Remove-PSGPODhcpScope -Scope $Context.Scope -ErrorAction Stop -Confirm:$false
                    Update-DhcpAfterChange -ServerName $Context.Scope.Server -Text (Get-PSGPOText 'Deleted: {0}.' (Get-PSGPODhcpScopeHeader -Scope $Context.Scope)) -Path @{ Kind = 'Server'; Server = $Context.Scope.Server }
                }
            } elseif ($Target.Kind -eq 'Reservation') {
                Show-DhcpDelete -Target @{ Kind = 'Reservations'; Server = $Target.Server; Scope = $Target.Scope; Items = @([AvaloniaDhcpRow]@{ Kind = 'Reservation'; Item = $Target.Reservation }) }
            } elseif ($Target.Kind -eq 'Policy') {
                Show-DhcpDelete -Target @{ Kind = 'Policies'; Server = $Target.Server; Scope = $Target.Scope; Items = @([AvaloniaDhcpRow]@{ Kind = 'Policy'; Item = $Target.Policy }) }
            }
            return
        }
        $kind = $items[0].Kind
        $objects = @($items | ForEach-Object { $_.Item })
        $one = switch ($kind) {
            'Reservation' { "[$($objects[0].IPAddress)] $($objects[0].Name)".TrimEnd() }
            'Lease' { "$($objects[0].IPAddress) $($objects[0].HostName)".TrimEnd() }
            { $_ -in 'Option', 'Definition' } { '{0:000} {1}' -f $objects[0].OptionId, (Get-PSGPOText $objects[0].Name) }
            { $_ -in 'Policy', 'Class' } { $objects[0].Name }
            default { "$($objects[0])" }
        }
        $message = switch ($kind) {
            'Reservation' { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the reservation {0}?' $one } else { Get-PSGPOText 'Do you want to delete the {0} reservations selected?' $objects.Count } }
            'Lease' { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the lease of {0}? Its address is free again.' $one } else { Get-PSGPOText 'Do you want to delete the {0} leases selected? Their addresses are free again.' $objects.Count } }
            'Option' { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the option {0}?' $one } else { Get-PSGPOText 'Do you want to delete the {0} options selected?' $objects.Count } }
            'Policy' { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the policy {0}? Its options are deleted with it.' $one } else { Get-PSGPOText 'Do you want to delete the {0} policies selected? Their options are deleted with them.' $objects.Count } }
            'Definition' { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the definition of the option {0}? Its values are deleted with it.' $one } else { Get-PSGPOText 'Do you want to delete the {0} option definitions selected? Their values are deleted with them.' $objects.Count } }
            'Class' { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the class {0}?' $one } else { Get-PSGPOText 'Do you want to delete the {0} classes selected?' $objects.Count } }
            default { if ($objects.Count -eq 1) { Get-PSGPOText 'Do you want to delete the exclusion range {0}? Its addresses are given again.' $one } else { Get-PSGPOText 'Do you want to delete the {0} exclusion ranges selected? Their addresses are given again.' $objects.Count } }
        }
        Show-DhcpConfirm -Message $message -Context @{ Kind = $kind; Objects = $objects; Scope = $Target.Scope; Server = $Target.Server; One = $one } -OnAccept {
            param($Answer, $Context)
            switch ($Context.Kind) {
                'Reservation' { foreach ($each in $Context.Objects) { Remove-PSGPODhcpReservation -Reservation $each -ErrorAction Stop -Confirm:$false } }
                'Lease' { foreach ($each in $Context.Objects) { Remove-PSGPODhcpLease -Lease $each -ErrorAction Stop -Confirm:$false } }
                'Option' { foreach ($each in $Context.Objects) { Remove-PSGPODhcpOption -Option $each -ErrorAction Stop -Confirm:$false } }
                'Policy' { foreach ($each in $Context.Objects) { Remove-PSGPODhcpPolicy -Policy $each -ErrorAction Stop -Confirm:$false } }
                'Definition' { foreach ($each in $Context.Objects) { Remove-PSGPODhcpOptionDefinition -Definition $each -ErrorAction Stop -Confirm:$false } }
                'Class' { foreach ($each in $Context.Objects) { Remove-PSGPODhcpClass -Class $each -ErrorAction Stop -Confirm:$false } }
                default {
                    $removed = @($Context.Objects | ForEach-Object { "$($_.StartAddress)-$($_.EndAddress)" })
                    $kept = @($Context.Scope.Exclusions | ForEach-Object { "$($_.StartAddress)-$($_.EndAddress)" } | Where-Object { $_ -notin $removed })
                    $null = Set-PSGPODhcpScope -Scope $Context.Scope -Exclusion $kept -ErrorAction Stop -Confirm:$false
                }
            }
            $text = if ($Context.Objects.Count -eq 1) { Get-PSGPOText 'Deleted: {0}.' $Context.One } else { Get-PSGPOText '{0} items deleted.' $Context.Objects.Count }
            # A reservation or a policy deleted from its own node: its folder shown.
            $path = Get-DhcpNodePath -Node $dhcp.Node
            if ($path -and $path.Kind -eq 'Reservation' -and $Context.Kind -eq 'Reservation') { $path.Kind = 'Reservations'; $path.Reservation = $null }
            if ($path -and $path.Kind -eq 'Policy' -and $Context.Kind -eq 'Policy') { $path.Kind = 'Policies'; $path.Policy = $null }
            Update-DhcpAfterChange -ServerName $Context.Server.Name -Text $text -Path $path
        }
    }

    # Unauthorize: the server taken out of the DHCP servers authorized in the domain, once confirmed.
    function Show-DhcpUnauthorize {
        param([GPOToolsDhcpServer]$Server)
        $entries = @(Get-PSGPODhcpAuthorizedServerList -Directory $dhcp.Directory | Where-Object { $_.DnsName -eq $Server.Name })
        if (-not $entries.Count) {
            Show-DhcpStatus -Text (Get-PSGPOText 'The DHCP server {0} is not authorized in {1}.' $Server.Name $dhcp.Directory.DomainName) -Problem
            return
        }
        Show-DhcpConfirm -Context @{ Entries = $entries; Name = $Server.Name } -Message (Get-PSGPOText 'Do you want to take the authorization of {0} ({1}) out of {2}? A DHCP server of Windows not authorized gives no address anymore.' $Server.Name (@($entries.IPAddress) -join ', ') $dhcp.Directory.DomainName) -OnAccept {
            param($Answer, $Context)
            foreach ($each in $Context.Entries) { Remove-PSGPODhcpAuthorizedServer -Directory $dhcp.Directory -AuthorizedServer $each -ErrorAction Stop -Confirm:$false }
            Update-DhcpAfterChange -Servers -Text (Get-PSGPOText 'Unauthorized: {0}.' $Context.Name) -Path @{ Kind = 'Root' }
        }
    }

    # A click on an item of a menu: what it does where the menu was opened.
    function Invoke-DhcpMenu {
        param([string]$Prefix, [string]$Action)
        $t = Get-DhcpMenuTarget -Prefix $Prefix
        $items = @($t.Items | Where-Object { $_ })
        switch ($Action) {
            'NewScope' { Open-DhcpScopeWindow -Server $t.Server }
            'NewExclusion' { Open-DhcpExclusionWindow -Scope $t.Scope }
            'NewReservation' { Open-DhcpReservationWindow -Server $t.Server -Scope $t.Scope }
            'AddReservation' { Open-DhcpReservationWindow -Server $t.Server -Scope $t.Scope -Lease $items[0].Item }
            'NewPolicy' { Open-DhcpPolicyWindow -Server $t.Server -Scope $t.Scope }
            'NewDefinition' { Open-DhcpDefinitionWindow -Server $t.Server }
            'NewClass' { Open-DhcpClassWindow -Server $t.Server }
            'Options' {
                if ($items.Count -eq 1 -and $items[0].Kind -eq 'Option') { Open-DhcpOptionWindow -Target $t -Option $items[0].Item }
                elseif ($t.Policy) { Open-DhcpOptionWindow -Target $t -Policy $t.Policy }
                else { Open-DhcpOptionWindow -Target $t }
            }
            { $_ -in 'EnablePolicy', 'DisablePolicy', 'MoveUp', 'MoveDown' } {
                $policy = $t.Policy
                $change = switch ($Action) {
                    'EnablePolicy' { @{ Enabled = $true } }
                    'DisablePolicy' { @{ Enabled = $false } }
                    'MoveUp' { @{ ProcessingOrder = $policy.ProcessingOrder - 1 } }
                    default { @{ ProcessingOrder = $policy.ProcessingOrder + 1 } }
                }
                try {
                    $saved = Set-PSGPODhcpPolicy -Policy $policy @change -PassThru -ErrorAction Stop -Confirm:$false
                    $text = switch ($Action) {
                        'EnablePolicy' { Get-PSGPOText '{0}: enabled.' $policy.Name }
                        'DisablePolicy' { Get-PSGPOText '{0}: disabled.' $policy.Name }
                        default { Get-PSGPOText '{0}: processing order {1}.' $policy.Name $saved.ProcessingOrder }
                    }
                    Update-DhcpAfterChange -ServerName $t.Server.Name -Text $text
                } catch {
                    Show-DhcpStatus -Text (Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message) -Problem
                }
            }
            { $_ -in 'Activate', 'Deactivate' } {
                $state = if ($Action -eq 'Activate') { 'Active' } else { 'Inactive' }
                try {
                    $null = Set-PSGPODhcpScope -Scope $t.Scope -State $state -ErrorAction Stop -Confirm:$false
                    Update-DhcpAfterChange -ServerName $t.Server.Name -Text (Get-PSGPOText '{0}: {1}.' (Get-PSGPODhcpScopeHeader -Scope $t.Scope) (Get-PSGPOText $state))
                } catch {
                    Show-DhcpStatus -Text (Get-PSGPOText 'Not saved: {0}' $_.Exception.GetBaseException().Message) -Problem
                }
            }
            'Credential' { Open-DhcpCredentialWindow -Server $t.Server }
            'Authorize' { Open-DhcpAuthorizeWindow }
            'Unauthorize' { Show-DhcpUnauthorize -Server $t.Server }
            'Delete' { Show-DhcpDelete -Target $t }
            'Properties' {
                if ($items.Count -eq 1) {
                    switch ($items[0].Kind) {
                        'Reservation' { Open-DhcpReservationWindow -Server $t.Server -Scope $t.Scope -Reservation $items[0].Item }
                        'Option' { Open-DhcpOptionWindow -Target $t -Option $items[0].Item }
                        'Range' { Open-DhcpScopeWindow -Server $t.Server -Scope $t.Scope }
                        'Policy' { Open-DhcpPolicyWindow -Server $t.Server -Scope $t.Scope -Policy $items[0].Item }
                        'Definition' { Open-DhcpDefinitionWindow -Server $t.Server -Definition $items[0].Item }
                        'Class' { Open-DhcpClassWindow -Server $t.Server -Class $items[0].Item }
                    }
                } elseif ($t.Kind -eq 'Scope') { Open-DhcpScopeWindow -Server $t.Server -Scope $t.Scope }
                elseif ($t.Kind -eq 'Reservation') { Open-DhcpReservationWindow -Server $t.Server -Scope $t.Scope -Reservation $t.Reservation }
                elseif ($t.Kind -eq 'Policy') { Open-DhcpPolicyWindow -Server $t.Server -Scope $t.Scope -Policy $t.Policy }
            }
        }
    }

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $dhcpWindow -ToggleText $dhcpUi.themeToggleText -ToggleIcon $dhcpUi.themeToggleIcon
    $dhcpUi.themeToggleButton.Add_Click({ Switch-PSGPOTheme })
    $dhcpUi.refreshButton.Add_Click({ Invoke-DhcpRefresh })
    (Get-PSGPOKeyTarget -Window $dhcpWindow).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F5) { Invoke-DhcpRefresh; $e.Handled = $true }
        })
    $dhcpUi.dhcpTreeView.add_SelectionChanged({ Show-DhcpNode -Node $dhcpUi.dhcpTreeView.SelectedItem })
    $dhcpUi.dhcpGrid.add_DoubleTapped({ Open-DhcpRow -Row $dhcpUi.dhcpGrid.SelectedItem })
    $dhcpActions = 'NewScope', 'NewExclusion', 'NewReservation', 'AddReservation', 'NewPolicy', 'NewDefinition', 'NewClass', 'Options', 'Activate', 'Deactivate', 'EnablePolicy', 'DisablePolicy', 'MoveUp', 'MoveDown', 'Credential', 'Authorize', 'Unauthorize', 'Delete', 'Properties'
    foreach ($prefix in 'tree', 'row') {
        $dhcpUi["$($prefix)ContextMenu"].Tag = $prefix
        $dhcpUi["$($prefix)ContextMenu"].add_Opening({ param($menu, $e) if (-not (Update-DhcpMenu -Prefix $menu.Tag)) { $e.Cancel = $true } })
        foreach ($action in $dhcpActions) {
            $item = $dhcpUi["$prefix$($action)MenuItem"]
            $item.Tag = @{ Prefix = $prefix; Action = $action }
            $item.Add_Click({ param($control) Invoke-DhcpMenu -Prefix $control.Tag.Prefix -Action $control.Tag.Action })
        }
    }

    Read-DhcpServerList
    Update-DhcpHeader
    Update-DhcpTree
    Show-PSGPOWindow -Window $dhcpWindow

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{
            Window = $dhcpWindow; Dhcp = $dhcp; Refresh = ${function:Invoke-DhcpRefresh}; SelectPath = ${function:Select-DhcpPath}; OpenRow = ${function:Open-DhcpRow}
            ShowNode = ${function:Show-DhcpNode}; UpdateMenu = ${function:Update-DhcpMenu}; InvokeMenu = ${function:Invoke-DhcpMenu}
        }
        foreach ($controlName in $dhcpUi.Keys) { $controls[$controlName] = $dhcpUi[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally { $dhcpWindow.Close() }
            })
    }

    Invoke-PSGPOWindowLoop -Window $dhcpWindow -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
