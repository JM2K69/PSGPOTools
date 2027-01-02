<#
    Private implementation of Show-PSOManagerAvalonia: the console of the fine-grained password
    policies of a domain, as the Active Directory Administrative Center manages them, from the PSO
    Manager of HMAD. The Password Settings view: the PSOs by order of priority, the details of the
    selected one (its settings, the users and groups it directly applies to), the password policy of
    the domain under them; the menu of a right-click on the list: New Password Settings, Properties,
    Delete (once confirmed; one protected from accidental deletion is kept). The Resultant Password
    Settings view: a user or a group searched, every PSO that concerns it, the one that applies and
    why. Refresh (F5) reads the domain again.

    The functions and handlers live in the scope of this function, its state in the hashtable $pso
    (a handler that assigns a variable changes only its own copy of it). Its variables have names of
    their own ($psoUi, $psoWindow): the blocks the windows of a PSO and of Delete call back run under
    their functions, whose variables ($ui...) would hide those of the console.

    -OnShown exists for the GUI tests, as for the other windows: the scriptblock receives a
    hashtable of the named controls and of the state, runs inside the loop once the window is
    shown, and the window is then closed.
#>

function Start-PSGPOPasswordPolicyWindow {
    [CmdletBinding()]
    param(
        # The domain (Get-PSGPODirectory, Import-PSGPODirectory); $null when it could not be read.
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Why the domain could not be read.
        [string]$DirectoryError,

        # Parameters of Get-PSGPODirectory (Server, Credential, UseSsl): what Refresh reads again
        # when the domain could not be read.
        [hashtable]$DomainParameters = @{},

        [ValidateSet('Policies', 'Resultant')]
        [string]$StartView = 'Policies',

        # A user or a group to show in the Resultant Password Settings view.
        [string]$Identity,

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Show-PSOManagerAvalonia gives the one of the session.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    # HMAD has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language
    if ($Directory) { Use-PSGPODomainConfiguration -Directory $Directory }

    $xaml = Get-PSGPOPasswordPolicyWindowXaml
    $psoWindow = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml $xaml)
    Set-PSGPOWindowIcon -Window $psoWindow
    $psoUi = Get-PSGPOAvaloniaNamedControl -Root $psoWindow -Xaml $xaml
    $psoUi.logoImage.Source = New-PSGPOLogoBitmap
    $psoRed = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    $psoGreen = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#107C10'))

    # Directory, Store: the domain and its password policies (StoreError: why they are not there);
    # EditorWindow, ActionWindow: the window of a PSO and the one of Delete, open; Account, Result:
    # the account shown in the Resultant Password Settings view, and what applies to it.
    $pso = @{
        Directory = $Directory; DirectoryError = $DirectoryError; DomainParameters = $DomainParameters; Store = $null; StoreError = $null
        EditorWindow = $null; ActionWindow = $null; Account = $null; Result = $null; VersionItems = @(Get-PSGPOVersionStatusItem)
    }

    # The password policies of the domain read, or why they are not.
    # -Refresh: those of a directory in memory read again (its users and groups as it has them now);
    # those of a domain are read with the domain.
    function Read-PsoStore {
        param([switch]$Refresh)
        $pso.Store = $null
        $pso.StoreError = $null
        if (-not $pso.Directory) { $pso.StoreError = $pso.DirectoryError; return }
        try {
            $pso.Store = Get-PSGPOPasswordPolicyStore -Directory $pso.Directory
            if ($Refresh -and $pso.Store -isnot [GPOToolsLdapPasswordPolicyStore]) { $pso.Store.Refresh() }
        } catch {
            $pso.StoreError = $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Password Settings' -Message "The password policies of $($pso.Directory.DomainName) cannot be read." -ErrorRecord $_
        }
    }

    function Show-PsoView {
        param([string]$View)
        $psoUi.policiesView.IsVisible = $View -eq 'Policies'
        $psoUi.resultantView.IsVisible = $View -eq 'Resultant'
        foreach ($pair in @(@($psoUi.policiesButton, 'Policies'), @($psoUi.resultantButton, 'Resultant'))) {
            if ($pair[1] -ne $View) { [void]$pair[0].Classes.Remove('active') }
            elseif (-not $pair[0].Classes.Contains('active')) { $pair[0].Classes.Add('active') }
        }
    }

    # What a change says under the list: done (green), or why not (red, and in the technical log).
    function Show-PsoStatus {
        param([string]$Text, [switch]$Problem)
        $psoUi.policyStatusTextBlock.Text = $Text
        $psoUi.policyStatusTextBlock.IsVisible = [bool]$Text
        $psoUi.policyStatusTextBlock.Foreground = if ($Problem) { $psoRed } else { $psoGreen }
    }

    # The selected PSO in the details: its settings and the users and groups it applies to.
    function Show-PsoPolicy {
        param([GPOToolsPasswordPolicy]$Policy)
        $psoUi.policyEmptyTextBlock.IsVisible = -not $Policy
        if (-not $Policy) {
            $psoUi.policyTitleTextBlock.Text = ''
            $psoUi.policyDescriptionTextBlock.Text = ''
            $psoUi.policySettingsList.ItemsSource = @()
            $psoUi.appliesToHeaderTextBlock.Text = ''
            $psoUi.appliesToList.ItemsSource = @()
            return
        }
        $psoUi.policyTitleTextBlock.Text = $Policy.Name
        $psoUi.policyDescriptionTextBlock.Text = $Policy.Description
        $psoUi.policySettingsList.ItemsSource = @(Get-PSGPOPasswordPolicySettingRow -Policy $Policy)
        $psoUi.appliesToHeaderTextBlock.Text = Get-PSGPOText 'Directly Applies To ({0})' $Policy.AppliesTo.Count
        $psoUi.appliesToList.ItemsSource = @(Get-PSGPOPasswordSubjectRow -Store $pso.Store -DistinguishedName ([string[]]@($Policy.AppliesTo)))
    }

    # The list of the PSOs, by order of priority, and the password policy of the domain.
    function Update-PsoList {
        param([GPOToolsPasswordPolicy]$Select)
        $store = $pso.Store
        $rows = @(if ($store) { foreach ($policy in $store.Policies) { ConvertTo-PSGPOPasswordPolicyRow -Policy $policy } })
        $psoUi.policiesList.ItemsSource = $rows
        $psoUi.policiesHeaderTextBlock.Text = if ($store) { Get-PSGPOText '{0} password settings objects, by order of priority (the lowest precedence first)' $rows.Count } else { '' }
        $psoUi.policiesEmptyTextBlock.IsVisible = $store -and -not $rows.Count
        $psoUi.policiesEmptyTextBlock.Text = if ($store) {
            Get-PSGPOText 'No password settings object in {0}, or the account {1} cannot read them (by default, only the administrators of the domain do). Right-click here to create one.' $store.DomainName $store.Account
        } else { '' }
        $psoUi.domainPolicyTextBlock.Text = if ($store) { Get-PSGPOPasswordPolicySummary -Policy $store.DomainPolicy } else { '' }
        $selected = if ($Select) { $rows | Where-Object { [object]::ReferenceEquals($_.Policy, $Select) } | Select-Object -First 1 }
        $psoUi.policiesList.SelectedItem = $selected
        Show-PsoPolicy -Policy $(if ($selected) { $selected.Policy })
    }

    # The menu of a right-click on the list: New, and Properties and Delete of the PSO selected
    # (the one clicked). $false: nothing to show.
    function Update-PsoMenu {
        $store = $pso.Store
        if (-not $store) { return $false }
        $policy = if ($psoUi.policiesList.SelectedItem) { $psoUi.policiesList.SelectedItem.Policy }
        $writable = -not ($pso.Directory -and $pso.Directory.IsReadOnly)
        $psoUi.policyNewMenuItem.IsVisible = $writable
        $psoUi.policyNewMenuItem.IsEnabled = $store.CanCreate
        $psoUi.policyPropertiesMenuItem.IsVisible = [bool]$policy
        $psoUi.policyDeleteMenuItem.IsVisible = $writable -and [bool]$policy
        $psoUi.policyDeleteMenuItem.IsEnabled = $policy -and $policy.CanEdit
        Update-PSGPOMenuSeparator -Menu $psoUi.policyContextMenu
    }

    # New Password Settings ($null) or the properties of $Policy, in the window of a PSO owned by the
    # console; one at a time.
    function Open-PsoEditor {
        param([GPOToolsPasswordPolicy]$Policy)
        if (-not $pso.Store) { return }
        if ($pso.EditorWindow -and $pso.EditorWindow.IsVisible) { $pso.EditorWindow.Activate(); return }
        Show-PsoStatus -Text ''
        $editor = New-PSGPOPasswordPolicyEditorWindow -Store $pso.Store -Policy $Policy -OnSaved {
            param($Saved)
            Update-PsoList -Select $Saved
            Show-PsoStatus -Text (Get-PSGPOText 'Saved: {0}.' $Saved.Name)
            if ($pso.Account) { Show-PsoResultant -Account $pso.Account }
        }
        $pso.EditorWindow = $editor
        $editor.add_Closed({ param($closed) if ([object]::ReferenceEquals($pso.EditorWindow, $closed)) { $pso.EditorWindow = $null } })
        $editor.Show($psoWindow)
    }

    # Delete of $Policy, once confirmed; one protected from accidental deletion is kept.
    function Show-PsoDelete {
        param([GPOToolsPasswordPolicy]$Policy)
        Show-PsoStatus -Text ''
        if ($Policy.ProtectedFromAccidentalDeletion) {
            Show-PsoStatus -Text (Get-PSGPOText '{0} is protected from accidental deletion: clear the protection in its properties first.' $Policy.Name) -Problem
            return
        }
        $action = New-PSGPOObjectActionWindow -Kind Confirm -Icon 'delete' -Title (Get-PSGPOText 'Delete') -Context $Policy `
            -Message (Get-PSGPOText 'Delete the password settings object {0}? The users it applies to get the next password settings object that concerns them, or the password policy of the domain.' $Policy.Name) `
            -OnAccept {
                param($Answer, $Context)
                $pso.Store.RemovePolicy($Context)
                Update-PsoList
                if ($pso.Account) { Show-PsoResultant -Account $pso.Account }
                Show-PsoStatus -Text (Get-PSGPOText '{0} deleted.' $Context.Name)
            }
        $pso.ActionWindow = $action
        $action.add_Closed({ param($closed) if ([object]::ReferenceEquals($pso.ActionWindow, $closed)) { $pso.ActionWindow = $null } })
        $action.Show($psoWindow)
    }

    # What applies to a user or a group, and why.
    function Show-PsoResultant {
        param([GPOToolsPasswordAccount]$Account)
        $pso.Account = $Account
        $psoUi.resultEmptyTextBlock.IsVisible = -not $Account
        $psoUi.resultPanel.IsVisible = [bool]$Account
        if (-not $Account) { return }
        try {
            $pso.Result = Update-PSGPOResultantPasswordPanel -Controls $psoUi -Store $pso.Store -Account $Account
        } catch {
            $psoUi.resultPanel.IsVisible = $false
            $psoUi.resultEmptyTextBlock.IsVisible = $true
            $psoUi.resultEmptyTextBlock.Text = Get-PSGPOText 'What applies to {0} cannot be read: {1}' $Account.Name $_.Exception.GetBaseException().Message
        }
    }

    # The users and groups whose name begins with the text of the search.
    function Invoke-PsoIdentitySearch {
        if (-not $pso.Store) { return }
        $text = "$($psoUi.identitySearchTextBox.Text)".Trim()
        try {
            $found = @($pso.Store.FindAccounts($text))
        } catch {
            $psoUi.identityStatusTextBlock.Text = Get-PSGPOText 'The domain is not searched: {0}' $_.Exception.GetBaseException().Message
            return
        }
        $psoUi.identitiesList.ItemsSource = @(foreach ($account in $found) { ConvertTo-PSGPOPasswordAccountRow -Account $account })
        $psoUi.identityStatusTextBlock.Text = if ($found.Count) { Get-PSGPOText '{0} users and groups found.' $found.Count } else { Get-PSGPOText 'No user or group found.' }
    }

    # The subtitle, the banners and the status bar, for the domain shown.
    function Update-PsoHeader {
        $directory = $pso.Directory
        $psoUi.subtitleTextBlock.Text = if (-not $directory) { Get-PSGPOText 'The domain could not be read: {0}' $pso.DirectoryError }
        elseif ($directory.IsDemonstration) { Get-PSGPOText 'Demonstration: the sample domain {0}' $directory.DomainName }
        elseif ($directory -is [GPOToolsLdapDirectory]) {
            (Get-PSGPOText '{0} - {1} ({2})' $directory.DomainName $directory.Server $directory.ServerType) + $(if ($directory.Account) { ' - ' + (Get-PSGPOText 'Connected as {0}' $directory.Account) })
        } else { Get-PSGPOText '{0} - read from a file' $directory.DomainName }
        $psoUi.demoBanner.IsVisible = [bool]($directory -and $directory.IsDemonstration)
        $psoUi.errorBanner.IsVisible = [bool]$pso.StoreError
        $psoUi.errorBannerTextBlock.Text = if ($directory) { Get-PSGPOText 'The password settings could not be read: {0}' $pso.StoreError } else { Get-PSGPOText 'The domain could not be read: {0}' $pso.StoreError }
        $psoUi.refreshButton.IsEnabled = [bool]($directory -or $pso.DomainParameters.Count -or (Get-PSGPOPlatform).DomainName)
        foreach ($control in $psoUi.identitySearchButton, $psoUi.identitySearchTextBox) { $control.IsEnabled = [bool]$pso.Store }
        $psoUi.statusBarList.ItemsSource = @(Get-PSGPOStatusBarItem -Platform (Get-PSGPOPlatform) -Directory $directory -DirectoryError $pso.DirectoryError) + @($pso.VersionItems)
    }

    # Refresh (F5): the domain read again from its domain controller, then its password policies;
    # the selection stays.
    function Invoke-PsoRefresh {
        $selected = if ($psoUi.policiesList.SelectedItem) { $psoUi.policiesList.SelectedItem.Policy.DistinguishedName }
        $directory = $pso.Directory
        if (-not $directory -or $directory -is [GPOToolsLdapDirectory]) {
            $read = @{}
            if ($directory) {
                $read.Server = $directory.Server
                if ($directory.Credential) { $read.Credential = $directory.Credential }
                if ($directory.UseSsl) { $read.UseSsl = $true }
                if ($directory.Port) { $read.Port = $directory.Port }
            } else {
                foreach ($name in $pso.DomainParameters.Keys) { $read[$name] = $pso.DomainParameters[$name] }
            }
            try {
                $pso.Directory = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop -WarningAction SilentlyContinue
                $pso.DirectoryError = $null
                Use-PSGPODomainConfiguration -Directory $pso.Directory
            } catch {
                $message = $_.Exception.GetBaseException().Message
                Write-PSGPOLogEntry -Level Error -Source 'Password Settings' -Message 'The domain cannot be read again.' -ErrorRecord $_
                if (-not $directory) { $pso.DirectoryError = $message; Read-PsoStore; Update-PsoHeader; Update-PsoList; return }
                Show-PsoStatus -Text (Get-PSGPOText 'The domain could not be read again: {0}' $message) -Problem
                return
            }
        }
        Read-PsoStore -Refresh
        # The forms of the domain too (Forms.json): a domain read again is another directory already.
        if ($pso.Directory) { $null = $script:PSGPOFormStateTable.Remove($pso.Directory) }
        Update-PsoHeader
        Update-PsoList -Select $(if ($pso.Store -and $selected) { $pso.Store.Policies | Where-Object DistinguishedName -EQ $selected | Select-Object -First 1 })
        if ($pso.Account -and $pso.Store) {
            $again = $null
            try { $again = $pso.Store.GetAccount($pso.Account.DistinguishedName) } catch { Write-Verbose "$($pso.Account.DistinguishedName) is not read again: $($_.Exception.Message)" }
            Show-PsoResultant -Account $again
        }
        if ($pso.Store) {
            Show-PsoStatus -Text (Get-PSGPOText 'The domain is read again from {0}, at {1}.' $(if ($pso.Store -is [GPOToolsLdapPasswordPolicyStore]) { $pso.Store.Server } else { $pso.Store.Source }) (Get-Date).ToString('T'))
        }
    }

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $psoWindow -ToggleText $psoUi.themeToggleText -ToggleIcon $psoUi.themeToggleIcon
    $psoUi.themeToggleButton.Add_Click({ Switch-PSGPOTheme })

    $psoUi.policiesButton.Add_Click({ Show-PsoView 'Policies' })
    $psoUi.resultantButton.Add_Click({ Show-PsoView 'Resultant' })
    $psoUi.refreshButton.Add_Click({ Invoke-PsoRefresh })
    (Get-PSGPOKeyTarget -Window $psoWindow).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F5) { Invoke-PsoRefresh; $e.Handled = $true }
        })
    $psoUi.policiesList.add_SelectionChanged({
            $row = $psoUi.policiesList.SelectedItem
            Show-PsoPolicy -Policy $(if ($row) { $row.Policy })
        })
    $psoUi.policiesList.add_DoubleTapped({ if ($psoUi.policiesList.SelectedItem) { Open-PsoEditor -Policy $psoUi.policiesList.SelectedItem.Policy } })
    $psoUi.policyContextMenu.add_Opening({ param($menu, $e) if (-not (Update-PsoMenu)) { $e.Cancel = $true } })
    $psoUi.policyNewMenuItem.Add_Click({ Open-PsoEditor -Policy $null })
    $psoUi.policyPropertiesMenuItem.Add_Click({ if ($psoUi.policiesList.SelectedItem) { Open-PsoEditor -Policy $psoUi.policiesList.SelectedItem.Policy } })
    $psoUi.policyDeleteMenuItem.Add_Click({ if ($psoUi.policiesList.SelectedItem) { Show-PsoDelete -Policy $psoUi.policiesList.SelectedItem.Policy } })
    $psoUi.identitySearchButton.Add_Click({ Invoke-PsoIdentitySearch })
    $psoUi.identitySearchTextBox.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Enter) { Invoke-PsoIdentitySearch; $e.Handled = $true }
        })
    $psoUi.identitiesList.add_SelectionChanged({
            $row = $psoUi.identitiesList.SelectedItem
            Show-PsoResultant -Account $(if ($row) { $row.Account })
        })

    Read-PsoStore
    Update-PsoHeader
    Update-PsoList
    Show-PsoResultant -Account $null
    # -Identity: the account searched and shown in the Resultant Password Settings view.
    if ($Identity -and $pso.Store) {
        try {
            $account = $pso.Store.ResolveAccount($Identity)
            $psoUi.identitySearchTextBox.Text = $account.Name
            $psoUi.identitiesList.ItemsSource = @(ConvertTo-PSGPOPasswordAccountRow -Account $account)
            $psoUi.identitiesList.SelectedIndex = 0
            $StartView = 'Resultant'
        } catch {
            $psoUi.identityStatusTextBlock.Text = $_.Exception.GetBaseException().Message
        }
    }
    Show-PsoView $StartView
    Show-PSGPOWindow -Window $psoWindow

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{
            Window = $psoWindow; Pso = $pso; Refresh = ${function:Invoke-PsoRefresh}; UpdateMenu = ${function:Update-PsoMenu}
            OpenEditor = ${function:Open-PsoEditor}; ShowDelete = ${function:Show-PsoDelete}; Search = ${function:Invoke-PsoIdentitySearch}
        }
        foreach ($controlName in $psoUi.Keys) { $controls[$controlName] = $psoUi[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally {
                    foreach ($open in $pso.EditorWindow, $pso.ActionWindow) { if ($open -and $open.IsVisible) { $open.Close() } }
                    $psoWindow.Close()
                }
            })
    }

    Invoke-PSGPOWindowLoop -Window $psoWindow -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
