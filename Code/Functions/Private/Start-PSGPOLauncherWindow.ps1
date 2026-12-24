<#
    Private implementation of Start-HGPM: the consoles by group, a line for each one; a click on it
    runs its command in a PowerShell process of its own (Start-PSGPOToolProcess), so several
    consoles can be open at once, each with its own windows and loop, and they stay open once the
    launcher is closed; the line of an open console is disabled until its process ends.

    The search keeps the consoles that have its words (Find-PSGPOLauncherTool); Enter opens the one
    it names best, Escape clears it.

    The language of the launcher can be changed in its window: its texts change at once, the consoles
    opened after are in it, and Start-HGPM starts on it the next time (the settings of the user).

    -OnShown exists for the GUI tests, as for Start-PSGPOManagerWindow: the scriptblock receives a
    hashtable of the named controls and the lines of the consoles (Tiles), runs inside the loop once the window is shown,
    and the window is then closed.
#>

function Start-PSGPOLauncherWindow {
    [CmdletBinding()]
    param(
        # The consoles: hashtables with Command, Group, Title, Description (translated), Keywords and Icon (a name of Resources/Icons): Get-PSGPOLauncherTool.
        [Parameter(Mandatory)]
        [hashtable[]]$Tools,

        # Language of the interface, given to the consoles too.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    Initialize-PSGPOAvaloniaRuntime
    $Language = Set-PSGPOLanguage -Language $Language

    $xaml = ConvertTo-PSGPOLocalizedXaml -Xaml (Get-PSGPOLauncherWindowXaml)
    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse($xaml)
    Set-PSGPOWindowIcon -Window $window
    # The named controls of the window, from its XAML.
    $ui = Get-PSGPOAvaloniaNamedControl -Root $window -Xaml $xaml
    $ui.logoImage.Source = New-PSGPOLogoBitmap
    $ui.aboutLogoImage.Source = $ui.logoImage.Source

    # Theme: the one of the session, the same in every window (PSGPOTheme.ps1).
    Register-PSGPOThemeWindow -Window $window -ToggleText $ui.themeToggleText -ToggleIcon $ui.themeToggleIcon
    $ui.themeToggleButton.Add_Click({ Switch-PSGPOTheme })

    # The consoles by group: an icon and the title, what the console does and its command in the
    # tooltip; the tool is the Tag of the button. Built again in the language chosen.
    # Running: the consoles started, each @{ Tool; Started }.
    $launch = @{ Language = $Language; Running = [System.Collections.Generic.List[hashtable]]::new(); Timer = $null; Match = $null }
    $tiles = [System.Collections.Generic.List[object]]::new()
    function Update-LauncherTile {
        $ui.toolsPanel.Children.Clear()
        $tiles.Clear()
        $groups = @{}
        foreach ($tool in $Tools) {
            if (-not $groups.ContainsKey($tool.Group)) {
                $header = [Avalonia.Controls.TextBlock]::new()
                $header.Text = $tool.Group
                $header.Classes.Add('group')
                $group = [Avalonia.Controls.StackPanel]::new()
                $group.Width = 336
                $group.Margin = [Avalonia.Thickness]::new(0, 0, 24, 20)
                $group.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Top
                $group.Children.Add($header)
                $groups[$tool.Group] = $group
                $ui.toolsPanel.Children.Add($group)
            }

            $icon = [Avalonia.Controls.PathIcon]::new()
            $icon.Data = [Avalonia.Media.Geometry]::Parse((Get-PSGPOIconData -Name $tool.Icon))
            $icon.Margin = [Avalonia.Thickness]::new(0, 0, 12, 0)
            [Avalonia.Controls.DockPanel]::SetDock($icon, [Avalonia.Controls.Dock]::Left)
            $title = [Avalonia.Controls.TextBlock]::new()
            $title.Text = $tool.Title
            $title.VerticalAlignment = [Avalonia.Layout.VerticalAlignment]::Center
            $title.TextTrimming = [Avalonia.Media.TextTrimming]::CharacterEllipsis
            $content = [Avalonia.Controls.DockPanel]::new()
            foreach ($child in $icon, $title) { $content.Children.Add($child) }

            $tile = [Avalonia.Controls.Button]::new()
            $tile.Classes.Add('tool')
            $tile.Content = $content
            $tile.Tag = $tool
            $tile.IsEnabled = -not @($launch.Running | Where-Object { $_.Tool.Command -eq $tool.Command })
            [Avalonia.Controls.ToolTip]::SetTip($tile, "$($tool.Description)`n$($tool.Command)")
            [Avalonia.Automation.AutomationProperties]::SetName($tile, $tool.Title)
            [Avalonia.Automation.AutomationProperties]::SetHelpText($tile, $tool.Description)
            $groups[$tool.Group].Children.Add($tile)
            $tiles.Add($tile)
        }
        Update-LauncherSearch
    }

    # The search: the consoles that have its words, the groups left without one hidden; the console
    # Enter opens is marked.
    function Update-LauncherSearch {
        $text = "$($ui.searchTextBox.Text)".Trim()
        $found = @(Find-PSGPOLauncherTool -Tool $Tools -Text $text)
        $launch.Match = if ($text -and $found) { $found[0].Command } else { $null }
        foreach ($tile in $tiles) {
            $tile.IsVisible = $tile.Tag.Command -in $found.Command
            $tile.Classes.Set('match', $tile.Tag.Command -eq $launch.Match)
        }
        foreach ($group in $ui.toolsPanel.Children) {
            $group.IsVisible = @($group.Children | Where-Object { $_ -is [Avalonia.Controls.Button] -and $_.IsVisible }).Count -gt 0
        }
        $ui.noMatchTextBlock.Text = Get-PSGPOText 'No console matches "{0}".' $text
        $ui.noMatchTextBlock.IsVisible = -not $found
    }

    # A console is started in a PowerShell process of its own (Start-PSGPOToolProcess): its line stays
    # disabled while that process runs, and says why it stopped when it did not open.
    function Show-LauncherProblem {
        param([string]$Text)
        $ui.statusTextBlock.Text = $Text
        $ui.statusTextBlock.IsVisible = $true
    }
    function Set-LauncherTileState {
        param([string]$Command, [bool]$Enabled)
        foreach ($tile in $tiles) { if ($tile.Tag.Command -eq $Command) { $tile.IsEnabled = $Enabled } }
    }
    function Update-LauncherProcess {
        foreach ($entry in @($launch.Running)) {
            if (-not $entry.Started.Process.HasExited) { continue }
            [void]$launch.Running.Remove($entry)
            Set-LauncherTileState -Command $entry.Tool.Command -Enabled $true
            $code = $entry.Started.Process.ExitCode
            if ($code) {
                $problem = Read-PSGPOToolProblem -Path $entry.Started.ProblemPath
                Show-LauncherProblem (Get-PSGPOText '{0} did not open: {1}' $entry.Tool.Command $(if ($problem) { $problem } else { Get-PSGPOText 'its process stopped with the code {0}' $code }))
            }
        }
        if (-not $launch.Running.Count -and $launch.Timer) { $launch.Timer.Stop() }
    }
    function Start-LauncherTool {
        param([hashtable]$Tool)
        $ui.statusTextBlock.IsVisible = $false
        try {
            $started = Start-PSGPOToolProcess -Command $Tool.Command -Language $launch.Language
        } catch {
            Write-PSGPOLogEntry -Level Error -Source 'Launcher' -Message "$($Tool.Command) did not open." -ErrorRecord $_
            Show-LauncherProblem (Get-PSGPOText '{0} did not open: {1}' $Tool.Command $_.Exception.GetBaseException().Message)
            return
        }
        $launch.Running.Add(@{ Tool = $Tool; Started = $started })
        Set-LauncherTileState -Command $Tool.Command -Enabled $false
        if (-not $launch.Timer) {
            $launch.Timer = [Avalonia.Threading.DispatcherTimer]::new()
            $launch.Timer.Interval = [TimeSpan]::FromMilliseconds(500)
            $launch.Timer.Add_Tick({ Update-LauncherProcess })
        }
        $launch.Timer.Start()
    }
    $ui.toolsPanel.AddHandler([Avalonia.Controls.Button]::ClickEvent, [EventHandler[Avalonia.Interactivity.RoutedEventArgs]] {
            param($source, $e)
            $tool = $e.Source.Tag
            if ($tool -isnot [hashtable]) { return }
            $e.Handled = $true
            Start-LauncherTool -Tool $tool
        })
    $ui.searchTextBox.Add_TextChanged({ Update-LauncherSearch })
    $ui.searchTextBox.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Escape -and $ui.searchTextBox.Text) {
                $ui.searchTextBox.Text = ''
                $e.Handled = $true
            } elseif ($e.Key -eq [Avalonia.Input.Key]::Enter -and $launch.Match) {
                $e.Handled = $true
                # A console already open is not opened twice.
                $tile = $tiles | Where-Object { $_.Tag.Command -eq $launch.Match -and $_.IsEnabled } | Select-Object -First 1
                if (-not $tile) { return }
                $ui.searchTextBox.Text = ''
                Start-LauncherTool -Tool $tile.Tag
            }
        })

    # About: the version of HGPM installed and where, PowerShell and the system it runs on, the
    # Hardenad community HGPM comes from, its documentation (in the language of the launcher) and
    # its source code; the links open in the browser of the system.
    $about = Get-PSGPOModuleVersion
    function Update-LauncherAbout {
        $ui.aboutButtonText.Text = Get-PSGPOText 'About HGPM: its version, the Hardenad community'
        # With the add-ons loaded: 0.3.0 + Contoso 0.3.0.1.
        $ui.aboutVersionTextBlock.Text = Get-PSGPOText 'Version {0}' (Get-PSGPOEditionVersion)
        $ui.aboutDescriptionTextBlock.Text = Get-PSGPOText 'The Group Policies, the users and computers, the delegation, the DNS, the DHCP and the sites of Samba AD and Active Directory, on Windows and Linux.'
        $ui.aboutCommunityTextBlock.Text = Get-PSGPOText 'HGPM is a product of the Hardenad community:'
        # A name of domain, not a text to translate.
        $ui.aboutHardenadLink.Content = 'hardenad.net'
        $ui.aboutPathTextBlock.Text = Get-PSGPOText 'Installed in {0}' $about.Path
        $left = @(Get-PSGPOAddOnState | Where-Object State -NE 'Loaded')
        $ui.aboutAddOnTextBlock.Text = @($left | ForEach-Object { Get-PSGPOText 'The add-on {0} {1} is not loaded: {2}' $_.Name $_.Version $_.Reason }) -join "`n"
        $ui.aboutAddOnTextBlock.IsVisible = $left.Count -gt 0
        $ui.aboutRuntimeTextBlock.Text = Get-PSGPOText 'PowerShell {0} on {1}' $PSVersionTable.PSVersion ([System.Runtime.InteropServices.RuntimeInformation]::OSDescription)
        $ui.aboutDocsLink.Content = Get-PSGPOText 'Documentation'
        $ui.aboutDocsLink.NavigateUri = [uri]"https://jm2k69.github.io/PSGPOTools/$(if ("$($launch.Language)" -like 'fr*') { 'fr' } else { 'en' })/"
        $ui.aboutSourceLink.Content = Get-PSGPOText 'Source code'
        $ui.aboutLicenseTextBlock.Text = Get-PSGPOText 'Apache License 2.0'
        $ui.aboutCloseButton.Content = Get-PSGPOText 'Close'
    }
    $ui.aboutButton.Add_Click({ $ui.aboutPanel.IsVisible = $true; $ui.aboutCloseButton.Focus() })
    $ui.aboutCloseButton.Add_Click({ $ui.aboutPanel.IsVisible = $false })
    $window.add_KeyDown({
            param($control, $e)
            if ($e.Key -eq [Avalonia.Input.Key]::Escape -and $ui.aboutPanel.IsVisible) { $ui.aboutPanel.IsVisible = $false; $e.Handled = $true }
        })

    # The language: an item for each one of the module in the menu of its button, in its own language.
    # The texts of the window and of the consoles change with it (those of the tools from Get-PSGPOLauncherTool).
    $languageItems = [System.Collections.Generic.List[object]]::new()
    function Update-LauncherText {
        Update-LauncherAbout
        $ui.languageButton.Content = ([cultureinfo]::GetCultureInfo($launch.Language)).TwoLetterISOLanguageName.ToUpperInvariant()
        [Avalonia.Controls.ToolTip]::SetTip($ui.languageButton, (Get-PSGPOText 'Language of the consoles'))
        foreach ($item in $languageItems) { $item.IsChecked = $item.Tag -eq $launch.Language }
        $ui.themeToggleText.Text = Get-PSGPOText $(if (Get-PSGPOThemeIsDark) { 'Light mode' } else { 'Dark mode' })
        $ui.searchTextBox.Watermark = Get-PSGPOText 'Search a console...'
        $translated = @{}
        foreach ($tool in Get-PSGPOLauncherTool) { $translated[$tool.Command] = $tool }
        foreach ($tool in $Tools) {
            if (-not $translated.ContainsKey($tool.Command)) { continue }
            foreach ($name in 'Group', 'Title', 'Description') { $tool[$name] = $translated[$tool.Command][$name] }
        }
        Update-LauncherTile
    }
    $languageMenu = [Avalonia.Controls.MenuFlyout]::new()
    foreach ($name in Get-PSGPOLanguage) {
        $neutral = ([cultureinfo]::GetCultureInfo($name)).Parent
        $item = [Avalonia.Controls.MenuItem]::new()
        $item.Header = $neutral.TextInfo.ToTitleCase($neutral.NativeName)
        $item.Tag = $name
        $item.ToggleType = [Avalonia.Controls.MenuItemToggleType]::Radio
        $item.Add_Click({
                param($control, $e)
                $chosen = $control.Tag
                if ($chosen -ne $launch.Language) {
                    $launch.Language = Set-PSGPOLanguage -Language $chosen
                    try { Set-PSGPOUserSetting -Values @{ Language = $launch.Language } -Confirm:$false } catch { Write-Verbose "Language not saved: $($_.Exception.Message)" }
                }
                Update-LauncherText
            })
        $languageItems.Add($item)
        $null = $languageMenu.Items.Add($item)
    }
    $ui.languageButton.Flyout = $languageMenu
    Update-LauncherText

    # The consoles keep running once the launcher is closed; it stops looking at them.
    $window.Add_Closed({ if ($launch.Timer) { $launch.Timer.Stop() } })
    Show-PSGPOWindow -Window $window
    # Ready to type the name of a console.
    $null = $ui.searchTextBox.Focus()

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{ Window = $window; Tiles = $tiles; LanguageItems = $languageItems }
        foreach ($controlName in $ui.Keys) { $controls[$controlName] = $ui[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally { $window.Close() }
            })
    }

    Invoke-PSGPOWindowLoop -Window $window -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}

# Starts a console of the launcher in a new PowerShell process: the same pwsh and the same HGPM,
# without the profile, in the language given. Run in the process of the launcher, a console ran in
# its loop, and the handlers of one window found the variables of another: the audit log opened
# beside the GPO console gave it no domain; the launcher closed stopped the GPO console, whose
# window stayed open without its code. Returns Process and ProblemPath, the file where the console
# writes why it did not open.
function Start-PSGPOToolProcess {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Command,
        [Parameter(Mandatory)] [string]$Language
    )

    $module = $MyInvocation.MyCommand.Module
    $manifest = Join-Path $module.ModuleBase "$($module.Name).psd1"
    # The pwsh of this session; pwsh from the Microsoft Store runs from its alias (the files of a
    # package cannot be started from their folder).
    $pwsh = Join-Path $PSHOME $(if ($IsWindows) { 'pwsh.exe' } else { 'pwsh' })
    if (-not (Test-Path -LiteralPath $pwsh -PathType Leaf) -or $PSHOME -match '[\\/]WindowsApps[\\/]') {
        $found = Get-Command -Name 'pwsh' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $found) { throw "pwsh is not found: $pwsh" }
        $pwsh = $found.Source
    }
    $problemPath = Join-Path ([System.IO.Path]::GetTempPath()) "HGPM-launcher-$([guid]::NewGuid().ToString('N')).txt"
    $quote = { param([string]$Text) "'" + $Text.Replace("'", "''") + "'" }
    # A command that can be read in the list of the processes (no encoded command).
    $script = 'Import-Module -Name {0}; & (Get-Module -Name {1}) {{ Invoke-PSGPOLauncherTool @args }} {2} {3} {4}' -f (& $quote $manifest), (& $quote $module.Name), (& $quote $Command), (& $quote $Language), (& $quote $problemPath)

    $info = [System.Diagnostics.ProcessStartInfo]::new($pwsh)
    foreach ($argument in '-NoProfile', '-NoLogo', '-Command', $script) { $info.ArgumentList.Add($argument) }
    $info.UseShellExecute = $false
    # In the home folder: never in a folder deleted since the launcher started, and the folder the
    # launcher was started from is not held while the consoles run (a share can be unmounted).
    if ($HOME -and [System.IO.Directory]::Exists($HOME)) { $info.WorkingDirectory = $HOME }
    # Windows: a console of its own, hidden, so that closing the terminal of the launcher does not
    # close the consoles.
    $info.CreateNoWindow = $true
    $process = [System.Diagnostics.Process]::Start($info)
    Write-Verbose "$Command started in the process $($process.Id)."
    [pscustomobject]@{ Process = $process; ProblemPath = $problemPath }
}

# In the process of a console the launcher started: its command; why it did not open in the
# technical log, and in the file the launcher reads (it then stops with the code 1).
function Invoke-PSGPOLauncherTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Command,
        [Parameter(Mandatory)] [string]$Language,
        [Parameter(Mandatory)] [string]$ProblemPath
    )

    try {
        & $Command -Language $Language
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'Launcher' -Message "$Command did not open." -ErrorRecord $_
        try { [System.IO.File]::WriteAllText($ProblemPath, $_.Exception.GetBaseException().Message) } catch { Write-Verbose "Not written in ${ProblemPath}: $($_.Exception.Message)" }
        exit 1
    }
}

# Why a console did not open, as its process wrote it (the file is then deleted); $null without it.
function Read-PSGPOToolProblem {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()] [string]$Path)

    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    try { "$(Get-Content -LiteralPath $Path -Raw)".Trim() } finally { Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue }
}

# The consoles of the launcher that have every word of a text in their title, their keywords, their
# command or their description, whatever the case and the accents; the one it names best first (a
# title that begins with it, then its title, its keywords, its command, its description). All of
# them, in their order, without text.
function Find-PSGPOLauncherTool {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [hashtable[]]$Tool,
        [AllowEmptyString()] [string]$Text
    )

    $words = @("$Text".Split([char[]]@(), [System.StringSplitOptions]::RemoveEmptyEntries))
    if (-not $words) { return $Tool }
    $compare = [cultureinfo]::InvariantCulture.CompareInfo
    $options = [System.Globalization.CompareOptions]'IgnoreCase, IgnoreNonSpace'
    $rows = foreach ($item in $Tool) {
        $rank = 0
        foreach ($word in $words) {
            $position = $compare.IndexOf($item.Title, $word, $options)
            $wordRank = if ($position -eq 0) { 0 }
                elseif ($position -gt 0) { 1 }
                elseif ($compare.IndexOf("$($item.Keywords)", $word, $options) -ge 0) { 2 }
                elseif ($compare.IndexOf($item.Command, $word, $options) -ge 0) { 3 }
                elseif ($compare.IndexOf("$($item.Description)", $word, $options) -ge 0) { 4 }
                else { -1 }
            if ($wordRank -lt 0) { $rank = -1; break }
            $rank += $wordRank
        }
        if ($rank -ge 0) { [pscustomobject]@{ Tool = $item; Rank = $rank } }
    }
    # Nothing at all without a match, not an empty value.
    foreach ($row in @($rows | Sort-Object -Property Rank -Stable)) { $row.Tool }
}

# The consoles of the launcher by group, their texts in the language of the interface. A new console
# is one more entry here. Keywords: what an administrator types in the search beside the title (the
# console of Windows, an acronym), in no language.
function Get-PSGPOLauncherTool {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    @{
        Command     = 'Show-GPOManagerAvalonia'
        Group       = Get-PSGPOText 'Group Policies'
        Title       = Get-PSGPOText 'Group Policy Management'
        Description = Get-PSGPOText 'The GPOs of the domain, their links, settings, delegation and backups'
        Keywords    = 'GPO GPMC gpmc.msc link'
        Icon        = 'organization'
    }
    @{
        Command     = 'Show-PolicyAnalyzerAvalonia'
        Group       = Get-PSGPOText 'Group Policies'
        Title       = Get-PSGPOText 'Policy Analyzer'
        Description = Get-PSGPOText 'GPOs and the security baselines of Microsoft compared setting by setting, as in the Security Compliance Toolkit'
        Keywords    = 'GPO baseline SCT compare'
        Icon        = 'table-search'
    }
    @{
        Command     = 'Show-WmiFilterCreatorAvalonia'
        Group       = Get-PSGPOText 'Group Policies'
        Title       = Get-PSGPOText 'WMI Filter Creator'
        Description = Get-PSGPOText 'Build, check and test WMI filters from ready-made queries, then export them to .mof'
        Keywords    = 'GPO WQL mof'
        Icon        = 'filter'
    }
    @{
        Command     = 'Show-UsersAndComputersAvalonia'
        Group       = Get-PSGPOText 'Directory'
        Title       = Get-PSGPOText 'Users and Computers'
        Description = Get-PSGPOText 'The users, groups, computers and organizational units of the domain'
        Keywords    = 'ADUC dsa.msc OU LAPS account group member'
        Icon        = 'people'
    }
    @{
        Command     = 'Show-DelegationAvalonia'
        Group       = Get-PSGPOText 'Directory'
        Title       = Get-PSGPOText 'Delegation and Roles'
        Description = Get-PSGPOText 'The roles of the domain, who holds them and where, the tasks delegated and their drift'
        Keywords    = 'RBAC role rights permission ACL tier'
        Icon        = 'shield'
    }
    @{
        Command     = 'Show-PSOManagerAvalonia'
        Group       = Get-PSGPOText 'Directory'
        Title       = Get-PSGPOText 'Password Settings'
        Description = Get-PSGPOText 'The fine-grained password policies (PSO) and the ones a user or a group gets'
        Keywords    = 'PSO password policy ADAC'
        Icon        = 'key'
    }
    @{
        Command     = 'Show-DirectoryEditorAvalonia'
        Group       = Get-PSGPOText 'Directory'
        Title       = Get-PSGPOText 'Directory Editor'
        Description = Get-PSGPOText 'Every entry of the forest and its attributes, in every naming context, as ADSI Edit shows them'
        Keywords    = 'ADSI Edit adsiedit.msc LDAP attribute schema'
        Icon        = 'code'
    }
    @{
        Command     = 'Show-DnsManagerAvalonia'
        Group       = Get-PSGPOText 'Network'
        Title       = Get-PSGPOText 'DNS Manager'
        Description = Get-PSGPOText 'The DNS zones of the domain integrated in Active Directory and their records'
        Keywords    = 'DNS dnsmgmt.msc zone record'
        Icon        = 'globe'
    }
    @{
        Command     = 'Show-DhcpManagerAvalonia'
        Group       = Get-PSGPOText 'Network'
        Title       = Get-PSGPOText 'DHCP'
        Description = Get-PSGPOText 'The DHCP servers of Windows, Kea and ISC dhcpd: their scopes, leases, reservations and options'
        Keywords    = 'DHCP dhcpmgmt.msc Kea ISC scope lease reservation'
        Icon        = 'server'
    }
    @{
        Command     = 'Show-SitesAndServicesAvalonia'
        Group       = Get-PSGPOText 'Network'
        Title       = Get-PSGPOText 'Sites and Services'
        Description = Get-PSGPOText 'The sites of the forest, their subnets, the site links and the replication of the domain controllers'
        Keywords    = 'dssite.msc site subnet replication'
        Icon        = 'location'
    }
    @{
        Command     = 'Show-AuditLogAvalonia'
        Group       = Get-PSGPOText 'Audit and settings'
        Title       = Get-PSGPOText 'Audit Log'
        Description = Get-PSGPOText 'What the consoles and the commands changed in the domain: who, when, from where, on which GPO or object'
        Keywords    = 'audit log history SIEM'
        Icon        = 'book'
    }
    @{
        Command     = 'Show-ConfigurationAvalonia'
        Group       = Get-PSGPOText 'Audit and settings'
        Title       = Get-PSGPOText 'Configuration'
        Description = Get-PSGPOText 'The settings of HGPM for the domain: the new GPOs, the approval workflow, the backups, the audit log, the passwords'
        Keywords    = 'settings Configuration.psd1'
        Icon        = 'settings'
    }
}
