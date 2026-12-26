#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# GUI tests of the one window of HGPM (Start-HGPM), on the sample directories: each test opens the
# real window (-OnShown of Start-PSGPOMainWindow), drives it, then the window closes. Skipped when the
# Avalonia runtime is not installed.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    $Rid = Get-PSGPOAvaloniaRid
    $AvaloniaMissing = -not (Get-PSGPOAvaloniaPath -Rid $Rid)

    BeforeAll {
        # Runs the Avalonia loop until $Until is true or the timeout.
        function Invoke-UiLoop {
            param([scriptblock]$Until = { $false }, [int]$TimeoutMilliseconds = 30000)
            $Frame = [Avalonia.Threading.DispatcherFrame]::new()
            $Timer = [Avalonia.Threading.DispatcherTimer]::new()
            $Timer.Interval = [TimeSpan]::FromMilliseconds(20)
            $Deadline = [DateTime]::UtcNow.AddMilliseconds($TimeoutMilliseconds)
            $Timer.Add_Tick({
                    if ((& $Until) -or [DateTime]::UtcNow -gt $Deadline) {
                        $Timer.Stop()
                        $Frame.Continue = $false
                    }
                }.GetNewClosure())
            $Timer.Start()
            # As the windows do: without it, the timer above may never tick.
            Restore-PSGPOWindowTimer
            [Avalonia.Threading.Dispatcher]::UIThread.PushFrame($Frame)
        }

        function Invoke-Click {
            param($Control)
            $Control.RaiseEvent([Avalonia.Interactivity.RoutedEventArgs]::new([Avalonia.Controls.Button]::ClickEvent))
        }

        function Send-Key {
            param($Control, [Avalonia.Input.Key]$Key, [Avalonia.Input.KeyModifiers]$Modifiers = 'None')
            $KeyEvent = [Avalonia.Input.KeyEventArgs]::new()
            $KeyEvent.RoutedEvent = [Avalonia.Input.InputElement]::KeyDownEvent
            $KeyEvent.Key = $Key
            $KeyEvent.KeyModifiers = $Modifiers
            $KeyEvent.Source = $Control
            $Control.RaiseEvent($KeyEvent)
        }

        # Shows a page as a click on the navigation bar does, and waits for its console.
        function Open-Page {
            param($Ui, [string]$Name)
            & $Ui.ShowPage -Name $Name
            Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
            $Ui.State.Page
        }

        # A language chosen in the header, and the item shown.
        function Select-Language {
            param($Ui, [string]$Name)
            $Ui.mainLanguageComboBox.SelectedItem = @($Ui.mainLanguageComboBox.Items | Where-Object Tag -EQ $Name)[0]
        }

        # A variable of the console of a page, as its handlers find it.
        function Get-PageVariable {
            param($Page, [string]$Name)
            $Page.Module.SessionState.PSVariable.GetValue($Name)
        }

        # No domain: the consoles open on the samples, nothing is read from a real one.
        $script:TestPlatform = Get-PSGPOPlatform
        $script:TestPlatform.DomainName = ''
        $script:TestDirectoryPlatform = Get-PSGPOPlatform
        $script:TestDirectoryPlatform.DomainName = ''
        Mock Get-PSGPOPlatform { $script:TestPlatform }
        Mock Get-PSGPOPlatform { $script:TestDirectoryPlatform }
        Mock Get-PSGPOAdmxStartSource { @{ Path = (Join-Path $PSScriptRoot 'NoAdmx'); UICulture = 'en-US'; CentralStore = @(); StoreProblem = $null } }
    }

    Describe 'Window of Start-HGPM' -Skip:$AvaloniaMissing {
        It 'Has a tool for each console of HGPM' {
            $Pages = @(Get-PSGPOTool | ForEach-Object { $_.Pages })
            foreach ($Command in (Get-Module HGPM).ExportedFunctions.Values | Where-Object Name -Like 'Show-*') {
                $Pages.Command | Should -Contain $Command.Name
            }
            foreach ($Page in $Pages) { Get-Command -Name $Page.Command -Module HGPM -ErrorAction Ignore | Should -Not -BeNullOrEmpty -Because $Page.Command }
            @($Pages.Name | Sort-Object -Unique).Count | Should -Be $Pages.Count
        }

        It 'Opens every tool in the window, without another window, each with its own variables' {
            Start-PSGPOMainWindow -OnShown {
                param($Ui)
                $Names = @(Get-PSGPOTool | ForEach-Object { $_.Pages.Name })
                foreach ($Name in $Names) {
                    $Page = Open-Page $Ui $Name
                    if ($Page.Error) { throw $Page.Error }
                    $Page.Name | Should -Be $Name
                    $Page.State | Should -Be 'Open' -Because $Name
                    @($Ui.State.Pages.Values | Where-Object { $_.Container.IsVisible }).Name | Should -Be $Name -Because 'the page shown is alone'
                    # What the window has once for all.
                    foreach ($Hidden in 'logoImage', 'themeToggleButton', 'statusBar') {
                        $Control = $Page.Scope.Find($Hidden)
                        if ($Control) { $Control.IsVisible | Should -BeFalse -Because "$Hidden of $Name" }
                    }
                }
                @($Ui.State.Pages.Values.Module | Select-Object -Unique).Count | Should -Be $Names.Count
                # The same name in two consoles: two variables.
                [object]::ReferenceEquals((Get-PageVariable $Ui.State.Pages.GpoManager 'subtitleTextBlock'), (Get-PageVariable $Ui.State.Pages.Users 'subtitleTextBlock')) | Should -BeFalse
                Get-Variable -Name 'subtitleTextBlock' -ErrorAction Ignore | Should -BeNullOrEmpty -Because 'nothing of a console is in the window'
            }
            $script:PSGPOHost | Should -BeNullOrEmpty
        }

        It 'Keeps a tool as it was left, and gives the keys to the tool shown only' {
            Start-PSGPOMainWindow -View 'Users' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Users = $Ui.State.Page
                (Get-PageVariable $Users 'searchTextBox').Text = 'Paris'
                $Delegation = Open-Page $Ui 'Delegation'
                $Ui.mainToolList.SelectedItem.Tag | Should -Be 'Delegation'

                # F5 with nothing of the page focused: the delegation reads its domain again, not the users.
                $Before = (Get-PageVariable $Users 'console').Directory
                $null = $Ui.mainToolList.Focus()
                Send-Key $Ui.mainToolList 'F5'
                [object]::ReferenceEquals((Get-PageVariable $Users 'console').Directory, $Before) | Should -BeTrue

                # The navigation bar brings the users back, with the search typed.
                $Ui.mainToolList.SelectedItem = @($Ui.mainToolList.Items | Where-Object Tag -EQ 'Users')[0]
                [object]::ReferenceEquals($Ui.State.Page, $Users) | Should -BeTrue
                (Get-PageVariable $Users 'searchTextBox').Text | Should -Be 'Paris'
                $Users.Container.IsVisible | Should -BeTrue
                $Delegation.Container.IsVisible | Should -BeFalse

                # Ctrl+5: the fifth tool.
                Send-Key $Ui.Window 'D5' 'Control'
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.Name | Should -Be 'Dns'
            }
        }

        It 'Shows the pages of a tool that has several, and the last one seen when it is chosen again' {
            Start-PSGPOMainWindow -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.mainPageBar.IsVisible | Should -BeTrue
                @($Ui.mainPagePanel.Children).Tag | Should -Be @('GpoManager', 'WmiFilter', 'PolicyAnalyzer')
                Invoke-Click @($Ui.mainPagePanel.Children)[1]
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.Name | Should -Be 'WmiFilter'
                @($Ui.mainPagePanel.Children | Where-Object { $_.Classes.Contains('active') }).Tag | Should -Be 'WmiFilter'
                $null = Open-Page $Ui 'Sites'
                $Ui.mainPageBar.IsVisible | Should -BeFalse
                $null = Open-Page $Ui 'Gpo'
                $Ui.State.Page.Name | Should -Be 'WmiFilter'
            }
        }

        It 'Has the status bar of the tool shown' {
            Start-PSGPOMainWindow -View 'Users' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $List = Get-PageVariable $Ui.State.Page 'statusBarList'
                @($Ui.mainStatusList.ItemsSource).Text | Should -Be @($List.ItemsSource).Text
                @($Ui.mainStatusList.ItemsSource).Text | Should -Contain "HGPM $(Get-PSGPOEditionVersion)"
                $List.ItemsSource = @(@($List.ItemsSource)[0])
                @($Ui.mainStatusList.ItemsSource).Count | Should -Be 1 -Because 'it follows the console'
            }
        }

        It 'Says why a tool did not open, and tries again' {
            $script:TestOpenings = 0
            $script:TestDnsManager = ${function:Show-DnsManagerAvalonia}
            Mock Show-DnsManagerAvalonia { $script:TestOpenings++; if ($script:TestOpenings -eq 1) { throw 'The server is not operational.' }; & $script:TestDnsManager }
            Start-PSGPOMainWindow -View 'Dns' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Panel = $Ui.State.Page.Container.Child
                @($Panel.Children)[1].Text | Should -Be 'The server is not operational.'
                $Ui.mainToolList.IsEnabled | Should -BeTrue -Because 'the other tools go on'
                Invoke-Click @($Panel.Children)[2]
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.State | Should -Be 'Open'
            }
        }

        It 'Says what a tool that opens nothing said, in the language of the window' {
            Mock Show-GPOManagerAvalonia {
                Write-Warning 'The domain could not be read: the ticket has expired.'
                Write-Warning 'No ADMX file loaded: the console is not opened. Choose a PolicyDefinitions folder, give -PolicyDefinitions, or install the ADMX files of Windows with Install-PSGPOAdmx (from the package of Microsoft).'
            }
            Start-PSGPOMainWindow -View 'Gpo' -Language 'fr-FR' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Text = @($Ui.State.Page.Container.Child.Children)[1].Text
                $Text | Should -BeLike 'The domain could not be read: the ticket has expired.*Aucun fichier ADMX charg* : la console n''est pas ouverte*'
            }
        }

        It 'Changes the theme of the window, of its tools and of the windows they open, and keeps it' {
            try {
                Start-PSGPOMainWindow -View 'Users' -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    $Before = $Ui.Window.RequestedThemeVariant
                    Invoke-Click $Ui.mainThemeButton
                    $Ui.Window.RequestedThemeVariant | Should -Not -Be $Before
                    (Get-PSGPOUserSetting).Theme | Should -Be "$($Ui.Window.RequestedThemeVariant)"
                    $Other = [Avalonia.Controls.Window]::new()
                    Register-PSGPOThemeWindow -Window $Other
                    $Other.RequestedThemeVariant | Should -Be $Ui.Window.RequestedThemeVariant
                    $Other.Close()
                }
            } finally {
                $script:PSGPOThemeDark = $null
                Set-PSGPOUserSetting -Values @{ Theme = $null } -Confirm:$false
            }
        }

        It 'Follows the theme chosen in another process' {
            try {
                Set-PSGPOUserSetting -Values @{ Theme = 'Light' } -Confirm:$false
                $script:PSGPOThemeDark = $null
                Start-PSGPOMainWindow -View 'Users' -OnShown {
                    param($Ui)
                    "$($Ui.Window.RequestedThemeVariant)" | Should -Be 'Light'
                    Start-Sleep -Milliseconds 50
                    $Settings = Get-PSGPOUserSetting
                    $Settings.Theme = 'Dark'
                    $Settings | ConvertTo-Json | Set-Content -LiteralPath (Get-PSGPOUserSettingPath) -Encoding utf8
                    Invoke-UiLoop -Until { "$($Ui.Window.RequestedThemeVariant)" -eq 'Dark' } -TimeoutMilliseconds 5000
                    "$($Ui.Window.RequestedThemeVariant)" | Should -Be 'Dark'
                }
            } finally {
                $script:PSGPOThemeDark = $null
                Set-PSGPOUserSetting -Values @{ Theme = $null } -Confirm:$false
            }
        }

        It 'Changes the language of every tool: the window again, on the same tool, and kept for the next time' {
            $script:TestSeen = [System.Collections.Generic.List[hashtable]]::new()
            try {
                Start-PSGPOMainWindow -View 'Passwords' -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    $script:TestSeen.Add(@{ Page = $Ui.State.Page.Name; Language = $Ui.State.Language; Tool = @(Get-PSGPOTool)[2].Title; Tab = (Get-PSGPOText 'Password Settings') })
                    if ($script:TestSeen.Count -gt 1) { return }
                    Select-Language $Ui 'fr-FR'
                    # The tool open is closed: asked first.
                    $Ui.mainLanguagePanel.IsVisible | Should -BeTrue
                    $Ui.Window.IsVisible | Should -BeTrue
                    Invoke-Click $Ui.mainLanguageNowButton
                    $Ui.Window.IsVisible | Should -BeFalse
                }
                $script:TestSeen.Count | Should -Be 2
                $script:TestSeen[1].Page | Should -Be 'Passwords'
                $script:TestSeen[0].Tool | Should -Be 'Passwords'
                $script:TestSeen[1].Tool | Should -Be 'Mots de passe'
                $script:TestSeen[1].Tab | Should -Not -Be $script:TestSeen[0].Tab -Because 'the consoles of the directory change too'
                (Get-PSGPOUserSetting).Language | Should -Be 'fr-FR'
            } finally {
                Set-PSGPOUserSetting -Values @{ Language = $null } -Confirm:$false
                $null = Set-PSGPOLanguage -Language 'en-US'
            }
        }

        It 'Keeps what is typed in the tools when the change of language waits for the next start, or is cancelled' {
            try {
                Start-PSGPOMainWindow -View 'WmiFilter' -Language 'en-US' -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    $Name = (Get-PageVariable $Ui.State.Page 'ui').filterNameTextBox
                    $Name.Text = 'Not saved'
                    Select-Language $Ui 'fr-FR'
                    Send-Key $Ui.Window 'D5' 'Control'
                    $Ui.State.Page.Name | Should -Be 'WmiFilter' -Because 'the question comes first'
                    Send-Key $Ui.Window 'Escape'
                    $Ui.mainLanguagePanel.IsVisible | Should -BeFalse
                    $Ui.mainLanguageComboBox.SelectedItem.Tag | Should -Be 'en-US'
                    (Get-PSGPOUserSetting).Language | Should -BeNullOrEmpty
                    Select-Language $Ui 'fr-FR'
                    Invoke-Click $Ui.mainLanguageLaterButton
                    $Ui.Window.IsVisible | Should -BeTrue
                    $Ui.mainLanguageComboBox.SelectedItem.Tag | Should -Be 'en-US' -Because 'it is the language shown'
                    (Get-PSGPOUserSetting).Language | Should -Be 'fr-FR'
                    $Name.Text | Should -Be 'Not saved'
                }
            } finally {
                Set-PSGPOUserSetting -Values @{ Language = $null } -Confirm:$false
            }
        }

        It 'Opens each tool once when two shortcuts come one after the other' {
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                Send-Key $Ui.Window 'D5' 'Control'
                Send-Key $Ui.Window 'D7' 'Control'
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.Name | Should -Be 'Dns' -Because 'one tool opens at a time'
                $Ui.State.Page.State | Should -Be 'Open'
                $Ui.State.Pages.ContainsKey('Sites') | Should -BeFalse
                Send-Key $Ui.Window 'D7' 'Control'
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.Name | Should -Be 'Sites'
                @($Ui.State.Pages.Values | Where-Object State -NE 'Open') | Should -BeNullOrEmpty
            }
        }

        It 'Stays open, on its tool, while an operation writes; the language stays too' {
            Start-PSGPOMainWindow -View 'GpoManager' -Language 'en-US' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Operation = Get-PageVariable $Ui.State.Page 'consoleOperation'
                $Operation.Worker | Should -Not -BeNullOrEmpty -Because 'the console works in the background here'
                $null = Open-Page $Ui 'Audit'
                $Operation.Running = $true
                $Operation.NoCancel = $true
                $Operation.Text = 'Backing up 29 GPO(s)...'
                Select-Language $Ui 'fr-FR'
                Invoke-Click $Ui.mainLanguageNowButton
                $Ui.Window.IsVisible | Should -BeTrue
                $Ui.mainLanguageComboBox.SelectedItem.Tag | Should -Be 'en-US'
                (Get-PSGPOUserSetting).Language | Should -BeNullOrEmpty -Because 'the change was refused'
                Invoke-UiLoop -Until { $Ui.State.Page.Name -eq 'GpoManager' } -TimeoutMilliseconds 5000
                $Ui.State.Page.Name | Should -Be 'GpoManager' -Because 'it says there why the window stays'
                (Get-PageVariable $Ui.State.Page 'operationTextBlock').Text | Should -BeLike 'Backing up 29 GPO(s)...*stays open*'
                # An operation that only reads does not hold it.
                $Operation.NoCancel = $false
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeFalse
            }
        }

        It 'Stays open on the configuration when its changes are not saved' {
            Start-PSGPOMainWindow -View 'Configuration' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                (Get-PageVariable $Ui.State.Page 'configuration').State.Dirty = $true
                $null = Open-Page $Ui 'Audit'
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeTrue
                Invoke-UiLoop -Until { $Ui.State.Page.Name -eq 'Configuration' } -TimeoutMilliseconds 5000
                $Ui.State.Page.Name | Should -Be 'Configuration' -Because 'it says there why the window stays'
            }
        }

        It 'Asks about the changes of the configuration after the operation that kept the window open' {
            Start-PSGPOMainWindow -View 'Configuration' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Config = (Get-PageVariable $Ui.State.Page 'configuration').State
                $Config.Dirty = $true
                $null = Open-Page $Ui 'GpoManager'
                $Operation = Get-PageVariable $Ui.State.Page 'consoleOperation'
                $Operation.Running = $true
                $Operation.NoCancel = $true
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeTrue
                Invoke-UiLoop -Until { -not $Config.CloseAsked } -TimeoutMilliseconds 5000
                $Ui.State.Page.Name | Should -Be 'GpoManager'
                $Operation.Running = $false
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeTrue -Because 'the changes were not asked about yet'
                Invoke-UiLoop -Until { $Ui.State.Page.Name -eq 'Configuration' } -TimeoutMilliseconds 5000
                $Ui.State.Page.Name | Should -Be 'Configuration'
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeFalse
            }
        }

        It 'Says in About the version, where it is installed and where it comes from; Escape closes it' {
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                param($Ui)
                Invoke-Click $Ui.mainAboutButton
                $Ui.mainAboutPanel.IsVisible | Should -BeTrue
                $Ui.mainVersionTextBlock.Text | Should -BeLike "*$(Get-PSGPOEditionVersion)*"
                $Ui.mainPathTextBlock.Text | Should -BeLike "*$((Get-PSGPOModuleVersion).Path)*"
                $Ui.mainSourceLink.NavigateUri | Should -Be ([uri]'https://github.com/JM2K69/PSGPOTools')
                $Ui.mainDocsLink.NavigateUri | Should -Be ([uri]'https://jm2k69.github.io/PSGPOTools/en/')
                (Get-PSGPOMainWindowXaml) | Should -BeLike "*HGPM is a product of the Hardenad community:*NavigateUri='https://hardenad.net/'*"
                Send-Key $Ui.Window 'Escape'
                $Ui.mainAboutPanel.IsVisible | Should -BeFalse
            }
        }

        It 'Has its own status bar on a tool that has none: the computer, its addresses and the version of HGPM, as they are drawn' {
            Start-PSGPOMainWindow -View 'Configuration' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.State | Should -Be 'Open'
                $Ui.Window.UpdateLayout()
                $Drawn = @([Avalonia.VisualTree.VisualExtensions]::GetVisualDescendants($Ui.mainStatusList) | Where-Object { $_ -is [Avalonia.Controls.TextBlock] })
                $Drawn.Count | Should -Be 4
                $Drawn[0].Text | Should -BeLike "$($script:TestPlatform.ComputerName) - *"
                $Drawn[1].Text | Should -Not -BeNullOrEmpty
                $Drawn[2].Text | Should -Be 'Not in a domain'
                $Drawn[3].Text | Should -BeLike 'HGPM *'
            }
        }

        It 'Hides the names of the tools and keeps their icons, and the choice for the next time' {
            Start-PSGPOMainWindow -View 'Users' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Items = @($Ui.mainToolList.Items)
                $Wide = $Ui.mainPageHost.Bounds.Width
                @($Items | Where-Object { $_.Content.Children[1].IsVisible }).Count | Should -Be 10
                [Avalonia.Controls.ToolTip]::GetTip($Ui.mainNavigationButton) | Should -Be 'Hide the names of the tools, keep their icons'

                Invoke-Click $Ui.mainNavigationButton
                $Ui.Window.UpdateLayout()
                @($Items | Where-Object { $_.Content.Children[1].IsVisible }).Count | Should -Be 0
                @($Items | Where-Object { $_.Content.Children[0].IsVisible -and $_.Content.Children[0].Bounds.Width -gt 0 }).Count | Should -Be 10
                $Ui.mainPageHost.Bounds.Width | Should -BeGreaterThan ($Wide + 150) -Because 'the tool has the room of the names'
                [Avalonia.Controls.ToolTip]::GetTip($Items[1]) | Should -BeLike "Users and computers`n*" -Because 'the name is nowhere else'
                $Ui.mainToolList.SelectedItem.Tag | Should -Be 'Users'
                (Get-PSGPOUserSetting).NavigationIconOnly | Should -BeTrue
            }
            Start-PSGPOMainWindow -View 'Users' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Items = @($Ui.mainToolList.Items)
                @($Items | Where-Object { $_.Content.Children[1].IsVisible }).Count | Should -Be 0 -Because 'it was left so'
                Invoke-Click $Ui.mainNavigationButton
                @($Items | Where-Object { $_.Content.Children[1].IsVisible }).Count | Should -Be 10
                [Avalonia.Controls.ToolTip]::GetTip($Items[1]) | Should -Not -BeLike 'Users and computers*'
                (Get-PSGPOUserSetting).NavigationIconOnly | Should -BeFalse
            }
        }

        It 'Sets the timer of Avalonia again before a loop inside another one, whose timers were silent on Linux' {
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                $Dispatcher = [Avalonia.Threading.Dispatcher]::UIThread
                $Private = [System.Reflection.BindingFlags]'NonPublic, Instance'
                $SetTo = [Avalonia.Threading.Dispatcher].GetField('_osTimerSetTo', $Private)
                # As Avalonia leaves it while it runs a job from its timer.
                $SetTo.SetValue($Dispatcher, $null)
                Restore-PSGPOWindowTimer
                $SetTo.GetValue($Dispatcher) | Should -Not -BeNullOrEmpty -Because 'another version of Avalonia has to be looked at when this fails'
            }
        }

        It 'Is the only window of HGPM: each console opens in it, on its page' {
            Mock Start-PSGPOMainWindow { }
            foreach ($Tab in (Get-PSGPOTool).Pages) {
                & $Tab.Console -Language 'fr-FR'
                Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq $Tab.Name -and $Language -eq 'fr-FR' -and $Console.ContainsKey($Tab.Name) } -Because $Tab.Console
            }
            Should -Invoke Start-PSGPOMainWindow -Times 12 -Exactly
        }

        It 'Reads the same domain in the other tools as the command that opened it' {
            Mock Start-PSGPOMainWindow { }
            $Offline = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json')
            Show-UsersAndComputersAvalonia -Directory $Offline -Language 'en-US'
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Users' -and [object]::ReferenceEquals($DomainParameters.Directory, $Offline) -and [object]::ReferenceEquals($Console.Users.Directory, $Offline) }
            Mock Get-PSGPODirectory { throw 'LDAP connection failed' }
            Show-DnsManagerAvalonia -Server 'dc1.contoso.com' -UseSsl -Language 'en-US'
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Dns' -and $DomainParameters.Server -eq 'dc1.contoso.com' -and $DomainParameters.UseSsl -and $Console.Dns.DirectoryError -eq 'LDAP connection failed' }
        }

        It 'Opens a console on the directory of its command, named in the header, and keeps it in another language' {
            $script:TestSeen = [System.Collections.Generic.List[string]]::new()
            $Offline = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json')
            Start-PSGPOMainWindow -View 'Users' -Console @{ Users = @{ Directory = $Offline } } -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $script:TestSeen.Add("$($Ui.State.Language) $($Ui.mainDomainTextBlock.Text) $((Get-PageVariable $Ui.State.Page 'console').Directory.DomainName)")
                if ($script:TestSeen.Count -gt 1) { return }
                Select-Language $Ui 'fr-FR'
                Invoke-Click $Ui.mainLanguageNowButton
            }
            $script:TestSeen | Should -Be @("en-US $($Offline.DomainName) $($Offline.DomainName)", "fr-FR $($Offline.DomainName) $($Offline.DomainName)")
            Set-PSGPOUserSetting -Values @{ Language = $null } -Confirm:$false
        }

        It 'Is opened by Start-HGPM, on the tool asked for, with the domain and the language given' {
            Mock Start-PSGPOMainWindow { }
            Start-HGPM -Language 'fr-FR'
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Gpo' -and $Language -eq 'fr-FR' -and -not $DomainParameters.Count }
            Start-HGPM -View Dns -Server 'dc1.contoso.com' -UseSsl
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Dns' -and $DomainParameters.Server -eq 'dc1.contoso.com' -and $DomainParameters.UseSsl }
            # The language was its first argument.
            Start-HGPM it-IT
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Gpo' -and $Language -eq 'it-IT' }
            { Start-HGPM Nowhere } | Should -Throw "*no tool 'Nowhere'*Gpo, Users*"
            # In English, whatever the language of the session: the count below is of the French ones.
            foreach ($Name in @(Get-PSGPOTool).Name) { { Start-HGPM -View $Name -Language 'en-US' } | Should -Not -Throw }
            # The language chosen last in the window.
            try {
                Set-PSGPOUserSetting -Values @{ Language = 'fr-FR' } -Confirm:$false
                Start-HGPM -View Sites
                Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Sites' -and $Language -eq 'fr-FR' }
            } finally { Set-PSGPOUserSetting -Values @{ Language = $null } -Confirm:$false }
        }
    }
}
