<#
    Private implementation of Show-DnsManagerAvalonia: the console of the DNS of a domain, as the DNS
    Manager of Windows (dnsmgmt.msc), over LDAP. The tree: the domain, its forward and reverse
    lookup zones, the folders of a zone (read when the zone is selected); the list: the zones of a
    group, the folders and records of a zone or of a folder (a double-click on a zone or a folder
    opens it). A right-click gives what can be done where it is clicked: New Zone, the new records,
    Delegate Control, Change Replication Scope and Change Zone Type (New-PSGPODnsZoneStorageWindow),
    Delete, Properties (New-PSGPODnsRecordWindow, New-PSGPODnsZoneWindow). Refresh (F5) reads the
    domain again.

    With a domain controller of Windows, its DNS server is asked for the zones it keeps in files, in
    the background once the window is shown: they join the tree, without their records.

    The functions and handlers live in the scope of this function, its state in the hashtable $dns
    (a handler that assigns a variable changes only its own copy of it). Its variables have names of
    their own ($dnsUi, $dnsWindow): the blocks the windows of the console call back run under their
    functions, whose variables ($ui, $state...) would hide those of the console.

    -OnShown exists for the GUI tests, as for the other windows: the scriptblock receives a
    hashtable of the named controls and of the state, runs inside the loop once the window is
    shown, and the window is then closed.
#>

function Start-PSGPODnsManagerWindow {
    [CmdletBinding()]
    param(
        # The domain (Get-PSGPODirectory, Import-PSGPODirectory); $null when it could not be read.
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Why the domain could not be read.
        [string]$DirectoryError,

        # Parameters of Get-PSGPODirectory (Server, Credential, UseSsl): what Refresh reads again
        # when the domain could not be read.
        [hashtable]$DomainParameters = @{},

        # A zone to open on.
        [string]$Zone,

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Show-DnsManagerAvalonia gives the one of the session.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    # HGPM has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language
    if ($Directory) { Use-PSGPODomainConfiguration -Directory $Directory }

    $xaml = Get-PSGPODnsManagerWindowXaml
    $dnsWindow = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml $xaml)
    Set-PSGPOWindowIcon -Window $dnsWindow
    $dnsUi = Get-PSGPOAvaloniaNamedControl -Root $dnsWindow -Xaml $xaml
    $dnsUi.logoImage.Source = New-PSGPOLogoBitmap
    $dnsRed = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    $dnsGreen = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#107C10'))

    # Directory: the domain; Zones: its forward and reverse zones (ReadError: why not); Layouts: the
    # records of each zone read, placed in its folders (Get-PSGPODnsFolderLayout), by zone name;
    # Root: the root of the tree; Node: the node shown.
    $dns = @{
        Directory = $Directory; DirectoryError = $DirectoryError; DomainParameters = $DomainParameters; Zones = @(); ReadError = $null
        Layouts = @{}; Root = $null; Node = $null; VersionItems = @(Get-PSGPOVersionStatusItem)
        # The zones out of Active Directory, and what reads them in the background.
        FileZones = @(); Worker = $null
    }

    # The zones of the domain, or why not.
    function Read-DnsZoneList {
        $dns.Zones = @()
        $dns.ReadError = $null
        $dns.Layouts = @{}
        if (-not $dns.Directory) { $dns.ReadError = $dns.DirectoryError; return }
        try {
            # In memory, the zones in files are there; those of a domain come later (Read-DnsFileZoneList).
            if ($dns.Directory -isnot [GPOToolsLdapDirectory]) { $dns.FileZones = @($dns.Directory.ReadDnsFileZones()) }
            $dns.Zones = @(@($dns.Directory.GetDnsZones()) + @($dns.FileZones) | Where-Object Kind -In 'Forward', 'Reverse' | Sort-Object Kind, Name)
        } catch {
            $dns.ReadError = $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'DNS' -Message "The DNS zones of $($dns.Directory.DomainName) cannot be read." -ErrorRecord $_
        }
    }

    # The zones the DNS server of a domain controller of Windows keeps in files, asked in the
    # background, then added to the tree; why not, below the tree.
    function Read-DnsFileZoneList {
        $dnsUi.fileZoneTextBlock.IsVisible = $false
        if ($dns.Directory -isnot [GPOToolsLdapDirectory] -or -not (Test-PSGPOWindowsDnsServer -Directory $dns.Directory)) { return }
        if (-not $dns.Worker) { $dns.Worker = New-PSGPOWindowWorker }
        if ($dns.Worker.Operation) { return }
        Start-PSGPOWindowOperation -Worker $dns.Worker -ScriptBlock { param($Directory) $Directory.ReadDnsFileZones() } -ArgumentList $dns.Directory -OwnDirectory -Language $Language -Done {
            param($Result)
            $found = [GPOToolsDnsZone[]]@($Result | Where-Object { $_ -is [GPOToolsDnsZone] })
            $before = @($dns.FileZones | ForEach-Object { "$($_.Name)|$($_.ZoneFile)|$($_.ZoneType)" }) -join "`n"
            $dns.FileZones = $found
            if ((@($found | ForEach-Object { "$($_.Name)|$($_.ZoneFile)|$($_.ZoneType)" }) -join "`n") -eq $before) { return }
            $dns.Zones = @(@($dns.Zones | Where-Object IsDsIntegrated) + @($found | Where-Object Kind -In 'Forward', 'Reverse') | Sort-Object Kind, Name)
            $zoneNode = if ($dns.Node) { Get-DnsZoneNode -Node $dns.Node }
            $group = if ($dns.Node -and $dns.Node.Tag.Kind -eq 'Group') { $dns.Node.Tag.Group }
            $said = @($dnsUi.errorBannerTextBlock.Text, $dnsUi.errorBannerTextBlock.Foreground)
            Update-DnsTree -ZoneName $(if ($zoneNode) { Get-DnsZoneKey -Zone $zoneNode.Tag.Zone }) -Folder $(if ($dns.Node -and $dns.Node.Tag.Kind -eq 'Folder') { $dns.Node.Tag.Folder }) -Group $group
            # What the window said before the tree was built again.
            if ($said[0]) { Show-DnsStatus -Text $said[0]; $dnsUi.errorBannerTextBlock.Foreground = $said[1] }
        } -Failed {
            param($Failure)
            Write-PSGPOLogEntry -Level Warning -Source 'DNS' -Message "The zones $($dns.Directory.Server) keeps in files are not read." -ErrorRecord $Failure
            $dnsUi.fileZoneTextBlock.Text = Get-PSGPOText 'The zones {0} keeps out of Active Directory are not shown: {1}' $dns.Directory.Server $Failure.Exception.GetBaseException().Message
            $dnsUi.fileZoneTextBlock.IsVisible = $true
        }
    }

    # What the list says above it: done (green), or why not (red).
    function Show-DnsStatus {
        param([string]$Text, [switch]$Problem)
        $dnsUi.errorBanner.IsVisible = [bool]$Text
        $dnsUi.errorBannerTextBlock.Text = $Text
        $dnsUi.errorBannerTextBlock.Foreground = if ($Problem) { $dnsRed } else { $dnsGreen }
    }

    # The zone node of a node of the tree (itself, or the zone of a folder).
    function Get-DnsZoneNode {
        param([AvaloniaTreeNode]$Node)
        $current = $Node
        while ($current -and $current.Tag.Kind -ne 'Zone') { $current = $current.Parent }
        $current
    }

    # What tells a zone from the others: its DN (two partitions may have a zone of the same name);
    # its name, for one in a file.
    function Get-DnsZoneKey {
        param([GPOToolsDnsZone]$Zone)
        if ($Zone.DistinguishedName) { $Zone.DistinguishedName } else { "file:$($Zone.Name)" }
    }

    # The records of the zone of a node read once, its folders added below it (again when the tree
    # was built again).
    function Read-DnsZoneRecord {
        param([AvaloniaTreeNode]$ZoneNode)
        $key = Get-DnsZoneKey -Zone $ZoneNode.Tag.Zone
        if ($dns.Layouts.ContainsKey($key)) {
            if (-not $ZoneNode.Children.Count) { Add-PSGPODnsFolderNode -ZoneNode $ZoneNode -Layout $dns.Layouts[$key] }
            return $dns.Layouts[$key]
        }
        $layout = Get-PSGPODnsFolderLayout -Record @($dns.Directory.ReadDnsRecords($ZoneNode.Tag.Zone))
        $layout.ZoneName = $ZoneNode.Tag.Zone.Name
        $dns.Layouts[$key] = $layout
        Add-PSGPODnsFolderNode -ZoneNode $ZoneNode -Layout $layout
        $layout
    }

    # The node selected in the list: its zones, or its folders and records.
    function Show-DnsNode {
        param([AvaloniaTreeNode]$Node)
        $dns.Node = $Node
        Show-DnsStatus -Text ''
        if (-not $Node) {
            $dnsUi.recordGrid.ItemsSource = @()
            $dnsUi.nodeTitleTextBlock.Text = ''
            $dnsUi.nodePathTextBlock.Text = ''
            $dnsUi.rowCountTextBlock.Text = ''
            return
        }
        $layout = $null
        $zoneNode = Get-DnsZoneNode -Node $Node
        $inFile = $zoneNode -and -not $zoneNode.Tag.Zone.IsDsIntegrated
        if ($zoneNode -and -not $inFile) {
            try {
                $layout = Read-DnsZoneRecord -ZoneNode $zoneNode
            } catch {
                Write-PSGPOLogEntry -Level Error -Source 'DNS' -Message "The records of $($zoneNode.Tag.Zone.Name) cannot be read." -ErrorRecord $_
                Show-DnsStatus -Text (Get-PSGPOText 'The records of {0} cannot be read: {1}' $zoneNode.Tag.Zone.Name $_.Exception.GetBaseException().Message) -Problem
            }
        }
        $rows = [AvaloniaDnsRow[]]@(Get-PSGPODnsRow -Tag $Node.Tag -Layout $layout)
        $dnsUi.recordGrid.ItemsSource = $rows
        $dnsUi.nodeTitleTextBlock.Text = $Node.Header
        $dnsUi.nodePathTextBlock.Text = switch ($Node.Tag.Kind) {
            'Zone' { Get-PSGPODnsZoneSummary -Zone $Node.Tag.Zone }
            'Folder' { "$($Node.Tag.Folder).$($Node.Tag.Zone.Name)" }
            'Group' {
                $stored = @($Node.Tag.Zones | Where-Object IsDsIntegrated).Count
                $files = @($Node.Tag.Zones).Count - $stored
                (Get-PSGPOText '{0} zones integrated in Active Directory' $stored) + $(if ($files) { ' - ' + (Get-PSGPOText '{0} zones in files of the DNS server' $files) })
            }
            default { if ($dns.Directory -is [GPOToolsLdapDirectory]) { $dns.Directory.Server } else { $dns.Directory.Source } }
        }
        $dnsUi.rowCountTextBlock.Text = Get-PSGPOText '{0} item(s)' $rows.Count
        $dnsUi.rowEmptyTextBlock.IsVisible = $inFile -or (-not $rows.Count -and $Node.Tag.Kind -in 'Root', 'Group')
        $dnsUi.rowEmptyTextBlock.Text = if ($inFile -and $zoneNode.Tag.Zone.ZoneType -ne 'Primary') { Get-PSGPOText 'This zone is not stored in Active Directory: its records are not shown here.' } elseif ($inFile) { Get-PSGPOText 'This zone is not stored in Active Directory: its records are not shown here. Change Zone Type, in its menu, puts it in Active Directory.' } else { Get-PSGPOText 'No DNS zone integrated in Active Directory here, or the account may not read them.' }
    }

    # The tree built again from the zones read; the node of the same zone and folder, or of the same
    # group, selected again.
    function Update-DnsTree {
        param([string]$ZoneName, [string]$Folder, [string]$Group)
        $dns.Root = if ($dns.Directory -and -not $dns.ReadError) { New-PSGPODnsTree -DomainName $dns.Directory.DomainName -Zone @($dns.Zones) }
        # Typed: a node that went through a pipeline is wrapped (a PSObject), which the tree cannot bind.
        $dnsUi.dnsTreeView.ItemsSource = [AvaloniaTreeNode[]]@(if ($dns.Root) { $dns.Root })
        $dnsUi.treeEmptyTextBlock.IsVisible = -not $dns.Root
        $dnsUi.treeEmptyTextBlock.Text = if ($dns.ReadError) { Get-PSGPOText 'The DNS could not be read: {0}' $dns.ReadError } else { '' }
        $target = $dns.Root
        if ($ZoneName -and $dns.Root) { $found = Select-DnsZone -Name $ZoneName -Folder $Folder; if ($found) { return } }
        if ($Group -and $dns.Root) { foreach ($each in $dns.Root.Children) { if ($each.Tag.Group -eq $Group) { $target = $each } } }
        if ($target) { $dnsUi.dnsTreeView.SelectedItem = $target } else { Show-DnsNode -Node $null }
    }

    # The nodes above a node opened in the tree, from the top: their containers opened (the nodes,
    # PowerShell classes, do not tell the tree they changed).
    function Expand-DnsTreeNode {
        param([AvaloniaTreeNode]$Node)
        $path = [System.Collections.Generic.List[AvaloniaTreeNode]]::new()
        for ($walk = $Node; $walk; $walk = $walk.Parent) { $path.Insert(0, $walk) }
        foreach ($each in $path) {
            $each.IsExpanded = $true
            $container = try { $dnsUi.dnsTreeView.TreeContainerFromItem($each) } catch { $null }
            if ($container) { $container.IsExpanded = $true; $container.UpdateLayout() }
        }
    }

    # A zone (its name, or its key) and one of its folders selected in the tree; $null when the domain
    # has not it. A key that is no longer there (the zone moved) finds the zone of its name.
    function Select-DnsZone {
        param([string]$Name, [string]$Folder)
        if (-not $dns.Root) { return $null }
        $wanted = $Name.TrimEnd('.')
        $exact = $false
        foreach ($group in $dns.Root.Children) { foreach ($node in $group.Children) { if ((Get-DnsZoneKey -Zone $node.Tag.Zone) -eq $wanted) { $exact = $true } } }
        if (-not $exact) { $wanted = if ($wanted -like 'file:*') { $wanted.Substring(5) } elseif ($wanted -like 'DC=*,*') { [GPOToolsDirectory]::GetRdnValue($wanted) } else { $wanted } }
        foreach ($group in $dns.Root.Children) {
            foreach ($node in $group.Children) {
                if ($(if ($exact) { Get-DnsZoneKey -Zone $node.Tag.Zone } else { $node.Tag.Zone.Name }) -ne $wanted) { continue }
                if ($node.Tag.Zone.IsDsIntegrated) { $null = Read-DnsZoneRecord -ZoneNode $node }
                $target = $node
                if ($Folder) {
                    $stack = [System.Collections.Generic.Stack[AvaloniaTreeNode]]::new()
                    $stack.Push($node)
                    while ($stack.Count) {
                        $current = $stack.Pop()
                        if ($current.Tag.Kind -eq 'Folder' -and $current.Tag.Folder -eq $Folder) { $target = $current; break }
                        foreach ($child in $current.Children) { $stack.Push($child) }
                    }
                }
                if ($target.Parent) { Expand-DnsTreeNode -Node $target.Parent }
                $dnsUi.dnsTreeView.SelectedItem = $target
                return $target
            }
        }
        $null
    }

    # A double-click on a row: a zone or a folder opened in the tree.
    function Open-DnsRow {
        param([AvaloniaDnsRow]$Row)
        if (-not $Row -or -not $dns.Node) { return }
        switch ($Row.Kind) {
            'Zone' { $null = Select-DnsZone -Name (Get-DnsZoneKey -Zone $Row.Item) }
            'Folder' {
                $node = @($dns.Node.Children | Where-Object { $_.Tag.Kind -eq 'Folder' -and $_.Tag.Folder -eq $Row.Item })[0]
                if ($node) { Expand-DnsTreeNode -Node $dns.Node; $dnsUi.dnsTreeView.SelectedItem = $node }
            }
        }
    }

    # The subtitle, the banners and the status bar, for the domain shown.
    function Update-DnsHeader {
        $directory = $dns.Directory
        $dnsUi.subtitleTextBlock.Text = if (-not $directory) { Get-PSGPOText 'The domain could not be read: {0}' $dns.DirectoryError }
        elseif ($directory.IsDemonstration) { Get-PSGPOText 'Demonstration: the sample domain {0}' $directory.DomainName }
        elseif ($directory -is [GPOToolsLdapDirectory]) {
            (Get-PSGPOText '{0} - {1} ({2})' $directory.DomainName $directory.Server $directory.ServerType) + $(if ($directory.Account) { ' - ' + (Get-PSGPOText 'Connected as {0}' $directory.Account) })
        } else { Get-PSGPOText '{0} - read from a file' $directory.DomainName }
        $dnsUi.demoBanner.IsVisible = [bool]($directory -and $directory.IsDemonstration)
        $dnsUi.refreshButton.IsEnabled = [bool]($directory -or $dns.DomainParameters.Count -or (Get-PSGPOPlatform).DomainName)
        $dnsUi.statusBarList.ItemsSource = @(Get-PSGPOStatusBarItem -Platform (Get-PSGPOPlatform) -Directory $directory -DirectoryError $dns.DirectoryError) + @($dns.VersionItems)
    }

    # Refresh (F5): the domain read again from its domain controller, then its zones; the zone and
    # the folder shown stay.
    function Invoke-DnsRefresh {
        $zoneNode = if ($dns.Node) { Get-DnsZoneNode -Node $dns.Node }
        $zoneName = if ($zoneNode) { Get-DnsZoneKey -Zone $zoneNode.Tag.Zone }
        $folder = if ($dns.Node -and $dns.Node.Tag.Kind -eq 'Folder') { $dns.Node.Tag.Folder }
        $directory = $dns.Directory
        if (-not $directory -or $directory -is [GPOToolsLdapDirectory]) {
            $read = @{}
            if ($directory) {
                $read.Server = $directory.Server
                if ($directory.Credential) { $read.Credential = $directory.Credential }
                if ($directory.UseSsl) { $read.UseSsl = $true }
                if ($directory.Port) { $read.Port = $directory.Port }
            } else {
                foreach ($name in $dns.DomainParameters.Keys) { $read[$name] = $dns.DomainParameters[$name] }
            }
            try {
                $dns.Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop -WarningAction SilentlyContinue
                $dns.DirectoryError = $null
                Use-PSGPODomainConfiguration -Directory $dns.Directory
            } catch {
                $message = $_.Exception.GetBaseException().Message
                Write-PSGPOLogEntry -Level Error -Source 'DNS' -Message 'The domain cannot be read again.' -ErrorRecord $_
                if (-not $directory) { $dns.DirectoryError = $message; Read-DnsZoneList; Update-DnsHeader; Update-DnsTree; return }
                Show-DnsStatus -Text (Get-PSGPOText 'The domain could not be read again: {0}' $message) -Problem
                return
            }
        }
        Read-DnsZoneList
        Update-DnsHeader
        Update-DnsTree -ZoneName $zoneName -Folder $folder
        Read-DnsFileZoneList
        if (-not $dns.ReadError) {
            Show-DnsStatus -Text (Get-PSGPOText 'The domain is read again from {0}, at {1}.' $(if ($dns.Directory -is [GPOToolsLdapDirectory]) { $dns.Directory.Server } else { $dns.Directory.Source }) (Get-Date).ToString('T'))
        }
    }

    # What a menu acts on: the node of the tree (Prefix tree), or the rows selected in the list and
    # the node listed (Prefix record). Zone: the zone of the node; Folder: where new records go.
    function Get-DnsMenuTarget {
        param([string]$Prefix)
        $node = if ($Prefix -eq 'tree') { $dnsUi.dnsTreeView.SelectedItem } else { $dns.Node }
        $rows = if ($Prefix -eq 'record') { @($dnsUi.recordGrid.SelectedItems | Where-Object { $_ -is [AvaloniaDnsRow] }) } else { @() }
        $zoneNode = if ($node -is [AvaloniaTreeNode]) { Get-DnsZoneNode -Node $node }
        $folder = if ($node -is [AvaloniaTreeNode] -and $node.Tag.Kind -eq 'Folder') { $node.Tag.Folder } else { '' }
        # A folder row: the new records go in it.
        if ($rows.Count -eq 1 -and $rows[0].Kind -eq 'Folder') { $folder = $rows[0].Item }
        @{ Node = $node; Kind = $(if ($node -is [AvaloniaTreeNode]) { $node.Tag.Kind }); Zone = $(if ($zoneNode) { $zoneNode.Tag.Zone }); Folder = $folder; Rows = $rows }
    }

    # The items of a menu for where it is opened: New Zone on the domain and its groups; the new
    # records in a zone or a folder; Delete and Properties of a zone or of the records clicked.
    # $false when it has nothing to show.
    function Update-DnsMenu {
        param([string]$Prefix)
        $target = Get-DnsMenuTarget -Prefix $Prefix
        $writable = $dns.Directory -and -not $dns.Directory.IsReadOnly
        $rows = @($target.Rows)
        $zoneRow = $rows.Count -eq 1 -and $rows[0].Kind -eq 'Zone'
        $records = @($rows | Where-Object Kind -EQ 'Record')
        # The zone clicked: what is stored in a file of the DNS server is only converted here.
        $clicked = if ($zoneRow) { $rows[0].Item } elseif ($Prefix -eq 'tree' -and $target.Kind -eq 'Zone') { $target.Zone }
        $inFile = ($clicked -and -not $clicked.IsDsIntegrated) -or ($target.Zone -and -not $target.Zone.IsDsIntegrated)
        $inZone = [bool]$target.Zone -and -not $zoneRow -and -not $inFile
        $dnsUi["$($Prefix)NewZoneMenuItem"].IsVisible = $writable -and $target.Kind -in 'Root', 'Group' -and ($Prefix -eq 'tree' -or -not $rows.Count -or $zoneRow)
        foreach ($name in 'NewHost', 'NewAlias', 'NewMail', 'NewOther') { $dnsUi["$Prefix$($name)MenuItem"].IsVisible = $writable -and $inZone -and -not $records.Count }
        # A reverse zone: New Pointer, no mail exchanger, as the DNS Manager.
        $reverse = $target.Zone -and $target.Zone.Kind -eq 'Reverse'
        $dnsUi["$($Prefix)NewHostMenuItem"].Header = Get-PSGPOText $(if ($reverse) { 'New Pointer (PTR)...' } else { 'New Host (A or AAAA)...' })
        if ($reverse) { $dnsUi["$($Prefix)NewMailMenuItem"].IsVisible = $false }
        $deletable = if ($Prefix -eq 'tree') { $target.Kind -eq 'Zone' } else { $zoneRow -or ($records.Count -and $records.Count -eq $rows.Count -and @($records | Where-Object { $_.Item.Type -ne 'SOA' }).Count) }
        $dnsUi["$($Prefix)DeleteMenuItem"].IsVisible = $writable -and [bool]$deletable -and -not $inFile
        # Where the zone clicked is stored: its partition; Active Directory or a file. The DNS server
        # of Samba has no zones in files: the menu says why (Open-DnsStorageWindow).
        $dnsUi["$($Prefix)ScopeMenuItem"].IsVisible = $writable -and [bool]$clicked -and -not $inFile
        $dnsUi["$($Prefix)ZoneTypeMenuItem"].IsVisible = $writable -and [bool]$clicked -and $clicked.ZoneType -eq 'Primary'
        # Delegate Control: on a zone, and on the domain for the zones of its partition (CN=MicrosoftDNS).
        $dnsUi["$($Prefix)DelegateMenuItem"].IsVisible = $writable -and -not $inFile -and $(if ($Prefix -eq 'tree') { $target.Kind -in 'Zone', 'Root' } else { $zoneRow -or ($target.Kind -eq 'Root' -and -not $rows.Count) })
        $dnsUi["$($Prefix)PropertiesMenuItem"].IsVisible = if ($inFile) { $false } elseif ($Prefix -eq 'tree') { $target.Kind -eq 'Zone' } else { $zoneRow -or ($records.Count -eq 1 -and $rows.Count -eq 1) }
        Update-PSGPOMenuSeparator -Menu $dnsUi["$($Prefix)ContextMenu"]
    }

    # The zone and the node shown read again after a change; what was done said.
    function Update-DnsAfterChange {
        param([string]$ZoneName, [string]$Folder, [string]$Text, [switch]$Zones, [switch]$Storage, [switch]$Deleted)
        if ($Zones) {
            # Read again from the domain, whatever window changed them (F5 gives the console another object).
            if ($dns.Directory -is [GPOToolsLdapDirectory]) { $dns.Directory.DnsZones = $null }
            Read-DnsZoneList
        } else { foreach ($key in @($dns.Layouts.Keys)) { if ($dns.Layouts[$key].ZoneName -eq $ZoneName) { $dns.Layouts.Remove($key) } } }
        $node = if ($dns.Node -and -not $Zones) { $dns.Node }
        $listed = if ($node -and $node.Tag.Kind -eq 'Folder') { $node.Tag.Folder } elseif ($Folder) { $Folder }
        if ($Zones) { Update-DnsTree -ZoneName $ZoneName -Folder $listed }
        else {
            $zoneNode = if ($node) { Get-DnsZoneNode -Node $node }
            if ($zoneNode -and $zoneNode.Tag.Zone.Name -eq $ZoneName) {
                $null = Read-DnsZoneRecord -ZoneNode $zoneNode
                $found = Select-DnsZone -Name (Get-DnsZoneKey -Zone $zoneNode.Tag.Zone) -Folder $(if ($node.Tag.Kind -eq 'Folder') { $node.Tag.Folder })
                if ($found) { Show-DnsNode -Node $found }
            } elseif ($node) { Show-DnsNode -Node $node }
        }
        if (-not $Storage -and (Test-PSGPOWindowsDnsServer -Directory $dns.Directory)) {
            $delay = if ($Deleted) { Get-PSGPOText 'The DNS servers of Windows go on answering the names of a deleted zone for a few minutes, until they have read the directory again.' } else { Get-PSGPOText 'The DNS servers of Windows answer the change once they read the directory again, within 3 minutes by default.' }
            $Text = "$Text $delay"
        }
        Show-DnsStatus -Text $Text
    }

    # The window of a new record of $Type (none: Other New Records) or of the properties of $Record.
    function Open-DnsRecordWindow {
        param([GPOToolsDnsZone]$Zone, [string]$Folder, [string]$Type, [GPOToolsDnsRecord]$Record)
        if (-not $Zone) { return }
        if ($dns.EditorWindow -and $dns.EditorWindow.IsVisible) { $dns.EditorWindow.Activate(); return }
        Show-DnsStatus -Text ''
        $window = New-PSGPODnsRecordWindow -Directory $dns.Directory -Zone $Zone -Record $Record -Type $Type -Folder $Folder -OnSaved {
            param($Saved, $Problem)
            $text = Get-PSGPOText 'Saved: {0} {1} {2}.' $Saved.HostName $Saved.Type $Saved.Data
            if ($Problem) { $text = "$text $Problem" }
            Update-DnsAfterChange -ZoneName $Saved.Zone -Text $text
        }
        $dns.EditorWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($dns.EditorWindow, $closed)) { $dns.EditorWindow = $null } })
        $window.Show($dnsWindow)
    }

    # The window of New Zone, or of the properties of $Zone.
    function Open-DnsZoneWindow {
        param([GPOToolsDnsZone]$Zone, [switch]$Reverse)
        if (-not $dns.Directory) { return }
        if ($dns.EditorWindow -and $dns.EditorWindow.IsVisible) { $dns.EditorWindow.Activate(); return }
        Show-DnsStatus -Text ''
        try {
            $window = New-PSGPODnsZoneWindow -Directory $dns.Directory -Zone $Zone -Reverse:$Reverse -OnSaved {
                param($Saved)
                Update-DnsAfterChange -ZoneName $Saved.Name -Text (Get-PSGPOText 'Saved: {0}.' $Saved.Name) -Zones
            } -OnStorage {
                param($Changed, $Kind)
                Open-DnsStorageWindow -Zone $Changed -Kind $Kind
            }
        } catch {
            Show-DnsStatus -Text (Get-PSGPOText 'The records of {0} cannot be read: {1}' $Zone.Name $_.Exception.GetBaseException().Message) -Problem
            return
        }
        $dns.EditorWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($dns.EditorWindow, $closed)) { $dns.EditorWindow = $null } })
        $window.Show($dnsWindow)
    }

    # The window that changes where a zone is stored: its partition (Scope), or Active Directory or a
    # file of the DNS server (Type).
    function Open-DnsStorageWindow {
        param([GPOToolsDnsZone]$Zone, [string]$Kind)
        if (-not $Zone) { return }
        if ($dns.EditorWindow -and $dns.EditorWindow.IsVisible) { $dns.EditorWindow.Activate(); return }
        Show-DnsStatus -Text ''
        if ($Kind -eq 'Type') {
            $why = Test-PSGPODnsZoneStorage -Directory $dns.Directory -Zone $Zone -Convert -Partition $(if (-not $Zone.IsDsIntegrated) { 'Domain' }) -ZoneFile $(if ($Zone.IsDsIntegrated) { 'zone.dns' })
            if ($why) { Show-DnsStatus -Text $why -Problem; return }
        }
        $window = New-PSGPODnsZoneStorageWindow -Directory $dns.Directory -Zone $Zone -Kind $Kind -OnSaved {
            param($Saved, $Notes)
            # The list of the zones in files follows a conversion.
            $dns.FileZones = @(@($dns.FileZones | Where-Object Name -NE $Saved.Name) + @($Saved | Where-Object { -not $_.IsDsIntegrated }) | Sort-Object Name)
            $text = Get-PSGPOText 'The zone {0} is changed: {1} - {2}.' $Saved.Name (Get-PSGPODnsZoneTypeText -Zone $Saved) (Get-PSGPODnsPlaceText -Zone $Saved)
            Update-DnsAfterChange -ZoneName (Get-DnsZoneKey -Zone $Saved) -Text (@(@($text) + @($Notes) | Where-Object { $_ }) -join ' ') -Zones -Storage
        }
        $dns.EditorWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($dns.EditorWindow, $closed)) { $dns.EditorWindow = $null } })
        $window.Show($dnsWindow)
    }

    # Delete of records, once confirmed; the pointers (PTR) of the hosts with them when asked.
    function Show-DnsRecordDelete {
        param([GPOToolsDnsZone]$Zone, [GPOToolsDnsRecord[]]$Record)
        $records = @($Record | Where-Object Type -NE 'SOA')
        if (-not $records.Count) { return }
        Show-DnsStatus -Text ''
        $message = if ($records.Count -eq 1) { Get-PSGPOText 'Do you want to delete the record {0} {1} {2} from the server?' $records[0].HostName (Get-PSGPOText $script:PSGPODnsTypeText[$records[0].Type]) $records[0].Data }
        else { Get-PSGPOText 'Do you want to delete the {0} records selected from the server?' $records.Count }
        $hosts = @($records | Where-Object Type -In 'A', 'AAAA').Count
        $option = if ($hosts) { Get-PSGPOText 'Delete the associated pointer (PTR) record' }
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'DNS') -Message $message -Option $option -OptionChecked $true -Context @{ Zone = $Zone; Records = $records } -OnAccept {
            param($Answer, $Context)
            $pointers = $Answer -is [pscustomobject] -and $Answer.Option
            foreach ($each in $Context.Records) {
                $dns.Directory.RemoveDnsRecord($Context.Zone, $each)
                if ($pointers -and $each.Type -in 'A', 'AAAA') { $null = Remove-PSGPODnsPointerRecord -Directory $dns.Directory -Record $each }
            }
            $text = if ($Context.Records.Count -eq 1) { Get-PSGPOText 'Deleted: {0} {1} {2}.' $Context.Records[0].HostName $Context.Records[0].Type $Context.Records[0].Data } else { Get-PSGPOText '{0} records deleted.' $Context.Records.Count }
            Update-DnsAfterChange -ZoneName $Context.Zone.Name -Text $text
        }
        $dns.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($dns.ActionWindow, $closed)) { $dns.ActionWindow = $null } })
        $action.Show($dnsWindow)
    }

    # Delete of a zone with its records, once confirmed; the zone of the domain and _msdcs kept.
    function Show-DnsZoneDelete {
        param([GPOToolsDnsZone]$Zone)
        Show-DnsStatus -Text ''
        if (Test-PSGPODnsCriticalZone -Directory $dns.Directory -Zone $Zone) {
            Show-DnsStatus -Text (Get-PSGPOText 'The zone {0} is what the domain needs to work: it is not deleted here (Remove-PSGPODnsZone -Force).' $Zone.Name) -Problem
            return
        }
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'DNS') -Context $Zone `
            -Message (Get-PSGPOText 'Do you want to delete the zone {0} from Active Directory? Its records are deleted with it, on every DNS server it is replicated to.' (Get-PSGPODnsZoneLabel -Zone $Zone -Among $dns.Zones)) `
            -OnAccept {
                param($Answer, $Context)
                $dns.Directory.RemoveDnsZone($Context)
                Update-DnsAfterChange -ZoneName '' -Text (Get-PSGPOText 'Deleted: {0}.' $Context.Name) -Zones -Deleted
            }
        $dns.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($dns.ActionWindow, $closed)) { $dns.ActionWindow = $null } })
        $action.Show($dnsWindow)
    }

    # Delegate Control of a zone, or of the zones of the partition of the domain (CN=MicrosoftDNS of
    # DomainDnsZones): the window of the delegation, with the tasks of the DNS.
    function Open-DnsDelegation {
        param([string]$DistinguishedName)
        Show-DnsStatus -Text ''
        try {
            $item = Resolve-PSGPODelegationContainer -Directory $dns.Directory -Identity $DistinguishedName
        } catch {
            Show-DnsStatus -Text $_.Exception.GetBaseException().Message -Problem
            return
        }
        $window = New-PSGPODelegationWindow -Directory $dns.Directory -Container $item -Context $item -OnDone {
            param($Context)
            Show-DnsStatus -Text (Get-PSGPOText 'The control of {0} is delegated.' $Context.Name)
        }
        $dns.ActionWindow = $window
        $window.add_Closed({ param($closed) if ([object]::ReferenceEquals($dns.ActionWindow, $closed)) { $dns.ActionWindow = $null } })
        $window.Show($dnsWindow)
    }

    # A click on an item of a menu: what it does where the menu was opened.
    function Invoke-DnsMenu {
        param([string]$Prefix, [string]$Action)
        $target = Get-DnsMenuTarget -Prefix $Prefix
        $rows = @($target.Rows)
        $zoneRow = if ($rows.Count -eq 1 -and $rows[0].Kind -eq 'Zone') { $rows[0].Item }
        switch ($Action) {
            'NewZone' { Open-DnsZoneWindow -Reverse:($target.Kind -eq 'Group' -and $target.Node.Tag.Group -eq 'Reverse') }
            'NewHost' { Open-DnsRecordWindow -Zone $target.Zone -Folder $target.Folder -Type $(if ($target.Zone.Kind -eq 'Reverse') { 'PTR' } else { 'A' }) }
            'NewAlias' { Open-DnsRecordWindow -Zone $target.Zone -Folder $target.Folder -Type 'CNAME' }
            'NewMail' { Open-DnsRecordWindow -Zone $target.Zone -Folder $target.Folder -Type 'MX' }
            'NewOther' { Open-DnsRecordWindow -Zone $target.Zone -Folder $target.Folder }
            'Delegate' {
                $zone = if ($zoneRow) { $zoneRow } elseif ($Prefix -eq 'tree' -and $target.Kind -eq 'Zone') { $target.Zone }
                Open-DnsDelegation -DistinguishedName $(if ($zone) { $zone.DistinguishedName } else { "CN=MicrosoftDNS,DC=DomainDnsZones,$($dns.Directory.Domain.DistinguishedName)" })
            }
            { $_ -in 'Scope', 'ZoneType' } {
                $zone = if ($zoneRow) { $zoneRow } elseif ($Prefix -eq 'tree' -and $target.Kind -eq 'Zone') { $target.Zone }
                Open-DnsStorageWindow -Zone $zone -Kind $(if ($Action -eq 'Scope') { 'Scope' } else { 'Type' })
            }
            'Delete' {
                if ($Prefix -eq 'tree') { if ($target.Kind -eq 'Zone') { Show-DnsZoneDelete -Zone $target.Zone } }
                elseif ($zoneRow) { Show-DnsZoneDelete -Zone $zoneRow }
                else { Show-DnsRecordDelete -Zone $target.Zone -Record @($rows | Where-Object Kind -EQ 'Record' | ForEach-Object { $_.Item }) }
            }
            'Properties' {
                if ($Prefix -eq 'tree') { if ($target.Kind -eq 'Zone') { Open-DnsZoneWindow -Zone $target.Zone } }
                elseif ($zoneRow) { Open-DnsZoneWindow -Zone $zoneRow }
                elseif ($rows.Count -eq 1 -and $rows[0].Kind -eq 'Record') {
                    if ($rows[0].Item.Type -in 'SOA') { Open-DnsZoneWindow -Zone $target.Zone }
                    elseif ($rows[0].Item.Type -in $script:PSGPODnsWritableType) { Open-DnsRecordWindow -Zone $target.Zone -Record $rows[0].Item }
                    else { Show-DnsStatus -Text (Get-PSGPOText 'The records of type {0} are read here, not changed.' $rows[0].Item.Type) -Problem }
                }
            }
        }
    }

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $dnsWindow -ToggleText $dnsUi.themeToggleText -ToggleIcon $dnsUi.themeToggleIcon
    $dnsUi.themeToggleButton.Add_Click({ Switch-PSGPOTheme })
    $dnsUi.refreshButton.Add_Click({ Invoke-DnsRefresh })
    (Get-PSGPOKeyTarget -Window $dnsWindow).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F5) { Invoke-DnsRefresh; $e.Handled = $true }
        })
    $dnsUi.dnsTreeView.add_SelectionChanged({ Show-DnsNode -Node $dnsUi.dnsTreeView.SelectedItem })
    $dnsUi.recordGrid.add_DoubleTapped({ Open-DnsRow -Row $dnsUi.recordGrid.SelectedItem })
    foreach ($prefix in 'tree', 'record') {
        $dnsUi["$($prefix)ContextMenu"].Tag = $prefix
        $dnsUi["$($prefix)ContextMenu"].add_Opening({ param($menu, $e) if (-not (Update-DnsMenu -Prefix $menu.Tag)) { $e.Cancel = $true } })
        foreach ($action in 'NewZone', 'NewHost', 'NewAlias', 'NewMail', 'NewOther', 'Delegate', 'Scope', 'ZoneType', 'Delete', 'Properties') {
            $item = $dnsUi["$prefix$($action)MenuItem"]
            $item.Tag = @{ Prefix = $prefix; Action = $action }
            $item.Add_Click({ param($control) Invoke-DnsMenu -Prefix $control.Tag.Prefix -Action $control.Tag.Action })
        }
    }

    Read-DnsZoneList
    Update-DnsHeader
    Update-DnsTree -ZoneName $Zone
    $dnsWindow.add_Closed({ Remove-PSGPOWindowWorker -Worker $dns.Worker })
    Show-PSGPOWindow -Window $dnsWindow
    Read-DnsFileZoneList

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{
            Window = $dnsWindow; Dns = $dns; Refresh = ${function:Invoke-DnsRefresh}; SelectZone = ${function:Select-DnsZone}; OpenRow = ${function:Open-DnsRow}; ShowNode = ${function:Show-DnsNode}
            UpdateMenu = ${function:Update-DnsMenu}
        }
        foreach ($controlName in $dnsUi.Keys) { $controls[$controlName] = $dnsUi[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally { $dnsWindow.Close() }
            })
    }

    Invoke-PSGPOWindowLoop -Window $dnsWindow -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
