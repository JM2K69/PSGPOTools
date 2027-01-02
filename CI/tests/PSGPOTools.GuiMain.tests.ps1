#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# GUI tests of the one window of HMAD (Start-HMAD), on the sample directories: each test opens the
# real window (-OnShown of Start-PSGPOMainWindow), drives it, then the window closes. Skipped when the
# Avalonia runtime is not installed.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HMAD' 'HMAD.psd1'
    Get-Module HMAD | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HMAD {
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
        # The pages do not see a mock of Get-PSGPODirectory (they have their own copy of the functions of
        # the module), but it finds this one.
        Mock New-PSGPOLdapConnection { throw 'No domain is read by these tests.' }
        Mock Get-PSGPOAdmxStartSource { @{ Path = (Join-Path $PSScriptRoot 'NoAdmx'); UICulture = 'en-US'; CentralStore = @(); StoreProblem = $null } }
    }

    Describe 'Window of Start-HMAD' -Skip:$AvaloniaMissing {
        It 'Has a tool for each console of HMAD' {
            $Pages = @(Get-PSGPOTool | ForEach-Object { $_.Pages })
            foreach ($Command in (Get-Module HMAD).ExportedFunctions.Values | Where-Object Name -Like 'Show-*') {
                $Pages.Command | Should -Contain $Command.Name
            }
            foreach ($Page in $Pages) { Get-Command -Name $Page.Command -Module HMAD -ErrorAction Ignore | Should -Not -BeNullOrEmpty -Because $Page.Command }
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
                @($Ui.mainStatusList.ItemsSource).Text | Should -Contain "HMAD $(Get-PSGPOEditionVersion)"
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
                $Ui.mainSourceLink.NavigateUri | Should -Be ([uri]'https://github.com/JM2K69/HMAD')
                $Ui.mainDocsLink.NavigateUri | Should -Be ([uri]'https://jm2k69.github.io/HMAD/en/')
                (Get-PSGPOMainWindowXaml) | Should -BeLike "*HMAD is a product of the Hardenad community:*NavigateUri='https://hardenad.net/'*"
                Send-Key $Ui.Window 'Escape'
                $Ui.mainAboutPanel.IsVisible | Should -BeFalse
            }
        }

        It 'Recommends the repair of the DNS partitions in a banner, that Later closes for every language' {
            $script:Shown = [System.Collections.Generic.List[string]]::new()
            Mock Get-PSGPODnsPartitionAdvice { @{ DomainName = 'hardenbox.labo'; Partitions = @('DomainDnsZones', 'ForestDnsZones'); Command = "Repair-PSGPODnsPartition -Server $($DomainParameters.Server)" } }
            Mock Set-PSGPOUserSetting { }
            # The console of the audit log asks for this domain too: refused (BeforeAll), it opens all the same.
            Start-PSGPOMainWindow -View 'Audit' -DomainParameters @{ Server = 'dc.hardenbox.labo' } -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.mainDnsBanner.IsVisible } -TimeoutMilliseconds $(if ($script:Shown.Count -lt 2) { 30000 } else { 1500 })
                $script:Shown.Add("$($Ui.State.Language) $($Ui.mainDnsBanner.IsVisible)")
                if ($script:Shown.Count -eq 1) {
                    $Ui.mainDnsTextBlock.Text | Should -BeLike '*hardenbox.labo (DomainDnsZones, ForestDnsZones)*msDS-SDReferenceDomain*'
                    $Ui.mainDnsCommandTextBlock.Text | Should -Be 'Repair-PSGPODnsPartition -Server dc.hardenbox.labo'
                    # Still there in the window made again in another language, without another reading.
                    Select-Language $Ui 'fr-FR'
                    Invoke-Click $Ui.mainLanguageNowButton
                } elseif ($script:Shown.Count -eq 2) {
                    $Ui.mainDnsTextBlock.Text | Should -BeLike 'Les partitions DNS de hardenbox.labo*'
                    Invoke-Click $Ui.mainDnsLaterButton
                    $Ui.mainDnsBanner.IsVisible | Should -BeFalse
                    Select-Language $Ui 'en-US'
                    Invoke-Click $Ui.mainLanguageNowButton
                }
            }
            $script:Shown | Should -Be @('en-US True', 'fr-FR True', 'en-US False')
            Should -Invoke Get-PSGPODnsPartitionAdvice -Times 1 -Exactly
            Should -Invoke Set-PSGPOUserSetting -Times 0 -Exactly -ParameterFilter { $Values.ContainsKey('DnsPartitionDeclined') }
        }

        It 'Never recommends the repair of the DNS partitions again when asked, nor when they cannot be read' {
            Mock Get-PSGPODnsPartitionAdvice { @{ DomainName = 'hardenbox.labo'; Partitions = @('DomainDnsZones'); Command = 'Repair-PSGPODnsPartition' } }
            Mock Set-PSGPOUserSetting { }
            Start-PSGPOMainWindow -View 'Audit' -DomainParameters @{ Server = 'dc.hardenbox.labo' } -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.mainDnsBanner.IsVisible }
                Invoke-Click $Ui.mainDnsNeverButton
                $Ui.mainDnsBanner.IsVisible | Should -BeFalse
            }
            Should -Invoke Set-PSGPOUserSetting -Times 1 -Exactly -ParameterFilter { $Values.DnsPartitionDeclined -contains 'hardenbox.labo' }

            $script:Asked = 0
            Mock Get-PSGPODnsPartitionAdvice { $script:Asked++; throw 'No domain controller answers.' }
            Mock Write-PSGPOLogEntry { }
            Start-PSGPOMainWindow -View 'Audit' -DomainParameters @{ Server = 'dc.hardenbox.labo' } -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $script:Asked }
                Invoke-UiLoop -TimeoutMilliseconds 200
                $Ui.mainDnsBanner.IsVisible | Should -BeFalse
                $Ui.State.Page.State | Should -Be 'Open'
            }
            Should -Invoke Write-PSGPOLogEntry -Times 1 -Exactly -ParameterFilter { $Source -eq 'DNS' -and $Message -like '*No domain controller answers.*' }

            # The sample directory: there is no domain to read.
            Start-PSGPOMainWindow -View 'Audit' -OnShown { param($Ui) Invoke-UiLoop -Until { $Ui.State.DnsCheck } }
            $script:Asked | Should -Be 1
        }

        It 'Checks no DNS partition for a directory read from a file, on a computer in a domain' {
            $script:Asked = 0
            Mock Get-PSGPODnsPartitionAdvice { $script:Asked++ }
            Mock Write-PSGPOLogEntry { }
            $Before = $script:TestPlatform.DomainName
            $script:TestPlatform.DomainName = 'hardenbox.labo'
            try {
                $File = Import-PSGPODirectory -Path (Join-Path (Split-Path (Get-Module HMAD).Path) 'Samples' 'UsersAndComputers.sample.json')
                Start-PSGPOMainWindow -View 'Audit' -DomainParameters @{ Directory = $File } -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.DnsCheck }
                    $Ui.State.DnsCheck | Should -Be 'None' -Because 'the directory is not the domain of the computer'
                }
            } finally { $script:TestPlatform.DomainName = $Before }
            $script:Asked | Should -Be 0
            Should -Invoke Write-PSGPOLogEntry -Times 0 -Exactly -ParameterFilter { $Source -eq 'DNS' }
        }

        It 'Has its own status bar on a tool that has none: the computer, its addresses and the version of HMAD, as they are drawn' {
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
                $Drawn[3].Text | Should -BeLike 'HMAD *'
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

        It 'Runs the timers of a window opened by a block that waited for the input' {
            Initialize-PSGPOAvaloniaRuntime
            $Dispatcher = [Avalonia.Threading.Dispatcher]::UIThread
            $Flags = [System.Reflection.BindingFlags]'Instance, NonPublic'
            $Seen = @{ Opened = $false; Ticks = 0 }
            $Window = [Avalonia.Controls.Window]::new()
            # Due before any timer the window starts: nothing in the loop changes the timer due first. Not
            # $Timer: its block would find the one of Invoke-UiLoop.
            $Ticking = [Avalonia.Threading.DispatcherTimer]::new()
            $Ticking.Interval = [TimeSpan]::FromMilliseconds(100)
            $Ticking.Add_Tick({ $Seen.Ticks++; if ($Seen.Ticks -eq 3) { $Ticking.Stop(); $Window.Close() } })
            # Another thread wakes the loop after 5 s: with its timers lost, it would never end.
            $Rescue = [Avalonia.Threading.DispatcherTimer]::new()
            $Rescue.Interval = [TimeSpan]::FromMilliseconds(1)
            $Late = [System.Threading.CancellationTokenSource]::new()
            $null = $Late.Token.Register([System.Action][System.Delegate]::CreateDelegate([System.Action], $Rescue, 'Start'))
            try {
                $Window.Show()
                Invoke-UiLoop -TimeoutMilliseconds 500
                # Above the input: run at once, whatever waits (on Windows, the message of Post itself).
                $Dispatcher.Post([System.Action] { $Seen.Opened = $true; if ($Window.IsVisible) { Invoke-PSGPOWindowLoop -Window $Window } }, [Avalonia.Threading.DispatcherPriority]::Normal)
                $Ticking.Start()
                $Late.CancelAfter(5000)
                $Clock = [System.Diagnostics.Stopwatch]::StartNew()
                # What Avalonia does for the blocks that waited for the input.
                $Dispatcher.GetType().GetField('_dueTimeForBackgroundProcessing', $Flags).SetValue($Dispatcher, [long]0)
                $Dispatcher.GetType().GetMethod('OnOSTimer', $Flags).Invoke($Dispatcher, $null)
                $Seen.Opened | Should -BeTrue
                $Seen.Ticks | Should -Be 3
                $Clock.ElapsedMilliseconds | Should -BeLessThan 4000 -Because 'the timers wake the loop up, not the mouse'
            } finally {
                $Ticking.Stop()
                $Late.Dispose()
                $Rescue.Stop()
                if ($Window.IsVisible) { $Window.Close() }
            }
        }

        It 'Leaves nothing in memory of a window that is closed: neither its tool nor the worker of it' {
            $script:TestClosed = [System.Collections.Generic.List[hashtable]]::new()
            foreach ($Number in 1..3) {
                Start-PSGPOMainWindow -View 'GpoManager' -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    $Ui.State.Page.State | Should -Be 'Open'
                    $Worker = (Get-PageVariable $Ui.State.Page 'consoleOperation').Worker
                    # HMAD imported in the worker: it is that copy of the module which could stay. The
                    # import calls the window now and then, as in the timer of an operation.
                    Invoke-UiLoop -Until { Start-Sleep -Milliseconds 0; $Worker.Handle.IsCompleted } -TimeoutMilliseconds 120000
                    $Worker.Handle.IsCompleted | Should -BeTrue
                    $script:TestClosed.Add(@{
                            Window = [System.WeakReference]::new($Ui.Window)
                            Page   = [System.WeakReference]::new($Ui.State.Page.Module)
                            Worker = [System.WeakReference]::new($Worker.Runspace)
                        })
                }
            }
            $script:PSGPOThemeWindows.Count | Should -Be 0 -Because 'the theme is for the windows open'
            (Get-Module HMAD).NestedModules | Should -BeNullOrEmpty -Because 'the module of a page goes with its window'

            # The first one: PowerShell itself can hold the last one until its next command.
            $First = $script:TestClosed[0]
            for ($Attempt = 0; $Attempt -lt 20 -and @($First.Values | Where-Object IsAlive).Count; $Attempt++) {
                [GC]::Collect()
                [GC]::WaitForPendingFinalizers()
                Start-Sleep -Milliseconds 50
            }
            foreach ($Name in 'Window', 'Page', 'Worker') { $First[$Name].IsAlive | Should -BeFalse -Because "$Name of a window closed" }
        }

        It 'Is the only window of HMAD: each console opens in it, on its page' {
            Mock Start-PSGPOMainWindow { }
            foreach ($Tab in (Get-PSGPOTool).Pages) {
                & $Tab.Console -Language 'fr-FR'
                Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq $Tab.Name -and $Language -eq 'fr-FR' -and $Console.ContainsKey($Tab.Name) } -Because $Tab.Console
            }
            Should -Invoke Start-PSGPOMainWindow -Times 12 -Exactly
        }

        It 'Reads the same domain in the other tools as the command that opened it' {
            Mock Start-PSGPOMainWindow { }
            $Offline = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json')
            Show-UsersAndComputersAvalonia -Directory $Offline -Language 'en-US'
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Users' -and [object]::ReferenceEquals($DomainParameters.Directory, $Offline) -and [object]::ReferenceEquals($Console.Users.Directory, $Offline) }
            Mock Get-PSGPODirectory { throw 'LDAP connection failed' }
            Show-DnsManagerAvalonia -Server 'dc1.contoso.com' -UseSsl -Language 'en-US'
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Dns' -and $DomainParameters.Server -eq 'dc1.contoso.com' -and $DomainParameters.UseSsl -and $Console.Dns.DirectoryError -eq 'LDAP connection failed' }
        }

        It 'Opens a console on the directory of its command, named in the header, and keeps it in another language' {
            $script:TestSeen = [System.Collections.Generic.List[string]]::new()
            $Offline = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json')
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

        It 'Is opened by Start-HMAD, on the tool asked for, with the domain and the language given' {
            Mock Start-PSGPOMainWindow { }
            Start-HMAD -Language 'fr-FR'
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Gpo' -and $Language -eq 'fr-FR' -and -not $DomainParameters.Count }
            Start-HMAD -View Dns -Server 'dc1.contoso.com' -UseSsl
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Dns' -and $DomainParameters.Server -eq 'dc1.contoso.com' -and $DomainParameters.UseSsl }
            # The language was its first argument.
            Start-HMAD it-IT
            Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Gpo' -and $Language -eq 'it-IT' }
            { Start-HMAD Nowhere } | Should -Throw "*no tool 'Nowhere'*Gpo, Users*"
            # In English, whatever the language of the session: the count below is of the French ones.
            foreach ($Name in @(Get-PSGPOTool).Name) { { Start-HMAD -View $Name -Language 'en-US' } | Should -Not -Throw }
            # The language chosen last in the window.
            try {
                Set-PSGPOUserSetting -Values @{ Language = 'fr-FR' } -Confirm:$false
                Start-HMAD -View Sites
                Should -Invoke Start-PSGPOMainWindow -Times 1 -Exactly -ParameterFilter { $View -eq 'Sites' -and $Language -eq 'fr-FR' }
            } finally { Set-PSGPOUserSetting -Values @{ Language = $null } -Confirm:$false }
        }
    }

    Describe 'Fields of the add-ons in the window of Start-HMAD' -Skip:$AvaloniaMissing {
        BeforeAll {
            # An add-on that asks for a ticket, and refuses a change of the domain without it.
            function Add-TestField {
                param([hashtable[]]$Field)
                Add-PSGPOAddOnItem -Name 'HMAD.Contoso' -Version '1.0' -Contract 1 -State Loaded -ConsoleField @($Field | ForEach-Object { ConvertTo-PSGPOAddOnConsoleField -Field $_ }) -BeforeChange {
                    if (-not $global:PSGPOTestTicket) { throw 'Type the ticket of the change first.' }
                }
            }
            $TicketField = @{
                Name = 'Ticket'; Label = @{ 'en-US' = 'Ticket'; 'fr-FR' = 'Billet' }; Placeholder = 'CHG0000000'; ToolTip = 'The ticket of the change'
                Get = { $global:PSGPOTestTicket }
                Set = { param($Value) if ($Value -and $Value -notmatch '^CHG\d+$') { throw "'$Value' is not a ticket." }; $global:PSGPOTestTicket = $Value }
            }
            # The header as wide as it is in a window of that width. Not the window itself: a desktop of Linux
            # keeps it at the size of its screen.
            function Set-TestWidth {
                param($Ui, [int]$Width)
                $Header = $Ui.mainDomainPanel.Parent
                $Header.Width = $Width - 32
                $Ui.Window.UpdateLayout()
                $Header.Bounds.Width | Should -Be ($Width - 32)
            }
            $OtherField = @{ Name = 'Team'; Label = 'Team'; Get = { 'Paris' }; Set = { param($Value) throw "No team '$Value'." } }
        }

        BeforeEach {
            $global:PSGPOTestTicket = ''
            $script:PSGPOAddOn = @{ Searched = $true; Found = @(); Loaded = $true; Items = [System.Collections.Generic.List[object]]::new(); Logo = @{} }
        }

        AfterAll {
            $script:PSGPOAddOn = @{ Searched = $false; Found = @(); Loaded = $false; Items = [System.Collections.Generic.List[object]]::new(); Logo = @{} }
            Remove-Variable -Name PSGPOTestTicket -Scope Global -ErrorAction SilentlyContinue
        }

        It 'Draws nothing when no add-on gives a field' {
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                param($Ui)
                $Ui.Window.UpdateLayout()
                $Ui.addOnFieldPanel.IsVisible | Should -BeFalse
                $Ui.addOnFieldPanel.Children.Count | Should -Be 0
                $Ui.addOnFieldErrorTextBlock.IsVisible | Should -BeFalse
                @($Ui.AddOnFields.Boxes).Count | Should -Be 0
                $Ui.mainDomainPanel.Bounds.Height | Should -BeLessThan 34 -Because 'the header keeps its height'
            }
        }

        It 'Shows a field in every tool, the value typed in one holds for all of them' {
            Add-TestField $TicketField
            $Domain = [GPOToolsLdapDirectory]::new('hardenbox.labo', 'DC=hardenbox,DC=labo', 'dc1.hardenbox.labo', 'Samba AD')
            Start-PSGPOMainWindow -View 'Users' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Box = $Ui.addOnFieldTicket
                $Box.Watermark | Should -Be 'CHG0000000'
                [Avalonia.Controls.ToolTip]::GetTip($Box) | Should -Be 'The ticket of the change'
                [Avalonia.Automation.AutomationProperties]::GetName($Box) | Should -Be 'Ticket'
                { $Domain.AssertWritable() } | Should -Throw '*Type the ticket of the change first.*'

                # Typed in Users and computers, sent with Enter.
                $Box.Text = ' CHG0001 '
                Send-Key $Box 'Enter'
                $global:PSGPOTestTicket | Should -Be 'CHG0001'
                $Box.Text | Should -Be 'CHG0001'
                foreach ($Name in @(Get-PSGPOTool | ForEach-Object { $_.Pages.Name })) {
                    $Page = Open-Page $Ui $Name
                    $Page.State | Should -Be 'Open' -Because $Name
                    $Ui.Window.UpdateLayout()
                    $Box.IsEffectivelyVisible | Should -BeTrue -Because $Name
                    $Box.Bounds.Width | Should -Be 160 -Because $Name
                    $Box.Text | Should -Be 'CHG0001' -Because $Name
                    $Page.Scope.Find('addOnFieldPanel') | Should -BeNullOrEmpty -Because "$Name does not draw it again"
                }
                { $Domain.AssertWritable() } | Should -Not -Throw
            }
        }

        It 'Sends the value when the field is left, for another tool too' {
            Add-TestField $TicketField
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $null = $Ui.addOnFieldTicket.Focus()
                $Ui.addOnFieldTicket.Text = 'CHG0002'
                $null = $Ui.mainAboutButton.Focus()
                $global:PSGPOTestTicket | Should -Be 'CHG0002'

                $null = $Ui.addOnFieldTicket.Focus()
                $Ui.addOnFieldTicket.Text = 'CHG0003'
                # Ctrl+2 from the field: Users and computers.
                Send-Key $Ui.addOnFieldTicket 'D2' 'Control'
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.State.Page.Name | Should -Be 'Users'
                $global:PSGPOTestTicket | Should -Be 'CHG0003'
            }
        }

        It 'Says the error of the add-on in red, each field its own, and shows the value the add-on keeps' {
            $global:PSGPOTestTicket = 'CHG0001'
            Add-TestField $TicketField, $OtherField
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                $Ui.addOnFieldTicket.Text | Should -Be 'CHG0001'
                $Ui.addOnFieldTicket.Text = 'oops'
                & $Ui.SubmitAddOnField -Box $Ui.addOnFieldTicket
                $Ui.addOnFieldErrorTextBlock.IsVisible | Should -BeTrue
                $Ui.addOnFieldErrorTextBlock.Text | Should -Be "Ticket: 'oops' is not a ticket."
                "$($Ui.addOnFieldErrorTextBlock.Foreground)" | Should -Be '#ffd13438'
                "$($Ui.addOnFieldTicket.BorderBrush)" | Should -Be '#ffd13438'
                $Ui.addOnFieldTicket.Text | Should -Be 'CHG0001' -Because 'the box shows the value the add-on keeps'
                $global:PSGPOTestTicket | Should -Be 'CHG0001'

                $Ui.addOnFieldTeam.Text = 'Lyon'
                & $Ui.SubmitAddOnField -Box $Ui.addOnFieldTeam
                $Ui.addOnFieldErrorTextBlock.Text | Should -Be "Ticket: 'oops' is not a ticket.`nTeam: No team 'Lyon'."
                $Ui.addOnFieldTicket.Text = 'CHG0002'
                & $Ui.SubmitAddOnField -Box $Ui.addOnFieldTicket
                $Ui.addOnFieldErrorTextBlock.Text | Should -Be "Team: No team 'Lyon'."
                "$($Ui.addOnFieldTicket.BorderBrush)" | Should -Not -Be '#ffd13438'
                & $Ui.SubmitAddOnField -Box $Ui.addOnFieldTeam
                $Ui.addOnFieldErrorTextBlock.IsVisible | Should -BeFalse
            }
        }

        It 'Opens with an add-on whose value cannot be read' {
            Add-TestField @{ Name = 'Broken'; Label = 'Broken'; Get = { throw 'no value here' }; Set = { param($Value) } }
            Start-PSGPOMainWindow -View 'Audit' -OnShown {
                param($Ui)
                $Ui.addOnFieldBroken.Text | Should -BeNullOrEmpty
                & $Ui.SubmitAddOnField -Box $Ui.addOnFieldBroken
                $Ui.addOnFieldErrorTextBlock.Text | Should -Be 'Broken: no value here'
            }
        }

        It 'Keeps the fields whole at the smallest size of the window, in <Language>' -ForEach @{ Language = 'en-US' }, @{ Language = 'fr-FR' } {
            $script:TestPlatform.DomainName = 'hardenbox.labo'
            try {
                Add-TestField $TicketField, $OtherField, @{ Name = 'Wide'; Label = 'A label that is long enough'; Width = 400; Get = { 'x' }; Set = { param($Value) } }
                Start-PSGPOMainWindow -View 'Audit' -Language $Language -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    $Header = $Ui.mainDomainPanel.Parent
                    # Where a control is in the header.
                    $Place = { param($Control) $Corner = [Avalonia.VisualExtensions]::TranslatePoint($Control, [Avalonia.Point]::new(0, 0), $Header); [Avalonia.Rect]::new($Corner, $Control.Bounds.Size) }
                    $Smallest = $Ui.Window.MinWidth
                    foreach ($Width in 1400, $Smallest, 1200) {
                        Set-TestWidth $Ui $Width
                        if ($Width -eq $Smallest) { $Ui.addOnFieldWide.Bounds.Width | Should -BeLessThan 400 } else { $Ui.addOnFieldWide.Bounds.Width | Should -Be 400 }
                        $Ui.mainAboutButton.Bounds.Right | Should -BeLessOrEqual $Header.Bounds.Width
                        $Right = (& $Place $Ui.mainLanguageComboBox).Left
                        $Domain = & $Place $Ui.mainDomainTextBlock
                        $Domain.Width | Should -BeGreaterThan 80 -Because 'the domain is still named'
                        $Rects = foreach ($Box in $Ui.AddOnFields.Boxes) {
                            $Label = & $Place $Box.Parent.Children[0]
                            $Rect = & $Place $Box
                            $Rect.Right | Should -BeLessOrEqual $Right -Because "$($Box.Name) is not under the list of languages at $Width"
                            $Rect.Width | Should -BeGreaterOrEqual 80
                            $Label.Right | Should -BeLessThan $Rect.Left
                            [Math]::Abs($Label.Center.Y - $Rect.Center.Y) | Should -BeLessThan 4 -Because 'a label stays beside its box'
                            $Label.Intersects($Domain) | Should -BeFalse
                            $Rect.Bottom | Should -BeLessOrEqual ($Header.Bounds.Height + 1)
                            $Rect
                        }
                        for ($i = 1; $i -lt @($Rects).Count; $i++) { $Rects[$i].Intersects($Rects[$i - 1]) | Should -BeFalse }
                    }
                }
            } finally { $script:TestPlatform.DomainName = '' }
        }

        It 'Shows one field beside the domain at the smallest size of the window' {
            $script:TestPlatform.DomainName = 'hardenbox.labo'
            try {
                Add-TestField $TicketField
                Start-PSGPOMainWindow -View 'Audit' -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    Set-TestWidth $Ui $Ui.Window.MinWidth
                    $Ui.addOnFieldPanel.Bounds.Left | Should -BeGreaterThan $Ui.mainDomainTextBlock.Bounds.Right
                    $Ui.addOnFieldTicket.Bounds.Width | Should -Be 160
                    $Ui.mainDomainPanel.Parent.Bounds.Height | Should -BeLessOrEqual 34 -Because 'the header is no higher'
                }
            } finally { $script:TestPlatform.DomainName = '' }
        }

        It 'Keeps the value in another language, the texts of the field in it' {
            $script:TestSeen = [System.Collections.Generic.List[string]]::new()
            Add-TestField $TicketField
            try {
                Start-PSGPOMainWindow -View 'Audit' -OnShown {
                    param($Ui)
                    Invoke-UiLoop -Until { $Ui.State.Page.State -ne 'Opening' }
                    $script:TestSeen.Add("$($Ui.addOnFieldTicket.Parent.Children[0].Text) $($Ui.addOnFieldTicket.Text)")
                    if ($script:TestSeen.Count -gt 1) { return }
                    $Ui.addOnFieldTicket.Text = 'CHG0004'
                    & $Ui.SubmitAddOnField -Box $Ui.addOnFieldTicket
                    Select-Language $Ui 'fr-FR'
                    Invoke-Click $Ui.mainLanguageNowButton
                }
                $script:TestSeen | Should -Be @('Ticket ', 'Billet CHG0004')
            } finally { Set-PSGPOUserSetting -Values @{ Language = $null } -Confirm:$false }
        }
    }
}
