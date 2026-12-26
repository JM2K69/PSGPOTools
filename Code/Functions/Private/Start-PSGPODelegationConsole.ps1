<#
    Private implementation of Show-DelegationAvalonia: the console of the delegation of control of a
    domain, its role-based access. The Roles view: the roles of the domain (Delegation.Roles of its
    configuration), the details of the selected one (its tasks, its own permissions, who holds it and
    where); the menu of a right-click on the list: New role, Edit role, Delete role (for an
    administrator of the domain), Delegate this role (on a container chosen, in the window
    Delegation of Control). The Who holds what view: each role and task the containers give, to whom,
    where, and whether all its entries are there (a role changed since it was granted, or an entry
    removed by hand, is partial: the drift); Add the predefined roles writes those of HGPM the
    domain has not yet (New-PSGPODelegationRole -Predefined); the menu of a right-click on a row: Grant the missing
    entries again, Take back (once confirmed), Delegate Control; what the account does not manage is
    greyed, without its actions. Refresh (F5) reads the domain again.

    The functions and handlers live in the scope of this function, its state in the hashtable $rbac
    (a handler that assigns a variable changes only its own copy of it). Its variables have names of
    their own ($rbacUi, $rbacWindow): the blocks the windows of a role, of the delegation and of a
    question call back run under their functions, whose variables ($ui, $state...) would hide those
    of the console.

    -OnShown exists for the GUI tests, as for the other windows: the scriptblock receives a
    hashtable of the named controls and of the state, runs inside the loop once the window is
    shown, and the window is then closed.
#>

function Start-PSGPODelegationConsole {
    [CmdletBinding()]
    param(
        # The domain (Get-PSGPODirectory, Import-PSGPODirectory); $null when it could not be read.
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Why the domain could not be read.
        [string]$DirectoryError,

        # Parameters of Get-PSGPODirectory (Server, Credential, UseSsl): what Refresh reads again
        # when the domain could not be read.
        [hashtable]$DomainParameters = @{},

        [ValidateSet('Roles', 'Assignments')]
        [string]$StartView = 'Roles',

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Show-DelegationAvalonia gives the one of the session.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    # HGPM has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language
    if ($Directory) { Use-PSGPODomainConfiguration -Directory $Directory }

    $xaml = Get-PSGPODelegationConsoleXaml
    $rbacWindow = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml $xaml)
    Set-PSGPOWindowIcon -Window $rbacWindow
    $rbacUi = Get-PSGPOAvaloniaNamedControl -Root $rbacWindow -Xaml $xaml
    $rbacUi.logoImage.Source = New-PSGPOLogoBitmap
    $rbacRed = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    $rbacGreen = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#107C10'))

    # Directory: the domain; Roles, Entries: its roles and what its containers delegate (ReadError:
    # why not); Oaduc: what OADUC left in the domain, its roles among them; RoleWindow, DelegationWindow, ActionWindow: the windows of a role, of the delegation
    # and of a question or of a container to choose, open.
    $rbac = @{
        Directory = $Directory; DirectoryError = $DirectoryError; DomainParameters = $DomainParameters; Roles = @(); Entries = @(); ReadError = $null; Oaduc = $null
        RoleWindow = $null; DelegationWindow = $null; ActionWindow = $null; View = $StartView; VersionItems = @(Get-PSGPOVersionStatusItem)
    }

    # The roles of the domain and what its containers delegate, or why not.
    function Read-RbacReport {
        $rbac.Roles = @()
        $rbac.Entries = @()
        $rbac.ReadError = $null
        $rbac.Oaduc = $null
        if (-not $rbac.Directory) { $rbac.ReadError = $rbac.DirectoryError; return }
        try {
            $rbac.Oaduc = Get-PSGPOOaducConfiguration
            $rbac.Roles = @(Get-PSGPODelegationRoleList)
            $rbac.Entries = @(Read-PSGPODelegationReport -Directory $rbac.Directory)
        } catch {
            $rbac.ReadError = $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Delegation' -Message "The delegation of $($rbac.Directory.DomainName) cannot be read." -ErrorRecord $_
        }
    }

    function Show-RbacView {
        param([string]$View)
        $rbac.View = $View
        $rbacUi.rolesView.IsVisible = $View -eq 'Roles'
        $rbacUi.assignmentsView.IsVisible = $View -eq 'Assignments'
        foreach ($pair in @(@($rbacUi.rolesButton, 'Roles'), @($rbacUi.assignmentsButton, 'Assignments'))) {
            if ($pair[1] -ne $View) { [void]$pair[0].Classes.Remove('active') }
            elseif (-not $pair[0].Classes.Contains('active')) { $pair[0].Classes.Add('active') }
        }
    }

    # What a change says under the header: done (green), or why not (red).
    function Show-RbacStatus {
        param([string]$Text, [switch]$Problem)
        $rbacUi.statusTextBlock.Text = $Text
        $rbacUi.statusTextBlock.IsVisible = [bool]$Text
        $rbacUi.statusTextBlock.Foreground = if ($Problem) { $rbacRed } else { $rbacGreen }
    }

    # The account may define the roles: an administrator of the domain (its configuration).
    function Test-RbacDefineRole { [bool]($rbac.Directory -and $rbac.Directory.IsDomainAdministrator -and -not $rbac.Directory.IsReadOnly) }

    # The holders of a role: a row for each container and account it is granted to.
    function Get-RbacHolderRow {
        param([string]$Name)
        foreach ($entry in @($rbac.Entries | Where-Object { $_.Kind -eq 'Role' -and $_.Name -eq $Name })) { ConvertTo-PSGPOAccessRow -Directory $rbac.Directory -Entry $entry }
    }

    # The selected role in the details: its tasks, its own permissions, who holds it.
    function Show-RbacRole {
        param([GPOToolsDelegationRole]$Role)
        $rbacUi.roleEmptyTextBlock.IsVisible = -not $Role
        $rbacUi.roleDetailsPanel.IsVisible = [bool]$Role
        if (-not $Role) {
            $rbacUi.roleTitleTextBlock.Text = ''
            $rbacUi.roleDescriptionTextBlock.Text = ''
            return
        }
        $rbacUi.roleTitleTextBlock.Text = $Role.Name
        $rbacUi.roleDescriptionTextBlock.Text = $Role.Description
        $rbacUi.roleTasksList.ItemsSource = [string[]]@(foreach ($task in $Role.Tasks) { Get-PSGPOText $script:PSGPODelegationTask[$task].Text })
        $names = $rbac.Directory.GetSchemaGuids()
        $rbacUi.rolePermissionsList.ItemsSource = [AvaloniaSecurityRow[]]@(foreach ($permission in @($Role.Permissions)) { ConvertTo-PSGPORolePermissionRow -Directory $rbac.Directory -Permission $permission -Names $names })
        $holders = [AvaloniaAccessRow[]]@(Get-RbacHolderRow -Name $Role.Name)
        $rbacUi.roleHoldersHeaderTextBlock.Text = Get-PSGPOText 'Held by ({0})' $holders.Count
        $rbacUi.roleHoldersList.ItemsSource = $holders
    }

    # The list of the roles, with how often each one is granted.
    function Update-RbacRoleList {
        param([string]$Select)
        $rows = [AvaloniaRoleRow[]]@(foreach ($role in $rbac.Roles) {
                $held = @($rbac.Entries | Where-Object { $_.Kind -eq 'Role' -and $_.Name -eq $role.Name })
                $partial = @($held | Where-Object State -EQ 'Partial').Count
                $use = if (-not $held.Count) { Get-PSGPOText 'not granted' } elseif ($held.Count -eq 1) { Get-PSGPOText 'granted once' } else { Get-PSGPOText 'granted {0} times' $held.Count }
                if ($partial) { $use += ', ' + (Get-PSGPOText '{0} partial' $partial) }
                if ($role.Source -eq 'OADUC') { $use += ' - ' + (Get-PSGPOText 'from OADUC') }
                [AvaloniaRoleRow]@{ Name = $role.Name; Description = $role.Description; Summary = "$(Get-PSGPORoleSummary -Role $role) - $use"; Role = $role }
            })
        $rbacUi.rolesList.ItemsSource = $rows
        $ready = $rbac.Directory -and -not $rbac.ReadError
        $rbacUi.rolesHeaderTextBlock.Text = if ($ready) { Get-PSGPOText '{0} roles, in the configuration of the domain: the same for every console' $rows.Count } else { '' }
        # The roles of OADUC: where they are, or why they are not there.
        $left = @($rbac.Roles | Where-Object Source -EQ 'OADUC').Count
        if ($ready -and $left) { $rbacUi.rolesHeaderTextBlock.Text += ' - ' + (Get-PSGPOText '{0} from OADUC, copied in the configuration of HGPM with the first change of a role' $left) }
        if ($ready -and $rbac.Oaduc.Problem) { $rbacUi.rolesHeaderTextBlock.Text += ' - ' + (Get-PSGPOText 'the roles of OADUC are left out, its configuration cannot be used: {0}' $rbac.Oaduc.Problem) }
        $rbacUi.rolesEmptyTextBlock.IsVisible = $ready -and -not $rows.Count
        $rbacUi.rolesEmptyTextBlock.Text = if (Test-RbacDefineRole) { Get-PSGPOText 'No role is defined for the domain. Right-click here to add the predefined roles, or to create one: tasks of the Delegation of Control Wizard and permissions of its own, under a name.' }
        else { Get-PSGPOText 'No role is defined for the domain: its administrators define them.' }
        $selected = if ($Select) { $rows | Where-Object Name -EQ $Select | Select-Object -First 1 }
        $rbacUi.rolesList.SelectedItem = $selected
        Show-RbacRole -Role $(if ($selected) { $selected.Role })
    }

    # Who holds what, filtered by the text typed (an account, a container, a role or a task).
    function Update-RbacAssignmentList {
        $filter = "$($rbacUi.assignmentFilterTextBox.Text)".Trim()
        $all = @(foreach ($entry in $rbac.Entries) { ConvertTo-PSGPOAccessRow -Directory $rbac.Directory -Entry $entry })
        $rows = [AvaloniaAccessRow[]]@($all | Where-Object { -not $filter -or $_.Container -like "*$filter*" -or $_.Account -like "*$filter*" -or $_.Granted -like "*$filter*" })
        $rbacUi.assignmentGrid.ItemsSource = $rows
        $ready = $rbac.Directory -and -not $rbac.ReadError
        $containers = @($rbac.Entries | ForEach-Object { $_.DistinguishedName } | Select-Object -Unique).Count
        $partial = @($rbac.Entries | Where-Object State -EQ 'Partial').Count
        $rbacUi.assignmentsHeaderTextBlock.Text = if (-not $ready) { '' } else {
            (Get-PSGPOText '{0} roles and tasks given on {1} containers' $all.Count $containers) + $(if ($partial) { ' - ' + (Get-PSGPOText '{0} partial: entries are missing' $partial) })
        }
        $rbacUi.assignmentsEmptyTextBlock.IsVisible = $ready -and -not $rows.Count
        $rbacUi.assignmentsEmptyTextBlock.Text = if ($all.Count) { Get-PSGPOText 'Nothing matches the filter.' } else { Get-PSGPOText 'No container of the domain delegates a task or a role. Right-click here to delegate the control of one.' }
    }

    # The menu of a right-click on the list of the roles: New role, Add the predefined roles (those
    # the domain has not yet), Edit role, Delete role for an administrator of the domain; Delegate
    # this role on the role clicked. $false: nothing to show.
    function Update-RbacRoleMenu {
        if (-not $rbac.Directory -or $rbac.ReadError) { return $false }
        $role = if ($rbacUi.rolesList.SelectedItem) { $rbacUi.rolesList.SelectedItem.Role }
        $define = Test-RbacDefineRole
        $rbacUi.roleNewMenuItem.IsVisible = $define
        $rbacUi.rolePredefinedMenuItem.IsVisible = $define -and [bool]@(try { Get-PSGPOMissingDelegationRolePreset -Directory $rbac.Directory } catch { Write-PSGPOLogEntry -Level Warning -Source 'Delegation' -Message 'The predefined roles cannot be read.' -ErrorRecord $_ }).Count
        $rbacUi.roleEditMenuItem.IsVisible = $define -and [bool]$role
        $rbacUi.roleDeleteMenuItem.IsVisible = $define -and [bool]$role
        $rbacUi.roleDelegateMenuItem.IsVisible = [bool]$role -and -not $rbac.Directory.IsReadOnly
        Update-PSGPOMenuSeparator -Menu $rbacUi.roleContextMenu
    }

    # The menu of a right-click on who holds what: on the row clicked, Grant the missing entries again
    # (partial) and Take back, for a container whose permissions the account may change; Delegate
    # Control anywhere.
    function Update-RbacAssignmentMenu {
        if (-not $rbac.Directory -or $rbac.ReadError -or $rbac.Directory.IsReadOnly) { return $false }
        $row = $rbacUi.assignmentGrid.SelectedItem
        $entry = if ($row) { $row.Entry }
        $rbacUi.assignmentRepairMenuItem.IsVisible = [bool]($entry -and $entry.CanDelegate -and $entry.State -eq 'Partial')
        $rbacUi.assignmentRevokeMenuItem.IsVisible = [bool]($entry -and $entry.CanDelegate)
        $rbacUi.assignmentDelegateMenuItem.IsVisible = $true
        Update-PSGPOMenuSeparator -Menu $rbacUi.assignmentContextMenu
    }

    # The report read again, the views shown again (the role selected stays).
    function Update-RbacAll {
        param([string]$Text)
        $selected = if ($rbacUi.rolesList.SelectedItem) { $rbacUi.rolesList.SelectedItem.Name }
        $before = $rbac.Oaduc
        Read-RbacReport
        # The change that copied the roles of OADUC (Add-PSGPOOaducTakeOver).
        if ($Text -and $before -and ($before.Roles.Count -or $before.Servers.Count) -and $rbac.Oaduc -and -not $rbac.Oaduc.Read) {
            $Text += ' ' + (Get-PSGPOText 'The roles and the DHCP servers of OADUC are now in the configuration of HGPM.')
        }
        Update-RbacHeader
        Update-RbacRoleList -Select $selected
        Update-RbacAssignmentList
        if ($Text) { Show-RbacStatus -Text $Text }
    }

    # New role ($null) or Edit role, in the window of a role owned by the console; one at a time.
    function Open-RbacRoleEditor {
        param([GPOToolsDelegationRole]$Role)
        if ($rbac.RoleWindow -and $rbac.RoleWindow.IsVisible) { $rbac.RoleWindow.Activate(); return }
        Show-RbacStatus -Text ''
        $editor = New-PSGPODelegationRoleWindow -Directory $rbac.Directory -Role $Role -Context $Role -OnSaved {
            param($Context)
            Update-RbacAll -Text (Get-PSGPOText 'The roles of the domain are saved.')
        }
        $rbac.RoleWindow = $editor
        $editor.Show($rbacWindow)
    }

    # Add the predefined roles: those of HGPM the domain has not yet, in the language of the
    # interface, written to its configuration; why not under the header.
    function Add-RbacPredefinedRole {
        Show-RbacStatus -Text ''
        try {
            Use-PSGPODomainConfiguration -Directory $rbac.Directory -Force -WarningAction SilentlyContinue
            $added = @(Get-PSGPOMissingDelegationRolePreset -Directory $rbac.Directory)
            if ($added.Count) { Save-PSGPODelegationRoleList -Directory $rbac.Directory -Role (@(Get-PSGPODelegationRoleList) + $added) }
        } catch {
            Write-PSGPOLogEntry -Level Error -Source 'Delegation' -Message 'The predefined roles are not added.' -ErrorRecord $_
            Show-RbacStatus -Text (Get-PSGPOText 'The predefined roles are not added: {0}' $_.Exception.GetBaseException().Message) -Problem
            return
        }
        Update-RbacAll -Text $(if ($added.Count -eq 1) { Get-PSGPOText '1 predefined role added: {0}.' $added[0].Name } else { Get-PSGPOText '{0} predefined roles added: {1}.' $added.Count (@($added.Name) -join ', ') })
    }

    # Delete role, once confirmed: out of the configuration of the domain; the containers keep its entries.
    function Show-RbacRoleDelete {
        param([GPOToolsDelegationRole]$Role)
        Show-RbacStatus -Text ''
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Delete role') -Context $Role `
            -Message (Get-PSGPOText "Delete the role '{0}' of the domain? The containers it was given on keep their entries." $Role.Name) -OnAccept {
                param($Answer, $Context)
                Use-PSGPODomainConfiguration -Directory $rbac.Directory -Force -WarningAction SilentlyContinue
                Save-PSGPODelegationRoleList -Directory $rbac.Directory -Role @(Get-PSGPODelegationRoleList | Where-Object { $_.Name -ne $Context.Name })
                Update-RbacAll -Text (Get-PSGPOText '{0} deleted.' $Context.Name)
            }
        $rbac.ActionWindow = $action
        $action.Show($rbacWindow)
    }

    # The window Delegation of Control of a container, or of a zone of the DNS, owned by the console;
    # its roles checked.
    function Open-RbacDelegation {
        param([object]$Container, [string[]]$Role = @())
        Show-RbacStatus -Text ''
        $window = New-PSGPODelegationWindow -Directory $rbac.Directory -Container $Container -CheckedRole $Role -Context $Container -OnDone {
            param($Context)
            Update-RbacAll -Text (Get-PSGPOText 'The control of {0} is delegated.' $Context.Name)
        }
        $rbac.DelegationWindow = $window
        $window.Show($rbacWindow)
    }

    # Delegate Control or Delegate this role: the container chosen in the tree of the domain first.
    function Select-RbacContainer {
        param([string[]]$Role = @())
        Show-RbacStatus -Text ''
        $action = New-PSGPOObjectActionWindow -Kind Move -Icon 'shield' -Directory $rbac.Directory -Title (Get-PSGPOText 'Delegate Control') -Context @{ Role = $Role } `
            -Message (Get-PSGPOText 'The organizational unit or the container to delegate the control of:') -OnAccept {
                param($Answer, $Context)
                $container = Resolve-PSGPODelegationContainer -Directory $rbac.Directory -Identity $Answer
                Open-RbacDelegation -Container $container -Role $Context.Role
            }
        $rbac.ActionWindow = $action
        $action.Show($rbacWindow)
    }

    # The entries of a row of who holds what: those of its role or of its task, for its account.
    function Get-RbacEntryAce {
        param([object]$Entry)
        Get-PSGPODelegationEntryAce -Directory $rbac.Directory -Entry $Entry
    }

    # Grant the missing entries again: those of the role or task the container has not (the others are left).
    function Invoke-RbacRepair {
        param([object]$Entry)
        Show-RbacStatus -Text ''
        try {
            $null = $rbac.Directory.AddPermission($Entry.Container, @(Get-RbacEntryAce -Entry $Entry))
        } catch {
            Write-PSGPOLogEntry -Level Error -Source 'Delegation' -Message "$($Entry.Text) is not granted again on $($Entry.DistinguishedName)." -ErrorRecord $_
            Show-RbacStatus -Text (Get-PSGPOText '{0} is not granted again: {1}' $Entry.Text $_.Exception.GetBaseException().Message) -Problem
            return
        }
        Update-RbacAll -Text (Get-PSGPOText '{0} is granted again to {1} on {2}.' $Entry.Text $Entry.Principal $Entry.Container.Name)
    }

    # Take back, once confirmed: the entries of the role or task for the account, out of the container.
    function Show-RbacRevoke {
        param([object]$Entry)
        Show-RbacStatus -Text ''
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Take back') -Context $Entry `
            -Message (Get-PSGPOText 'Take back {0} from {1} on {2}? Its entries are removed from the container.' $Entry.Text $Entry.Principal (Get-PSGPOContainerPath -DistinguishedName $Entry.DistinguishedName -DomainName $rbac.Directory.DomainName)) -OnAccept {
                param($Answer, $Context)
                $null = $rbac.Directory.RemovePermission($Context.Container, @(Get-RbacEntryAce -Entry $Context))
                Update-RbacAll -Text (Get-PSGPOText '{0} is taken back from {1}.' $Context.Text $Context.Principal)
            }
        $rbac.ActionWindow = $action
        $action.Show($rbacWindow)
    }

    # The subtitle, the banners and the status bar, for the domain shown.
    function Update-RbacHeader {
        $directory = $rbac.Directory
        $rbacUi.subtitleTextBlock.Text = if (-not $directory) { Get-PSGPOText 'The domain could not be read: {0}' $rbac.DirectoryError }
        elseif ($directory.IsDemonstration) { Get-PSGPOText 'Demonstration: the sample domain {0}' $directory.DomainName }
        elseif ($directory -is [GPOToolsLdapDirectory]) {
            (Get-PSGPOText '{0} - {1} ({2})' $directory.DomainName $directory.Server $directory.ServerType) + $(if ($directory.Account) { ' - ' + (Get-PSGPOText 'Connected as {0}' $directory.Account) }) +
            $(if ($null -ne $directory.ManagerSids) { ' - ' + (Get-PSGPOText 'what it does not manage is greyed') })
        } else { Get-PSGPOText '{0} - read from a file' $directory.DomainName }
        $rbacUi.demoBanner.IsVisible = [bool]($directory -and $directory.IsDemonstration)
        $rbacUi.errorBanner.IsVisible = [bool]$rbac.ReadError
        $rbacUi.errorBannerTextBlock.Text = if ($directory) { Get-PSGPOText 'The delegation could not be read: {0}' $rbac.ReadError } else { Get-PSGPOText 'The domain could not be read: {0}' $rbac.ReadError }
        $rbacUi.refreshButton.IsEnabled = [bool]($directory -or $rbac.DomainParameters.Count -or (Get-PSGPOPlatform).DomainName)
        $rbacUi.assignmentFilterTextBox.IsEnabled = [bool]($directory -and -not $rbac.ReadError)
        $rbacUi.statusBarList.ItemsSource = @(Get-PSGPOStatusBarItem -Platform (Get-PSGPOPlatform) -Directory $directory -DirectoryError $rbac.DirectoryError) + @($rbac.VersionItems)
    }

    # Refresh (F5): the domain read again from its domain controller (its configuration with it), then
    # its roles and what its containers delegate.
    function Invoke-RbacRefresh {
        $directory = $rbac.Directory
        if (-not $directory -or $directory -is [GPOToolsLdapDirectory]) {
            $read = @{}
            if ($directory) {
                $read.Server = $directory.Server
                if ($directory.Credential) { $read.Credential = $directory.Credential }
                if ($directory.UseSsl) { $read.UseSsl = $true }
                if ($directory.Port) { $read.Port = $directory.Port }
            } else {
                foreach ($name in $rbac.DomainParameters.Keys) { $read[$name] = $rbac.DomainParameters[$name] }
            }
            try {
                $rbac.Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop -WarningAction SilentlyContinue
                $rbac.DirectoryError = $null
                Use-PSGPODomainConfiguration -Directory $rbac.Directory
            } catch {
                $message = $_.Exception.GetBaseException().Message
                Write-PSGPOLogEntry -Level Error -Source 'Delegation' -Message 'The domain cannot be read again.' -ErrorRecord $_
                if (-not $directory) { $rbac.DirectoryError = $message; Update-RbacAll; return }
                Show-RbacStatus -Text (Get-PSGPOText 'The domain could not be read again: {0}' $message) -Problem
                return
            }
        }
        Update-RbacAll
        if (-not $rbac.ReadError) {
            Show-RbacStatus -Text (Get-PSGPOText 'The domain is read again from {0}, at {1}.' $(if ($rbac.Directory -is [GPOToolsLdapDirectory]) { $rbac.Directory.Server } else { $rbac.Directory.Source }) (Get-Date).ToString('T'))
        }
    }

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $rbacWindow -ToggleText $rbacUi.themeToggleText -ToggleIcon $rbacUi.themeToggleIcon
    $rbacUi.themeToggleButton.Add_Click({ Switch-PSGPOTheme })

    $rbacUi.rolesButton.Add_Click({ Show-RbacView 'Roles' })
    $rbacUi.assignmentsButton.Add_Click({ Show-RbacView 'Assignments' })
    $rbacUi.refreshButton.Add_Click({ Invoke-RbacRefresh })
    (Get-PSGPOKeyTarget -Window $rbacWindow).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F5) { Invoke-RbacRefresh; $e.Handled = $true }
        })
    $rbacUi.rolesList.add_SelectionChanged({
            $row = $rbacUi.rolesList.SelectedItem
            Show-RbacRole -Role $(if ($row) { $row.Role })
        })
    $rbacUi.rolesList.add_DoubleTapped({ if ($rbacUi.rolesList.SelectedItem -and (Test-RbacDefineRole)) { Open-RbacRoleEditor -Role $rbacUi.rolesList.SelectedItem.Role } })
    $rbacUi.roleContextMenu.add_Opening({ param($menu, $e) if (-not (Update-RbacRoleMenu)) { $e.Cancel = $true } })
    $rbacUi.roleNewMenuItem.Add_Click({ Open-RbacRoleEditor -Role $null })
    $rbacUi.rolePredefinedMenuItem.Add_Click({ Add-RbacPredefinedRole })
    $rbacUi.roleEditMenuItem.Add_Click({ if ($rbacUi.rolesList.SelectedItem) { Open-RbacRoleEditor -Role $rbacUi.rolesList.SelectedItem.Role } })
    $rbacUi.roleDeleteMenuItem.Add_Click({ if ($rbacUi.rolesList.SelectedItem) { Show-RbacRoleDelete -Role $rbacUi.rolesList.SelectedItem.Role } })
    $rbacUi.roleDelegateMenuItem.Add_Click({ if ($rbacUi.rolesList.SelectedItem) { Select-RbacContainer -Role @($rbacUi.rolesList.SelectedItem.Name) } })
    $rbacUi.assignmentContextMenu.add_Opening({ param($menu, $e) if (-not (Update-RbacAssignmentMenu)) { $e.Cancel = $true } })
    $rbacUi.assignmentRepairMenuItem.Add_Click({ if ($rbacUi.assignmentGrid.SelectedItem) { Invoke-RbacRepair -Entry $rbacUi.assignmentGrid.SelectedItem.Entry } })
    $rbacUi.assignmentRevokeMenuItem.Add_Click({ if ($rbacUi.assignmentGrid.SelectedItem) { Show-RbacRevoke -Entry $rbacUi.assignmentGrid.SelectedItem.Entry } })
    $rbacUi.assignmentDelegateMenuItem.Add_Click({
            $row = $rbacUi.assignmentGrid.SelectedItem
            if ($row -and $row.Entry.CanDelegate) { Open-RbacDelegation -Container $row.Entry.Container } else { Select-RbacContainer }
        })
    $rbacUi.assignmentFilterTextBox.add_PropertyChanged({
            param($source, $e)
            if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { Update-RbacAssignmentList }
        })

    Update-RbacAll
    Show-RbacView $StartView
    Show-PSGPOWindow -Window $rbacWindow

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{
            Window = $rbacWindow; Rbac = $rbac; Refresh = ${function:Invoke-RbacRefresh}; UpdateRoleMenu = ${function:Update-RbacRoleMenu}; UpdateAssignmentMenu = ${function:Update-RbacAssignmentMenu}
            OpenRoleEditor = ${function:Open-RbacRoleEditor}; ShowRoleDelete = ${function:Show-RbacRoleDelete}; AddPredefinedRoles = ${function:Add-RbacPredefinedRole}; OpenDelegation = ${function:Open-RbacDelegation}
            SelectContainer = ${function:Select-RbacContainer}; Repair = ${function:Invoke-RbacRepair}; ShowRevoke = ${function:Show-RbacRevoke}; ShowView = ${function:Show-RbacView}
        }
        foreach ($controlName in $rbacUi.Keys) { $controls[$controlName] = $rbacUi[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally {
                    foreach ($open in $rbac.RoleWindow, $rbac.DelegationWindow, $rbac.ActionWindow) { if ($open -and $open.IsVisible) { $open.Close() } }
                    $rbacWindow.Close()
                }
            })
    }

    Invoke-PSGPOWindowLoop -Window $rbacWindow -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
