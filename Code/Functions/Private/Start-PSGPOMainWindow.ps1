<#
    Private implementation of Start-HGPM: the one window of HGPM. A navigation bar gives its tools
    (Get-PSGPOTool); each one opens in the window the first time it is chosen, with the console its
    own command opens (Open-PSGPOConsole), and stays as it was left when another one is chosen: the
    selection, a search, what is typed and not saved. The header has the domain, the fields of the
    add-ons, the language and the theme, for every tool; the status bar is the one of the tool shown.

    A tool that cannot open says why in its page, with Retry; the others go on. Another language
    makes the window again, on the same tool: the texts of a console are those of when it opened.

    -OnShown exists for the GUI tests, as for the other windows: the scriptblock receives a
    hashtable of the named controls, of the state and of the functions, runs inside the loop once
    the window is shown, and the window is then closed.
#>

function Start-PSGPOMainWindow {
    [CmdletBinding()]
    param(
        # The tool shown first (Get-PSGPOTool: its name, or the name of one of its pages).
        [string]$View = 'Gpo',

        # Server, Credential, UseSsl: given to the consoles.
        [hashtable]$DomainParameters = @{},

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Start-HGPM gives the one of the user.
        [string]$Language = 'en-US',

        # The parameters of the console of a page, by the name of the page: the ones its command was
        # given (Show-PSGPOConsolePage), instead of those of the domain.
        [hashtable]$Console = @{},

        # An error of a tool closes the window and is thrown (the GUI tests).
        [switch]$StopOnError,

        [scriptblock]$OnShown
    )

    if ($script:PSGPOHost) { throw 'The window of HGPM is already open in this session.' }
    Initialize-PSGPOAvaloniaRuntime
    $script:PSGPODnsPartitionAdvice.Clear()
    $script:PSGPODnsPartitionLater.Clear()

    $next = @{ View = $View; Language = $Language }
    while ($next) {
        $next = Show-PSGPOMainWindow -View $next.View -Language $next.Language -DomainParameters $DomainParameters -Console $Console -StopOnError:$StopOnError -OnShown $OnShown
        foreach ($given in $Console.Values) { $given.Remove('OnShown') }
    }
}

# The window, until it is closed. Returns what to show next: $null, or the tool and the language
# when the language is changed.
function Show-PSGPOMainWindow {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$View, [string]$Language, [hashtable]$DomainParameters, [hashtable]$Console = @{}, [switch]$StopOnError, [scriptblock]$OnShown)

    $Language = Set-PSGPOLanguage -Language $Language

    $mainXaml = Get-PSGPOMainWindowXaml
    $mainWindow = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $mainXaml))
    Set-PSGPOWindowIcon -Window $mainWindow
    $mainUi = Get-PSGPOAvaloniaNamedControl -Root $mainWindow -Xaml $mainXaml
    $mainUi.mainLogoImage.Source = New-PSGPOLogoBitmap
    $mainUi.mainAboutLogoImage.Source = $mainUi.mainLogoImage.Source

    # Pages: the pages opened, by name; Page: the one shown; Next: what to show once closed.
    $main = @{
        Tools = @(Get-PSGPOTool); Pages = @{}; Page = $null; LastPage = @{}; Next = $null; Navigating = $false; KeySent = $false; Opening = $null; Error = $null
        Language = $Language; StatusItems = @(); IconOnly = $false; DnsCheck = $null; DnsWorker = $null; DnsCopy = $null
    }
    $script:PSGPOHost = @{ Window = $mainWindow; Building = $null; Field = $null; State = $main }

    # The theme of HGPM, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $mainWindow -ToggleText $mainUi.mainThemeText -ToggleIcon $mainUi.mainThemeIcon
    $mainUi.mainThemeButton.Add_Click({ Switch-PSGPOTheme })

    # The domain: the one asked for, else the one of this computer.
    $mainPlatform = Get-PSGPOPlatform
    $mainDirectory = @(@($Console.Values | ForEach-Object { $_.Directory }) | Where-Object { $_ -and -not $_.IsDemonstration })[0]
    $mainUi.mainDomainTextBlock.Text = if ($mainDirectory) { $mainDirectory.DomainName } elseif ($DomainParameters.Server) { $DomainParameters.Server } elseif ($mainPlatform.DomainName) { $mainPlatform.DomainName } else { Get-PSGPOText 'No domain: the sample directory' }
    if ($mainUi.mainDomainTextBlock.Text) { $mainWindow.Title = "HGPM - $($mainUi.mainDomainTextBlock.Text)" }

    # The fields the add-ons give (their hook ConsoleField): a label and a box each, once for every
    # tool. The value typed goes to the add-on (its Set) when Enter is pressed or the box is left; its
    # error is said below, in red, and the box shows the value the add-on keeps.
    $mainFields = @{ Boxes = [System.Collections.Generic.List[object]]::new(); Errors = [ordered]@{} }
    function Read-PSGPOAddOnField {
        param([Parameter(Mandatory)] $Box)
        $field = $Box.Tag
        try { $Box.Text = "$(& $field.Get)" } catch { Write-PSGPOLogEntry -Level Warning -Source 'Add-ons' -Message "The field $($field.Name) of $($field.Edition) cannot be read: $($_.Exception.GetBaseException().Message)" }
    }
    function Submit-PSGPOAddOnField {
        param([Parameter(Mandatory)] $Box)
        $field = $Box.Tag
        $key = "$($field.Edition) $($field.Name)"
        $value = "$($Box.Text)".Trim()
        try {
            if ($value -ne "$(& $field.Get)") { $null = & $field.Set $value }
            $Box.ClearValue([Avalonia.Controls.TextBox]::BorderBrushProperty)
            $mainFields.Errors.Remove($key)
        } catch {
            $Box.BorderBrush = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
            $mainFields.Errors[$key] = "$($field.Label): $($_.Exception.GetBaseException().Message)"
            # Kept in the technical log, to find its cause afterwards.
            Write-PSGPOLogEntry -Level Error -Source 'Add-ons' -Message $mainFields.Errors[$key]
        }
        $mainUi.addOnFieldErrorTextBlock.Text = @($mainFields.Errors.Values) -join "`n"
        $mainUi.addOnFieldErrorTextBlock.IsVisible = $mainFields.Errors.Count -gt 0
        Read-PSGPOAddOnField -Box $Box
    }
    foreach ($mainField in @(Get-PSGPOAddOnConsoleField)) {
        $mainFieldLabel = [Avalonia.Controls.TextBlock]::new()
        $mainFieldLabel.Text = $mainField.Label
        $mainFieldLabel.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        $mainFieldLabel.Margin = [Avalonia.Thickness]::new(0, 0, 8, 0)
        $mainFieldBox = [Avalonia.Controls.TextBox]::new()
        $mainFieldBox.Name = "addOnField$($mainField.Name)"
        $mainFieldBox.Tag = $mainField
        $mainFieldBox.MaxWidth = $mainField.Width
        $mainFieldBox.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        [Avalonia.Automation.AutomationProperties]::SetName($mainFieldBox, $mainField.Label)
        if ($mainField.Placeholder) { $mainFieldBox.Watermark = $mainField.Placeholder }
        if ($mainField.ToolTip) { [Avalonia.Controls.ToolTip]::SetTip($mainFieldBox, $mainField.ToolTip) }
        Read-PSGPOAddOnField -Box $mainFieldBox
        $mainFieldBox.Add_KeyDown({ param($control, $keyArgs) if ($keyArgs.Key -eq [Avalonia.Input.Key]::Enter) { Submit-PSGPOAddOnField -Box $control } })
        $mainFieldBox.Add_LostFocus({ param($control) Submit-PSGPOAddOnField -Box $control })
        # The width asked for, or what the header has left when it is less: the box is never cut. An
        # empty control of that width asks for it, and the box takes what it gets.
        $mainFieldWidth = [Avalonia.Controls.Border]::new()
        $mainFieldWidth.Width = $mainField.Width
        $mainFieldLine = [Avalonia.Controls.Grid]::new()
        $mainFieldLine.ColumnDefinitions = [Avalonia.Controls.ColumnDefinitions]::Parse('Auto,*')
        $mainFieldLine.Margin = [Avalonia.Thickness]::new(0, 1, 16, 1)
        $mainFieldLine.Children.Add($mainFieldLabel)
        foreach ($mainFieldPart in $mainFieldWidth, $mainFieldBox) {
            [Avalonia.Controls.Grid]::SetColumn($mainFieldPart, 1)
            $mainFieldLine.Children.Add($mainFieldPart)
        }
        $mainUi.addOnFieldPanel.Children.Add($mainFieldLine)
        $mainFields.Boxes.Add($mainFieldBox)
    }
    $mainUi.addOnFieldPanel.IsVisible = $mainFields.Boxes.Count -gt 0
    $script:PSGPOHost.Field = @{ addOnFieldPanel = $mainUi.addOnFieldPanel; AddOnFields = $mainFields; SubmitAddOnField = ${function:Submit-PSGPOAddOnField} }
    foreach ($mainFieldBox in $mainFields.Boxes) { $script:PSGPOHost.Field[$mainFieldBox.Name] = $mainFieldBox }

    # The navigation bar: an icon and a title per tool.
    foreach ($tool in $main.Tools) {
        $icon = [Avalonia.Controls.PathIcon]::new()
        $icon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $tool.Icon))
        $title = [Avalonia.Controls.TextBlock]::new()
        $title.Text = $tool.Title
        $title.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        $line = [Avalonia.Controls.StackPanel]::new()
        $line.Orientation = [Avalonia.Layout.Orientation]::Horizontal
        $line.Spacing = 12
        $line.MinHeight = 20
        $line.Children.Add($icon)
        $line.Children.Add($title)
        $item = [Avalonia.Controls.ListBoxItem]::new()
        $item.Content = $line
        $item.Tag = $tool.Name
        $item.Padding = [Avalonia.Thickness]::new(16, 10)
        [Avalonia.Automation.AutomationProperties]::SetName($item, $tool.Title)
        $null = $mainUi.mainToolList.Items.Add($item)
    }

    # The names of the tools shown, or their icons alone: their name is then in their tooltip.
    function Set-PSGPONavigation {
        param([bool]$IconOnly)
        $main.IconOnly = $IconOnly
        foreach ($item in $mainUi.mainToolList.Items) {
            $tool = @($main.Tools | Where-Object Name -EQ $item.Tag)[0]
            $item.Content.Children[1].IsVisible = -not $IconOnly
            [Avalonia.Controls.ToolTip]::SetTip($item, $(if ($IconOnly) { "$($tool.Title)`n$($tool.Tip)" } else { $tool.Tip }))
        }
        $mainUi.mainToolList.Width = if ($IconOnly) { 52 } else { 236 }
        $text = if ($IconOnly) { Get-PSGPOText 'Show the names of the tools' } else { Get-PSGPOText 'Hide the names of the tools, keep their icons' }
        [Avalonia.Controls.ToolTip]::SetTip($mainUi.mainNavigationButton, $text)
        [Avalonia.Automation.AutomationProperties]::SetName($mainUi.mainNavigationButton, $text)
    }
    Set-PSGPONavigation -IconOnly ([bool](Get-PSGPOUserSetting).NavigationIconOnly)
    $mainUi.mainNavigationButton.Add_Click({
            Set-PSGPONavigation -IconOnly (-not $main.IconOnly)
            # Kept for the next time.
            try { Set-PSGPOUserSetting -Values @{ NavigationIconOnly = $main.IconOnly } -Confirm:$false } catch { Write-Verbose "Navigation bar not saved: $($_.Exception.Message)" }
        })

    # The status bar of the page shown, else the last one with the version of HGPM.
    function Update-PSGPOStatus {
        $list = if ($main.Page -and $main.Page.Scope) { $main.Page.Scope.Find('statusBarList') }
        if ($list -and @($list.ItemsSource).Count) { $main.StatusItems = @($list.ItemsSource) }
        $mainUi.mainStatusList.ItemsSource = @($main.StatusItems)
    }

    # The tool of a page and the page, from the name of a tool (the page seen last) or of a page.
    function Find-PSGPOPage {
        param([string]$Name)
        foreach ($tool in $main.Tools) {
            foreach ($page in $tool.Pages) { if ($page.Name -eq $Name -and $tool.Name -ne $Name) { return @{ Tool = $tool; Page = $page } } }
            if ($tool.Name -eq $Name) {
                $last = $main.LastPage[$tool.Name]
                $page = @($tool.Pages | Where-Object { $_.Name -eq $last })[0]
                return @{ Tool = $tool; Page = $(if ($page) { $page } else { $tool.Pages[0] }) }
            }
        }
        throw "No tool '$Name' in HGPM."
    }

    # Shows a tool or one of its pages; its console opens in it the first time.
    function Show-PSGPOPage {
        param([Parameter(Mandatory)] [string]$Name)
        # One console opens at a time.
        if ($script:PSGPOHost.Building -or $main.Opening) { return }
        $found = Find-PSGPOPage -Name $Name
        $entry = $main.Pages[$found.Page.Name]
        if (-not $entry) {
            $container = [Avalonia.Controls.Border]::new()
            # It gets the keys of its console when nothing in it has them.
            $container.Focusable = $true
            $container.FocusAdorner = $null
            $entry = @{ Name = $found.Page.Name; Tool = $found.Tool; Page = $found.Page; Container = $container; Scope = $null; Module = $null; State = 'New'; Error = $null }
            $main.Pages[$entry.Name] = $entry
            $mainUi.mainPageHost.Children.Add($container)
        }
        $main.Page = $entry
        $main.LastPage[$found.Tool.Name] = $entry.Name
        foreach ($other in $main.Pages.Values) { $other.Container.IsVisible = [object]::ReferenceEquals($other, $entry) }

        # The navigation bar and the pages of the tool.
        $main.Navigating = $true
        try { $mainUi.mainToolList.SelectedItem = @($mainUi.mainToolList.Items | Where-Object Tag -EQ $found.Tool.Name)[0] } finally { $main.Navigating = $false }
        $mainUi.mainPagePanel.Children.Clear()
        $mainUi.mainPageBar.IsVisible = $found.Tool.Pages.Count -gt 1
        if ($found.Tool.Pages.Count -gt 1) {
            foreach ($page in $found.Tool.Pages) {
                $button = [Avalonia.Controls.Button]::new()
                $button.Content = $page.Title
                $button.Tag = $page.Name
                if ($page.Name -eq $entry.Name) { $button.Classes.Add('active') }
                $button.Add_Click({ param($control) Show-PSGPOPage -Name $control.Tag })
                $mainUi.mainPagePanel.Children.Add($button)
            }
        }
        if ($entry.State -eq 'New') { Open-PSGPOPageConsole -Entry $entry } else { $null = $entry.Container.Focus() }
        Update-PSGPOStatus
    }

    # A text in the page of a tool: what it is doing, or why it did not open.
    function Set-PSGPOPageText {
        param([hashtable]$Entry, [string]$Text, [string]$Detail, [switch]$Retry)
        $panel = [Avalonia.Controls.StackPanel]::new()
        $panel.Spacing = 12
        $panel.MaxWidth = 720
        $panel.Margin = [Avalonia.Thickness]::new(24)
        $panel.HorizontalAlignment = [Avalonia.Layout.HorizontalAlignment]::Center
        $panel.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
        $title = [Avalonia.Controls.TextBlock]::new()
        $title.Text = $Text
        $title.FontSize = 16
        $title.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
        $title.TextAlignment = [Avalonia.Media.TextAlignment]::Center
        $panel.Children.Add($title)
        if ($Detail) {
            $block = [Avalonia.Controls.SelectableTextBlock]::new()
            $block.Text = $Detail
            $block.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
            $block.Foreground = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
            $panel.Children.Add($block)
        }
        if ($Retry) {
            $button = [Avalonia.Controls.Button]::new()
            $button.Content = Get-PSGPOText 'Retry'
            $button.HorizontalAlignment = [Avalonia.Layout.HorizontalAlignment]::Center
            $button.Tag = $Entry
            $button.Add_Click({ param($control) Open-PSGPOPageConsole -Entry $control.Tag })
            $panel.Children.Add($button)
        }
        $Entry.Container.Child = $panel
    }

    # Opens the console of a page. Posted, so that the page says what it waits for meanwhile.
    function Open-PSGPOPageConsole {
        param([Parameter(Mandatory)] [hashtable]$Entry)
        $Entry.State = 'Opening'
        Set-PSGPOPageText -Entry $Entry -Text (Get-PSGPOText 'Reading the domain...')
        $mainUi.mainToolList.IsEnabled = $false
        $mainUi.mainPageBar.IsEnabled = $false
        $main.Opening = $Entry
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                $opening = $main.Opening
                $script:PSGPOHost.Building = $opening
                try {
                    $given = $Console[$opening.Page.Name]
                    if ($given) {
                        $given.Language = $main.Language
                        $command = 'Open-PSGPOConsole'
                        $parameters = @{ Name = $opening.Page.Console; Parameter = $given }
                    } else {
                        $command = Get-Command -Name $opening.Page.Command
                        $parameters = @{ Language = $main.Language }
                        foreach ($name in $DomainParameters.Keys) { if ($command.Parameters.ContainsKey($name)) { $parameters[$name] = $DomainParameters[$name] } }
                    }
                    # What the command says at the console is not for the terminal of the window: it is
                    # for its page when it opens nothing (no ADMX file, a domain that cannot be read).
                    $warnings = @()
                    $null = & $command @parameters -WarningAction SilentlyContinue -WarningVariable warnings
                    if (-not $opening.Scope) {
                        $why = @($warnings | ForEach-Object { Get-PSGPOText "$_" })
                        throw $(if ($why.Count) { $why -join "`n" } else { Get-PSGPOText '{0} opened nothing.' $opening.Page.Command })
                    }
                    $opening.State = 'Open'
                    $list = $opening.Scope.Find('statusBarList')
                    if ($list) {
                        $list.Tag = $opening.Name
                        $list.add_PropertyChanged({
                                param($control, $e)
                                if ($e.Property -eq [Avalonia.Controls.ItemsControl]::ItemsSourceProperty -and $main.Page -and $main.Page.Name -eq $control.Tag) { Update-PSGPOStatus }
                            })
                    }
                } catch {
                    $opening.State = 'New'
                    $opening.Scope = $null
                    $opening.Error = $_
                    $opening.Container.Styles.Clear()
                    Write-PSGPOLogEntry -Level Error -Source 'HGPM' -Message "$($opening.Page.Command) did not open." -ErrorRecord $_
                    Set-PSGPOPageText -Entry $opening -Text (Get-PSGPOText 'This tool did not open.') -Detail $_.Exception.GetBaseException().Message -Retry
                    if ($StopOnError) { $main.Error = $_ }
                } finally {
                    $script:PSGPOHost.Building = $null
                    $main.Opening = $null
                    $mainUi.mainToolList.IsEnabled = $true
                    $mainUi.mainPageBar.IsEnabled = $true
                }
                if ($main.Error) { $mainWindow.Close(); return }
                Update-PSGPOStatus
                $null = $opening.Container.Focus()
                if ($opening.State -eq 'Open') { Start-PSGPODnsPartitionCheck }
            }, [Avalonia.Threading.DispatcherPriority]::Background)
    }

    # The DNS partitions without a domain of reference (PSGPODnsPartitionAdvice.ps1): read once, in
    # the background, when the first tool is open, and nothing is said when they cannot be. The
    # domain is the one of the window; none with the sample directory.
    function Start-PSGPODnsPartitionCheck {
        if ($main.DnsCheck) { return }
        $main.DnsCheck = if ($DomainParameters.Server) { "$($DomainParameters.Server)" } else { "$($mainPlatform.DomainName)" }
        if (-not $main.DnsCheck) { $main.DnsCheck = 'None'; return }
        # The window made again in another language: what it said before.
        if ($script:PSGPODnsPartitionAdvice.ContainsKey($main.DnsCheck)) { Show-PSGPODnsPartitionAdvice; return }
        if (-not $OnShown) { $main.DnsWorker = New-PSGPOWindowWorker }
        Start-PSGPOWindowOperation -Worker $main.DnsWorker -Language $main.Language -ArgumentList $DomainParameters -ScriptBlock {
            param([hashtable]$DomainParameters)
            Get-PSGPODnsPartitionAdvice -DomainParameters $DomainParameters
        } -Done {
            param($Result)
            $script:PSGPODnsPartitionAdvice[$main.DnsCheck] = @($Result)[0]
            Stop-PSGPODnsPartitionCheck
            Show-PSGPODnsPartitionAdvice
        } -Failed {
            param($Problem)
            Stop-PSGPODnsPartitionCheck
            Write-PSGPOLogEntry -Level Warning -Source 'DNS' -Message "The DNS partitions of $($main.DnsCheck) were not checked: $($Problem.Exception.GetBaseException().Message)"
        }
    }
    function Stop-PSGPODnsPartitionCheck {
        if (-not $main.DnsWorker) { return }
        # It does not wait for a domain controller that does not answer.
        Remove-PSGPOWindowWorker -Worker $main.DnsWorker
        $main.DnsWorker = $null
    }
    function Show-PSGPODnsPartitionAdvice {
        $advice = $script:PSGPODnsPartitionAdvice[$main.DnsCheck]
        if (-not $advice -or $script:PSGPODnsPartitionLater.Contains($main.DnsCheck)) { return }
        $mainUi.mainDnsTextBlock.Text = Get-PSGPOText 'The DNS partitions of {0} ({1}) have no domain of reference for their permissions (msDS-SDReferenceDomain): Samba leaves it out when it makes a domain. A domain controller of Windows then refuses new DNS names there. An enterprise administrator runs this command once, in another PowerShell window:' $advice.DomainName ($advice.Partitions -join ', ')
        $mainUi.mainDnsCommandTextBlock.Text = $advice.Command
        $mainUi.mainDnsBanner.IsVisible = $true
    }
    function Hide-PSGPODnsPartitionAdvice {
        [void]$script:PSGPODnsPartitionLater.Add($main.DnsCheck)
        $mainUi.mainDnsBanner.IsVisible = $false
    }
    $mainUi.mainDnsCopyButton.Add_Click({
            # A desktop without a clipboard: the command can still be selected in the banner.
            try { $main.DnsCopy = $mainWindow.Clipboard.SetTextAsync($mainUi.mainDnsCommandTextBlock.Text); $mainUi.mainDnsCopyButton.Content = Get-PSGPOText 'Copied' }
            catch { Write-PSGPOLogEntry -Level Warning -Source 'HGPM' -Message "The command was not copied: $($_.Exception.GetBaseException().Message)" }
        })
    $mainUi.mainDnsLaterButton.Add_Click({ Hide-PSGPODnsPartitionAdvice })
    $mainUi.mainDnsNeverButton.Add_Click({
            Set-PSGPODnsPartitionDeclined -DomainName $script:PSGPODnsPartitionAdvice[$main.DnsCheck].DomainName -Confirm:$false
            Hide-PSGPODnsPartitionAdvice
        })

    $mainUi.mainToolList.add_SelectionChanged({
            if ($main.Navigating) { return }
            $item = $mainUi.mainToolList.SelectedItem
            if ($item) { Show-PSGPOPage -Name $item.Tag }
        })

    # The keys: Escape closes About, or the question about the language; Ctrl+1 to Ctrl+0 show a tool; F5 or Ctrl+F while nothing of the
    # page has the focus go to it.
    $mainWindow.add_KeyDown({
            param($control, $e)
            if ($e.Handled -or $main.KeySent) { return }
            if ($mainUi.mainLanguagePanel.IsVisible) {
                if ($e.Key -eq [Avalonia.Input.Key]::Escape) { Restore-PSGPOLanguage; $e.Handled = $true }
                return
            }
            if ($e.Key -eq [Avalonia.Input.Key]::Escape -and $mainUi.mainAboutPanel.IsVisible) { $mainUi.mainAboutPanel.IsVisible = $false; $e.Handled = $true; return }
            if ($e.KeyModifiers -eq [Avalonia.Input.KeyModifiers]::Control -and "$($e.Key)" -match '^(D|NumPad)(\d)$') {
                $index = ([int]$Matches[2] + 9) % 10
                if ($index -lt $main.Tools.Count) { Show-PSGPOPage -Name $main.Tools[$index].Name; $e.Handled = $true }
                return
            }
            if (-not $main.Page -or $main.Page.State -ne 'Open' -or $e.Key -notin [Avalonia.Input.Key]::F5, [Avalonia.Input.Key]::F) { return }
            for ($source = $e.Source; $source; $source = $source.Parent) { if ([object]::ReferenceEquals($source, $main.Page.Container)) { return } }
            $copy = [Avalonia.Input.KeyEventArgs]::new()
            $copy.RoutedEvent = [Avalonia.Input.InputElement]::KeyDownEvent
            $copy.Key = $e.Key
            $copy.KeyModifiers = $e.KeyModifiers
            $main.KeySent = $true
            try { $main.Page.Container.RaiseEvent($copy) } finally { $main.KeySent = $false }
            $e.Handled = $copy.Handled
        })

    # The language: an item for each one of the module, in its own language, kept for the next time.
    foreach ($name in Get-PSGPOLanguage) {
        $neutral = ([cultureinfo]::GetCultureInfo($name)).Parent
        $item = [Avalonia.Controls.ComboBoxItem]::new()
        $item.Content = $neutral.TextInfo.ToTitleCase($neutral.NativeName)
        $item.Tag = $name
        $null = $mainUi.mainLanguageComboBox.Items.Add($item)
        if ($name -eq $main.Language) { $mainUi.mainLanguageComboBox.SelectedItem = $item }
    }
    $mainUi.mainLanguageComboBox.add_SelectionChanged({
            $chosen = "$($mainUi.mainLanguageComboBox.SelectedItem.Tag)"
            if (-not $chosen -or $chosen -eq $main.Language) { return }
            if ($script:PSGPOHost.Building -or $main.Opening) { Restore-PSGPOLanguage; return }
            # The tools open are closed: what is typed in them and not saved goes with them.
            if (@($main.Pages.Values | Where-Object State -EQ 'Open').Count) {
                $mainUi.mainLanguagePanel.IsVisible = $true
                $null = $mainUi.mainLanguageCancelButton.Focus()
            } else {
                Switch-PSGPOLanguage
            }
        })
    $mainUi.mainLanguageNowButton.Add_Click({ $mainUi.mainLanguagePanel.IsVisible = $false; Switch-PSGPOLanguage })
    $mainUi.mainLanguageLaterButton.Add_Click({
            Save-PSGPOLanguage -Name "$($mainUi.mainLanguageComboBox.SelectedItem.Tag)"
            Restore-PSGPOLanguage
        })
    $mainUi.mainLanguageCancelButton.Add_Click({ Restore-PSGPOLanguage })
    function Save-PSGPOLanguage {
        param([string]$Name)
        try { Set-PSGPOUserSetting -Values @{ Language = $Name } -Confirm:$false } catch { Write-Verbose "Language not saved: $($_.Exception.Message)" }
    }
    # The window again, in the language chosen, on the tool shown.
    function Switch-PSGPOLanguage {
        $chosen = "$($mainUi.mainLanguageComboBox.SelectedItem.Tag)"
        $main.Next = @{ Language = $chosen; View = $(if ($main.Page) { $main.Page.Name } else { $main.Tools[0].Name }) }
        $mainWindow.Close()
        # A tool that waits (the central store being written, changes not saved) keeps it open.
        if ($mainWindow.IsVisible) { Restore-PSGPOLanguage; return }
        Save-PSGPOLanguage -Name $chosen
    }
    function Restore-PSGPOLanguage {
        $mainUi.mainLanguagePanel.IsVisible = $false
        $main.Next = $null
        $mainUi.mainLanguageComboBox.SelectedItem = @($mainUi.mainLanguageComboBox.Items | Where-Object Tag -EQ $main.Language)[0]
    }

    # About: the version, where it is installed, the add-ons left out, PowerShell and the system.
    $mainModule = Get-PSGPOModuleVersion
    $mainUi.mainVersionTextBlock.Text = Get-PSGPOText 'Version {0}' (Get-PSGPOEditionVersion)
    $mainUi.mainPathTextBlock.Text = Get-PSGPOText 'Installed in {0}' $mainModule.Path
    $mainLeft = @(Get-PSGPOAddOnState | Where-Object State -NE 'Loaded')
    $mainUi.mainAddOnTextBlock.Text = @($mainLeft | ForEach-Object { Get-PSGPOText 'The add-on {0} {1} is not loaded: {2}' $_.Name $_.Version $_.Reason }) -join "`n"
    $mainUi.mainAddOnTextBlock.IsVisible = $mainLeft.Count -gt 0
    $mainUi.mainRuntimeTextBlock.Text = Get-PSGPOText 'PowerShell {0} on {1}' $PSVersionTable.PSVersion ([System.Runtime.InteropServices.RuntimeInformation]::OSDescription)
    $mainUi.mainDocsLink.NavigateUri = [uri]"https://jm2k69.github.io/PSGPOTools/$(if ("$Language" -like 'fr*') { 'fr' } else { 'en' })/"
    $mainUi.mainAboutButton.Add_Click({ $mainUi.mainAboutPanel.IsVisible = $true; $null = $mainUi.mainAboutCloseButton.Focus() })
    $mainUi.mainAboutCloseButton.Add_Click({ $mainUi.mainAboutPanel.IsVisible = $false })

    # A tool that keeps the window open (it writes, or its changes are not saved): it is the one
    # shown, with why.
    $mainWindow.add_Closing({
            [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                    if (-not $mainWindow.IsVisible) { return }
                    Restore-PSGPOLanguage
                    $writing = @($main.Pages.Values | Where-Object {
                            $operation = if ($_.Module) { $_.Module.SessionState.PSVariable.GetValue('consoleOperation') }
                            $operation -and $operation.Running -and $operation.NoCancel
                        })[0]
                    if ($writing) {
                        Show-PSGPOPage -Name $writing.Name
                        # The configuration asked in its own page, which is not shown: it asks again.
                        $settings = if ($main.Pages.ContainsKey('Configuration') -and $main.Pages['Configuration'].Module) { $main.Pages['Configuration'].Module.SessionState.PSVariable.GetValue('configuration') }
                        if ($settings) { $settings.State.CloseAsked = $false }
                    }
                    elseif ($main.Pages.ContainsKey('Configuration')) { Show-PSGPOPage -Name 'Configuration' }
                }, [Avalonia.Threading.DispatcherPriority]::Background)
        })

    # The version of HGPM first: the consoles add the domain once they are open.
    # In an array of their class: wrapped by Select-Object, the bindings found nothing in them.
    $main.StatusItems = [AvaloniaStatusItem[]](@(Get-PSGPOStatusBarItem -Platform $mainPlatform | Select-Object -First 3) + @(Get-PSGPOVersionStatusItem))

    try {
        Show-PSGPOWindow -Window $mainWindow
        Show-PSGPOPage -Name $View

        $onShownState = @{ Error = $null }
        if ($OnShown) {
            $controls = @{ Window = $mainWindow; State = $main; Host = $script:PSGPOHost; ShowPage = ${function:Show-PSGPOPage} }
            foreach ($controlName in $mainUi.Keys) { $controls[$controlName] = $mainUi[$controlName] }
            foreach ($controlName in $script:PSGPOHost.Field.Keys) { $controls[$controlName] = $script:PSGPOHost.Field[$controlName] }
            [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                    try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally { if ($mainWindow.IsVisible) { $mainWindow.Close() } }
                }, [Avalonia.Threading.DispatcherPriority]::Background)
        }
        Invoke-PSGPOWindowLoop -Window $mainWindow -KeepOpenOnError:(-not $OnShown -and -not $StopOnError)
        if ($onShownState.Error) { throw $onShownState.Error }
        if ($main.Error) { throw $main.Error }
    } finally {
        $script:PSGPOHost = $null
        Stop-PSGPODnsPartitionCheck
        # The modules of the pages are not of this session: nothing of them is left.
        foreach ($entry in $main.Pages.Values) { if ($entry.Module) { Remove-Module -ModuleInfo $entry.Module -Force -ErrorAction Ignore } }
    }
    $main.Next
}
