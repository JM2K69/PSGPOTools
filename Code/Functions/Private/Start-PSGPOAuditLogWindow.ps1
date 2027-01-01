<#
    Private implementation of Show-AuditLogAvalonia: the changes of the audit log (Get-PSGPOAuditLog)
    in a window, newest first, filtered by period, domain, action and a search, the details of the
    selected one, the changes shown exported to CSV. The add-ons loaded may give columns (their
    hook AuditColumn), after the GPO or object, each with a list of its values that filters too.

    The folder is the one given (-Path), else Audit.Path of the configuration of the domain: the
    domain given, else read once the window is shown (-DomainParameters, else the domain of the
    computer); without a domain, the folder Audit of the backups of the account. With that one, not
    with a folder given or chosen, the changes of OADUC when its log is in another folder
    (Get-PSGPOOaducAuditPath); those of the same folder are always shown. The column Module says
    which of HMAD and OADUC wrote a change; it is there when one is of OADUC.

    -OnShown exists for the GUI tests, as for Start-PSGPOManagerWindow: the scriptblock receives a
    hashtable of the named controls, runs inside the loop once the window is shown, and the window
    is then closed.
#>

function Start-PSGPOAuditLogWindow {
    [CmdletBinding()]
    param(
        # The domain whose configuration gives the folder of the log.
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Parameters of Get-PSGPODirectory (Server, Credential, UseSsl), to read the domain.
        [hashtable]$DomainParameters = @{},

        # The folder of the log, instead of Audit.Path of the configuration.
        [string]$Path,

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Show-AuditLogAvalonia gives the one of the session.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    # HMAD has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language

    $window = New-PSGPOConsoleWindow -Xaml (ConvertTo-PSGPOLocalizedXaml -Xaml (Get-PSGPOAuditLogWindowXaml))
    Set-PSGPOWindowIcon -Window $window
    $controlNames = @(
        'logoImage', 'subtitleTextBlock', 'themeToggleButton', 'themeToggleIcon', 'themeToggleText',
        'auditFolderTextBox', 'auditFolderBrowseButton', 'auditRefreshButton', 'auditPeriodComboBox', 'auditDomainComboBox',
        'auditActionComboBox', 'auditAddOnFilterPanel', 'auditSearchTextBox', 'auditExportButton', 'auditEmptyTextBlock', 'auditGrid',
        'auditSummaryTextBlock', 'auditStatusTextBlock', 'auditDetailsBorder', 'auditDetailsTitleTextBlock',
        'auditDetailsWhoTextBlock', 'auditDetailsTargetTextBlock', 'auditDetailsTextBlock'
    )
    $ui = @{}
    foreach ($name in $controlNames) { $ui[$name] = Get-PSGPOAvaloniaControl $window $name }
    $ui.logoImage.Source = New-PSGPOLogoBitmap

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $window -ToggleText $ui.themeToggleText -ToggleIcon $ui.themeToggleIcon
    $ui.themeToggleButton.Add_Click({ Switch-PSGPOTheme })

    # Entries: the log as read; Rows: all of them as rows; Shown: those the filters keep; Domains,
    # Actions: what the lists offer after "all" (an action by its name in the log). DefaultFolder: the
    # folder of the configuration; ModuleColumn: the column of what wrote a change.
    $audit = @{
        Entries = @(); Rows = @(); Shown = @(); Domains = @(); Actions = @(); Filling = $false
        Directory = $Directory; DomainParameters = $DomainParameters; Picker = @{ Task = $null; Timer = $null; Done = $null }
        Columns = @(); DefaultFolder = $null; ModuleColumn = $ui.auditGrid.Columns[$ui.auditGrid.Columns.Count - 1]
    }

    # The columns the add-ons give (their hook AuditColumn), after the GPO or object: each in its
    # place of the row (AddOn1...), with a list of its values when it filters. A column whose value
    # cannot be read stays empty, said once in the technical log.
    $added = @(Get-PSGPOAddOnAuditColumn)
    # The columns of HMAD give the room the add-ons take, a fifth of their width at most: the GPO or
    # object, which takes what is left, keeps its room. The time and the tier keep their width: cut,
    # 'Tier 1' would no longer say which one.
    if ($added.Count) {
        $taken = 0
        foreach ($column in $added) { $taken += $column.Width }
        $fixed = @($ui.auditGrid.Columns | Select-Object -Skip 1 | Where-Object { $_.Width.IsAbsolute -and $_.IsVisible })
        $total = 0
        foreach ($gridColumn in $fixed) { $total += $gridColumn.Width.Value }
        $tierColumn = $ui.auditGrid.Columns[5]
        $fixed = @($fixed | Where-Object { $_ -ne $tierColumn })
        $others = $total - $tierColumn.Width.Value
        $factor = ($others - [Math]::Min($taken, $total * 0.2)) / $others
        foreach ($gridColumn in $fixed) { $gridColumn.Width = [Avalonia.Controls.DataGridLength]::new([Math]::Round($gridColumn.Width.Value * $factor)) }
    }
    $audit.Columns = @(for ($i = 0; $i -lt $added.Count; $i++) {
            $column = [pscustomobject]@{
                Name = $added[$i].Name; Edition = $added[$i].Edition; Header = $added[$i].Header; All = $added[$i].All; Get = $added[$i].Get
                Slot = "AddOn$($i + 1)"; Values = @(); ComboBox = $null; Failed = $false
            }
            $gridColumn = [Avalonia.Controls.DataGridTextColumn]::new()
            $gridColumn.Header = $column.Header
            $gridColumn.Binding = [Avalonia.Data.Binding]::new($column.Slot)
            $gridColumn.Width = [Avalonia.Controls.DataGridLength]::new([double]$added[$i].Width)
            $ui.auditGrid.Columns.Insert(5 + $i, $gridColumn)
            if ($added[$i].Filter) {
                $comboBox = [Avalonia.Controls.ComboBox]::new()
                $comboBox.MinWidth = 170
                $comboBox.Margin = [Avalonia.Thickness]::new(8, 0, 0, 0)
                $comboBox.ItemsSource = [string[]]@($column.All)
                $comboBox.SelectedIndex = 0
                [Avalonia.Controls.ToolTip]::SetTip($comboBox, $column.Header)
                $comboBox.add_SelectionChanged({ Update-AuditGridRow })
                $ui.auditAddOnFilterPanel.Children.Add($comboBox)
                $column.ComboBox = $comboBox
            }
            $column
        })

    function Set-AuditStatus {
        param([string]$Text, [switch]$Add)
        $ui.auditStatusTextBlock.Text = if ($Add) { @($ui.auditStatusTextBlock.Text, $Text | Where-Object { $_ }) -join [Environment]::NewLine } else { $Text }
    }

    # The column of what wrote a change, shown when one is of OADUC; the columns Account and Action
    # give some room for it, so that the GPO or object keeps its own.
    function Set-AuditModuleColumn {
        param([bool]$Shown)
        if ($audit.ModuleColumn.IsVisible -eq $Shown) { return }
        $audit.ModuleColumn.IsVisible = $Shown
        foreach ($pair in @(@(1, 15), @(2, 25))) {
            $column = $ui.auditGrid.Columns[$pair[0]]
            if ($column.Width.IsAbsolute) { $column.Width = [Avalonia.Controls.DataGridLength]::new([Math]::Max(60, $column.Width.Value + $(if ($Shown) { - $pair[1] } else { $pair[1] }))) }
        }
    }

    # The folder of the log: Audit.Path of the configuration of the domain, else the default one.
    function Get-AuditDefaultFolder {
        if ($audit.Directory) { Use-PSGPODomainConfiguration -Directory $audit.Directory }
        $audit.DefaultFolder = Get-PSGPOAuditPath
        $audit.DefaultFolder
    }

    # What the subtitle says of the domain: who reads the log (the account of the directory, its
    # tier in the central log), or that the log is the one of the account only.
    function Get-AuditDomainText {
        $text = Get-PSGPOText 'What the consoles and the commands changed in the domain - {0}' $audit.Directory.DomainName
        $account = if ($audit.Directory.Account) { $audit.Directory.Account } else { [Environment]::UserName }
        $text += ' - ' + (Get-PSGPOText 'Connected as {0}' $account)
        if ("$((Get-PSGPOConfigurationData).Audit.Path)".Trim()) {
            if ($audit.Directory.AuditTier) { $text += " ($(Get-PSGPOAuditTierText -Tier $audit.Directory.AuditTier))" }
            return $text
        }
        $text + ' - ' + (Get-PSGPOText 'the log of your account only: Audit.Path of the configuration sets no central log')
    }

    # The log read again from the folder of the text box: its domains and actions in the lists.
    function Read-AuditLog {
        $folder = "$($ui.auditFolderTextBox.Text)".Trim()
        $audit.Entries = @()
        Set-AuditStatus ''
        $exists = $false
        if ($folder) {
            try { $exists = Test-PSGPOAuditFolder -Path $folder } catch { Set-AuditStatus (Get-PSGPOText 'The audit log is not read: {0}' $_.Exception.GetBaseException().Message) }
        }
        if (-not $folder) {
            Set-AuditStatus (Get-PSGPOText 'Choose the folder of the audit log.')
        } elseif ($ui.auditStatusTextBlock.Text) {
            # The folder could not be reached: said above.
        } elseif (-not $exists) {
            Set-AuditStatus (Get-PSGPOText 'No audit log in {0}: the folder does not exist yet, nothing was changed or written there.' $folder)
        } else {
            try {
                # The warnings of the lines that are not entries, with the entries (-WarningVariable
                # does not get those of the functions it calls).
                $read = @(Read-PSGPOAuditEntry -Path $folder 3>&1)
                $warnings = @($read | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })
                $audit.Entries = @($read | Where-Object { $_ -isnot [System.Management.Automation.WarningRecord] })
                if ($warnings.Count) { Set-AuditStatus (Get-PSGPOText '{0} line(s) of the log are not entries of the audit log: left out.' @($warnings).Count) }
            } catch {
                Set-AuditStatus (Get-PSGPOText 'The audit log is not read: {0}' $_.Exception.GetBaseException().Message)
            }
        }
        # The changes of OADUC when its log is in another folder.
        $oaduc = if ($folder -and $folder -eq $audit.DefaultFolder) { Get-PSGPOOaducAuditPath -Path $folder }
        if ($oaduc) {
            try {
                $others = @(Read-PSGPOOaducAuditEntry -Path $oaduc -Known $audit.Entries 3>$null)
                $audit.Entries = @($audit.Entries + $others | Sort-Object -Property Time -Descending -Stable)
                if ($others.Count) { Set-AuditStatus -Add (Get-PSGPOText '{0} change(s) of OADUC, read in {1}.' $others.Count $oaduc) }
            } catch {
                Set-AuditStatus -Add (Get-PSGPOText 'The audit log of OADUC is not read: {0}' $_.Exception.GetBaseException().Message)
            }
        }
        Set-AuditModuleColumn -Shown ([bool]@($audit.Entries | Where-Object Module -EQ 'OADUC').Count)
        $audit.Rows = [object[]]@(foreach ($entry in $audit.Entries) {
                $row = [AvaloniaAuditRow]::new()
                $row.Time = $entry.Time.ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss', [cultureinfo]::InvariantCulture)
                $row.Account = $entry.Account
                $row.Action = Get-PSGPOAuditActionText -Action "$($entry.Action)"
                $row.Object = if ($entry.GpoName) { $entry.GpoName } elseif ($entry.ObjectName) { $entry.ObjectName } else { $entry.Target }
                $row.ObjectClass = if ($entry.GpoName) { Get-PSGPOText 'GPO' } else { Get-PSGPOObjectClassText -ObjectClass "$($entry.ObjectClass)" }
                $row.Computer = $entry.Computer
                $row.Domain = $entry.Domain
                $row.Tier = Get-PSGPOAuditTierText -Tier "$($entry.Tier)"
                $row.Check = Get-PSGPOAuditCheckText -Check "$($entry.Check)"
                # HGPM is the name of HMAD in the format of its audit files: the grid shows the name of today.
                $row.Module = if ($entry.Module -eq 'HGPM') { 'HMAD' } else { $entry.Module }
                $row.Entry = $entry
                $row.SearchText = (@($entry.Account, $entry.Computer, $entry.Server, $entry.Action, $row.Action, $entry.Target, $entry.GpoName, "$($entry.GpoId)", $entry.ObjectName, $entry.ObjectClass, $row.ObjectClass, (Format-PSGPOAuditDetail -Details $entry.Details)) -join ' ').ToLowerInvariant()
                if ($entry.Module -eq 'OADUC') { $row.SearchText += ' oaduc' }
                foreach ($column in $audit.Columns) {
                    if ($column.Failed) { continue }
                    try {
                        $value = "$(& $column.Get $entry)".Trim()
                    } catch {
                        $column.Failed = $true
                        $value = ''
                        Write-PSGPOLogEntry -Level Warning -Source 'Add-ons' -Message "The column $($column.Name) of $($column.Edition) cannot be read: $($_.Exception.GetBaseException().Message) It stays empty." -ErrorRecord $_
                    }
                    $row.($column.Slot) = $value
                    if ($value) { $row.SearchText += ' ' + $value.ToLowerInvariant() }
                }
                $row
            })

        # The lists keep their choice when it is still there.
        $audit.Filling = $true
        try {
            $domain = if ($ui.auditDomainComboBox.SelectedIndex -gt 0) { $audit.Domains[$ui.auditDomainComboBox.SelectedIndex - 1] }
            $action = if ($ui.auditActionComboBox.SelectedIndex -gt 0) { $audit.Actions[$ui.auditActionComboBox.SelectedIndex - 1] }
            $audit.Domains = @($audit.Entries | ForEach-Object { $_.Domain } | Where-Object { $_ } | Sort-Object -Unique)
            $audit.Actions = @($audit.Entries | ForEach-Object { $_.Action } | Where-Object { $_ } | Sort-Object -Unique | Sort-Object { Get-PSGPOAuditActionText -Action $_ })
            $ui.auditDomainComboBox.ItemsSource = [string[]]@(@(Get-PSGPOText 'All the domains') + $audit.Domains)
            $ui.auditDomainComboBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf([string[]]$audit.Domains, [string]$domain) + 1)
            $ui.auditActionComboBox.ItemsSource = [string[]]@(@(Get-PSGPOText 'All the actions') + @($audit.Actions | ForEach-Object { Get-PSGPOAuditActionText -Action $_ }))
            $ui.auditActionComboBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf([string[]]$audit.Actions, [string]$action) + 1)
            # The values of the columns of the add-ons, the newest first.
            foreach ($column in @($audit.Columns | Where-Object ComboBox)) {
                $chosen = if ($column.ComboBox.SelectedIndex -gt 0) { $column.Values[$column.ComboBox.SelectedIndex - 1] }
                $column.Values = @($audit.Rows | ForEach-Object -MemberName $column.Slot | Where-Object { $_ } | Select-Object -Unique)
                $column.ComboBox.ItemsSource = [string[]]@(@($column.All) + $column.Values)
                $column.ComboBox.SelectedIndex = [Math]::Max(0, [array]::IndexOf([string[]]$column.Values, [string]$chosen) + 1)
            }
        } finally {
            $audit.Filling = $false
        }
        Update-AuditGridRow
    }

    # The rows the filters keep: the period, the domain, the action, the values chosen in the lists of
    # the add-ons, the words of the search.
    function Update-AuditGridRow {
        if ($audit.Filling) { return }
        $after = switch ($ui.auditPeriodComboBox.SelectedIndex) {
            0 { [datetime]::UtcNow.AddDays(-1) }
            1 { [datetime]::UtcNow.AddDays(-7) }
            2 { [datetime]::UtcNow.AddDays(-30) }
            default { [datetime]::MinValue }
        }
        $domain = if ($ui.auditDomainComboBox.SelectedIndex -gt 0) { $audit.Domains[$ui.auditDomainComboBox.SelectedIndex - 1] }
        $action = if ($ui.auditActionComboBox.SelectedIndex -gt 0) { $audit.Actions[$ui.auditActionComboBox.SelectedIndex - 1] }
        $words = @("$($ui.auditSearchTextBox.Text)".ToLowerInvariant() -split '\s+' | Where-Object { $_ })
        $values = @(foreach ($column in @($audit.Columns | Where-Object ComboBox)) {
                if ($column.ComboBox.SelectedIndex -gt 0) { [pscustomobject]@{ Slot = $column.Slot; Value = $column.Values[$column.ComboBox.SelectedIndex - 1] } }
            })
        $audit.Shown = [object[]]@(foreach ($row in $audit.Rows) {
                if ($row.Entry.Time.ToUniversalTime() -lt $after) { continue }
                if ($domain -and $row.Entry.Domain -ne $domain) { continue }
                if ($action -and $row.Entry.Action -ne $action) { continue }
                $kept = $true
                foreach ($value in $values) { if ($row.($value.Slot) -cne $value.Value) { $kept = $false; break } }
                foreach ($word in $words) { if (-not $kept) { break }; if (-not $row.SearchText.Contains($word)) { $kept = $false; break } }
                if ($kept) { $row }
            })
        $ui.auditGrid.ItemsSource = $audit.Shown
        $ui.auditGrid.IsVisible = $audit.Shown.Count -gt 0
        $ui.auditEmptyTextBlock.IsVisible = $audit.Shown.Count -eq 0
        $ui.auditEmptyTextBlock.Text = if ($audit.Rows.Count) { Get-PSGPOText 'No change matches the filters.' } else { Get-PSGPOText 'No change in this audit log yet.' }
        $ui.auditSummaryTextBlock.Text = Get-PSGPOText '{0} change(s) shown, {1} in the log' $audit.Shown.Count $audit.Rows.Count
        $ui.auditExportButton.IsEnabled = $audit.Shown.Count -gt 0
        Show-AuditDetail
    }

    function Show-AuditDetail {
        $row = $ui.auditGrid.SelectedItem
        $ui.auditDetailsBorder.IsVisible = $row -is [AvaloniaAuditRow]
        if ($row -isnot [AvaloniaAuditRow]) { return }
        $entry = $row.Entry
        $ui.auditDetailsTitleTextBlock.Text = "$($row.Action) - $($row.Object)"
        $ui.auditDetailsWhoTextBlock.Text = Get-PSGPOText '{0} by {1} from {2}, on {3} ({4})' $row.Time $entry.Account $entry.Computer $(if ($entry.Server) { $entry.Server } else { '-' }) $entry.Domain
        $target = @(
            if ($entry.GpoName) { Get-PSGPOText 'GPO: {0} {1}' $entry.GpoName $(if ($entry.GpoId) { "{$($entry.GpoId.ToString().ToUpperInvariant())}" }) }
            elseif ($entry.ObjectName -and $entry.ObjectClass) { Get-PSGPOText 'Object: {0} ({1})' $entry.ObjectName $row.ObjectClass }
            elseif ($entry.ObjectName) { Get-PSGPOText 'Object: {0}' $entry.ObjectName }
            if ($entry.Target) { Get-PSGPOText 'Target: {0}' $entry.Target }
            Get-PSGPOText 'Action: {0}' $entry.Action
            if ($entry.Check) { Get-PSGPOText 'Check: {0}. {1}' $row.Check (Get-PSGPOAuditCheckText -Check $entry.Check -Reason) }
            if ($entry.Module -eq 'OADUC') { Get-PSGPOText 'Written by OADUC, now part of HMAD.' }
            if ($entry.ImportedBy) { Get-PSGPOText 'Imported by {0}, from {1}' $entry.ImportedBy $entry.ImportedFrom }
        )
        $ui.auditDetailsTargetTextBlock.Text = $target -join [Environment]::NewLine
        $ui.auditDetailsTextBlock.Text = Format-PSGPOAuditDetail -Details $entry.Details
    }

    # A file or folder chosen with the picker of the system; $Done gets its path.
    function Start-AuditPicker {
        param([ValidateSet('Save', 'Folder')] [string]$Mode, [string]$Title, [string]$FileName, [Parameter(Mandatory)] [scriptblock]$Done)
        if (-not $window.StorageProvider) { return }
        if ($Mode -eq 'Folder') {
            $options = [Avalonia.Platform.Storage.FolderPickerOpenOptions]::new()
            $options.AllowMultiple = $false
            $options.Title = $Title
            $audit.Picker.Task = $window.StorageProvider.OpenFolderPickerAsync($options)
        } else {
            $type = [Avalonia.Platform.Storage.FilePickerFileType]::new((Get-PSGPOText 'CSV file'))
            $type.Patterns = [string[]]@('*.csv')
            $options = [Avalonia.Platform.Storage.FilePickerSaveOptions]::new()
            $options.SuggestedFileName = $FileName
            $options.DefaultExtension = 'csv'
            $options.FileTypeChoices = [Avalonia.Platform.Storage.FilePickerFileType[]]@($type)
            $options.Title = $Title
            $audit.Picker.Task = $window.StorageProvider.SaveFilePickerAsync($options)
        }
        $audit.Picker.Done = $Done
        $audit.Picker.Timer = [Avalonia.Threading.DispatcherTimer]::new()
        $audit.Picker.Timer.Interval = [TimeSpan]::FromMilliseconds(100)
        $audit.Picker.Timer.Add_Tick({
                if (-not $audit.Picker.Task.IsCompleted) { return }
                $audit.Picker.Timer.Stop()
                if (-not $audit.Picker.Task.IsCompletedSuccessfully) { return }
                $chosen = $audit.Picker.Task.Result
                if ($chosen -isnot [Avalonia.Platform.Storage.IStorageItem]) { $chosen = @($chosen) | Select-Object -First 1 }
                if ($chosen) { & $audit.Picker.Done $chosen.Path.LocalPath }
            })
        $audit.Picker.Timer.Start()
    }

    # The changes shown, as they are filtered, in a CSV file.
    function Export-AuditShown {
        param([string]$File)
        try {
            $saved = Export-PSGPOAuditLogCsv -Entry @($audit.Shown | ForEach-Object { $_.Entry }) -Path $File
            Set-AuditStatus (Get-PSGPOText '{0} change(s) exported to {1}.' $audit.Shown.Count $saved.FullName)
        } catch {
            Set-AuditStatus (Get-PSGPOText 'Not exported: {0}' $_.Exception.GetBaseException().Message)
        }
    }

    $ui.auditRefreshButton.Add_Click({ Read-AuditLog })
    $ui.auditFolderTextBox.add_KeyDown({ param($source, $e) if ($e.Key -eq [Avalonia.Input.Key]::Enter) { Read-AuditLog } })
    $ui.auditFolderBrowseButton.Add_Click({ Start-AuditPicker -Mode Folder -Title (Get-PSGPOText 'Folder of the audit log') -Done { param($Chosen) $ui.auditFolderTextBox.Text = $Chosen; Read-AuditLog } })
    $ui.auditPeriodComboBox.add_SelectionChanged({ Update-AuditGridRow })
    $ui.auditDomainComboBox.add_SelectionChanged({ Update-AuditGridRow })
    $ui.auditActionComboBox.add_SelectionChanged({ Update-AuditGridRow })
    $ui.auditSearchTextBox.add_PropertyChanged({
            param($source, $e)
            if ($e.Property -eq [Avalonia.Controls.TextBox]::TextProperty) { Update-AuditGridRow }
        })
    $ui.auditGrid.add_SelectionChanged({ Show-AuditDetail })
    $ui.auditExportButton.Add_Click({
            $name = 'AuditLog_{0}.csv' -f [datetime]::Now.ToString('yyyyMMdd-HHmmss', [cultureinfo]::InvariantCulture)
            Start-AuditPicker -Mode Save -Title (Get-PSGPOText 'Export to CSV...') -FileName $name -Done { param($Chosen) Export-AuditShown -File $Chosen }
        })

    # The folder at start: the one given, else the one of the configuration of the domain, read once
    # the window is shown.
    if ($Path) {
        $ui.auditFolderTextBox.Text = $Path
        $ui.subtitleTextBlock.Text = Get-PSGPOText 'What the consoles and the commands changed in the domain - {0}' $Path
        Read-AuditLog
    } elseif ($Directory) {
        $ui.auditFolderTextBox.Text = Get-AuditDefaultFolder
        $ui.subtitleTextBlock.Text = Get-AuditDomainText
        Read-AuditLog
    } else {
        $ui.auditEmptyTextBlock.Text = Get-PSGPOText 'Reading the configuration of the domain...'
        $ui.auditGrid.IsVisible = $false
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                $read = $audit.DomainParameters
                if ($read.Server -or (Get-PSGPOPlatform).DomainName) {
                    try {
                        $audit.Directory = Get-PSGPODirectory @read -ErrorAction Stop -WarningAction SilentlyContinue
                        $ui.auditFolderTextBox.Text = Get-AuditDefaultFolder
                        $ui.subtitleTextBlock.Text = Get-AuditDomainText
                    } catch {
                        $ui.subtitleTextBlock.Text = Get-PSGPOText 'The domain could not be read ({0}): the folder Audit of your backups.' $_.Exception.GetBaseException().Message
                    }
                } else {
                    $ui.subtitleTextBlock.Text = Get-PSGPOText 'No domain: the folder Audit of your backups.'
                }
                $ui.auditFolderTextBox.Text = Get-AuditDefaultFolder
                Read-AuditLog
            }, [Avalonia.Threading.DispatcherPriority]::Background)
    }

    Show-PSGPOWindow -Window $window

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{ Window = $window; Audit = $audit; Export = ${function:Export-AuditShown} } + $ui
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally { $window.Close() }
            })
    }

    Invoke-PSGPOWindowLoop -Window $window -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
