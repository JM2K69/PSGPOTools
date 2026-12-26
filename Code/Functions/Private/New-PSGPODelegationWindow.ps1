<#
    The window Delegation of Control of the console of the users and computers, as the Delegation of
    Control Wizard of Active Directory Users and Computers on one page: the users and groups the
    control of a container is delegated to (Add... in the window Select, Remove), and the tasks
    (Get-PSGPODelegationTask), those of LAPS when the schema of the forest has LAPS, and the roles of
    the domain (Get-PSGPODelegationRole) above them. OK sets the entries of each role and task for
    each account on the container (GPOToolsDirectory.AddPermission: the add-ons, the audit log); a
    refusal is said in the window, which stays open. An administrator of the domain defines the
    roles there: New role... in the menu of the list of the roles, Edit role... and Delete role in
    the menu of a role (New-PSGPODelegationRoleWindow). On a zone of the DNS, or CN=MicrosoftDNS of a
    partition, the tasks of the DNS only, without the roles (those of the containers of the domain).
#>

function Get-PSGPODelegationWindowXaml {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    @"
<Window xmlns='https://github.com/avaloniaui'
        xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml'
        Title='Delegation of Control Wizard'
        Width='640' Height='780' MinWidth='520' MinHeight='560'
        WindowStartupLocation='CenterOwner'
        Background='{DynamicResource BackgroundBrush}'
        Name='DelegationWindow'>

$(Get-PSGPOWindowResourceXaml)

    <Grid RowDefinitions='Auto,Auto,Auto,Auto,Auto,Auto,Auto,*,Auto,Auto' Margin='20'>
        <TextBlock Grid.Row='0' Name='delegationMessageTextBlock' TextWrapping='Wrap' Margin='0,0,0,12' Foreground='{DynamicResource TextBrush}'/>
        <TextBlock Grid.Row='1' Text='Users or groups:' FontWeight='SemiBold' Margin='0,0,0,6'/>
        <Grid Grid.Row='2' ColumnDefinitions='*,Auto' Margin='0,0,0,12'>
            <ListBox Grid.Column='0' Name='delegationPrincipalList' Height='120' SelectionMode='Multiple'/>
            <StackPanel Grid.Column='1' Spacing='8' Margin='8,0,0,0'>
                <Button Name='delegationAddButton' Content='Add...' MinWidth='96' HorizontalContentAlignment='Center'/>
                <Button Name='delegationRemoveButton' Content='Remove' MinWidth='96' HorizontalContentAlignment='Center'/>
            </StackPanel>
        </Grid>
        <TextBlock Grid.Row='3' Name='delegationRoleLabel' Text='Roles of the domain:' FontWeight='SemiBold' Margin='0,0,0,6'/>
        <Border Grid.Row='4' Name='delegationRoleBorder' BorderBrush='{DynamicResource BorderBrush}' BorderThickness='1' CornerRadius='4' Margin='0,0,0,12' Background='Transparent'>
            <ScrollViewer MaxHeight='140'>
                <StackPanel Margin='10' Spacing='6'>
                    <StackPanel Name='delegationRolePanel' Spacing='6'/>
                    <TextBlock Name='delegationRoleTextBlock' TextWrapping='Wrap' FontSize='12' Foreground='{DynamicResource SecondaryTextBrush}'/>
                </StackPanel>
            </ScrollViewer>
        </Border>
        <TextBlock Grid.Row='5' Text='Delegate the following common tasks:' FontWeight='SemiBold' Margin='0,0,0,6'/>
        <TextBlock Grid.Row='6' Name='delegationLapsTextBlock' TextWrapping='Wrap' FontSize='12' Margin='0,0,0,6' Foreground='{DynamicResource SecondaryTextBrush}' IsVisible='False'/>
        <Border Grid.Row='7' BorderBrush='{DynamicResource BorderBrush}' BorderThickness='1' CornerRadius='4'>
            <ScrollViewer>
                <StackPanel Name='delegationTaskPanel' Margin='10' Spacing='6'/>
            </ScrollViewer>
        </Border>
        <TextBlock Grid.Row='8' Name='delegationErrorTextBlock' TextWrapping='Wrap' Foreground='#C42B1C' Margin='0,8,0,0' IsVisible='False'/>
        <StackPanel Grid.Row='9' Orientation='Horizontal' HorizontalAlignment='Right' Spacing='8' Margin='0,12,0,0'>
            <Button Name='delegationOkButton' Content='OK' MinWidth='96' HorizontalContentAlignment='Center' IsDefault='True'/>
            <Button Name='delegationCancelButton' Content='Cancel' MinWidth='96' HorizontalContentAlignment='Center' IsCancel='True'/>
        </StackPanel>
    </Grid>
</Window>
"@
}

# The window Delegation of Control of $Container of $Directory (a container of the domain, a zone of
# the DNS, CN=MicrosoftDNS), not shown: its owner shows it.
# $OnDone runs once the control is delegated, with $Context. $CheckedRole: the roles checked when it
# opens.
function New-PSGPODelegationWindow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [object]$Container,
        [scriptblock]$OnDone,
        [object]$Context,
        [string[]]$CheckedRole = @()
    )

    $xaml = Get-PSGPODelegationWindowXaml
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
    Set-PSGPOWindowIcon -Window $window
    Register-PSGPOThemeWindow -Window $window
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $folder = Get-PSGPOContainerPath -DistinguishedName $Container.DistinguishedName -DomainName $Directory.DomainName
    $window.Title = Get-PSGPOText 'Delegation of Control: {0}' $Container.Name
    $ui.delegationMessageTextBlock.Text = Get-PSGPOText 'Delegate the control of the objects in {0} to the users or groups below, for the roles and tasks checked.' $folder
    $state = @{ Window = $window; Ui = $ui; Directory = $Directory; Container = $Container; OnDone = $OnDone; Context = $Context; Done = $false
        Principals = [System.Collections.Generic.List[hashtable]]::new(); Tasks = [ordered]@{}; Roles = [ordered]@{}; SelectWindow = $null; RoleWindow = $null; ActionWindow = $null
        # An administrator of the domain defines the roles (its configuration)
        CanDefineRoles = [bool]($Directory.IsDomainAdministrator -and -not $Directory.IsReadOnly) }
    $window.Tag = $state
    # The menu of the list of the roles: New role..., for an administrator of the domain.
    $menu = [Avalonia.Controls.ContextMenu]::new()
    $newRole = [Avalonia.Controls.MenuItem]::new()
    $newRole.Header = Get-PSGPOText 'New role...'
    $newRole.Tag = $state
    $newRole.Add_Click({ param($control) Show-PSGPODelegationRoleEditor -State $control.Tag })
    $null = $menu.Items.Add($newRole)
    $menu.Tag = $state
    $menu.add_Opening({ param($opening, $e) if (-not $opening.Tag.CanDefineRoles) { $e.Cancel = $true } })
    $ui.delegationRoleBorder.ContextMenu = $menu
    $state.NewRoleMenuItem = $newRole
    # Where the tasks act: the roles are delegated on the containers of the domain only.
    $target = Get-PSGPODelegationTarget -DistinguishedName $Container.DistinguishedName
    $state.Target = $target
    if ($target -ne 'Directory') {
        $ui.delegationRoleLabel.IsVisible = $false
        $ui.delegationRoleBorder.IsVisible = $false
        $state.CanDefineRoles = $false
        $ui.delegationMessageTextBlock.Text = Get-PSGPOText 'Delegate the control of {0} to the users or groups below, for the tasks of the DNS checked.' $folder
    }
    Update-PSGPODelegationRole -State $state
    foreach ($name in $CheckedRole) { foreach ($key in @($state.Roles.Keys)) { if ([string]::Equals($key, $name, [System.StringComparison]::OrdinalIgnoreCase)) { $state.Roles[$key].IsChecked = $true } } }

    # The tasks; those of LAPS when the schema has LAPS.
    $laps = try { @($Directory.GetLapsSchema()).Count -gt 0 } catch { $false }
    foreach ($task in @(Get-PSGPODelegationTaskList | Where-Object Target -EQ $target)) {
        if ($task.IsLaps -and -not $laps) { continue }
        $box = [Avalonia.Controls.CheckBox]::new()
        $box.Content = $task.Text
        $state.Tasks[$task.Name] = $box
        $ui.delegationTaskPanel.Children.Add($box)
    }
    if (-not $laps -and $target -eq 'Directory') {
        $ui.delegationLapsTextBlock.Text = Get-PSGPOText 'The schema of the forest has no LAPS: its tasks are not offered.'
        $ui.delegationLapsTextBlock.IsVisible = $true
    }
    foreach ($control in 'delegationAddButton', 'delegationRemoveButton', 'delegationOkButton', 'delegationCancelButton') { $ui[$control].Tag = $state }
    $ui.delegationAddButton.Add_Click({ param($control) Show-PSGPODelegationSelect -State $control.Tag })
    $ui.delegationRemoveButton.Add_Click({ param($control) Remove-PSGPODelegationPrincipal -State $control.Tag })
    $ui.delegationOkButton.Add_Click({ param($control) Invoke-PSGPODelegationOk -State $control.Tag })
    $ui.delegationCancelButton.Add_Click({ param($control) $control.Tag.Window.Close() })
    $window
}

# The roles of the domain listed again, each a check box (those checked kept); for an administrator
# of the domain, the menu of a role: Edit role..., Delete role.
function Update-PSGPODelegationRole {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $checked = @($State.Roles.Keys | Where-Object { $State.Roles[$_].IsChecked })
    $State.Roles.Clear()
    $ui.delegationRolePanel.Children.Clear()
    # On a zone of the DNS or CN=MicrosoftDNS: no role.
    if ($State.Target -and $State.Target -ne 'Directory') { return }
    foreach ($role in @(Get-PSGPODelegationRoleList)) {
        $box = [Avalonia.Controls.CheckBox]::new()
        $box.Content = if ($role.Description) { "$($role.Name) - $($role.Description)" } else { $role.Name }
        $box.IsChecked = $checked -contains $role.Name
        if ($State.CanDefineRoles) {
            $menu = [Avalonia.Controls.ContextMenu]::new()
            foreach ($pair in @(@('Edit role...', 'Edit'), @('Delete role', 'Delete'))) {
                $item = [Avalonia.Controls.MenuItem]::new()
                $item.Header = Get-PSGPOText $pair[0]
                $item.Tag = @{ State = $State; Role = $role.Name }
                if ($pair[1] -eq 'Edit') { $item.Add_Click({ param($control) Show-PSGPODelegationRoleEditor -State $control.Tag.State -Role $control.Tag.Role }) }
                else { $item.Add_Click({ param($control) Show-PSGPODelegationRoleDelete -State $control.Tag.State -Role $control.Tag.Role }) }
                $null = $menu.Items.Add($item)
            }
            $box.ContextMenu = $menu
        }
        $State.Roles[$role.Name] = $box
        $ui.delegationRolePanel.Children.Add($box)
    }
    $ui.delegationRoleTextBlock.Text = Get-PSGPOText $(if (-not $State.Roles.Count -and $State.CanDefineRoles) { 'No role yet: a right-click here creates one.' }
        elseif (-not $State.Roles.Count) { 'No role is defined for the domain.' }
        elseif ($State.CanDefineRoles) { 'A right-click on a role changes it; here, creates one.' } else { 'The roles of the domain, its administrators define them.' })
}

# New role... or Edit role...: the window of a role, owned by the window of the delegation; the
# roles listed again once it is saved.
function Show-PSGPODelegationRoleEditor {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [string]$Role)

    $editor = New-PSGPODelegationRoleWindow -Directory $State.Directory -Role $(if ($Role) { Get-PSGPODelegationRoleByName -Name $Role }) -Context $State -OnSaved {
        param($Context)
        Update-PSGPODelegationRole -State $Context
    }
    $State.RoleWindow = $editor
    $editor.Show($State.Window)
}

# Delete role: once confirmed, the role out of the configuration of the domain.
function Show-PSGPODelegationRoleDelete {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State, [Parameter(Mandatory)] [string]$Role)

    $confirm = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Delete role') `
        -Message (Get-PSGPOText "Delete the role '{0}' of the domain? The containers it was given on keep their entries." $Role) -Context @{ State = $State; Role = $Role } -OnAccept {
            param($Answer, $Context)
            Use-PSGPODomainConfiguration -Directory $Context.State.Directory -Force -WarningAction SilentlyContinue
            Save-PSGPODelegationRoleList -Directory $Context.State.Directory -Role @(Get-PSGPODelegationRoleList | Where-Object { $_.Name -ne $Context.Role })
            Update-PSGPODelegationRole -State $Context.State
        }
    $State.ActionWindow = $confirm
    $confirm.Show($State.Window)
}

# The accounts of the window, listed again.
function Update-PSGPODelegationPrincipal {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $State.Ui.delegationPrincipalList.ItemsSource = [string[]]@($State.Principals | ForEach-Object { $_.Name })
}

# Add...: users and groups chosen among those of the domain, each one once.
function Show-PSGPODelegationSelect {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $select = New-PSGPOSelectObjectWindow -Directory $State.Directory -Type User, Group, Computer -Title (Get-PSGPOText 'Select Users, Computers, or Groups') `
        -Message (Get-PSGPOText 'The users or groups to delegate the control to:') -Context $State -OnAccept {
            param($Chosen, $Context)
            foreach ($account in @($Chosen)) {
                if (-not $account.ObjectSid -or @($Context.Principals | Where-Object { $_.Sid -eq $account.ObjectSid }).Count) { continue }
                $name = if ($account.PSObject.Properties['SamAccountName'] -and $account.SamAccountName) { $account.SamAccountName } else { $account.Name }
                $Context.Principals.Add(@{ Name = $(if ($Context.Directory.NetBiosName) { "$($Context.Directory.NetBiosName)\$name" } else { $name }); Sid = $account.ObjectSid })
            }
            Update-PSGPODelegationPrincipal -State $Context
        }
    $State.SelectWindow = $select
    $select.Show($State.Window)
}

# Remove: the accounts selected in the list, out of it.
function Remove-PSGPODelegationPrincipal {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A list of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State)

    $selected = @($State.Ui.delegationPrincipalList.SelectedItems)
    for ($i = $State.Principals.Count - 1; $i -ge 0; $i--) { if ($selected -contains $State.Principals[$i].Name) { $State.Principals.RemoveAt($i) } }
    Update-PSGPODelegationPrincipal -State $State
}

# OK: the entries of each task checked set for each account (SELF for the task of the computers
# themselves); closed once done, open with why not.
function Invoke-PSGPODelegationOk {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $ui = $State.Ui
    $ui.delegationErrorTextBlock.IsVisible = $false
    $tasks = @($State.Tasks.Keys | Where-Object { $State.Tasks[$_].IsChecked })
    $roles = @($State.Roles.Keys | Where-Object { $State.Roles[$_].IsChecked })
    $forAccounts = @($tasks | Where-Object { -not $script:PSGPODelegationTask[$_].Self }) + $roles
    $problem = if (-not $tasks.Count -and -not $roles.Count) { Get-PSGPOText 'Check at least one role or task.' }
    elseif ($forAccounts.Count -and -not $State.Principals.Count) { Get-PSGPOText 'Add the users or groups to delegate the control to.' }
    if ($problem) {
        $ui.delegationErrorTextBlock.Text = $problem
        $ui.delegationErrorTextBlock.IsVisible = $true
        return
    }
    try {
        foreach ($name in $roles) {
            $role = Get-PSGPODelegationRoleByName -Name $name
            foreach ($account in $State.Principals) { $null = $State.Directory.AddPermission($State.Container, @(Get-PSGPODelegationRoleAce -Directory $State.Directory -Role $role -Sid $account.Sid)) }
        }
        foreach ($task in $tasks) {
            $sids = if ($script:PSGPODelegationTask[$task].Self) { @('S-1-5-10') } else { @($State.Principals | ForEach-Object { $_.Sid }) }
            foreach ($sid in $sids) { $null = $State.Directory.AddPermission($State.Container, @(Get-PSGPODelegationAce -Directory $State.Directory -Task $task -Sid $sid)) }
        }
        if ($State.OnDone) { & $State.OnDone $State.Context }
    } catch {
        $ui.delegationErrorTextBlock.Text = $_.Exception.GetBaseException().Message
        $ui.delegationErrorTextBlock.IsVisible = $true
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The control of $($State.Container.DistinguishedName) cannot be delegated." -ErrorRecord $_
        return
    }
    $State.Done = $true
    $State.Window.Close()
}
