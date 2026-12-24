<#
    The actions on the accounts of the console of the users and computers (Start-PSGPOUsersWindow),
    as the menu of Active Directory Users and Computers: Enable Account or Disable Account for a
    user or a computer, Reset Password for a user (New-PSGPOResetPasswordWindow). The menu shows the
    one the account needs, and none for a directory read only. The change is made at once, its row
    drawn again (a disabled account greyed), and the list says it under it; why it was refused
    too, and the technical log.
#>

function Initialize-PSGPOUsersAccountView {
    # The row of the list drawn again from its account, selected.
    function Update-ConsoleRow {
        param([Parameter(Mandatory)] [AvaloniaObjectRow]$Row)
        $domain = if ($console.Mode -eq 'Search') { $console.Directory.DomainName } else { '' }
        $new = @(New-PSGPOObjectRow -Object @($Row.Item) -DomainName $domain)[0]
        $objectGrid.ItemsSource = [object[]]@($objectGrid.ItemsSource | ForEach-Object { if ([object]::ReferenceEquals($_, $Row)) { $new } else { $_ } })
        $objectGrid.SelectedItem = $new
    }

    # Enables or disables the account of $Row.
    function Set-ConsoleAccountEnabled {
        param([Parameter(Mandatory)] [AvaloniaObjectRow]$Row, [Parameter(Mandatory)] [bool]$Enabled)
        try {
            $console.Directory.SetAccountEnabled($Row.Item, $Enabled)
        } catch {
            $objectStatusTextBlock.Text = $_.Exception.GetBaseException().Message
            Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The account $($Row.Item.DistinguishedName) cannot be $(if ($Enabled) { 'enabled' } else { 'disabled' })." -ErrorRecord $_
            return
        }
        Update-ConsoleRow -Row $Row
        $objectStatusTextBlock.Text = Get-PSGPOText $(if ($Enabled) { 'Object {0} has been enabled.' } else { 'Object {0} has been disabled.' }) $Row.Name
    }

    # The window Reset Password of the user of $Row, beside the console.
    function Show-ConsoleResetPassword {
        param([Parameter(Mandatory)] [AvaloniaObjectRow]$Row)
        $objectStatusTextBlock.Text = ''
        # Not a closure: it runs from the loop of the console, where $console and the controls are.
        $onReset = {
            param($Account)
            $row = @($objectGrid.ItemsSource | Where-Object { $_.Item -eq $Account })[0]
            if ($row) { Update-ConsoleRow -Row $row }
            $objectStatusTextBlock.Text = Get-PSGPOText 'The password for {0} has been changed.' $Account.Name
        }
        $reset = New-PSGPOResetPasswordWindow -Directory $console.Directory -Account $Row.Item -Type $Row.Type -IconData $Row.IconData -IconBrush $Row.IconBrush -OnReset $onReset
        $console.ResetPasswordWindow = $reset
        $reset.add_Closed({ $console.ResetPasswordWindow = $null })
        $reset.Show($window)
    }

    $objectEnableMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow]) { Set-ConsoleAccountEnabled -Row $objectGrid.SelectedItem -Enabled $true }
        })
    $objectDisableMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow]) { Set-ConsoleAccountEnabled -Row $objectGrid.SelectedItem -Enabled $false }
        })
    $objectResetPasswordMenuItem.Add_Click({
            if ($objectGrid.SelectedItem -is [AvaloniaObjectRow] -and $objectGrid.SelectedItem.Item -is [GPOToolsUser]) { Show-ConsoleResetPassword -Row $objectGrid.SelectedItem }
        })
    # The actions the account of the selected row needs, in the menu of the list; none for a
    # directory read only.
    function Update-ConsoleAccountMenu {
        $row = $objectGrid.SelectedItem
        $item = if ($row -is [AvaloniaObjectRow]) { $row.Item }
        $account = $item -is [GPOToolsUser] -or $item -is [GPOToolsComputer]
        $writable = $console.Directory -and -not $console.Directory.IsReadOnly
        $objectAccountSeparator.IsVisible = $account -and $writable
        $objectEnableMenuItem.IsVisible = $account -and $writable -and $item.IsDisabled
        $objectDisableMenuItem.IsVisible = $account -and $writable -and -not $item.IsDisabled
        $objectResetPasswordMenuItem.IsVisible = $writable -and $item -is [GPOToolsUser]
    }
}
