<#
    The LAPS page of the properties of a computer (New-PSGPOPropertiesWindow), as the LAPS tab of
    Active Directory Users and Computers: the kind of LAPS and when its password expires (the page
    of New-PSGPOPropertyPage), then the account, the password and when it was set. The password is
    read when it is asked for, not when the page opens: Show password or Copy reads it once for the
    window (GPOToolsDirectory.ReadLapsPassword, the read in the audit log), an encrypted one decrypted;
    Show password shows it or hides it again, Copy puts it on the clipboard. Expire now, for a
    directory that can be changed, sets its expiration to now: the computer sets a new one at its
    next processing cycle. Password history, for an encrypted password of Windows LAPS that keeps
    some, reads the passwords kept before it (newest first) and lists them.
#>

# A time of LAPS as the pages show it, in local time; '' when there is none.
function Format-PSGPOLapsTime {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [Nullable[datetime]]$Time)

    if (-not $Time) { return '' }
    ([datetime]$Time).ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss', [cultureinfo]::InvariantCulture)
}

# The controls of the password of the LAPS page, added to $Panel: their fields in $Grid, the grid of
# the fields of the page (their labels aligned), else in a grid of their own; their state in
# $State.Laps. $Kind and $Expiration: the values of the fields Type and Current LAPS password
# expiration, said again once the password is read or expired.
function Add-PSGPOPropertiesLapsPanel {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$State,
        [Parameter(Mandatory)] $Panel,
        [AllowNull()] $Grid,
        [AllowNull()] $Kind,
        [AllowNull()] $Expiration,
        [bool]$Editable
    )

    $secondary = [Avalonia.Controls.ResourceNodeExtensions]::GetResourceObservable($State.Window, 'SecondaryTextBrush', $null)
    $grid = $Grid
    if (-not $grid) {
        $grid = [Avalonia.Controls.Grid]::new()
        $grid.ColumnDefinitions = [Avalonia.Controls.ColumnDefinitions]::new('Auto,*')
        $Panel.Children.Add($grid)
    }
    $laps = @{ Kind = $Kind; Expiration = $Expiration; Read = $null }
    $row = $grid.RowDefinitions.Count
    foreach ($field in @(@('Account', 'LAPS local admin account name'), @('Password', 'LAPS password'), @('Updated', 'LAPS password update timestamp'))) {
        $grid.RowDefinitions.Add([Avalonia.Controls.RowDefinition]::new([Avalonia.Controls.GridLength]::Auto))
        $name = [Avalonia.Controls.TextBlock]::new()
        $name.Text = Get-PSGPOText '{0}:' (Get-PSGPOText $field[1])
        $name.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
        $name.MaxWidth = 260
        $name.Margin = [Avalonia.Thickness]::new(0, 4, 16, 4)
        $name.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        $null = $name.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
        [Avalonia.Controls.Grid]::SetRow($name, $row)
        $grid.Children.Add($name)
        if ($field[0] -eq 'Password') {
            # Hidden until Show password: the box of a password, read only.
            $value = [Avalonia.Controls.TextBox]::new()
            $value.IsReadOnly = $true
            $value.PasswordChar = [char]0x2022
            $value.Watermark = [string]::new([char]0x2022, 12)
            $value.FontFamily = [Avalonia.Media.FontFamily]::new('Cascadia Mono,Consolas,DejaVu Sans Mono,monospace')
            $value.MaxWidth = 320
            $value.HorizontalAlignment = [Avalonia.Layout.HorizontalAlignment]::Left
            $value.MinWidth = 240
        } else {
            $value = [Avalonia.Controls.SelectableTextBlock]::new()
            $value.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
        }
        $value.Margin = [Avalonia.Thickness]::new(0, 4, 0, 4)
        $value.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        [Avalonia.Controls.Grid]::SetRow($value, $row)
        [Avalonia.Controls.Grid]::SetColumn($value, 1)
        $grid.Children.Add($value)
        $laps[$field[0]] = $value
        $row++
    }

    # On two rows when they do not fit on one (in French).
    $buttons = [Avalonia.Controls.WrapPanel]::new()
    foreach ($action in @(@('Show', 'Show password'), @('Copy', 'Copy'), @('Expire', 'Expire now'), @('History', 'Password history'))) {
        $button = [Avalonia.Controls.Button]::new()
        $button.Content = Get-PSGPOText $action[1]
        $button.MinWidth = 96
        $button.Margin = [Avalonia.Thickness]::new(0, 0, 8, 8)
        $button.Tag = $State
        $laps[$action[0] + 'Button'] = $button
        $buttons.Children.Add($button)
    }
    $laps.ShowButton.Add_Click({ param($control) Invoke-PSGPOPropertiesLapsShow -State $control.Tag })
    $laps.CopyButton.Add_Click({ param($control) Invoke-PSGPOPropertiesLapsCopy -State $control.Tag })
    $laps.ExpireButton.Add_Click({ param($control) Invoke-PSGPOPropertiesLapsExpire -State $control.Tag })
    $laps.HistoryButton.Add_Click({ param($control) Invoke-PSGPOPropertiesLapsHistory -State $control.Tag })
    # Expire now changes the directory; the history is there once the password is read and keeps some.
    $laps.ExpireButton.IsVisible = $Editable
    $laps.HistoryButton.IsVisible = $false
    $Panel.Children.Add($buttons)

    # What was done: copied, expired.
    $note = [Avalonia.Controls.TextBlock]::new()
    $note.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
    $note.IsVisible = $false
    $null = $note.Bind([Avalonia.Controls.TextBlock]::ForegroundProperty, $secondary)
    $laps.Note = $note
    $Panel.Children.Add($note)

    # The passwords kept before it, once asked for.
    $history = [Avalonia.Controls.DataGrid]::new()
    $history.IsReadOnly = $true
    $history.HeadersVisibility = [Avalonia.Controls.DataGridHeadersVisibility]::Column
    $history.GridLinesVisibility = [Avalonia.Controls.DataGridGridLinesVisibility]::Horizontal
    $history.MaxHeight = 260
    $history.IsVisible = $false
    foreach ($column in @(@('Updated', 1.0), @('Account', 1.0), @('Password', 1.4))) {
        $gridColumn = [Avalonia.Controls.DataGridTextColumn]::new()
        $gridColumn.Header = Get-PSGPOText $column[0]
        $gridColumn.Binding = [Avalonia.Data.Binding]::new($column[0])
        $gridColumn.Width = [Avalonia.Controls.DataGridLength]::new($column[1], [Avalonia.Controls.DataGridLengthUnitType]::Star)
        $history.Columns.Add($gridColumn)
    }
    $laps.History = $history
    $Panel.Children.Add($history)
    $State.Laps = $laps
}

# The LAPS password of the computer of the window, read once (to the audit log): its account, when
# it was set, the password in its box; $false when it cannot be read, why said under the pages.
function Read-PSGPOPropertiesLapsPassword {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$State)

    $laps = $State.Laps
    if ($laps.Read) { return $true }
    Set-PSGPOPropertiesError -State $State -Text ''
    try {
        $directory = $State.Directory
        $read = $directory.ReadLapsPassword($directory.FindObject($State.DistinguishedName))
    } catch {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The LAPS password of {0} cannot be read: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The LAPS password of $($State.DistinguishedName) cannot be read." -ErrorRecord $_
        return $false
    }
    if ($read.DecryptionError -or -not $read.Password) {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The LAPS password of {0} is encrypted and is not decrypted: {1}' $State.Name $read.DecryptionError)
        Write-PSGPOLogEntry -Level Warning -Source 'Users and Computers' -Message "The LAPS password of $($State.DistinguishedName) is not decrypted: $($read.DecryptionError)"
        return $false
    }
    $laps.Read = $read
    $laps.Account.Text = if ($read.Account) { $read.Account } else { Get-PSGPOText 'Not kept by legacy LAPS' }
    $laps.Password.Text = ConvertFrom-SecureString -SecureString $read.Password -AsPlainText
    $laps.Updated.Text = Format-PSGPOLapsTime $read.PasswordUpdateTime
    if ($laps.Kind) {
        $laps.Kind.Text = Get-PSGPOText $(switch ($read.Source) { 'WindowsLapsEncrypted' { 'Windows LAPS (encrypted)' } 'LegacyLaps' { 'Legacy Microsoft LAPS' } default { 'Windows LAPS' } })
    }
    if ($laps.Expiration -and $read.ExpirationTime) { $laps.Expiration.Text = Format-PSGPOLapsTime $read.ExpirationTime }
    $laps.HistoryButton.IsVisible = $read.HistoryCount -gt 0
    $true
}

# What the LAPS page says it did; nothing.
function Set-PSGPOPropertiesLapsNote {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A text of a window.')]
    param([Parameter(Mandatory)] [hashtable]$State, [AllowEmptyString()] [string]$Text)

    $State.Laps.Note.Text = $Text
    $State.Laps.Note.IsVisible = [bool]$Text
}

# Show password: the password read (once), shown; Hide password hides it again.
function Invoke-PSGPOPropertiesLapsShow {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $laps = $State.Laps
    if ($laps.Password.RevealPassword) {
        $laps.Password.RevealPassword = $false
        $laps.ShowButton.Content = Get-PSGPOText 'Show password'
        return
    }
    if (-not (Read-PSGPOPropertiesLapsPassword -State $State)) { return }
    $laps.Password.RevealPassword = $true
    $laps.ShowButton.Content = Get-PSGPOText 'Hide password'
}

# Copy: the password read (once) put on the clipboard, still hidden.
function Invoke-PSGPOPropertiesLapsCopy {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    if (-not (Read-PSGPOPropertiesLapsPassword -State $State)) { return }
    $clipboard = [Avalonia.Controls.TopLevel]::GetTopLevel($State.Window).Clipboard
    if ($clipboard) { $null = $clipboard.SetTextAsync($State.Laps.Password.Text) }
    Set-PSGPOPropertiesLapsNote -State $State -Text (Get-PSGPOText 'The LAPS password is copied to the clipboard.')
}

# Expire now: the password expires now (to the audit log); the computer sets a new one at its next
# processing cycle.
function Invoke-PSGPOPropertiesLapsExpire {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    Set-PSGPOPropertiesError -State $State -Text ''
    try {
        $directory = $State.Directory
        $when = $directory.SetLapsExpiration($directory.FindObject($State.DistinguishedName), [datetime]::UtcNow)
    } catch {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The LAPS password of {0} cannot be expired: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The LAPS password of $($State.DistinguishedName) cannot be expired." -ErrorRecord $_
        return
    }
    if ($State.Laps.Expiration) { $State.Laps.Expiration.Text = Format-PSGPOLapsTime $when }
    Set-PSGPOPropertiesLapsNote -State $State -Text (Get-PSGPOText 'The LAPS password has expired: {0} sets a new one at its next processing cycle.' $State.Name)
}

# Password history: the passwords kept before the current one (to the audit log), newest first; one
# not decrypted says why.
function Invoke-PSGPOPropertiesLapsHistory {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$State)

    $laps = $State.Laps
    if (-not (Read-PSGPOPropertiesLapsPassword -State $State)) { return }
    try {
        $kept = @($State.Directory.ReadLapsPasswordHistory($laps.Read))
    } catch {
        Set-PSGPOPropertiesError -State $State -Text (Get-PSGPOText 'The LAPS password history of {0} cannot be read: {1}' $State.Name $_.Exception.GetBaseException().Message)
        Write-PSGPOLogEntry -Level Error -Source 'Users and Computers' -Message "The LAPS password history of $($State.DistinguishedName) cannot be read." -ErrorRecord $_
        return
    }
    $rows = foreach ($old in $kept) {
        [GPOToolsLapsHistoryRow]@{
            Updated = Format-PSGPOLapsTime $old.PasswordUpdateTime
            Account = $old.Account
            Password = if ($old.Password -and -not $old.DecryptionError) { ConvertFrom-SecureString -SecureString $old.Password -AsPlainText } else { Get-PSGPOText 'Not decrypted: {0}' $old.DecryptionError }
        }
    }
    $laps.History.ItemsSource = [object[]]@($rows)
    $laps.History.IsVisible = [bool]@($rows).Count
    if (-not @($rows).Count) { Set-PSGPOPropertiesLapsNote -State $State -Text (Get-PSGPOText 'No password is kept before it.') }
}
