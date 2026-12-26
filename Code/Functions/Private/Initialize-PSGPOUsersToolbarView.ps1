<#
    The header and the status bar of the console of the users and computers
    (Start-PSGPOUsersWindow): the domain and the account in the subtitle, the banner of the
    sample, Advanced Features, Delegated OUs, What I manage, Refresh (F5) and the theme; the status bar (this
    computer, the domain, the domain controller and the account, the version of HGPM).
#>

function Initialize-PSGPOUsersToolbarView {
    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $window -ToggleText $themeToggleText -ToggleIcon $themeToggleIcon
    $themeToggleButton.Add_Click({ Switch-PSGPOTheme })

    # The subtitle, the banner of the sample and the status bar, for the domain shown.
    function Update-ConsoleHeader {
        $directory = $console.Directory
        $subtitleTextBlock.Text = if (-not $directory) { Get-PSGPOText 'The domain could not be read: {0}' $console.DirectoryError }
        elseif ($directory.IsDemonstration) { Get-PSGPOText 'Demonstration: the sample domain {0}' $directory.DomainName }
        elseif ($directory -is [GPOToolsLdapDirectory]) {
            (Get-PSGPOText '{0} - {1} ({2})' $directory.DomainName $directory.Server $directory.ServerType) + $(if ($directory.Account) { ' - ' + (Get-PSGPOText 'Connected as {0}' $directory.Account) })
        } else { Get-PSGPOText '{0} - read from a file' $directory.DomainName }
        # An account that is not an administrator of the domain: what it does not manage.
        Update-ConsoleManagedToggle
        if ($directory -and $null -ne $directory.ManagerSids) {
            $subtitleTextBlock.Text += ' - ' + (Get-PSGPOText $(if (Test-ConsoleHideUnmanaged) { 'only what it manages is shown' } else { 'what it does not manage is greyed' }))
        }
        $demoBanner.IsVisible = [bool]($directory -and $directory.IsDemonstration)
        $refreshButton.IsEnabled = [bool]($directory -or $console.DomainParameters.Count -or (Get-PSGPOPlatform).DomainName)
        $statusBarList.ItemsSource = @(Get-PSGPOStatusBarItem -Platform (Get-PSGPOPlatform) -Directory $directory -DirectoryError $console.DirectoryError) + @($console.VersionItems)
    }

    # The domain read again from its domain controller (a directory read from a file: the tree
    # built again from it), the selection and the advanced view kept.
    function Invoke-ConsoleRefresh {
        $selected = if ($console.Container) { $console.Container.DistinguishedName }
        $directory = $console.Directory
        if (-not $directory -or $directory -is [GPOToolsLdapDirectory]) {
            $read = @{}
            if ($directory) {
                $read.Server = $directory.Server
                if ($directory.Credential) { $read.Credential = $directory.Credential }
                if ($directory.UseSsl) { $read.UseSsl = $true }
                if ($directory.Port) { $read.Port = $directory.Port }
            } else {
                foreach ($name in $console.DomainParameters.Keys) { $read[$name] = $console.DomainParameters[$name] }
            }
            try {
                $again = Get-PSGPODirectory @read -SkipGpo -ErrorAction Stop -WarningAction SilentlyContinue
                if ($console.Advanced) { $again.ReadAdvancedContainers() }
                $console.Directory = $again
                $console.DirectoryError = $null
                $console.Delegation = $null
                Use-PSGPODomainConfiguration -Directory $again
            } catch {
                $message = $_.Exception.GetBaseException().Message
                Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message 'The domain cannot be read again.' -ErrorRecord $_
                if (-not $directory) { $console.DirectoryError = $message; Update-ConsoleHeader; Update-ConsoleTree; return }
                $objectStatusTextBlock.Text = Get-PSGPOText 'The domain could not be read again: {0}' $message
                return
            }
        }
        # A directory read from a file: what its containers delegate read again too.
        $console.Delegation = $null
        Update-ConsoleHeader
        Update-ConsoleTree -Select $selected
    }
    $refreshButton.Add_Click({ Invoke-ConsoleRefresh })
    (Get-PSGPOKeyTarget -Window $window).add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::F5 -and $refreshButton.IsEnabled) { Invoke-ConsoleRefresh; $e.Handled = $true }
        })

    # Advanced Features: the containers and objects kept for the advanced view, the containers of
    # the domain controller read the first time.
    function Set-ConsoleAdvanced {
        param([bool]$On)
        if ($On -eq $console.Advanced) { return }
        $console.Advanced = $On
        $selected = if ($console.Container) { $console.Container.DistinguishedName }
        if ($On -and $console.Directory) {
            try {
                $console.Directory.ReadAdvancedContainers()
                # The containers of the advanced view: what they delegate read with the others.
                $console.Delegation = $null
            } catch {
                Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message 'The containers of the advanced view cannot be read.' -ErrorRecord $_
                $objectStatusTextBlock.Text = Get-PSGPOText 'The containers of the advanced view cannot be read: {0}' $_.Exception.GetBaseException().Message
            }
        }
        Update-ConsoleTree -Select $selected
    }
    $advancedToggleButton.add_IsCheckedChanged({ Set-ConsoleAdvanced -On ([bool]$advancedToggleButton.IsChecked) })

    # Delegated OUs: only the containers that delegate in the tree, and the path to them.
    function Set-ConsoleDelegatedOnly {
        param([bool]$On)
        if ($On -eq $console.DelegatedOnly) { return }
        $console.DelegatedOnly = $On
        Update-ConsoleTree -Select $(if ($console.Container) { $console.Container.DistinguishedName })
    }
    $delegatedToggleButton.add_IsCheckedChanged({ Set-ConsoleDelegatedOnly -On ([bool]$delegatedToggleButton.IsChecked) })

    # What I manage, for an account that is not an administrator of the domain: only what it
    # manages shown, the rest hidden instead of greyed; kept for the next time (the settings of the
    # user). Pressed and fixed when the configuration of the domain hides the rest for the account
    # (View.ShowUnmanaged, View.HideUnmanagedFor), read with the domain.
    function Update-ConsoleManagedToggle {
        $directory = $console.Directory
        $console.ManagedImposed = Test-PSGPOUnmanagedHidden -Directory $directory
        $managedToggleButton.IsVisible = [bool]($directory -and $null -ne $directory.ManagerSids)
        $managedToggleButton.IsChecked = $console.ManagedImposed -or $console.ManagedOnly
        $managedToggleButton.IsEnabled = -not $console.ManagedImposed
        [Avalonia.Controls.ToolTip]::SetTip($managedToggleButton, (Get-PSGPOText $(if ($console.ManagedImposed) { 'The configuration of the domain shows you only what you manage' } else { 'Show only the containers and objects you manage, the others hidden instead of greyed' })))
    }
    function Set-ConsoleManagedOnly {
        param([bool]$On)
        if ($console.ManagedImposed -or $On -eq $console.ManagedOnly) { return }
        $console.ManagedOnly = $On
        Set-PSGPOUserSetting -Values @{ ManagedOnly = $On } -Confirm:$false
        Update-ConsoleHeader
        Update-ConsoleTree -Select $(if ($console.Container) { $console.Container.DistinguishedName })
    }
    $managedToggleButton.add_IsCheckedChanged({ Set-ConsoleManagedOnly -On ([bool]$managedToggleButton.IsChecked) })
}
