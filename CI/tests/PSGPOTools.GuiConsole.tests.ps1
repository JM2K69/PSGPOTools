#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# GUI tests: each test opens a real window of HGPM (through the -OnShown hook of its private
# Start-HGPM*Window function), drives its controls, then the window closes. They are skipped when
# the Avalonia runtime is not installed (Install-PSGPOAvaloniaRuntime, or the first Start-HGPM).
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    # Evaluated during discovery, here and not in BeforeDiscovery: InModuleScope runs this block
    # in the module scope, where the variables of the test file are not visible (-Skip:$null).
    $Rid = Get-PSGPOAvaloniaRid
    $AvaloniaMissing = -not (Get-PSGPOAvaloniaPath -Rid $Rid)
    if ($AvaloniaMissing) {
        Write-Warning "Avalonia runtime not installed for ${Rid}: GUI tests skipped (Install-PSGPOAvaloniaRuntime)."
    }

    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'

        # Runs the Avalonia loop (platform events included) until $Until is true or the timeout,
        # instead of blocking the UI thread: the X11 clipboard answers through window messages.
        function Invoke-UiLoop {
            param([scriptblock]$Until = { $false }, [int]$TimeoutMilliseconds = 5000)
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
            $ClickEvent = if ($Control -is [Avalonia.Controls.MenuItem]) { [Avalonia.Controls.MenuItem]::ClickEvent } else { [Avalonia.Controls.Button]::ClickEvent }
            $Control.RaiseEvent([Avalonia.Interactivity.RoutedEventArgs]::new($ClickEvent))
        }
    }

    Describe 'Users and Computers window' -Skip:$AvaloniaMissing {
        BeforeAll {
            $Paris = 'OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
            # Until the objects of the container listed are read (posted after the selection).
            function Wait-ObjectList {
                param($Ui)
                Invoke-UiLoop -Until { $Ui.Console.Reading -and $Ui.Console.Reading.Done }
            }
            # The controls of a page of a window of the properties: the grid of its fields, its list.
            function Get-TestPageControl {
                param($Tab)
                @($Tab.Content.Content.Children)
            }
            function Send-TestKey {
                param($Control, [Avalonia.Input.Key]$Key)
                $KeyEvent = [Avalonia.Input.KeyEventArgs]::new()
                $KeyEvent.RoutedEvent = [Avalonia.Input.InputElement]::KeyDownEvent
                $KeyEvent.Key = $Key
                $Control.RaiseEvent($KeyEvent)
            }
        }

        It 'Shows the tree of the domain, the domain selected and open, the containers of the advanced view hidden' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Ui.Window.Icon | Should -Not -BeNullOrEmpty
                $Root = @($Ui.domainTreeView.ItemsSource)[0]
                $Root.Header | Should -Be 'corp.contoso.com'
                $Root.IsExpanded | Should -BeTrue
                @($Root.Children.Header) | Should -Be @('Builtin', 'Computers', 'Disabled Objects', 'Domain Controllers', 'ForeignSecurityPrincipals', 'Managed Service Accounts', 'Servers', 'Sites', 'Staging', 'Tier 0', 'Users')
                @($Root.Children.Header) | Should -Not -Contain 'System' -Because 'kept for the advanced view'
                $Ui.domainTreeView.SelectedItem | Should -Be $Root
                $Ui.treeTitleTextBlock.Text | Should -Be 'corp.contoso.com'
                $Ui.subtitleTextBlock.Text | Should -Be 'corp.contoso.com - read from a file'
                $Ui.demoBanner.IsVisible | Should -BeFalse
                Wait-ObjectList $Ui
                $Ui.containerTitleTextBlock.Text | Should -Be 'corp.contoso.com'
                @($Ui.objectGrid.ItemsSource | Where-Object IsContainer).Count | Should -Be 11 -Because 'the containers of the domain are in its list too'
            }
        }

        It 'Lists the containers and objects of the selected container, their type and icon, a disabled account greyed' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.domainTreeView.SelectedItem.Tag.DistinguishedName | Should -Be $Paris
                $Ui.containerTitleTextBlock.Text | Should -Be 'Users'
                $Ui.containerPathTextBlock.Text | Should -Be $Paris
                $Rows = @($Ui.objectGrid.ItemsSource)
                @($Rows.Name) | Should -Be @('Alice Martin', 'Bob Durand', 'Claire Petit', 'Paul Lambert (supplier)')
                @($Rows.Type) | Should -Be @('User', 'User', 'User', 'Contact')
                ($Rows | Where-Object Name -EQ 'Claire Petit').IconBrush | Should -Be '#8A8886' -Because 'a disabled account is greyed'
                ($Rows | Where-Object Name -EQ 'Alice Martin').IconData | Should -Be (Get-PSGPOIconData -Name 'person')
                $Ui.objectCountTextBlock.Text | Should -Be '4 object(s)'
                $Ui.objectGrid.IsVisible | Should -BeTrue
                # The tree drawn open down to it.
                $Sites = @(@($Ui.domainTreeView.ItemsSource)[0].Children | Where-Object Header -EQ 'Sites')[0]
                $Sites.IsExpanded | Should -BeTrue

                & $Ui.OpenContainer 'CN=Users,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Rows = @($Ui.objectGrid.ItemsSource)
                ($Rows | Where-Object Name -EQ 'Domain Admins').Type | Should -Be 'Security Group - Global'
                ($Rows | Where-Object Name -EQ 'Enterprise Admins').Type | Should -Be 'Security Group - Universal'
                ($Rows | Where-Object Name -EQ 'Domain Admins').IconData | Should -Be (Get-PSGPOIconData -Name 'people')
                & $Ui.OpenContainer 'OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource | ForEach-Object Type) | Should -Be @('Security Group - Global', 'Security Group - Domain Local', 'Distribution Group - Universal')
                & $Ui.OpenContainer 'OU=Domain Controllers,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource)[0].IconData | Should -Be (Get-PSGPOIconData -Name 'server') -Because 'a domain controller'
            }
        }

        It 'Lists the containers of a container first, and a double-click on one opens it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Rows = @($Ui.objectGrid.ItemsSource)
                @($Rows.Name) | Should -Be @('Groups', 'Users', 'Workstations')
                @($Rows.Type) | Should -Be @('Organizational unit', 'Organizational unit', 'Organizational unit')
                $Ui.objectGrid.SelectedItem = $Rows[1]
                $Ui.objectGrid.RaiseEvent([Avalonia.Input.TappedEventArgs]::new([Avalonia.Input.Gestures]::DoubleTappedEvent, $null))
                Wait-ObjectList $Ui
                $Ui.containerPathTextBlock.Text | Should -Be $Paris
                @($Ui.objectGrid.ItemsSource).Count | Should -Be 4
            }
        }

        It 'Shows the containers and objects of the advanced view with Advanced Features' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $null = $Directory.AddObject([GPOToolsObject]@{ Name = 'Hall Printer'; DistinguishedName = "CN=Hall Printer,$Paris"; ObjectClass = 'printQueue'; IsAdvanced = $true })
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource).Count | Should -Be 4
                $Ui.advancedToggleButton.IsChecked = $true
                Wait-ObjectList $Ui
                $Ui.Console.Advanced | Should -BeTrue
                @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Contain 'System'
                $Ui.containerPathTextBlock.Text | Should -Be $Paris -Because 'the container selected stays'
                @($Ui.objectGrid.ItemsSource).Name | Should -Contain 'Hall Printer'
                (@($Ui.objectGrid.ItemsSource) | Where-Object Name -EQ 'Hall Printer').Type | Should -Be 'Printer'
                $Ui.advancedToggleButton.IsChecked = $false
                Wait-ObjectList $Ui
                @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Not -Contain 'System'
                @($Ui.objectGrid.ItemsSource).Count | Should -Be 4
            }
        }

        It 'Reads the containers of the advanced view from the domain controller the first time' {
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Directory.ContainersRead = $true
            # In the scope of the module: the mock runs from a method of the class, which does not see the test.
            $script:AdvancedDirectory = $Directory
            Mock Read-PSGPOContainerObject { }
            Mock Read-PSGPOAdvancedContainer {
                $System = $script:AdvancedDirectory.AddContainer($script:AdvancedDirectory.GetRootContainer(), 'System', 'CN=System,DC=corp,DC=contoso,DC=com', 'Container')
                $System.IsAdvanced = $true
            }
            Mock Get-PSGPOStatusBarItem { }
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.advancedToggleButton.IsChecked = $true
                Wait-ObjectList $Ui
                $Ui.advancedToggleButton.IsChecked = $false
                $Ui.advancedToggleButton.IsChecked = $true
                Wait-ObjectList $Ui
                @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Be @('System')
            }
            Should -Invoke Read-PSGPOAdvancedContainer -Times 1 -Exactly -Because 'read once'
        }

        It 'Says why the objects of a container cannot be read, in the list and the technical log' {
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Directory.ContainersRead = $true
            $Directory.Account = 'CORP\admin'
            Mock Read-PSGPOContainerObject { throw 'The server is not operational.' }
            Mock Write-PSGPOLogEntry { }
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                $Ui.objectStatusTextBlock.Text | Should -Be 'The objects of corp.contoso.com cannot be read: The server is not operational.'
                $Ui.subtitleTextBlock.Text | Should -Be 'corp.contoso.com - dc1.corp.contoso.com (Samba AD) - Connected as CORP\admin'
                @($Ui.statusBarList.ItemsSource).Text | Should -Contain 'DC dc1.corp.contoso.com (Samba AD)'
            }
            Should -Invoke Write-PSGPOLogEntry -ParameterFilter { $Level -eq 'Error' -and $Source -eq 'Users and Computers' }
        }

        It 'Reads the domain again with Refresh, the container selected kept' {
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Directory.ContainersRead = $true
            $null = $Directory.AddContainer($Directory.GetRootContainer(), 'Users', 'CN=Users,DC=corp,DC=contoso,DC=com', 'Container')
            $script:Again = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc2.corp.contoso.com', 'Samba AD')
            $script:Again.ContainersRead = $true
            $null = $script:Again.AddContainer($script:Again.GetRootContainer(), 'Users', 'CN=Users,DC=corp,DC=contoso,DC=com', 'Container')
            $null = $script:Again.AddContainer($script:Again.GetRootContainer(), 'New OU', 'OU=New OU,DC=corp,DC=contoso,DC=com', 'OrganizationalUnit')
            # By name, as Get-PSGPODirectory gives them.
            $script:Again.SortContainers()
            Mock Read-PSGPOContainerObject { }
            Mock Get-PSGPODirectory { $script:Again }
            Mock Use-PSGPODomainConfiguration { }
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'CN=Users,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                Invoke-Click $Ui.refreshButton
                Wait-ObjectList $Ui
                $Ui.Console.Directory | Should -Be $script:Again
                @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Be @('New OU', 'Users')
                $Ui.containerPathTextBlock.Text | Should -Be 'CN=Users,DC=corp,DC=contoso,DC=com'
                $Ui.subtitleTextBlock.Text | Should -BeLike 'corp.contoso.com - dc2.corp.contoso.com*'
            }
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly -ParameterFilter { $Server -eq 'dc1.corp.contoso.com' }
        }

        It 'Says why the domain could not be read, and Refresh tries again' {
            Mock Get-PSGPODirectory { throw 'LDAP connection failed' }
            Mock Write-PSGPOLogEntry { }
            Start-PSGPOUsersWindow -Directory $null -DirectoryError 'The server is not operational.' -DomainParameters @{ Server = 'dc1.corp.contoso.com' } -OnShown {
                param($Ui)
                $Ui.treeEmptyTextBlock.IsVisible | Should -BeTrue
                $Ui.treeEmptyTextBlock.Text | Should -Be 'The domain could not be read: The server is not operational.'
                $Ui.domainTreeView.IsVisible | Should -BeFalse
                @($Ui.statusBarList.ItemsSource).Text | Should -Contain 'Domain controller not reached'
                $Ui.refreshButton.IsEnabled | Should -BeTrue
                Invoke-Click $Ui.refreshButton
                $Ui.treeEmptyTextBlock.Text | Should -Be 'The domain could not be read: LDAP connection failed'
            }
            Should -Invoke Get-PSGPODirectory -Times 1 -Exactly -ParameterFilter { $Server -eq 'dc1.corp.contoso.com' }
        }

        It 'Finds the objects of the selected container and below, lists them with their folder, and goes back to the container' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $WaitSearch = { Invoke-UiLoop -Until { $Ui.Console.Search -and $Ui.Console.Search.Done } }
                & $Ui.OpenContainer 'OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.Columns[3].IsVisible | Should -BeFalse -Because 'the folder of the objects of a container is that container'
                $Ui.searchTextBox.Text = 'martin'
                $Enter = [Avalonia.Input.KeyEventArgs]::new()
                $Enter.RoutedEvent = [Avalonia.Input.InputElement]::KeyDownEvent
                $Enter.Key = [Avalonia.Input.Key]::Enter
                $Ui.searchTextBox.RaiseEvent($Enter)
                & $WaitSearch
                $Ui.Console.Mode | Should -Be 'Search'
                $Ui.containerTitleTextBlock.Text | Should -Be 'Search results'
                $Ui.containerPathTextBlock.Text | Should -Be 'Like "martin" in Sites and below'
                $Rows = @($Ui.objectGrid.ItemsSource)
                @($Rows.Name) | Should -Be @('Alice Martin') -Because 'Alice Martin (T0) is not below Sites'
                $Rows[0].Folder | Should -Be 'corp.contoso.com/Sites/Paris/Users'
                $Ui.objectGrid.Columns[3].IsVisible | Should -BeTrue
                Invoke-UiLoop -TimeoutMilliseconds 300
                $Ui.objectGrid.Columns[3].ActualWidth | Should -BeGreaterThan 100 -Because 'the folder, shown once the grid was laid out, gets its room'
                $Ui.searchClearButton.IsVisible | Should -BeTrue
                $Ui.objectCountTextBlock.Text | Should -Be '1 object(s) found'

                $Ui.searchTextBox.Text = ''
                $Ui.searchTypeComboBox.SelectedIndex = 2
                Invoke-Click $Ui.searchButton
                & $WaitSearch
                @($Ui.objectGrid.ItemsSource | ForEach-Object Name) | Should -Be @('GG-Paris-Helpdesk', 'GL-Paris-Share-RW', 'Paris - All')
                $Ui.containerPathTextBlock.Text | Should -Be 'Every object in Sites and below'
                $Ui.searchTextBox.Text = 'nobody'
                Invoke-Click $Ui.searchButton
                & $WaitSearch
                $Ui.objectGrid.IsVisible | Should -BeFalse
                $Ui.objectEmptyTextBlock.Text | Should -Be 'No object found.'

                $Escape = [Avalonia.Input.KeyEventArgs]::new()
                $Escape.RoutedEvent = [Avalonia.Input.InputElement]::KeyDownEvent
                $Escape.Key = [Avalonia.Input.Key]::Escape
                $Ui.searchTextBox.RaiseEvent($Escape)
                Wait-ObjectList $Ui
                $Ui.Console.Mode | Should -Be 'Container'
                $Ui.searchTextBox.Text | Should -BeNullOrEmpty
                $Ui.containerTitleTextBlock.Text | Should -Be 'Sites'
                $Ui.objectGrid.Columns[3].IsVisible | Should -BeFalse
                $Ui.searchClearButton.IsVisible | Should -BeFalse
            }
        }

        It 'Opens the container of an object found with Open the folder, the object selected; a double-click shows its properties' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                $Ui.searchTextBox.Text = 'bob'
                & $Ui.Search
                Invoke-UiLoop -Until { $Ui.Console.Search -and $Ui.Console.Search.Done }
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource)[0]
                $Ui.objectGrid.RaiseEvent([Avalonia.Input.TappedEventArgs]::new([Avalonia.Input.Gestures]::DoubleTappedEvent, $null))
                $Ui.Console.PropertyWindows.Count | Should -Be 1
                $Ui.Console.PropertyWindows[0].Title | Should -Be 'Properties of Bob Durand'
                $Ui.Console.Mode | Should -Be 'Search' -Because 'the search stays'
                Invoke-Click $Ui.objectOpenFolderMenuItem
                Wait-ObjectList $Ui
                $Ui.Console.Mode | Should -Be 'Container'
                $Ui.containerPathTextBlock.Text | Should -Be $Paris
                $Ui.objectGrid.SelectedItem.Name | Should -Be 'Bob Durand'
            }
        }

        It 'Opens the properties of an object with a double-click: its pages on the left, its fields, its options, its groups' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                $Ui.objectGrid.RaiseEvent([Avalonia.Input.TappedEventArgs]::new([Avalonia.Input.Gestures]::DoubleTappedEvent, $null))
                $Ui.Console.Mode | Should -Be 'Container' -Because 'an object is not a container to open'
                $Ui.Console.PropertyWindows.Count | Should -Be 1
                $Properties = $Ui.Console.PropertyWindows[0]
                $Properties.Title | Should -Be 'Properties of Alice Martin'
                $Properties.Owner | Should -Be $Ui.Window -Because 'it closes with the console'
                $Properties.Icon | Should -Not -BeNullOrEmpty
                (Get-PSGPOAvaloniaControl $Properties 'propertiesNameTextBlock').Text | Should -Be 'Alice Martin'
                (Get-PSGPOAvaloniaControl $Properties 'propertiesTypeTextBlock').Text | Should -Be 'User'
                $Tabs = Get-PSGPOAvaloniaControl $Properties 'propertyTabs'
                $Tabs.TabStripPlacement | Should -Be ([Avalonia.Controls.Dock]::Left) -Because 'the pages of an account would wrap on several rows above'
                @($Tabs.Items.Header) | Should -Be @('General', 'Address', 'Account', 'Profile', 'Telephones', 'Organization', 'Member Of', 'Object', 'Attributes')
                $Tabs.SelectedIndex | Should -Be 0
                $Fields = (Get-TestPageControl $Tabs.Items[0])[0]
                @($Fields.Children | Where-Object { $_ -is [Avalonia.Controls.TextBlock] -and $_ -isnot [Avalonia.Controls.SelectableTextBlock] } | ForEach-Object Text) | Should -Contain 'First name:'
                @($Fields.Children | Where-Object { $_ -is [Avalonia.Controls.Grid] } | ForEach-Object { $_.Children } | Where-Object { $_ -is [Avalonia.Controls.TextBox] } | ForEach-Object Text) | Should -Contain 'alice.martin@contoso.com' -Because 'a field that can be changed'
                $Options = @((Get-TestPageControl $Tabs.Items[2])[0].Children | Where-Object { $_ -is [Avalonia.Controls.CheckBox] })
                $Options.Count | Should -Be 8
                @($Options | Where-Object { -not $_.IsHitTestVisible } | ForEach-Object Content) | Should -Be @('Unlock account. This account is currently locked out') -Because 'Unlock only when the account is locked out'
                $MemberOf = Get-TestPageControl $Tabs.Items[6]
                $MemberOf[0] | Should -BeOfType ([Avalonia.Controls.DataGrid])
                @($MemberOf[0].ItemsSource.Name) | Should -Be @('Domain Users', 'GL-Paris-Share-RW')
                @($MemberOf[0].Columns.Header) | Should -Be @('Name', 'Folder')
                $MemberOf[1].Text | Should -Be 'Primary group: Domain Users'
                $Tabs.SelectedIndex = 6
                Invoke-UiLoop -TimeoutMilliseconds 200

                # Properties in the menu of the list opens another; Escape and Close close them.
                Invoke-Click $Ui.objectPropertiesMenuItem
                $Ui.Console.PropertyWindows.Count | Should -Be 2
                Send-TestKey $Properties ([Avalonia.Input.Key]::Escape)
                Invoke-UiLoop -Until { $Ui.Console.PropertyWindows.Count -eq 1 }
                $Ui.Console.PropertyWindows.Count | Should -Be 1
                Invoke-Click (Get-PSGPOAvaloniaControl $Ui.Console.PropertyWindows[0] 'propertiesCloseButton')
                Invoke-UiLoop -Until { $Ui.Console.PropertyWindows.Count -eq 0 }
                $Ui.Console.PropertyWindows.Count | Should -Be 0
            }
        }

        It 'Shows a group with the page of every attribute in the advanced view, in French' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                Start-PSGPOUsersWindow -Directory $Directory -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.advancedToggleButton.IsChecked = $true
                    Wait-ObjectList $Ui
                    & $Ui.OpenContainer 'CN=Users,DC=corp,DC=contoso,DC=com'
                    Wait-ObjectList $Ui
                    & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Domain Admins')[0]
                    $Properties = $Ui.Console.PropertyWindows[0]
                    $Properties.Title | Should -Be ("Propri$([char]0xE9)t$([char]0xE9)s de Domain Admins")
                    $Tabs = Get-PSGPOAvaloniaControl $Properties 'propertyTabs'
                    @($Tabs.Items.Header) | Should -Be @("G$([char]0xE9)n$([char]0xE9)ral", 'Membres', 'Membre de', "G$([char]0xE9)r$([char]0xE9) par", 'Objet', "S$([char]0xE9)curit$([char]0xE9)", 'Attributs')
                    $General = @((Get-TestPageControl $Tabs.Items[0])[0].Children | ForEach-Object Text)
                    $General | Should -Contain ("Nom du groupe (ant$([char]0xE9)rieur $([char]0xE0) Windows 2000) :")
                    $General | Should -Contain ("S$([char]0xE9)curit$([char]0xE9)")
                    $Editor = $Properties.Tag.AttributePanel
                    @($Editor.Grid.Columns.Header) | Should -Be @('Attribut', 'Valeur')
                    @($Editor.Grid.ItemsSource | Where-Object Name -EQ 'objectClass').Value | Should -Be 'top; group' -Because 'the names of the attributes as they are'
                    @($Editor.Grid.ItemsSource | Where-Object Name -EQ 'groupType').Value | Should -Be '0x80000002 = ( ACCOUNT_GROUP | SECURITY_ENABLED )'
                    $Editor.Only.Content | Should -Be 'Afficher uniquement les attributs qui ont des valeurs'
                    (Get-TestPageControl $Tabs.Items[1])[2].Text | Should -Be 'Aucun' -Because 'Domain Admins has no member in the sample'
                    (Get-TestPageControl $Tabs.Items[1])[2].IsVisible | Should -BeTrue
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }

        It 'Changes the fields of the properties: Apply writes them, a refusal is said, OK writes and closes; the Attribute Editor' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                $Properties = $Ui.Console.PropertyWindows[0]
                $State = $Properties.Tag
                $Apply = Get-PSGPOAvaloniaControl $Properties 'propertiesApplyButton'
                @($Apply.IsVisible, $Apply.IsEnabled, (Get-PSGPOAvaloniaControl $Properties 'propertiesCloseButton').Content) | Should -Be @($true, $false, 'Cancel')
                $Edit = { param($Label) @($State.Edits | Where-Object Label -EQ $Label)[0] }
                (& $Edit 'Job Title').Control.Text = 'Accountant'
                (& $Edit 'Office').Control.Text = 'Paris 2'
                (& $Edit 'Password never expires').Control.IsChecked = $true
                (& $Edit 'User must change password at next logon').Control.IsChecked = $true
                (& $Edit 'User logon name (pre-Windows 2000)').Control.Text = 'amartin2'
                (& $Edit 'Account expires').Control.Text = '2030-06-30'
                $Apply.IsEnabled | Should -BeTrue
                Invoke-Click $Apply
                $Read = $Directory.ReadAttributes($State.DistinguishedName)
                @($Read['title'][0], $Read['physicalDeliveryOfficeName'][0], $Read['sAMAccountName'][0], $Read['pwdLastSet'][0]) | Should -Be @('Accountant', 'Paris 2', 'amartin2', '0')
                ([int]$Read['userAccountControl'][0] -band 0x10000) | Should -Be 0x10000 -Because 'Password never expires'
                [datetime]::FromFileTimeUtc([long]$Read['accountExpires'][0]).ToLocalTime().Date | Should -Be ([datetime]::new(2030, 6, 30))
                $Apply.IsEnabled | Should -BeFalse -Because 'written, the fields read again'

                # A refusal is said under the pages: an account name used twice.
                (& $Edit 'User logon name (pre-Windows 2000)').Control.Text = 'bdurand'
                Invoke-Click $Apply
                (Get-PSGPOAvaloniaControl $Properties 'propertiesErrorTextBlock').Text | Should -BeLike "*bdurand*is the one of Bob Durand*"
                (& $Edit 'User logon name (pre-Windows 2000)').Control.Text = 'amartin2'

                # The manager chosen in the window Select; OK writes and closes.
                Invoke-Click @((& $Edit 'Manager').Name.Parent.Children | Where-Object { $_ -is [Avalonia.Controls.Button] })[0]
                $Select = $State.SelectWindow.Tag
                $Select.Ui.selectSearchTextBox.Text = 'Bob'
                Invoke-PSGPOSelectObjectFind -State $Select
                $Select.Ui.selectGrid.SelectedItems.Add(@($Select.Ui.selectGrid.ItemsSource)[0])
                Invoke-Click $Select.Ui.selectOkButton
                (& $Edit 'Manager').Name.Text | Should -Be 'Bob Durand'
                Invoke-Click (Get-PSGPOAvaloniaControl $Properties 'propertiesOkButton')
                Invoke-UiLoop -Until { -not $Properties.IsVisible }
                $Properties.IsVisible | Should -BeFalse
                $Directory.ReadAttributes($State.DistinguishedName)['manager'] | Should -Be @("CN=Bob Durand,OU=Users,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com")

                # The Attribute Editor: an attribute of several values added, one the domain controller keeps refused.
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                $Properties = @($Ui.Console.PropertyWindows)[-1]
                $State = $Properties.Tag
                $Editor = $State.AttributePanel
                @($Editor.Grid.ItemsSource | Where-Object Name -EQ 'title').Value | Should -Be 'Accountant'
                $Editor.Only.IsChecked = $false
                @($Editor.Grid.ItemsSource | Where-Object Name -EQ 'pager').Value | Should -Be '<not set>' -Because 'an attribute it may have, shown without a value'
                $Editor.Filter.Text = 'other'
                $Editor.Grid.SelectedItem = $null
                $Editor.Filter.Text = ''
                $Editor.Grid.SelectedItem = @($Editor.Grid.ItemsSource | Where-Object Name -EQ 'objectGUID')[0]
                Invoke-Click $Editor.Edit
                (Get-PSGPOAvaloniaControl $Properties 'propertiesErrorTextBlock').Text | Should -Be "'objectGUID' is kept by the domain controller."
                $Directory.AttributeSchema = @{ otherTelephone = @{ Name = 'otherTelephone'; IsSingleValued = $false; Syntax = '2.5.5.12'; SystemOnly = $false } }
                $Editor.Only.IsChecked = $true
                $null = Set-PSGPOObject -Directory $Directory -Identity $State.DistinguishedName -Replace @{ otherTelephone = '01 02' }
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                $Properties = @($Ui.Console.PropertyWindows)[-1]
                $State = $Properties.Tag
                $State.AttributePanel.Grid.SelectedItem = @($State.AttributePanel.Grid.ItemsSource | Where-Object Name -EQ 'otherTelephone')[0]
                Invoke-Click $State.AttributePanel.Edit
                $Values = $State.EditorWindow.Tag
                @($Values.Ui.editorMultiPanel.IsVisible, $Values.Window.Title) | Should -Be @($true, 'Multi-valued String Editor')
                @($Values.Ui.editorValuesList.ItemsSource) | Should -Be @('01 02')
                $Values.Ui.editorAddTextBox.Text = '03 04'
                Invoke-Click $Values.Ui.editorAddButton
                Invoke-Click $Values.Ui.editorOkButton
                $Values.Window.IsVisible | Should -BeFalse
                $Directory.ReadAttributes($State.DistinguishedName)['otherTelephone'] | Should -Be @('01 02', '03 04')
                @($State.AttributePanel.Grid.ItemsSource | Where-Object Name -EQ 'otherTelephone').Value | Should -Be '01 02; 03 04' -Because 'the page read again'
            }
        }

        It 'Says why the properties of an object cannot be read, in the list and the technical log' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock New-PSGPOPropertySheet { throw 'Insufficient access rights.' }
            Mock Write-PSGPOLogEntry { }
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource)[0]
                $Ui.Console.PropertyWindows.Count | Should -Be 0
                $Ui.objectStatusTextBlock.Text | Should -Be 'The properties of Alice Martin cannot be read: Insufficient access rights.'
            }
            Should -Invoke Write-PSGPOLogEntry -ParameterFilter { $Level -eq 'Error' -and $Source -eq 'Users and Computers' -and $Message -like 'The properties of CN=Alice Martin,*' }
        }

        It 'Disables and enables an account from the menu of the list, its row greyed, the menu showing what the account needs' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                # What the menu of the list shows, as its opening sets it.
                $ShowMenu = {
                    & $Ui.UpdateAccountMenu
                    @(foreach ($Item in 'objectEnableMenuItem', 'objectDisableMenuItem', 'objectResetPasswordMenuItem') { if ($Ui[$Item].IsVisible) { $Item } })
                }
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                & $ShowMenu | Should -Be @('objectDisableMenuItem', 'objectResetPasswordMenuItem')
                Invoke-Click $Ui.objectDisableMenuItem
                $Row = $Ui.objectGrid.SelectedItem
                $Row.Name | Should -Be 'Alice Martin' -Because 'the row drawn again stays selected'
                $Row.IconBrush | Should -Be '#8A8886' -Because 'a disabled account is greyed'
                $Ui.objectStatusTextBlock.Text | Should -Be 'Object Alice Martin has been disabled.'
                $Directory.FindAccount('amartin').IsDisabled | Should -BeTrue
                & $ShowMenu | Should -Be @('objectEnableMenuItem', 'objectResetPasswordMenuItem')
                Invoke-Click $Ui.objectEnableMenuItem
                $Ui.objectGrid.SelectedItem.IconBrush | Should -Not -Be '#8A8886'
                $Ui.objectStatusTextBlock.Text | Should -Be 'Object Alice Martin has been enabled.'

                & $Ui.OpenContainer 'OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource)[0]
                @(& $ShowMenu) | Should -BeNullOrEmpty -Because 'a group has no account'
                & $Ui.OpenContainer 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object { $_.Item -is [GPOToolsComputer] -and -not $_.Item.IsDisabled })[0]
                & $ShowMenu | Should -Be @('objectDisableMenuItem') -Because 'a computer has no password to reset'
                $Directory.IsReadOnly = $true
                @(& $ShowMenu) | Should -BeNullOrEmpty -Because 'nothing is changed in a directory read only'
            }
        }

        It 'Resets a password: the policy of the user said, the passwords checked, a refusal said, a password generated' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Admin Accounts,OU=Tier 0,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.ShowResetPassword @($Ui.objectGrid.ItemsSource)[0]
                $Reset = $Ui.Console.ResetPasswordWindow
                $Reset.Title | Should -Be 'Reset Password: Alice Martin (T0)'
                $Reset.Owner | Should -Be $Ui.Window
                $Dialog = $Reset.Tag.Ui
                $Dialog.resetPolicyTextBlock.Text | Should -BeLike 'The policy of this account (PSO - Tier 0 Admins) asks 20 characters at least. Three of *'
                $Dialog.resetLockoutTextBlock.Text | Should -Be 'Account lockout status on this domain controller: Unlocked'
                $Dialog.resetMustChangeCheckBox.IsChecked | Should -BeTrue
                $Dialog.resetUnlockCheckBox.Content | Should -Be "Unlock the user's account"
                Invoke-Click $Dialog.resetOkButton
                $Dialog.resetErrorTextBlock.Text | Should -Be 'Type the new password, or generate one.'
                $Dialog.resetPasswordTextBox.Text = 'Kp7#Wq2@xyzQ'
                $Dialog.resetConfirmTextBox.Text = 'Kp7#Wq2@xyzq'
                Invoke-Click $Dialog.resetOkButton
                $Dialog.resetErrorTextBlock.Text | Should -Be 'The passwords do not match.'
                $Dialog.resetConfirmTextBox.Text = 'Kp7#Wq2@xyzQ'
                Invoke-Click $Dialog.resetOkButton
                $Dialog.resetErrorTextBlock.Text | Should -BeLike "*policy 'PSO - Tier 0 Admins' of the account asks 20 characters at least*"
                $Ui.Console.ResetPasswordWindow | Should -Not -BeNullOrEmpty -Because 'a refusal keeps the window open'
                $Dialog.resetPasswordTextBox.RevealPassword | Should -BeFalse
                Invoke-Click $Dialog.resetGenerateButton
                $Dialog.resetPasswordTextBox.Text.Length | Should -BeGreaterOrEqual 20
                $Dialog.resetConfirmTextBox.Text | Should -BeExactly $Dialog.resetPasswordTextBox.Text
                $Dialog.resetPasswordTextBox.RevealPassword | Should -BeTrue -Because 'a password generated is shown, once'
                $Dialog.resetCopyButton.IsEnabled | Should -BeTrue
                Invoke-Click $Dialog.resetOkButton
                Invoke-UiLoop -Until { -not $Ui.Console.ResetPasswordWindow }
                $Ui.Console.ResetPasswordWindow | Should -BeNullOrEmpty
                $Ui.objectStatusTextBlock.Text | Should -Be 'The password for Alice Martin (T0) has been changed.'
                $Directory.FindAccount('adm-t0-amartin').PasswordLastSet | Should -BeNullOrEmpty -Because 'the user must change it at its next logon'
            }
        }

        It 'Makes a user from New of the menu of the list: its names filled as dsa.msc does, a password generated, the user selected in its container' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Ui.UpdateObjectMenu | Should -BeTrue
                $Ui.objectNewMenuItem.IsVisible | Should -BeTrue -Because 'New makes objects in the container listed'
                Invoke-Click $Ui.objectNewUserMenuItem
                $New = $Ui.Console.NewObjectWindow
                $New.Title | Should -Be 'New Object - User'
                $New.Owner | Should -Be $Ui.Window
                $Dialog = $New.Tag.Ui
                $Dialog.newUserPanel.IsVisible | Should -BeTrue
                $Dialog.newGroupPanel.IsVisible | Should -BeFalse
                $Dialog.newCreateInTextBlock.Text | Should -Be 'Create in: corp.contoso.com/Sites/Paris/Users'
                $Dialog.newSuffixTextBlock.Text | Should -Be '@corp.contoso.com'
                $Dialog.newSamPrefixTextBlock.Text | Should -Be 'CORP\'
                $Dialog.newFirstNameTextBox.Text = 'Zoe'
                $Dialog.newLastNameTextBox.Text = 'Martin'
                $Dialog.newFullNameTextBox.Text | Should -Be 'Zoe Martin' -Because 'made from the first and last names'
                $Dialog.newLogonTextBox.Text = 'zmartin'
                $Dialog.newSamTextBox.Text | Should -Be 'zmartin' -Because 'made from the logon name'
                $Dialog.newFullNameTextBox.Text = 'Zoe M.'
                $Dialog.newFirstNameTextBox.Text = 'Zoey'
                $Dialog.newFullNameTextBox.Text | Should -Be 'Zoe M.' -Because 'a name typed is kept'
                $Dialog.newFullNameTextBox.Text = 'Zoe Martin'
                $Dialog.newPasswordTextBox.Text = 'Kp7#Wq2@xyzQ'
                $Dialog.newConfirmTextBox.Text = 'other'
                Invoke-Click $Dialog.newOkButton
                $Dialog.newErrorTextBlock.Text | Should -Be 'The passwords do not match.'
                Invoke-Click $Dialog.newGenerateButton
                $Dialog.newPasswordTextBox.Text.Length | Should -BeGreaterOrEqual 16
                $Dialog.newPasswordTextBox.RevealPassword | Should -BeTrue
                $Dialog.newMustChangeCheckBox.IsChecked | Should -BeTrue
                Invoke-Click $Dialog.newOkButton
                Invoke-UiLoop -Until { -not $Ui.Console.NewObjectWindow }
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem.Name | Should -Be 'Zoe Martin' -Because 'the object made is selected'
                $Ui.objectStatusTextBlock.Text | Should -Be 'Object Zoe Martin has been created.'
                $User = $Directory.FindAccount('zmartin')
                $User.UserPrincipalName | Should -Be 'zmartin@corp.contoso.com'
                $User.GivenName | Should -Be 'Zoey'
                $User.IsDisabled | Should -BeFalse
                $User.PasswordLastSet | Should -BeNullOrEmpty -Because 'to change at the next logon'
            }
        }

        It 'Makes a group, a computer, a contact and an organizational unit from New of the menu of the list, and says a refusal in the window' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Make = {
                    param([string]$Container, $Item, [hashtable]$Values, [string[]]$Check)
                    & $Ui.OpenContainer $Container
                    Wait-ObjectList $Ui
                    Invoke-Click $Item
                    $Dialog = $Ui.Console.NewObjectWindow.Tag.Ui
                    foreach ($Name in $Values.Keys) { if ($Values[$Name] -is [bool]) { $Dialog[$Name].IsChecked = $Values[$Name] } else { $Dialog[$Name].Text = $Values[$Name] } }
                    foreach ($Name in $Check) { $Dialog[$Name].IsChecked = $true }
                    $Dialog
                }
                $Dialog = & $Make 'OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' $Ui.objectNewGroupMenuItem @{ newGroupNameTextBox = 'GU-Paris-Print' } @('newScopeUniversalRadio', 'newTypeDistributionRadio')
                $Dialog.newGroupSamTextBox.Text | Should -Be 'GU-Paris-Print'
                Invoke-Click $Dialog.newOkButton
                Wait-ObjectList $Ui
                $Group = @($Directory.GetObjects('OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com', $false) | Where-Object Name -EQ 'GU-Paris-Print')[0]
                $Group.Scope | Should -Be ([GPOToolsGroupScope]::Universal)
                $Group.IsSecurity | Should -BeFalse
                $Ui.objectGrid.SelectedItem.Type | Should -Be 'Distribution Group - Universal'

                $Dialog = & $Make 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com' $Ui.objectNewComputerMenuItem @{ newComputerNameTextBox = 'par-ws-003' }
                $Dialog.newComputerSamTextBox.Text | Should -Be 'PAR-WS-003'
                Invoke-Click $Dialog.newOkButton
                Wait-ObjectList $Ui
                $Directory.FindAccount('PAR-WS-003$').Name | Should -Be 'par-ws-003'

                $Dialog = & $Make $Paris $Ui.objectNewContactMenuItem @{ newContactFirstTextBox = 'Ann'; newContactLastTextBox = 'Lee' }
                $Dialog.newContactFullTextBox.Text | Should -Be 'Ann Lee'
                $Dialog.newContactDisplayTextBox.Text | Should -Be 'Ann Lee'
                Invoke-Click $Dialog.newOkButton
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem.Type | Should -Be 'Contact'

                $Dialog = & $Make 'OU=Sites,DC=corp,DC=contoso,DC=com' $Ui.objectNewUnitMenuItem @{ newUnitNameTextBox = 'Lyon' }
                $Dialog.newUnitProtectCheckBox.IsChecked | Should -BeTrue
                Invoke-Click $Dialog.newOkButton
                $Dialog.newErrorTextBlock.Text | Should -BeLike "*An object named 'Lyon' already exists*"
                $Ui.Console.NewObjectWindow | Should -Not -BeNullOrEmpty -Because 'a refusal keeps the window open'
                $Dialog.newUnitNameTextBox.Text = 'Bordeaux'
                Invoke-Click $Dialog.newOkButton
                Wait-ObjectList $Ui
                $Ui.Console.NewObjectWindow | Should -BeNullOrEmpty
                $Sites = @(@($Ui.domainTreeView.ItemsSource)[0].Children | Where-Object Header -EQ 'Sites')[0]
                @($Sites.Children.Header) | Should -Be @('Bordeaux', 'Lyon', 'Paris') -Because 'the tree read again'
                @($Ui.objectGrid.ItemsSource.Name) | Should -Contain 'Bordeaux'
            }
        }

        It 'Makes nothing for the results of a search, nor in a directory read only' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                $Ui.searchTextBox.Text = 'martin'
                & $Ui.Search
                Invoke-UiLoop -Until { $Ui.Console.Search -and $Ui.Console.Search.Done }
                & $Ui.UpdateObjectMenu | Should -BeFalse -Because 'without a row, nothing to show: the menu does not open'
                $Ui.objectNewMenuItem.IsVisible | Should -BeFalse -Because 'the objects found are in several containers'
                & $Ui.ShowNewObject -Kind User -Container $null
                $Ui.Console.NewObjectWindow | Should -BeNullOrEmpty
                $Ui.objectStatusTextBlock.Text | Should -Be 'Select the container to create the object in, in the tree.'
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                & $Ui.UpdateTreeMenu | Should -BeTrue -Because 'Properties'
                $Ui.treeNewMenuItem.IsVisible | Should -BeFalse
                $Ui.treeDeleteMenuItem.IsVisible | Should -BeFalse
                & $Ui.ShowNewObject -Kind Group -Container $Directory.GetRootContainer()
                $Ui.Console.NewObjectWindow | Should -BeNullOrEmpty
            }
        }

        It 'Shows in the menu of the tree New for the container right-clicked (the classes it may hold), Move, Delete and Rename but for the domain' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                & $Ui.UpdateTreeMenu | Should -BeTrue
                $Ui.treeNewMenuItem.IsVisible | Should -BeTrue
                $Ui.treeMoveMenuItem.IsVisible | Should -BeFalse -Because 'the domain is not moved'
                $Ui.treeDeleteMenuItem.IsVisible | Should -BeFalse
                $Ui.treeChangeSeparator.IsVisible | Should -BeFalse -Because 'nothing between New and Properties'
                $Ui.treePropertiesSeparator.IsVisible | Should -BeTrue
                $Groups = "OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com"
                $Ui.domainTreeView.SelectedItem = Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Groups
                Wait-ObjectList $Ui
                $Directory.FindContainer($Groups).CreatableClasses = @('group', 'contact')
                & $Ui.UpdateTreeMenu | Should -BeTrue
                @(foreach ($Name in 'User', 'Group', 'Computer', 'Contact', 'Unit') { if ($Ui["treeNew$($Name)MenuItem"].IsVisible) { $Name } }) | Should -Be @('Group', 'Contact') -Because 'what the account may create there'
                $Ui.treeMoveMenuItem.IsVisible | Should -BeTrue
                $Ui.treeChangeSeparator.IsVisible | Should -BeTrue
                Invoke-Click $Ui.treeNewContactMenuItem
                $Ui.Console.NewObjectWindow.Tag.Container | Should -Be $Groups -Because 'made in the container right-clicked'
                $Ui.Console.NewObjectWindow.Close()
                $Directory.FindContainer('CN=Builtin,DC=corp,DC=contoso,DC=com').CreatableClasses = @()
                $Ui.domainTreeView.SelectedItem = Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName 'CN=Builtin,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.UpdateTreeMenu | Should -BeTrue
                $Ui.treeNewMenuItem.IsVisible | Should -BeFalse
                $Ui.treeDeleteMenuItem.IsVisible | Should -BeFalse -Because 'the builtin domain is not deleted'
                $Ui.treePropertiesMenuItem.IsVisible | Should -BeTrue
            }
        }

        It 'Deletes from the menu of the list: to confirm, again for a container that holds objects, the protection cleared first when asked' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $null = $Directory.NewOrganizationalUnit('OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com', 'Kept', '', $true)
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Select = { param([string]$Name) $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ $Name)[0] }
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Select 'Bob Durand'
                & $Ui.UpdateObjectMenu | Should -BeTrue
                $Ui.objectDeleteMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.objectDeleteMenuItem
                $Dialog = $Ui.Console.ActionWindow.Tag.Ui
                $Dialog.actionMessageTextBlock.Text | Should -Be "Are you sure you want to delete the object 'Bob Durand' (User)?"
                $Dialog.actionOkButton.Content | Should -Be 'Yes'
                $Dialog.actionCancelButton.Content | Should -Be 'No'
                Invoke-Click $Dialog.actionOkButton
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource.Name) | Should -Not -Contain 'Bob Durand'
                $Ui.objectStatusTextBlock.Text | Should -Be 'Object Bob Durand has been deleted.'

                & $Ui.OpenContainer 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Select 'Groups'
                Invoke-Click $Ui.objectDeleteMenuItem
                Invoke-Click $Ui.Console.ActionWindow.Tag.Ui.actionOkButton
                $Ui.Console.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be 'Object Groups contains other objects. Are you sure you want to delete object Groups and all of the objects it contains?'
                Invoke-Click $Ui.Console.ActionWindow.Tag.Ui.actionOkButton
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource.Name) | Should -Not -Contain 'Groups'
                $Directory.FindContainer('OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com') | Should -BeNullOrEmpty

                & $Select 'Kept'
                Invoke-Click $Ui.objectDeleteMenuItem
                $Ui.Console.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be 'Kept is protected from accidental deletion. Clear its protection and delete it?'
                Invoke-Click $Ui.Console.ActionWindow.Tag.Ui.actionOkButton
                $Ui.Console.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be "Are you sure you want to delete the object 'Kept' (Organizational unit)?"
                Invoke-Click $Ui.Console.ActionWindow.Tag.Ui.actionOkButton
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource.Name) | Should -Not -Contain 'Kept'
            }
        }

        It 'Renames and moves from the menus: the name typed, a refusal said, the container chosen in the tree, the container listed following' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                Invoke-Click $Ui.objectRenameMenuItem
                $Dialog = $Ui.Console.ActionWindow.Tag.Ui
                $Ui.Console.ActionWindow.Title | Should -Be 'Rename'
                $Dialog.actionNameTextBox.Text | Should -Be 'Alice Martin'
                $Dialog.actionNameTextBox.Text = 'Bob Durand'
                Invoke-Click $Dialog.actionOkButton
                $Dialog.actionErrorTextBlock.Text | Should -BeLike "*An object named 'Bob Durand' already exists*"
                $Dialog.actionNameTextBox.Text = 'Alice Dupont'
                Invoke-Click $Dialog.actionOkButton
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem.Name | Should -Be 'Alice Dupont'
                $Ui.objectStatusTextBlock.Text | Should -Be 'Object Alice Dupont has been renamed.'

                $Workstations = 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                $Ui.domainTreeView.SelectedItem = Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Workstations
                Wait-ObjectList $Ui
                Invoke-Click $Ui.treeMoveMenuItem
                $Dialog = $Ui.Console.ActionWindow.Tag.Ui
                $Dialog.actionTreeView.SelectedItem = $null
                Invoke-Click $Dialog.actionOkButton
                $Dialog.actionErrorTextBlock.Text | Should -Be 'Select the container to move it to.'
                $Dialog.actionTreeView.SelectedItem = Find-PSGPOTreeNode -Root @($Dialog.actionTreeView.ItemsSource)[0] -DistinguishedName 'OU=Servers,DC=corp,DC=contoso,DC=com'
                Invoke-Click $Dialog.actionOkButton
                Wait-ObjectList $Ui
                $Ui.containerPathTextBlock.Text | Should -Be 'OU=Workstations,OU=Servers,DC=corp,DC=contoso,DC=com' -Because 'the container moved is followed'
                $Ui.objectStatusTextBlock.Text | Should -Be 'Object Workstations has been moved.'
            }
        }

        It 'Adds the objects of the rows selected to the groups chosen from Add to a group, and says a refusal in the window' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Share = 'CN=GL-Paris-Share-RW,OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItems.Clear()
                foreach ($Name in 'Bob Durand', 'Claire Petit') { $Ui.objectGrid.SelectedItems.Add(@($Ui.objectGrid.ItemsSource | Where-Object Name -EQ $Name)[0]) }
                & $Ui.UpdateObjectMenu | Should -BeTrue
                $Ui.objectAddToGroupMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.objectAddToGroupMenuItem
                $Select = $Ui.Console.SelectWindow
                $Select.Title | Should -Be 'Select Groups'
                $Select.Owner | Should -Be $Ui.Window
                $Dialog = $Select.Tag.Ui
                $Dialog.selectMessageTextBlock.Text | Should -Be 'The groups to add Bob Durand, Claire Petit to:'
                @($Dialog.selectGrid.ItemsSource | Where-Object { $_.Item -isnot [GPOToolsGroup] }) | Should -BeNullOrEmpty -Because 'groups only'
                $Dialog.selectSearchTextBox.Text = 'GL-Paris'
                Invoke-PSGPOSelectObjectFind -State $Select.Tag
                @($Dialog.selectGrid.ItemsSource.Name) | Should -Be @('GL-Paris-Share-RW')
                Invoke-Click $Dialog.selectOkButton
                $Dialog.selectStatusTextBlock.Text | Should -Be 'Select one or more objects in the list.'
                $Dialog.selectGrid.SelectedItems.Add(@($Dialog.selectGrid.ItemsSource)[0])
                Invoke-Click $Dialog.selectOkButton
                Invoke-UiLoop -Until { -not $Ui.Console.SelectWindow }
                $Ui.objectStatusTextBlock.Text | Should -Be 'The Add to Group operation was successfully completed.'
                $Directory.FindObject('bdurand').MemberOf | Should -Contain $Share
                $Directory.FindObject('cpetit').MemberOf | Should -Contain $Share

                & $Ui.OpenContainer 'OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'GL-Paris-Share-RW')[0]
                & $Ui.ShowAddToGroup
                $Dialog = $Ui.Console.SelectWindow.Tag.Ui
                $Dialog.selectSearchTextBox.Text = 'Domain Admins'
                Invoke-PSGPOSelectObjectFind -State $Ui.Console.SelectWindow.Tag
                $Dialog.selectGrid.SelectedItems.Add(@($Dialog.selectGrid.ItemsSource)[0])
                Invoke-Click $Dialog.selectOkButton
                $Dialog.selectStatusTextBlock.Text | Should -BeLike '*a global group holds users, computers and global groups*'
                $Ui.Console.SelectWindow | Should -Not -BeNullOrEmpty -Because 'a refusal keeps the window open'
            }
        }

        It 'Adds and removes members in the pages Members and Member Of of the properties, never the primary group' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'GL-Paris-Share-RW')[0]
                $State = $Ui.Console.PropertyWindows[0].Tag
                @($State.Lists.Keys | Sort-Object) | Should -Be @('Member Of', 'Members')
                $Members = $State.Lists['Members']
                @($Members.Grid.ItemsSource.Name) | Should -Be @('Alice Martin')
                Invoke-Click $Members.Add
                $Select = $State.SelectWindow.Tag
                $State.SelectWindow.Title | Should -Be 'Select Users, Contacts, Computers, or Groups'
                $Select.Ui.selectSearchTextBox.Text = 'bob'
                Invoke-PSGPOSelectObjectFind -State $Select
                $Select.Ui.selectGrid.SelectedItems.Add(@($Select.Ui.selectGrid.ItemsSource)[0])
                Invoke-Click $Select.Ui.selectOkButton
                @($Members.Grid.ItemsSource.Name) | Should -Be @('Alice Martin', 'Bob Durand') -Because 'the page read again'
                Invoke-Click $Members.Remove
                $State.Ui.propertiesErrorTextBlock.Text | Should -Be 'Select one or more objects in the list.'
                $Members.Grid.SelectedItems.Add(@($Members.Grid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0])
                Invoke-Click $Members.Remove
                $State.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be 'Do you want to remove the selected member(s) from the group GL-Paris-Share-RW?'
                Invoke-Click $State.ActionWindow.Tag.Ui.actionOkButton
                @($Members.Grid.ItemsSource.Name) | Should -Be @('Bob Durand')
                $Directory.FindObject('amartin').MemberOf | Should -Not -Contain 'CN=GL-Paris-Share-RW,OU=Groups,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'

                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Bob Durand')[0]
                $State = @($Ui.Console.PropertyWindows | Where-Object { $_.Tag.Name -eq 'Bob Durand' })[0].Tag
                $MemberOf = $State.Lists['Member Of']
                $MemberOf.Grid.SelectedItems.Add(@($MemberOf.Grid.ItemsSource | Where-Object IsPrimary)[0])
                Invoke-Click $MemberOf.Remove
                $State.Ui.propertiesErrorTextBlock.Text | Should -Be 'The primary group cannot be removed: set another primary group first.'
                Invoke-Click $MemberOf.Add
                $Select = $State.SelectWindow.Tag
                $Select.Ui.selectSearchTextBox.Text = 'Paris - All'
                Invoke-PSGPOSelectObjectFind -State $Select
                $Select.Ui.selectGrid.SelectedItems.Add(@($Select.Ui.selectGrid.ItemsSource)[0])
                Invoke-Click $Select.Ui.selectOkButton
                @($MemberOf.Grid.ItemsSource.Name) | Should -Contain 'Paris - All'
                $MemberOf.Note.Text | Should -Be 'Primary group: Domain Users'
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Bob Durand')[0]
                $Ui.Console.PropertyWindows[0].Tag.Lists.Count | Should -Be 0 -Because 'nothing is changed in a directory read only'
            }
        }

        It 'Shows the resultant password settings of a user or a group from the menu of the list, its groups as they are now' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Admin Accounts,OU=Tier 0,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin (T0)')[0]
                & $Ui.UpdateObjectMenu | Should -BeTrue
                $Ui.objectResultantPasswordMenuItem.IsVisible | Should -BeTrue -Because 'it reads only: a directory read only shows it'
                Invoke-Click $Ui.objectResultantPasswordMenuItem
                $Resultant = $Ui.Console.ResultantWindows[0]
                $Resultant.Title | Should -Be 'Resultant Password Settings: Alice Martin (T0)'
                $Resultant.Owner | Should -Be $Ui.Window
                $Resultant.Tag.Ui.resultTitleTextBlock.Text | Should -Be 'Alice Martin (T0) (User)'
                $Resultant.Tag.Ui.appliedNameTextBlock.Text | Should -Be 'PSO - Tier 0 Admins'
                @($Resultant.Tag.Ui.candidatesList.ItemsSource.Status) | Should -Be @('Applies', 'Not applied')
                @($Resultant.Tag.Ui.resultSettingsList.ItemsSource | Where-Object Key -EQ 'Minimum password length')[0].Value | Should -Be '20 characters'
                Invoke-Click $Resultant.Tag.Ui.resultantCloseButton
                $Ui.Console.ResultantWindows.Count | Should -Be 0

                & $Ui.OpenContainer 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource)[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectResultantPasswordMenuItem.IsVisible | Should -BeFalse -Because 'a PSO applies to users'
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItems.Clear()
                foreach ($Name in 'Bob Durand', 'Claire Petit') { $Ui.objectGrid.SelectedItems.Add(@($Ui.objectGrid.ItemsSource | Where-Object Name -EQ $Name)[0]) }
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectResultantPasswordMenuItem.IsVisible | Should -BeFalse -Because 'one account at a time'
            }
            $Directory.IsReadOnly = $false
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Bob = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Bob Durand')[0]
                & $Ui.ShowResultantPassword $Bob
                @($Ui.Console.ResultantWindows)[-1].Tag.Ui.appliedNameTextBlock.Text | Should -Be 'Default domain password policy'
                $null = $Directory.AddGroupMember($Directory.FindObject('GG-Tier0-Admins'), @($Directory.FindObject('bdurand')))
                & $Ui.ShowResultantPassword $Bob
                @($Ui.Console.ResultantWindows)[-1].Tag.Ui.appliedNameTextBlock.Text | Should -Be 'PSO - Tier 0 Admins' -Because 'its groups as the directory has them now'
                $Ui.Console.ResultantWindows.Count | Should -Be 2 -Because 'several can be open, as the properties'
                & $Ui.OpenContainer 'OU=Groups,OU=Tier 0,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'GG-Tier0-Admins')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectResultantPasswordMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.objectResultantPasswordMenuItem
                @($Ui.Console.ResultantWindows)[-1].Tag.Ui.appliedCaptionTextBlock.Text | Should -Be 'Password settings its members get through this group'
            }
        }

        It 'Protects an object from accidental deletion, or no longer, from the page Object of its properties; a refusal clears it back' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Staging = 'OU=Staging,DC=corp,DC=contoso,DC=com'
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Staging')[0] 'Object'
                $State = $Ui.Console.PropertyWindows[0].Tag
                (Get-PSGPOAvaloniaControl $State.Window 'propertyTabs').SelectedItem.Header | Should -Be 'Object'
                $Box = $State.Protection
                $Box.Content | Should -Be 'Protect object from accidental deletion'
                $Box.IsChecked | Should -BeFalse
                $Box.IsHitTestVisible | Should -BeTrue -Because 'it can be changed'
                $Box.IsChecked = $true
                $Directory.TestDeletionProtection($Directory.FindObject($Staging)) | Should -BeTrue
                $Box.IsChecked = $false
                $Directory.TestDeletionProtection($Directory.FindObject($Staging)) | Should -BeFalse
                $State.Ui.propertiesErrorTextBlock.IsVisible | Should -BeFalse
                # Refused (the directory became read only): cleared back, said.
                $Directory.IsReadOnly = $true
                $Box.IsChecked = $true
                $Box.IsChecked | Should -BeFalse
                $State.Ui.propertiesErrorTextBlock.Text | Should -BeLike 'The protection of Staging from accidental deletion cannot be changed: *'
                $Directory.IsReadOnly = $false
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Staging')[0]
                $Ui.Console.PropertyWindows[0].Tag.Protection | Should -BeNullOrEmpty -Because 'nothing is changed in a directory read only'
            }
        }

        It 'Greys what the account does not manage, or shows only what it manages, its changes not offered' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.ManagerSids = Get-PSGPOMemoryManagerSid -Directory $Directory -Principal 'GG-Paris-Helpdesk'
            $Domain = 'DC=corp,DC=contoso,DC=com'
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.subtitleTextBlock.Text | Should -BeLike '* - what it does not manage is greyed'
                $Root = @($Ui.domainTreeView.ItemsSource)[0]
                $Root.Opacity | Should -BeLessThan 1
                @($Root.Children | Where-Object Header -EQ 'Sites')[0].Opacity | Should -BeLessThan 1
                @($Root.Children.Header) | Should -Contain 'Tier 0' -Because 'every account sees the whole domain'
                & $Ui.OpenContainer "OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0].Opacity | Should -Be 1
                @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Groups')[0].Opacity | Should -BeLessThan 1
                & $Ui.OpenContainer "OU=Groups,OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'GL-Paris-Share-RW')[0]
                $Ui.objectGrid.SelectedItem.Opacity | Should -BeLessThan 1
                & $Ui.UpdateObjectMenu | Should -BeTrue
                $Ui.objectPropertiesMenuItem.IsVisible | Should -BeTrue -Because 'it reads it'
                foreach ($Item in 'objectMoveMenuItem', 'objectDeleteMenuItem', 'objectRenameMenuItem', 'objectAddToGroupMenuItem') { $Ui[$Item].IsVisible | Should -BeFalse -Because "$Item changes what it does not manage" }
                & $Ui.OpenContainer "OU=Users,OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectResetPasswordMenuItem.IsVisible | Should -BeTrue -Because 'its password is delegated'
                foreach ($Item in 'objectMoveMenuItem', 'objectDeleteMenuItem', 'objectRenameMenuItem') { $Ui[$Item].IsVisible | Should -BeFalse -Because "$Item, the helpdesk deletes nor renames its users" }
                & $Ui.OpenContainer "OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                foreach ($Item in 'objectDelegateMenuItem', 'objectDelegateRoleMenuItem', 'objectMoveMenuItem', 'objectDeleteMenuItem', 'objectRenameMenuItem') {
                    $Ui[$Item].IsVisible | Should -BeFalse -Because "$Item, it manages the unit but may not change its permissions, delete it nor rename it"
                }
            }
            Mock Use-PSGPODomainConfiguration { }
            $Before = $script:PSGPOConfigurationState.Override
            $script:PSGPOConfigurationState.Override = @{ View = @{ ShowUnmanaged = $false } }
            try {
                Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                    param($Ui)
                    $Ui.subtitleTextBlock.Text | Should -BeLike '* - only what it manages is shown'
                    $Root = @($Ui.domainTreeView.ItemsSource)[0]
                    @($Root.Children.Header) | Should -Be @('Sites')
                    & $Ui.OpenContainer "OU=Paris,OU=Sites,$Domain"
                    Wait-ObjectList $Ui
                    @($Ui.objectGrid.ItemsSource.Name) | Should -Be @('Users', 'Workstations')
                }
            } finally { $script:PSGPOConfigurationState.Override = $Before }
        }

        It 'Hides what the account does not manage with What I manage, kept for the next start, or as the domain imposes it on its groups' {
            $SettingsBefore = $env:PSGPOTOOLS_SETTINGS_PATH
            $env:PSGPOTOOLS_SETTINGS_PATH = Join-Path $TestDrive "settings-$([guid]::NewGuid()).json"
            try {
                Start-PSGPOUsersWindow -Directory (Import-PSGPODirectory -Path $SamplePath) -OnShown {
                    param($Ui)
                    $Ui.managedToggleButton.IsVisible | Should -BeFalse -Because 'an administrator of the domain manages it all'
                }
                # What the account manages is read once for a directory: its groups given first.
                $Directory = Import-PSGPODirectory -Path $SamplePath
                $Directory.ManagerSids = Get-PSGPOMemoryManagerSid -Directory $Directory -Principal 'GG-Paris-Helpdesk'
                Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                    param($Ui)
                    @($Ui.managedToggleButton.IsVisible, $Ui.managedToggleButton.IsEnabled, $Ui.managedToggleButton.IsChecked) | Should -Be @($true, $true, $false)
                    @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Contain 'Tier 0'
                    $Ui.managedToggleButton.IsChecked = $true
                    $Ui.subtitleTextBlock.Text | Should -BeLike '* - only what it manages is shown'
                    @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Be @('Sites')
                }
                (Get-PSGPOUserSetting).ManagedOnly | Should -BeTrue
                Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                    param($Ui)
                    $Ui.managedToggleButton.IsChecked | Should -BeTrue -Because 'kept for the next start'
                    @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Be @('Sites')
                    $Ui.managedToggleButton.IsChecked = $false
                    $Ui.subtitleTextBlock.Text | Should -BeLike '* - what it does not manage is greyed'
                    @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Contain 'Tier 0'
                }
                (Get-PSGPOUserSetting).ManagedOnly | Should -BeFalse
                Mock Use-PSGPODomainConfiguration { }
                $Before = $script:PSGPOConfigurationState.Override
                try {
                    $script:PSGPOConfigurationState.Override = @{ View = @{ HideUnmanagedFor = 'GG-Unknown, GG-Paris-Helpdesk' } }
                    Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                        param($Ui)
                        @($Ui.managedToggleButton.IsChecked, $Ui.managedToggleButton.IsEnabled) | Should -Be @($true, $false) -Because 'the domain imposes it on the members of its groups'
                        [Avalonia.Controls.ToolTip]::GetTip($Ui.managedToggleButton) | Should -Be 'The configuration of the domain shows you only what you manage'
                        @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Be @('Sites')
                    }
                    $script:PSGPOConfigurationState.Override = @{ View = @{ HideUnmanagedFor = 'GG-Tier0-Admins' } }
                    Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                        param($Ui)
                        @($Ui.managedToggleButton.IsChecked, $Ui.managedToggleButton.IsEnabled) | Should -Be @($false, $true) -Because 'the account is not a member of the group'
                        @(@($Ui.domainTreeView.ItemsSource)[0].Children.Header) | Should -Contain 'Tier 0'
                    }
                } finally { $script:PSGPOConfigurationState.Override = $Before }
            } finally { $env:PSGPOTOOLS_SETTINGS_PATH = $SettingsBefore }
        }

        It 'Delegates the control of a container from the menus of the tree and of the list: the users or groups, the tasks' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Domain = 'DC=corp,DC=contoso,DC=com'
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateMenuItem.IsVisible | Should -BeTrue
                $null = & $Ui.UpdateTreeMenu
                $Ui.treeDelegateMenuItem.IsVisible | Should -BeTrue -Because 'the container selected in the tree'
                Invoke-Click $Ui.objectDelegateMenuItem
                $Window = $Ui.Console.DelegationWindow
                $Window.Owner | Should -Be $Ui.Window
                $Window.Title | Should -Be 'Delegation of Control: Users'
                $State = $Window.Tag
                $State.Ui.delegationMessageTextBlock.Text | Should -Be 'Delegate the control of the objects in corp.contoso.com/Sites/Lyon/Users to the users or groups below, for the roles and tasks checked.'
                @($State.Tasks.Keys) | Should -Contain 'ReadLapsPasswords' -Because 'the schema of the sample has LAPS'
                Invoke-Click $State.Ui.delegationOkButton
                $State.Ui.delegationErrorTextBlock.Text | Should -Be 'Check at least one role or task.'
                $State.Tasks['ResetUserPasswords'].IsChecked = $true
                $State.Tasks['UnlockUsers'].IsChecked = $true
                Invoke-Click $State.Ui.delegationOkButton
                $State.Ui.delegationErrorTextBlock.Text | Should -Be 'Add the users or groups to delegate the control to.'
                Invoke-Click $State.Ui.delegationAddButton
                $Select = $State.SelectWindow.Tag
                $Select.Ui.selectSearchTextBox.Text = 'GG-Paris'
                Invoke-PSGPOSelectObjectFind -State $Select
                $Select.Ui.selectGrid.SelectedItems.Add(@($Select.Ui.selectGrid.ItemsSource)[0])
                Invoke-Click $Select.Ui.selectOkButton
                @($State.Ui.delegationPrincipalList.ItemsSource) | Should -Be @('CORP\GG-Paris-Helpdesk')
                Invoke-Click $State.Ui.delegationOkButton
                $State.Done | Should -BeTrue
                # The shields read again: the container listed again, then the list says it.
                Wait-ObjectList $Ui
                $Ui.objectStatusTextBlock.Text | Should -Be 'The control of Users is delegated.'
                @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0].HasDelegation | Should -BeTrue
                @(Get-PSGPODelegation -Directory $Directory -Identity "OU=Users,OU=Lyon,OU=Sites,$Domain").Task | Should -Be @('ResetUserPasswords', 'UnlockUsers')

                # Not for an object, nor the builtin domain.
                & $Ui.OpenContainer "OU=Users,OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateMenuItem.IsVisible | Should -BeFalse
                & $Ui.OpenContainer $Domain
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Builtin')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateMenuItem.IsVisible | Should -BeFalse
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateMenuItem.IsVisible | Should -BeFalse -Because 'nothing is changed in a directory read only'
            }
        }

        It 'Delegates a role of the domain from the menus of the tree and of the list, the role checked in the window' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Domain = 'DC=corp,DC=contoso,DC=com'
            # No role yet: said in the menu.
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateRoleMenuItem.IsVisible | Should -BeTrue
                $Items = @($Ui.objectDelegateRoleMenuItem.Items)
                $Items.Count | Should -Be 1
                $Items[0].Header | Should -Be 'No role is defined in the domain: Delegation and Roles defines them.'
                $Items[0].IsEnabled | Should -BeFalse
            }
            New-PSGPODelegationRole -Directory $Directory -Name 'Helpdesk' -Description 'Passwords and lockouts' -Task ResetUserPasswords, UnlockUsers
            New-PSGPODelegationRole -Directory $Directory -Name 'Readers' -Task ReadUsers
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                @($Ui.objectDelegateRoleMenuItem.Items.Header) | Should -Be @('Helpdesk', 'Readers')
                [Avalonia.Controls.ToolTip]::GetTip(@($Ui.objectDelegateRoleMenuItem.Items)[0]) | Should -Be 'Passwords and lockouts'
                Invoke-Click @($Ui.objectDelegateRoleMenuItem.Items)[0]
                $State = $Ui.Console.DelegationWindow.Tag
                $Ui.Console.DelegationWindow.Title | Should -Be 'Delegation of Control: Users'
                @($State.Roles.Keys | Where-Object { $State.Roles[$_].IsChecked }) | Should -Be @('Helpdesk')
                $State.Container.DistinguishedName | Should -Be "OU=Users,OU=Lyon,OU=Sites,$Domain"
                $Ui.Console.DelegationWindow.Close()
                # The tree: the container selected there.
                $null = & $Ui.UpdateTreeMenu
                @($Ui.treeDelegateRoleMenuItem.Items.Header) | Should -Be @('Helpdesk', 'Readers')
                Invoke-Click @($Ui.treeDelegateRoleMenuItem.Items)[1]
                $State = $Ui.Console.DelegationWindow.Tag
                $State.Container.DistinguishedName | Should -Be "OU=Lyon,OU=Sites,$Domain"
                @($State.Roles.Keys | Where-Object { $State.Roles[$_].IsChecked }) | Should -Be @('Readers')
                # Not for an object, nor the builtin domain.
                & $Ui.OpenContainer $Domain
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Builtin')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateRoleMenuItem.IsVisible | Should -BeFalse
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectDelegateRoleMenuItem.IsVisible | Should -BeFalse -Because 'nothing is changed in a directory read only'
            }
        }

        It 'Defines the roles of the domain in the window Delegation of Control, and delegates them' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Domain = 'DC=corp,DC=contoso,DC=com'
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                Invoke-Click $Ui.objectDelegateMenuItem
                $State = $Ui.Console.DelegationWindow.Tag
                $State.Roles.Count | Should -Be 0
                $State.Ui.delegationRoleTextBlock.Text | Should -Be 'No role yet: a right-click here creates one.'

                # New role...: a task and a permission of its own.
                Invoke-Click $State.NewRoleMenuItem
                $Editor = $State.RoleWindow.Tag
                $State.RoleWindow.Owner | Should -Be $State.Window
                $State.RoleWindow.Title | Should -Be 'New role'
                Invoke-Click $Editor.Ui.roleOkButton
                $Editor.Ui.roleErrorTextBlock.Text | Should -Be 'Type the name of the role.'
                $Editor.Ui.roleNameTextBox.Text = 'Helpdesk'
                Invoke-Click $Editor.Ui.roleOkButton
                $Editor.Ui.roleErrorTextBlock.Text | Should -Be 'Check at least one task or add a permission.'
                $Editor.Tasks['UnlockUsers'].IsChecked = $true
                Invoke-Click $Editor.AddMenuItem
                $Entry = $Editor.EntryWindow.Tag
                $Entry.Ui.entryPrincipalTextBox.IsVisible | Should -BeFalse -Because 'a role is given to the account it is granted to'
                $Entry.Ui.entryKindComboBox.SelectedIndex = 3
                $Entry.Ui.entryObjectBox.Text = 'Reset Password'
                $Entry.Ui.entryAppliesComboBox.SelectedItem = 'Descendant User objects'
                Invoke-Click $Entry.Ui.entryOkButton
                $Entry.Done | Should -BeTrue
                $Rows = @($Editor.Grid.ItemsSource)
                $Rows.Count | Should -Be 1
                $Rows[0].Type | Should -Be 'Allow'
                $Rows[0].Access | Should -Be 'Reset Password'
                $Rows[0].AppliesTo | Should -Be 'Descendant User objects'
                $Editor.Ui.roleDescriptionTextBox.Text = 'Passwords and unlocking'
                Invoke-Click $Editor.Ui.roleOkButton
                $Editor.Done | Should -BeTrue
                $Role = Get-PSGPODelegationRole -Directory $Directory -Name 'Helpdesk'
                $Role.Tasks | Should -Be @('UnlockUsers')
                $Role.Permissions[0].objectType | Should -Be 'Reset Password'
                $Role.Permissions[0].inheritedObjectType | Should -Be 'user'
                $Role.Permissions[0].Contains('principal') | Should -BeFalse
                @($State.Roles.Keys) | Should -Be @('Helpdesk')
                $State.Roles['Helpdesk'].Content | Should -Be 'Helpdesk - Passwords and unlocking'
                $State.Ui.delegationRoleTextBlock.Text | Should -Be 'A right-click on a role changes it; here, creates one.'

                # Edit role...: filled in; its permission edited; a name of another role refused.
                $Menu = @($State.Roles['Helpdesk'].ContextMenu.Items)
                @($Menu.Header) | Should -Be @('Edit role...', 'Delete role')
                Invoke-Click $Menu[0]
                $Editor = $State.RoleWindow.Tag
                $State.RoleWindow.Title | Should -Be 'Role: Helpdesk'
                $Editor.Ui.roleDescriptionTextBox.Text | Should -Be 'Passwords and unlocking'
                $Editor.Tasks['UnlockUsers'].IsChecked | Should -BeTrue
                $Editor.Grid.SelectedItems.Add(@($Editor.Grid.ItemsSource)[0])
                Invoke-Click $Editor.EditMenuItem
                $Entry = $Editor.EntryWindow.Tag
                $Entry.Ui.entryObjectBox.Text | Should -Be 'Reset Password'
                $Entry.Ui.entryAppliesComboBox.SelectedItem | Should -Be 'Descendant User objects'
                $Entry.Ui.entryAppliesComboBox.SelectedItem = 'Descendant InetOrgPerson objects'
                Invoke-Click $Entry.Ui.entryOkButton
                @($Editor.Grid.ItemsSource).Count | Should -Be 1 -Because 'the permission replaced'
                @($Editor.Grid.ItemsSource)[0].AppliesTo | Should -Be 'Descendant InetOrgPerson objects'
                $Editor.Tasks['ResetUserPasswords'].IsChecked = $true
                Invoke-Click $Editor.Ui.roleOkButton
                (Get-PSGPODelegationRole -Directory $Directory -Name 'Helpdesk').Tasks | Should -Be @('ResetUserPasswords', 'UnlockUsers')
                Invoke-Click $State.NewRoleMenuItem
                $Second = $State.RoleWindow.Tag
                $Second.Ui.roleNameTextBox.Text = 'helpdesk'
                $Second.Tasks['ReadUsers'].IsChecked = $true
                Invoke-Click $Second.Ui.roleOkButton
                $Second.Ui.roleErrorTextBlock.Text | Should -Be "The role 'helpdesk' is already defined."
                $Second.Ui.roleNameTextBox.Text = 'Readers'
                Invoke-Click $Second.Ui.roleOkButton
                @($State.Roles.Keys) | Should -Be @('Helpdesk', 'Readers')

                # Granted from the window, with a task.
                $State.Roles['Helpdesk'].IsChecked = $true
                $State.Tasks['ReadUsers'].IsChecked = $true
                $State.Principals.Add(@{ Name = 'CORP\GG-Paris-Helpdesk'; Sid = (Resolve-PSGPOPrincipalSid -Directory $Directory -Principal 'GG-Paris-Helpdesk') })
                Invoke-Click $State.Ui.delegationOkButton
                $State.Done | Should -BeTrue
                $Assigned = @(Get-PSGPORoleAssignment -Directory $Directory -SearchBase "OU=Users,OU=Lyon,OU=Sites,$Domain")
                @($Assigned | ForEach-Object { "$($_.Role) $($_.State)" }) | Should -Be @('Helpdesk Granted', 'Readers Granted') -Because 'the task ReadUsers is the role Readers'
                $Assigned[0].Principal | Should -Be 'CORP\GG-Paris-Helpdesk'

                # Delete role, once confirmed: the entries stay.
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                Invoke-Click $Ui.objectDelegateMenuItem
                $State = $Ui.Console.DelegationWindow.Tag
                Invoke-Click @($State.Roles['Readers'].ContextMenu.Items)[1]
                $State.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be "Delete the role 'Readers' of the domain? The containers it was given on keep their entries."
                Invoke-Click $State.ActionWindow.Tag.Ui.actionOkButton
                @($State.Roles.Keys) | Should -Be @('Helpdesk')
                @(Get-PSGPODelegationRole -Directory $Directory).Name | Should -Be @('Helpdesk')
                @(Get-PSGPODelegation -Directory $Directory -Identity "OU=Users,OU=Lyon,OU=Sites,$Domain").Task | Should -Contain 'ReadUsers'
            }

            # Not for an account that is not an administrator of the domain: the roles only checked.
            $Directory.IsDomainAdministrator = $false
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                $null = & $Ui.UpdateObjectMenu
                Invoke-Click $Ui.objectDelegateMenuItem
                $State = $Ui.Console.DelegationWindow.Tag
                $State.CanDefineRoles | Should -BeFalse
                @($State.Roles.Keys) | Should -Be @('Helpdesk')
                $State.Roles['Helpdesk'].ContextMenu | Should -BeNullOrEmpty
                $State.Ui.delegationRoleTextBlock.Text | Should -Be 'The roles of the domain, its administrators define them.'
            }
        }

        It 'Marks the containers that delegate with a shield, keeps only them with Delegated OUs, and shows what they delegate on their page Delegation' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Domain = 'DC=corp,DC=contoso,DC=com'
            $Workstations = "OU=Workstations,OU=Paris,OU=Sites,$Domain"
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Header = { param($Node) $Node.Header; foreach ($child in $Node.Children) { & $Header $child } }
                $Node = Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Paris
                $Node.HasDelegation | Should -BeTrue
                $Node.DelegationBrush | Should -Be '#107C10'
                $Node.ToolTip | Should -Be ($Paris + [System.Environment]::NewLine + [System.Environment]::NewLine + 'Delegated to:' + [System.Environment]::NewLine +
                    'CORP\GG-Paris-Helpdesk: Reset user passwords and force password change at next logon; Unlock user accounts')
                (Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Workstations).DelegationBrush | Should -Be '#CA5010' -Because 'partial'
                (Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName "OU=Sites,$Domain").HasDelegation | Should -BeFalse
                & $Ui.OpenContainer "OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                @($Ui.objectGrid.ItemsSource | Where-Object HasDelegation | ForEach-Object Name) | Should -Be @('Users', 'Workstations')
                @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Workstations')[0].ToolTip | Should -BeLike 'Delegated to:*(partial: 1 missing)'

                # Delegated OUs: the containers that delegate and the path to them, the selection kept.
                $All = @(& $Header $Ui.Console.Tree).Count
                $Ui.delegatedToggleButton.IsChecked = $true
                @(& $Header $Ui.Console.Tree) | Should -Be @('corp.contoso.com', 'Sites', 'Paris', 'Users', 'Workstations')
                $Ui.Console.Container.DistinguishedName | Should -Be "OU=Paris,OU=Sites,$Domain"
                $Ui.delegatedToggleButton.IsChecked = $false
                @(& $Header $Ui.Console.Tree).Count | Should -Be $All

                # The page Delegation of the workstations: the partial task granted again, then taken back.
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Workstations')[0] 'Delegation'
                $Properties = @($Ui.Console.PropertyWindows)[-1]
                $Tabs = Get-PSGPOAvaloniaControl $Properties 'propertyTabs'
                @($Tabs.Items.Header) | Should -Be @('General', 'Managed By', 'Object', 'Delegation', 'Attributes')
                $State = $Properties.Tag
                $Page = $State.Delegation
                $Page.Loaded | Should -BeTrue -Because 'the page shown first'
                @($Page.Grid.Columns.Header) | Should -Be @('Account', 'Granted', 'Kind', 'State')
                $Row = @($Page.Grid.ItemsSource)[0]
                "$($Row.Account) | $($Row.Granted) | $($Row.Kind) | $($Row.State)" | Should -Be 'CORP\GG-Paris-Helpdesk | Create, delete, and manage computer accounts | Task | Partial: 1 entry missing'
                $Page.Grid.SelectedItem = $Row
                Update-PSGPOPropertiesDelegationMenu -State $State | Should -BeTrue
                @($Page.RepairMenuItem, $Page.RevokeMenuItem, $Page.DelegateMenuItem | ForEach-Object IsVisible) | Should -Be @($true, $true, $true)
                Invoke-Click $Page.RepairMenuItem
                @($Page.Grid.ItemsSource)[0].State | Should -Be 'Granted'
                (Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Workstations).DelegationBrush | Should -Be '#107C10' -Because 'the console reads its shields again'
                $Page.Grid.SelectedItem = @($Page.Grid.ItemsSource)[0]
                $null = Update-PSGPOPropertiesDelegationMenu -State $State
                $Page.RepairMenuItem.IsVisible | Should -BeFalse -Because 'nothing is missing'
                Invoke-Click $Page.RevokeMenuItem
                $Page.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be 'Take back Create, delete, and manage computer accounts from CORP\GG-Paris-Helpdesk on corp.contoso.com/Sites/Paris/Workstations? Its entries are removed from the container.'
                Invoke-Click $Page.ActionWindow.Tag.Ui.actionOkButton
                @($Page.Grid.ItemsSource).Count | Should -Be 0
                $Page.None.IsVisible | Should -BeTrue
                $Page.None.Text | Should -Be 'This container delegates nothing.'
                (Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Workstations).HasDelegation | Should -BeFalse
                @(Get-PSGPODelegation -Directory $Directory -Identity $Workstations) | Should -BeNullOrEmpty

                # Delegate Control... from the page: the window of the delegation, owned by the properties.
                $null = Update-PSGPOPropertiesDelegationMenu -State $State
                $Page.DelegateMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Page.DelegateMenuItem
                $Page.DelegationWindow.Owner | Should -Be $Properties
                $Page.DelegationWindow.Title | Should -Be 'Delegation of Control: Workstations'

                # A user has no page Delegation.
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Alice Martin')[0]
                @((Get-PSGPOAvaloniaControl @($Ui.Console.PropertyWindows)[-1] 'propertyTabs').Items.Header) | Should -Not -Contain 'Delegation'
            }
            # Read only: what it delegates shown, nothing changed.
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Paris,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0] 'Delegation'
                $State = @($Ui.Console.PropertyWindows)[-1].Tag
                @($State.Delegation.Grid.ItemsSource).Count | Should -Be 2 -Because 'a row for each task'
                $State.Delegation.Grid.SelectedItem = @($State.Delegation.Grid.ItemsSource)[0]
                Update-PSGPOPropertiesDelegationMenu -State $State | Should -BeFalse
            }
        }

        It 'Speaks French in the shields, Delegated OUs and the page Delegation' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                Start-PSGPOUsersWindow -Directory $Directory -Language 'fr-FR' -OnShown {
                    param($Ui)
                    (Find-PSGPOTreeNode -Root $Ui.Console.Tree -DistinguishedName $Paris).ToolTip | Should -BeLike "*D`u{E9}l`u{E9}gu`u{E9} `u{E0} :*CORP\GG-Paris-Helpdesk : *"
                    @($Ui.delegatedToggleButton.Content.Children)[1].Text | Should -Be "OU d`u{E9}l`u{E9}gu`u{E9}es"
                    & $Ui.OpenContainer 'OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                    Wait-ObjectList $Ui
                    & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Workstations')[0] 'Delegation'
                    $Properties = @($Ui.Console.PropertyWindows)[-1]
                    @((Get-PSGPOAvaloniaControl $Properties 'propertyTabs').Items.Header) | Should -Contain "D`u{E9}l`u{E9}gation"
                    @($Properties.Tag.Delegation.Grid.ItemsSource)[0].Kind | Should -Be "T`u{E2}che"
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }

        It 'Shows the permissions of an object on its Security page in the advanced view, and changes them from the menu of its list' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Domain = 'DC=corp,DC=contoso,DC=com'
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                $Users = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0]
                & $Ui.ShowProperties $Users
                @((Get-PSGPOAvaloniaControl @($Ui.Console.PropertyWindows)[-1] 'propertyTabs').Items.Header) | Should -Not -Contain 'Security' -Because 'as Active Directory Users and Computers, in the advanced view only'
                $Ui.Console.Advanced = $true
                & $Ui.ShowProperties $Users 'Security'
                $State = @($Ui.Console.PropertyWindows)[-1].Tag
                (Get-PSGPOAvaloniaControl $State.Window 'propertyTabs').SelectedItem.Header | Should -Be 'Security'
                $Security = $State.Security
                $Security.Loaded | Should -BeTrue -Because 'read when its page is shown'
                $Security.Owner.Text | Should -Be 'CORP\Domain Admins'
                $Security.Inheritance.Text | Should -Be 'The permissions of its container apply to it'
                $Rows = @($Security.Grid.ItemsSource)
                $Rows.Count | Should -BeGreaterThan 0
                @($Rows | Where-Object InheritedFrom -NE 'corp.contoso.com').Count | Should -Be 0 -Because 'they all come from the domain'
                @($Security.Grid.Columns.Header) | Should -Be @('Type', 'Principal', 'Access', 'Inherited from', 'Applies to')
                Update-PSGPOPropertiesSecurityMenu -State $State | Should -BeTrue
                $Security.AddMenuItem.IsVisible | Should -BeTrue
                $Security.EditMenuItem.IsVisible | Should -BeFalse -Because 'no entry selected'
                $Security.OwnerMenuItem.IsVisible | Should -BeTrue
                $Security.DisableMenuItem.IsVisible | Should -BeTrue
                $Security.EnableMenuItem.IsVisible | Should -BeFalse
                $Security.Grid.SelectedItems.Add($Rows[0])
                $null = Update-PSGPOPropertiesSecurityMenu -State $State
                $Security.EditMenuItem.IsVisible | Should -BeFalse -Because 'an inherited entry is changed on the container it comes from'
                $Security.RemoveMenuItem.IsVisible | Should -BeFalse

                # Add: an extended right for the users below.
                Invoke-Click $Security.AddMenuItem
                $Entry = $Security.EntryWindow.Tag
                $Security.EntryWindow.Title | Should -Be 'Permission Entry for Users'
                Invoke-Click $Entry.Ui.entryOkButton
                $Entry.Ui.entryErrorTextBlock.Text | Should -Be 'Type the account the permission is for, or select it.'
                $Entry.Ui.entryPrincipalTextBox.Text = 'GG-Paris-Helpdesk'
                $Entry.Ui.entryKindComboBox.SelectedIndex = 3
                $Entry.Ui.entryRightsPanel.IsEnabled | Should -BeFalse -Because 'the permissions of one extended right'
                $Entry.Ui.entryObjectBox.ItemsSource | Should -Contain 'Reset Password'
                $Entry.Ui.entryObjectBox.Text = 'Reset Password'
                $Entry.Ui.entryAppliesComboBox.SelectedItem = 'Descendant User objects'
                Invoke-Click $Entry.Ui.entryOkButton
                $Entry.Done | Should -BeTrue
                $Added = @($Security.Grid.ItemsSource | Where-Object Access -EQ 'Reset Password')
                $Added.Count | Should -Be 1
                $Added[0].Principal | Should -Be 'CORP\GG-Paris-Helpdesk'
                $Added[0].InheritedFrom | Should -Be 'None'
                $Added[0].AppliesTo | Should -Be 'Descendant User objects'

                # Edit: the entry filled in, denied now.
                $Security.Grid.SelectedItems.Clear()
                $Security.Grid.SelectedItems.Add($Added[0])
                $null = Update-PSGPOPropertiesSecurityMenu -State $State
                $Security.EditMenuItem.IsVisible | Should -BeTrue
                $Security.RemoveMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Security.EditMenuItem
                $Edit = $Security.EntryWindow.Tag
                $Edit.Ui.entryPrincipalTextBox.Text | Should -Be 'CORP\GG-Paris-Helpdesk'
                $Edit.Ui.entryKindComboBox.SelectedIndex | Should -Be 3
                $Edit.Ui.entryObjectBox.Text | Should -Be 'Reset Password'
                $Edit.Ui.entryAppliesComboBox.SelectedItem | Should -Be 'Descendant User objects'
                $Edit.Ui.entryTypeComboBox.SelectedIndex = 1
                Invoke-Click $Edit.Ui.entryOkButton
                $Edited = @($Security.Grid.ItemsSource | Where-Object Access -EQ 'Reset Password')
                $Edited.Count | Should -Be 1 -Because 'the entry replaced'
                $Edited[0].Type | Should -Be 'Deny'

                # Remove, once confirmed.
                $Security.Grid.SelectedItems.Clear()
                $Security.Grid.SelectedItems.Add($Edited[0])
                Invoke-Click $Security.RemoveMenuItem
                $Security.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be 'Do you want to remove the selected permission(s) from Users?'
                Invoke-Click $Security.ActionWindow.Tag.Ui.actionOkButton
                @($Security.Grid.ItemsSource | Where-Object Access -EQ 'Reset Password').Count | Should -Be 0

                # The general permissions of an account.
                Invoke-Click $Security.AddMenuItem
                $General = $Security.EntryWindow.Tag
                $General.Ui.entryPrincipalTextBox.Text = 'Nobody'
                Invoke-Click $General.Ui.entryOkButton
                $General.Ui.entryErrorTextBlock.Text | Should -Be 'Check at least one permission.'
                $General.Rights['ListChildren'].IsChecked = $true
                $General.Rights['ReadProperty'].IsChecked = $true
                Invoke-Click $General.Ui.entryOkButton
                $General.Ui.entryErrorTextBlock.Text | Should -BeLike "*No object 'Nobody'*"
                $General.Ui.entryPrincipalTextBox.Text = 'NT AUTHORITY\Authenticated Users'
                Invoke-Click $General.Ui.entryOkButton
                @($Security.Grid.ItemsSource | Where-Object { $_.InheritedFrom -eq 'None' }).Access | Should -Be @('List contents, Read all properties')

                # The owner, the inheritance.
                Invoke-Click $Security.OwnerMenuItem
                $Security.ActionWindow.Tag.Ui.actionNameTextBox.Text | Should -Be 'CORP\Domain Admins'
                $Security.ActionWindow.Tag.Ui.actionNameTextBox.Text = 'GG-Paris-Helpdesk'
                Invoke-Click $Security.ActionWindow.Tag.Ui.actionOkButton
                $Security.Owner.Text | Should -Be 'CORP\GG-Paris-Helpdesk'
                Invoke-Click $Security.ConvertMenuItem
                Invoke-Click $Security.ActionWindow.Tag.Ui.actionOkButton
                $Security.Inheritance.Text | Should -Be 'Disabled: only the permissions set on it apply'
                @($Security.Grid.ItemsSource | Where-Object { $_.InheritedFrom -ne 'None' }).Count | Should -Be 0 -Because 'its inherited entries became its own'
                $null = Update-PSGPOPropertiesSecurityMenu -State $State
                $Security.EnableMenuItem.IsVisible | Should -BeTrue
                $Security.DisableMenuItem.IsVisible | Should -BeFalse
                Invoke-Click $Security.EnableMenuItem
                Invoke-Click $Security.ActionWindow.Tag.Ui.actionOkButton
                $Security.Inheritance.Text | Should -Be 'The permissions of its container apply to it'
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Console.Advanced = $true
                & $Ui.OpenContainer "OU=Lyon,OU=Sites,$Domain"
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Users')[0] 'Security'
                $State = @($Ui.Console.PropertyWindows)[-1].Tag
                @($State.Security.Grid.ItemsSource).Count | Should -BeGreaterThan 0 -Because 'a directory read only shows its permissions'
                Update-PSGPOPropertiesSecurityMenu -State $State | Should -BeFalse -Because 'and changes nothing'
            }
        }

        It 'Shows the LAPS password of a computer on the LAPS page of its properties when asked for: shown, copied, expired, its history' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'PAR-WS-001')[0]
                & $Ui.UpdateObjectMenu | Should -BeTrue
                $Ui.objectLapsMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.objectLapsMenuItem
                $Properties = $Ui.Console.PropertyWindows[0]
                $Tabs = Get-PSGPOAvaloniaControl $Properties 'propertyTabs'
                $Tabs.SelectedItem.Header | Should -Be 'LAPS' -Because 'opened on its page'
                $State = $Properties.Tag
                $Laps = $State.Laps
                $Laps.Kind.Text | Should -Be 'Windows LAPS'
                $Laps.Password.Text | Should -BeNullOrEmpty -Because 'read when it is asked for, not when the page opens'
                $Laps.Account.Text | Should -BeNullOrEmpty
                $Laps.ExpireButton.IsVisible | Should -BeTrue
                Invoke-Click $Laps.ShowButton
                $Laps.Password.Text | Should -Be 'Tq4#wR8!kM2@vZ6x'
                $Laps.Password.RevealPassword | Should -BeTrue
                $Laps.ShowButton.Content | Should -Be 'Hide password'
                $Laps.Account.Text | Should -Be 'Administrator'
                $Laps.Updated.Text | Should -Be ([datetime]'2026-11-18T07:45:10Z').ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss', [cultureinfo]::InvariantCulture)
                $Laps.HistoryButton.IsVisible | Should -BeFalse -Because 'a clear password of Windows LAPS keeps no history'
                Invoke-Click $Laps.ShowButton
                $Laps.Password.RevealPassword | Should -BeFalse
                $Laps.ShowButton.Content | Should -Be 'Show password'
                Invoke-Click $Laps.CopyButton
                $Laps.Note.Text | Should -Be 'The LAPS password is copied to the clipboard.'
                $Before = [datetime]::UtcNow.AddSeconds(-1)
                Invoke-Click $Laps.ExpireButton
                $Directory.FindObject('PAR-WS-001').LapsExpirationTime | Should -BeGreaterThan $Before
                $Laps.Expiration.Text | Should -Be (Format-PSGPOLapsTime $Directory.FindObject('PAR-WS-001').LapsExpirationTime)
                $Laps.Note.Text | Should -Be 'The LAPS password has expired: PAR-WS-001 sets a new one at its next processing cycle.'
                $State.Ui.propertiesErrorTextBlock.IsVisible | Should -BeFalse

                # Legacy LAPS: no account kept.
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'PAR-WS-002')[0] 'LAPS'
                $Legacy = @($Ui.Console.PropertyWindows)[-1].Tag.Laps
                Invoke-Click $Legacy.ShowButton
                $Legacy.Password.Text | Should -Be 'Hn7$pB3%cX9&'
                $Legacy.Account.Text | Should -Be 'Not kept by legacy LAPS'
                $Legacy.Kind.Text | Should -Be 'Legacy Microsoft LAPS'

                # Encrypted, with the passwords kept before it.
                $Fs01 = $Directory.FindObject('FS01')
                & $Ui.OpenContainer $Fs01.GetParentDistinguishedName()
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'FS01')[0]
                $null = & $Ui.UpdateObjectMenu
                Invoke-Click $Ui.objectLapsMenuItem
                $Encrypted = @($Ui.Console.PropertyWindows)[-1].Tag.Laps
                Invoke-Click $Encrypted.CopyButton
                $Encrypted.Password.Text | Should -Be 'Wd3@nF7#qL5!xT9$'
                $Encrypted.Password.RevealPassword | Should -BeFalse -Because 'Copy does not show it'
                $Encrypted.Kind.Text | Should -Be 'Windows LAPS (encrypted)'
                $Encrypted.HistoryButton.IsVisible | Should -BeTrue
                Invoke-Click $Encrypted.HistoryButton
                $Encrypted.History.IsVisible | Should -BeTrue
                @($Encrypted.History.ItemsSource.Password) | Should -Be @('Bm6%kR2&vZ8@pQ4#', 'Jy9!cH4$wN1^sE7*') -Because 'newest first'
                @($Encrypted.History.Columns.Header) | Should -Be @('Updated', 'Account', 'Password')

                # A computer without LAPS, a user: no LAPS.
                & $Ui.OpenContainer 'OU=Staging,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'NEW-WS-1234')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectLapsMenuItem.IsVisible | Should -BeFalse
                & $Ui.ShowProperties $Ui.objectGrid.SelectedItem
                @((Get-PSGPOAvaloniaControl @($Ui.Console.PropertyWindows)[-1] 'propertyTabs').Items.Header) | Should -Not -Contain 'LAPS'
                & $Ui.OpenContainer $Paris
                Wait-ObjectList $Ui
                $Ui.objectGrid.SelectedItem = @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Bob Durand')[0]
                $null = & $Ui.UpdateObjectMenu
                $Ui.objectLapsMenuItem.IsVisible | Should -BeFalse
            }
            $Directory.IsReadOnly = $true
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'PAR-WS-001')[0] 'LAPS'
                $Laps = $Ui.Console.PropertyWindows[0].Tag.Laps
                $Laps.ExpireButton.IsVisible | Should -BeFalse -Because 'nothing is changed in a directory read only'
                Invoke-Click $Laps.ShowButton
                $Laps.Password.Text | Should -Be 'Tq4#wR8!kM2@vZ6x' -Because 'a read'
            }
        }

        It 'Says on the LAPS page why the password is not read' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.FindObject('PAR-WS-001').LapsData.Password = ''
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.OpenContainer 'OU=Workstations,OU=Paris,OU=Sites,DC=corp,DC=contoso,DC=com'
                Wait-ObjectList $Ui
                & $Ui.ShowProperties @($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'PAR-WS-001')[0] 'LAPS'
                $State = $Ui.Console.PropertyWindows[0].Tag
                Invoke-Click $State.Laps.ShowButton
                $State.Ui.propertiesErrorTextBlock.Text | Should -Be 'The LAPS password of PAR-WS-001 is encrypted and is not decrypted: The description of the domain gives no password for it.'
                $State.Laps.Password.RevealPassword | Should -BeFalse
                $State.Laps.Read | Should -BeNullOrEmpty
            }
        }

        It 'Says why a search cannot be made' {
            $Directory = [GPOToolsLdapDirectory]::new('corp.contoso.com', 'DC=corp,DC=contoso,DC=com', 'dc1.corp.contoso.com', 'Samba AD')
            $Directory.ContainersRead = $true
            Mock Read-PSGPOContainerObject { }
            Mock Find-PSGPOLdapObject { throw 'Size limit exceeded' }
            Mock Write-PSGPOLogEntry { }
            Start-PSGPOUsersWindow -Directory $Directory -OnShown {
                param($Ui)
                Wait-ObjectList $Ui
                $Ui.searchTextBox.Text = 'a'
                & $Ui.Search
                Invoke-UiLoop -Until { $Ui.Console.Search -and $Ui.Console.Search.Done }
                $Ui.objectStatusTextBlock.Text | Should -Be 'The search cannot be made: Size limit exceeded'
            }
            Should -Invoke Write-PSGPOLogEntry -ParameterFilter { $Level -eq 'Error' -and $Source -eq 'Users and Computers' }
        }

        It 'Shows the sample as a demonstration, and speaks French' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.IsDemonstration = $true
            try {
                Start-PSGPOUsersWindow -Directory $Directory -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.Window.Title | Should -BeLike 'HGPM - *'
                    $Ui.demoBanner.IsVisible | Should -BeTrue
                    $Ui.subtitleTextBlock.Text | Should -Be ("D$([char]0xE9)monstration : le domaine d'exemple corp.contoso.com")
                    @($Ui.objectGrid.Columns | ForEach-Object Header) | Should -Be @('Nom', 'Type', 'Description', 'Dossier')
                    @($Ui.searchTypeComboBox.Items | ForEach-Object Content) | Should -Be @('Tous les types', 'Utilisateurs', 'Groupes', 'Ordinateurs', 'Contacts')
                    & $Ui.OpenContainer 'CN=Users,DC=corp,DC=contoso,DC=com'
                    Wait-ObjectList $Ui
                    ($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Domain Admins').Type | Should -Be ("Groupe de s$([char]0xE9)curit$([char]0xE9) - Global")
                    ($Ui.objectGrid.ItemsSource | Where-Object Name -EQ 'Administrator').Type | Should -Be 'Utilisateur'
                    $Ui.objectCountTextBlock.Text | Should -Be '7 objet(s)'
                    @($Ui.statusBarList.ItemsSource).Text | Should -Contain ("Aucun contr$([char]0xF4)leur de domaine : annuaire de d$([char]0xE9)monstration")
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }

        It 'Opens from Show-UsersAndComputersAvalonia: the domain read, else the sample when the computer is in no domain' {
            Mock Start-PSGPOUsersWindow { $script:Opened = @{ Directory = $Directory; DirectoryError = $DirectoryError; DomainParameters = $DomainParameters; Language = $Language } }
            Mock Get-PSGPOPlatform { [GPOToolsPlatform]@{ ComputerName = 'pc'; OperatingSystem = 'Windows' } }
            try {
                Show-UsersAndComputersAvalonia -Language 'fr-FR'
                $script:Opened.Directory.IsDemonstration | Should -BeTrue
                $script:Opened.Directory.DomainName | Should -Be 'corp.contoso.com'
                $script:Opened.Language | Should -Be 'fr-FR'
                Mock Get-PSGPODirectory { throw 'LDAP connection failed' }
                Show-UsersAndComputersAvalonia -Server 'dc1.corp.contoso.com' -Language 'en-US'
                $script:Opened.Directory | Should -BeNullOrEmpty
                $script:Opened.DirectoryError | Should -Be 'LDAP connection failed'
                $script:Opened.DomainParameters.Server | Should -Be 'dc1.corp.contoso.com'
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }
    }

    Describe 'Password Settings window' -Skip:$AvaloniaMissing {
        BeforeAll {
            # The accounts and the PSOs of the tests of HGPM.
            $PolicySample = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'PasswordPolicy.sample.json'
            function Get-PolicyRow {
                param($Ui, [string]$Name)
                @($Ui.policiesList.ItemsSource | Where-Object Name -EQ $Name)[0]
            }
        }

        It 'Lists the PSOs by order of priority, the details of the one selected, the policy of the domain, and its menu' {
            $Directory = Import-PSGPODirectory -Path $PolicySample
            Start-PSGPOPasswordPolicyWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Ui.policiesView.IsVisible | Should -BeTrue
                $Ui.resultantView.IsVisible | Should -BeFalse
                @($Ui.policiesList.ItemsSource).Count | Should -Be 7
                @($Ui.policiesList.ItemsSource)[0].Name | Should -Be 'PSO - VPN Users'
                $Ui.policiesHeaderTextBlock.Text | Should -Be '7 password settings objects, by order of priority (the lowest precedence first)'
                $Ui.domainPolicyTextBlock.Text | Should -Be '7 characters, history 24, expires after 42 days, no lockout'
                (Get-PolicyRow $Ui 'PSO - Tier 0 Admins').IsProtected | Should -BeTrue
                $Ui.policyEmptyTextBlock.IsVisible | Should -BeTrue
                $Ui.policiesList.SelectedItem = Get-PolicyRow $Ui 'PSO - Tier 0 Admins'
                $Ui.policyTitleTextBlock.Text | Should -Be 'PSO - Tier 0 Admins'
                @($Ui.policySettingsList.ItemsSource | Where-Object Key -EQ 'Minimum password length')[0].Value | Should -Be '20 characters'
                @($Ui.policySettingsList.ItemsSource | Where-Object Key -EQ 'Account will be locked out')[0].Value | Should -Be 'Until an administrator manually unlocks the account'
                $Ui.appliesToHeaderTextBlock.Text | Should -Be 'Directly Applies To (1)'
                @($Ui.appliesToList.ItemsSource.Name) | Should -Be @('Tier 0 Admins')
                @($Ui.appliesToList.ItemsSource.Kind) | Should -Be @('Global security group')
                & $Ui.UpdateMenu | Should -BeTrue
                $Ui.policyNewMenuItem.IsVisible | Should -BeTrue
                $Ui.policyPropertiesMenuItem.IsVisible | Should -BeTrue
                $Ui.policyDeleteMenuItem.IsVisible | Should -BeTrue
                $Ui.policiesList.SelectedItem = $null
                & $Ui.UpdateMenu | Should -BeTrue -Because 'New, anywhere in the list'
                $Ui.policyPropertiesMenuItem.IsVisible | Should -BeFalse
                $Ui.policyNewSeparator.IsVisible | Should -BeFalse
                $Ui.demoBanner.IsVisible | Should -BeFalse
                $Ui.errorBanner.IsVisible | Should -BeFalse
            }
        }

        It 'Creates a PSO in its window once its settings are right, then changes it' {
            $Directory = Import-PSGPODirectory -Path $PolicySample
            Start-PSGPOPasswordPolicyWindow -Directory $Directory -OnShown {
                param($Ui)
                Invoke-Click $Ui.policyNewMenuItem
                $Editor = $Ui.Pso.EditorWindow
                $Editor.Title | Should -Be 'Create Password Settings'
                $Editor.Owner | Should -Be $Ui.Window
                $State = $Editor.Tag
                $State.Ui.editorProtectCheckBox.IsChecked | Should -BeTrue -Because 'as the Administrative Center'
                $State.Ui.editorEnforceLockoutCheckBox.IsChecked | Should -BeFalse
                $State.Ui.editorLockoutPanel.IsEnabled | Should -BeFalse
                $State.Ui.editorNameTextBox.Text = 'PSO - Helpdesk'
                Invoke-Click $State.Ui.editorOkButton
                $State.Ui.editorErrorTextBlock.Text | Should -Be 'The precedence is a number of 1 or more.'
                $State.Ui.editorPrecedenceUpDown.Value = 3
                $State.Ui.editorEnforceMinAgeCheckBox.IsChecked = $true
                $State.Ui.editorMinAgeUpDown.Value = 50
                Invoke-Click $State.Ui.editorOkButton
                $State.Ui.editorErrorTextBlock.Text | Should -Be 'The minimum password age is shorter than the maximum password age.'
                $State.Ui.editorMinAgeUpDown.Value = 2
                $State.Ui.editorEnforceLockoutCheckBox.IsChecked = $true
                $State.Ui.editorLockoutPanel.IsEnabled | Should -BeTrue
                $State.Ui.editorSubjectSearchTextBox.Text = 'jdup'
                Invoke-Click $State.Ui.editorSubjectSearchButton
                @($State.Ui.editorSubjectResultsList.ItemsSource.Name) | Should -Be @('Jean Dupont')
                $State.Ui.editorSubjectResultsList.SelectedItems.Add(@($State.Ui.editorSubjectResultsList.ItemsSource)[0])
                Invoke-Click $State.Ui.editorSubjectAddButton
                Invoke-Click $State.Ui.editorSubjectAddButton
                @($State.Ui.editorSubjectsList.ItemsSource.Name) | Should -Be @('Jean Dupont') -Because 'once'
                Invoke-Click $State.Ui.editorOkButton
                $Editor.IsVisible | Should -BeFalse
                $Ui.Pso.EditorWindow | Should -BeNullOrEmpty
                $Ui.policiesList.SelectedItem.Name | Should -Be 'PSO - Helpdesk'
                @($Ui.policiesList.ItemsSource)[0].Name | Should -Be 'PSO - Helpdesk' -Because 'by order of priority'
                $Ui.policyStatusTextBlock.Text | Should -Be 'Saved: PSO - Helpdesk.'
                $New = $Ui.Pso.Store.FindPolicy('PSO - Helpdesk')
                $New.MinPasswordAge | Should -Be ([TimeSpan]::FromDays(2))
                $New.LockoutThreshold | Should -Be 5
                $New.ProtectedFromAccidentalDeletion | Should -BeTrue
                (Resolve-PSGPOPasswordPolicy -Store $Ui.Pso.Store -Account $Ui.Pso.Store.ResolveAccount('jdupont')).AppliedPolicy | Should -Be 'PSO - Helpdesk'

                & $Ui.OpenEditor -Policy $New
                $State = $Ui.Pso.EditorWindow.Tag
                $Ui.Pso.EditorWindow.Title | Should -Be 'Password Settings: PSO - Helpdesk'
                $State.Ui.editorMinLengthUpDown.Value = 18
                $State.Ui.editorSubjectsList.SelectedItems.Add(@($State.Ui.editorSubjectsList.ItemsSource)[0])
                Invoke-Click $State.Ui.editorSubjectRemoveButton
                Invoke-Click $State.Ui.editorOkButton
                $New.MinPasswordLength | Should -Be 18
                $New.AppliesTo.Count | Should -Be 0
                $New.MinPasswordAge | Should -Be ([TimeSpan]::FromDays(2)) -Because 'what is not changed stays'
            }
        }

        It 'Deletes a PSO once confirmed, and keeps one protected from accidental deletion' {
            $Directory = Import-PSGPODirectory -Path $PolicySample
            Start-PSGPOPasswordPolicyWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.policiesList.SelectedItem = Get-PolicyRow $Ui 'PSO - Tier 0 Admins'
                Invoke-Click $Ui.policyDeleteMenuItem
                $Ui.policyStatusTextBlock.Text | Should -Be 'PSO - Tier 0 Admins is protected from accidental deletion: clear the protection in its properties first.'
                $Ui.Pso.ActionWindow | Should -BeNullOrEmpty
                $Ui.policiesList.SelectedItem = Get-PolicyRow $Ui 'PSO - IT Staff'
                Invoke-Click $Ui.policyDeleteMenuItem
                $Confirm = $Ui.Pso.ActionWindow
                $Confirm.Tag.Ui.actionMessageTextBlock.Text | Should -BeLike 'Delete the password settings object PSO - IT Staff?*'
                Invoke-Click $Confirm.Tag.Ui.actionOkButton
                @($Ui.policiesList.ItemsSource).Count | Should -Be 6
                Get-PolicyRow $Ui 'PSO - IT Staff' | Should -BeNullOrEmpty
                $Ui.policyStatusTextBlock.Text | Should -Be 'PSO - IT Staff deleted.'
            }
        }

        It 'Shows what applies to a user and why, a search of the users and groups' {
            $Directory = Import-PSGPODirectory -Path $PolicySample
            Start-PSGPOPasswordPolicyWindow -Directory $Directory -Identity bdurand -OnShown {
                param($Ui)
                $Ui.resultantView.IsVisible | Should -BeTrue -Because '-Identity opens the Resultant Password Settings view'
                $Ui.resultTitleTextBlock.Text | Should -Be 'Bob Durand (User)'
                $Ui.appliedNameTextBlock.Text | Should -Be 'PSO - Tier 1 Admins'
                $Ui.appliedSourceTextBlock.Text | Should -Be 'Computed from the password settings objects and the groups of the account.'
                @($Ui.candidatesList.ItemsSource.Status) | Should -Be @('Ignored', 'Applies', 'Not applied', 'Not applied')
                @($Ui.candidatesList.ItemsSource)[3].Name | Should -Be 'Default domain password policy'
                @($Ui.resultSettingsList.ItemsSource | Where-Object Key -EQ 'Minimum password length')[0].Value | Should -Be '16 characters'
                $Ui.groupRuleTextBlock.Text | Should -BeLike 'A password settings object applied to a group reaches its members through global security groups only.*'
                $Ui.identitySearchTextBox.Text = 'Tier'
                & $Ui.Search
                $Ui.identityStatusTextBlock.Text | Should -Be '3 users and groups found.'
                $Ui.identitiesList.SelectedItem = @($Ui.identitiesList.ItemsSource | Where-Object Name -EQ 'Tier 2 Admins')[0]
                $Ui.appliedCaptionTextBlock.Text | Should -Be 'Password settings its members get through this group'
                $Ui.appliedNameTextBlock.Text | Should -Be 'PSO - Tier 2 Admins'
                Invoke-Click $Ui.policiesButton
                $Ui.policiesView.IsVisible | Should -BeTrue
                $Ui.policiesButton.Classes.Contains('active') | Should -BeTrue
            }
        }

        It 'Changes nothing in a directory read only, shows the sample as a demonstration, says why a domain is not read' {
            $Directory = Import-PSGPODirectory -Path $PolicySample
            $Directory.IsReadOnly = $true
            $Directory.IsDemonstration = $true
            Start-PSGPOPasswordPolicyWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.demoBanner.IsVisible | Should -BeTrue
                $Ui.subtitleTextBlock.Text | Should -Be 'Demonstration: the sample domain corp.contoso.com'
                $Ui.policiesList.SelectedItem = Get-PolicyRow $Ui 'PSO - IT Staff'
                & $Ui.UpdateMenu | Should -BeTrue
                $Ui.policyNewMenuItem.IsVisible | Should -BeFalse
                $Ui.policyDeleteMenuItem.IsVisible | Should -BeFalse
                $Ui.policyPropertiesMenuItem.IsVisible | Should -BeTrue -Because 'its settings can be read'
                Invoke-Click $Ui.policyPropertiesMenuItem
                $State = $Ui.Pso.EditorWindow.Tag
                $State.Ui.editorOkButton.IsEnabled | Should -BeFalse
                $State.Ui.editorErrorTextBlock.Text | Should -Be 'The directory is read only: nothing is changed.'
            }
            Start-PSGPOPasswordPolicyWindow -Directory $null -DirectoryError 'The server is not operational.' -OnShown {
                param($Ui)
                $Ui.errorBanner.IsVisible | Should -BeTrue
                $Ui.errorBannerTextBlock.Text | Should -Be 'The domain could not be read: The server is not operational.'
                @($Ui.policiesList.ItemsSource).Count | Should -Be 0
                & $Ui.UpdateMenu | Should -BeFalse -Because 'nothing to show without the domain'
                $Ui.identitySearchButton.IsEnabled | Should -BeFalse
            }
        }

        It 'Speaks French' {
            try {
                $null = Set-PSGPOLanguage -Language 'fr-FR'
                Start-PSGPOPasswordPolicyWindow -Directory (Import-PSGPODirectory -Path $PolicySample) -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.Window.Title | Should -BeLike 'HGPM - *'
                    $Ui.policyNewMenuItem.Header | Should -Be "Nouveaux param`u{E8}tres de mot de passe..."
                    $Ui.policiesList.SelectedItem = Get-PolicyRow $Ui 'PSO - Tier 0 Admins'
                    @($Ui.policySettingsList.ItemsSource | Where-Object Key -EQ 'Longueur minimale du mot de passe')[0].Value | Should -Be "20 caract`u{E8}res"
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }

        It 'Opens on the sample policies when no domain is discovered' {
            Mock Get-PSGPOPlatform { [GPOToolsPlatform]@{ OperatingSystem = 'Linux' } }
            Mock Start-PSGPOPasswordPolicyWindow { }
            Show-PSOManagerAvalonia -Language en-US -View Resultant
            Should -Invoke Start-PSGPOPasswordPolicyWindow -Times 1 -Exactly -ParameterFilter {
                $Directory.IsDemonstration -and @((Get-PSGPOPasswordPolicyStore -Directory $Directory).Policies).Count -eq 7 -and $StartView -eq 'Resultant' -and -not $DirectoryError
            }
        }
    }

    Describe 'Delegation and Roles window' -Skip:$AvaloniaMissing {
        BeforeAll {
            $Domain = 'DC=corp,DC=contoso,DC=com'
            $LyonUsers = "OU=Users,OU=Lyon,OU=Sites,$Domain"
        }

        It 'Lists the roles of the domain, the details of the one selected and who holds it, and its menu' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            New-PSGPODelegationRole -Directory $Directory -Name 'Helpdesk' -Description 'Passwords and unlocking' -Task ResetUserPasswords, UnlockUsers `
                -Permission @{ rights = 'ReadProperty', 'WriteProperty'; objectType = 'mail'; appliesTo = 'Descendants'; inheritedObjectType = 'user' }
            New-PSGPODelegationRole -Directory $Directory -Name 'Readers' -Task ReadUsers
            Grant-PSGPODelegation -Directory $Directory -Identity $LyonUsers -Principal 'GG-Paris-Helpdesk' -Role 'Helpdesk'
            Start-PSGPODelegationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Ui.rolesView.IsVisible | Should -BeTrue
                $Ui.assignmentsView.IsVisible | Should -BeFalse
                $Ui.rolesHeaderTextBlock.Text | Should -Be '2 roles, in the configuration of the domain: the same for every console'
                $Rows = @($Ui.rolesList.ItemsSource)
                @($Rows.Name) | Should -Be @('Helpdesk', 'Readers')
                $Rows[0].Summary | Should -Be '2 tasks, 1 permission of its own - granted 2 times, 1 partial' -Because 'the users of Paris have its tasks, not its permission'
                $Rows[1].Summary | Should -Be '1 task - not granted'
                $Ui.roleEmptyTextBlock.IsVisible | Should -BeTrue
                $Ui.rolesList.SelectedItem = $Rows[0]
                $Ui.roleTitleTextBlock.Text | Should -Be 'Helpdesk'
                $Ui.roleDescriptionTextBlock.Text | Should -Be 'Passwords and unlocking'
                @($Ui.roleTasksList.ItemsSource) | Should -Be @('Reset user passwords and force password change at next logon', 'Unlock user accounts')
                @($Ui.rolePermissionsList.ItemsSource).Access | Should -Be 'Read and write mail'
                @($Ui.rolePermissionsList.ItemsSource).AppliesTo | Should -Be 'Descendant User objects'
                $Ui.roleHoldersHeaderTextBlock.Text | Should -Be 'Held by (2)'
                @($Ui.roleHoldersList.ItemsSource.Account | Select-Object -Unique) | Should -Be @('CORP\GG-Paris-Helpdesk')
                @($Ui.roleHoldersList.ItemsSource.Container) | Should -Be @('corp.contoso.com/Sites/Lyon/Users', 'corp.contoso.com/Sites/Paris/Users')
                @($Ui.roleHoldersList.ItemsSource.State) | Should -Be @('Granted', 'Partial: 1 entry missing')
                @($Ui.roleHoldersList.ItemsSource.Opacity) | Should -Be @(1, 1)
                & $Ui.UpdateRoleMenu | Should -BeTrue
                $Ui.roleNewMenuItem.IsVisible | Should -BeTrue
                $Ui.roleEditMenuItem.IsVisible | Should -BeTrue
                $Ui.roleDeleteMenuItem.IsVisible | Should -BeTrue
                $Ui.roleDelegateMenuItem.IsVisible | Should -BeTrue
                $Ui.rolesList.SelectedItem = $null
                & $Ui.UpdateRoleMenu | Should -BeTrue -Because 'New role, anywhere in the list'
                $Ui.roleEditMenuItem.IsVisible | Should -BeFalse
                $Ui.roleNewSeparator.IsVisible | Should -BeFalse
                $Ui.demoBanner.IsVisible | Should -BeFalse
                $Ui.errorBanner.IsVisible | Should -BeFalse

                # New role: in the window of a role owned by the console; listed once saved.
                Invoke-Click $Ui.roleNewMenuItem
                $Editor = $Ui.Rbac.RoleWindow
                $Editor.Owner | Should -Be $Ui.Window
                $Editor.Tag.Ui.roleNameTextBox.Text = 'Group managers'
                $Editor.Tag.Tasks['ModifyGroupMembership'].IsChecked = $true
                Invoke-Click $Editor.Tag.Ui.roleOkButton
                @($Ui.rolesList.ItemsSource.Name) | Should -Be @('Helpdesk', 'Readers', 'Group managers')
                $Ui.statusTextBlock.Text | Should -Be 'The roles of the domain are saved.'

                # Delegate this role: the container chosen, then the window Delegation of Control, the role checked.
                $Ui.rolesList.SelectedItem = @($Ui.rolesList.ItemsSource | Where-Object Name -EQ 'Readers')[0]
                Invoke-Click $Ui.roleDelegateMenuItem
                $Choose = $Ui.Rbac.ActionWindow.Tag
                $Choose.Ui.actionMessageTextBlock.Text | Should -Be 'The organizational unit or the container to delegate the control of:'
                $Choose.Ui.actionTreeView.SelectedItem = @(@(@($Choose.Ui.actionTreeView.ItemsSource)[0].Children | Where-Object Header -EQ 'Sites')[0].Children | Where-Object Header -EQ 'Lyon')[0]
                Invoke-Click $Choose.Ui.actionOkButton
                $Delegation = $Ui.Rbac.DelegationWindow.Tag
                $Delegation.Container.Name | Should -Be 'Lyon'
                $Delegation.Roles['Readers'].IsChecked | Should -BeTrue
                $Delegation.Roles['Helpdesk'].IsChecked | Should -BeFalse
                $Delegation.Principals.Add(@{ Name = 'CORP\GG-Paris-Helpdesk'; Sid = (Resolve-PSGPOPrincipalSid -Directory $Directory -Principal 'GG-Paris-Helpdesk') })
                Invoke-Click $Delegation.Ui.delegationOkButton
                $Delegation.Done | Should -BeTrue
                $Ui.statusTextBlock.Text | Should -Be 'The control of Lyon is delegated.'
                @($Ui.rolesList.ItemsSource | Where-Object Name -EQ 'Readers')[0].Summary | Should -Be '1 task - granted once'
            }
        }

        It 'Adds the predefined roles the domain has not yet, from the menu of the list of the roles' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODelegationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Ui.rolesEmptyTextBlock.IsVisible | Should -BeTrue
                $Ui.rolesEmptyTextBlock.Text | Should -BeLike '*Right-click here to add the predefined roles, or to create one*'
                & $Ui.UpdateRoleMenu | Should -BeTrue
                $Ui.rolePredefinedMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.rolePredefinedMenuItem
                @($Ui.rolesList.ItemsSource.Name) | Should -Be @('Helpdesk', 'Account managers', 'Group managers', 'Group members', 'Workstation technicians', 'LAPS readers', 'Readers', 'Group Policy links', 'Phone book',
                    'User accounts', 'Groups', 'Computers', 'Contact managers', 'Domain join', 'BitLocker recovery', 'LAPS expiration')
                $Ui.statusTextBlock.Text | Should -BeLike '16 predefined roles added: Helpdesk, Account managers, *, Phone book, User accounts, *, LAPS expiration.'
                # The sample delegates the management of the computers on the workstations of Paris, an entry removed: Computers, partial.
                @($Ui.rolesList.ItemsSource | Where-Object Name -EQ 'Computers')[0].Summary | Should -Be '1 task - granted once, 1 partial'
                $Ui.rolesEmptyTextBlock.IsVisible | Should -BeFalse
                # The sample delegates two tasks of the helpdesk on the users of Paris: the helpdesk, partial.
                @($Ui.rolesList.ItemsSource)[0].Summary | Should -Be '3 tasks - granted once, 1 partial'
                @($Ui.rolesList.ItemsSource)[1].Summary | Should -Be '3 tasks - not granted'
                & $Ui.UpdateRoleMenu | Should -BeTrue
                $Ui.rolePredefinedMenuItem.IsVisible | Should -BeFalse -Because 'the domain has them all'
            }
            @(Get-PSGPODelegationRole -Directory $Directory).Count | Should -Be 16
        }

        It 'Lists the roles of OADUC as such, copied in the configuration of HGPM with the first change, or says why not' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.OaducConfigurationBytes = [System.Text.Encoding]::UTF8.GetBytes("@{ Delegation = @{ Roles = @(@{ Name = 'Printers'; Tasks = @('UnlockUsers') }, @{ Name = 'Readers'; Tasks = @('ReadUsers') }) } }")
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            Start-PSGPODelegationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Rows = @($Ui.rolesList.ItemsSource)
                @($Rows.Name) | Should -Be @('Printers', 'Readers')
                $Rows[1].Summary | Should -Be '1 task - not granted - from OADUC'
                $Ui.rolesHeaderTextBlock.Text | Should -Be '2 roles, in the configuration of the domain: the same for every console - 2 from OADUC, copied in the configuration of HGPM with the first change of a role'
                Invoke-Click $Ui.roleNewMenuItem
                $Editor = $Ui.Rbac.RoleWindow
                $Editor.Tag.Ui.roleNameTextBox.Text = 'Group managers'
                $Editor.Tag.Tasks['ModifyGroupMembership'].IsChecked = $true
                Invoke-Click $Editor.Tag.Ui.roleOkButton
                @($Ui.rolesList.ItemsSource.Name) | Should -Be @('Printers', 'Readers', 'Group managers')
                @($Ui.rolesList.ItemsSource.Summary) -like '*OADUC*' | Should -BeNullOrEmpty
                $Ui.rolesHeaderTextBlock.Text | Should -Be '3 roles, in the configuration of the domain: the same for every console'
                $Ui.statusTextBlock.Text | Should -BeLike '*The roles and the DHCP servers of OADUC are now in the configuration of HGPM.'
            }

            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.OaducConfigurationBytes = [System.Text.Encoding]::UTF8.GetBytes('@{ Delegation = ')
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            Start-PSGPODelegationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Ui.rolesHeaderTextBlock.Text | Should -BeLike '*the roles of OADUC are left out, its configuration cannot be used: it is not PowerShell data*'
            }
        }

        It 'Says who holds what, the drift of a role, and grants its missing entries again or takes it back' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            New-PSGPODelegationRole -Directory $Directory -Name 'Helpdesk' -Task ResetUserPasswords, UnlockUsers
            Grant-PSGPODelegation -Directory $Directory -Identity $LyonUsers -Principal 'GG-Paris-Helpdesk' -Role 'Helpdesk'
            Grant-PSGPODelegation -Directory $Directory -Identity $LyonUsers -Principal 'GG-Paris-Helpdesk' -Task ModifyGroupMembership
            Set-PSGPODelegationRole -Directory $Directory -Name 'Helpdesk' -Task ResetUserPasswords, UnlockUsers, ReadUsers
            Start-PSGPODelegationConsole -Directory $Directory -StartView Assignments -OnShown {
                param($Ui)
                $Ui.assignmentsView.IsVisible | Should -BeTrue
                $Rows = @($Ui.assignmentGrid.ItemsSource)
                @($Rows | ForEach-Object { "$($_.Container) | $($_.Granted) | $($_.Kind) | $($_.State)" }) | Should -Be @(
                    'corp.contoso.com/Sites/Lyon/Users | Helpdesk | Role | Partial: 1 entry missing'
                    'corp.contoso.com/Sites/Lyon/Users | Reset user passwords and force password change at next logon | Task | Granted'
                    'corp.contoso.com/Sites/Lyon/Users | Unlock user accounts | Task | Granted'
                    'corp.contoso.com/Sites/Lyon/Users | Modify the membership of a group | Task | Granted'
                    'corp.contoso.com/Sites/Paris/Users | Helpdesk | Role | Partial: 1 entry missing'
                    'corp.contoso.com/Sites/Paris/Users | Reset user passwords and force password change at next logon | Task | Granted'
                    'corp.contoso.com/Sites/Paris/Users | Unlock user accounts | Task | Granted'
                    'corp.contoso.com/Sites/Paris/Workstations | Create, delete, and manage computer accounts | Task | Partial: 1 entry missing'
                ) -Because 'the containers in the order of the tree, the roles of each one first, then its tasks; a task of a role partial is said too'
                $Ui.assignmentsHeaderTextBlock.Text | Should -Be '8 roles and tasks given on 3 containers - 3 partial: entries are missing'
                $Ui.assignmentFilterTextBox.Text = 'Workstations'
                @($Ui.assignmentGrid.ItemsSource).Count | Should -Be 1
                $Ui.assignmentFilterTextBox.Text = 'nothing like it'
                $Ui.assignmentsEmptyTextBlock.Text | Should -Be 'Nothing matches the filter.'
                $Ui.assignmentFilterTextBox.Text = ''

                # Grant the missing entries again: the role granted, its tasks said by it.
                $Ui.assignmentGrid.SelectedItem = @($Ui.assignmentGrid.ItemsSource)[0]
                & $Ui.UpdateAssignmentMenu | Should -BeTrue
                $Ui.assignmentRepairMenuItem.IsVisible | Should -BeTrue
                $Ui.assignmentRevokeMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.assignmentRepairMenuItem
                $Ui.statusTextBlock.Text | Should -Be 'Helpdesk is granted again to CORP\GG-Paris-Helpdesk on Users.'
                @(@($Ui.assignmentGrid.ItemsSource) | Where-Object Container -EQ 'corp.contoso.com/Sites/Lyon/Users' | ForEach-Object { "$($_.Granted) $($_.State)" }) | Should -Be @(
                    'Helpdesk Granted', 'Modify the membership of a group Granted')

                # Take back, once confirmed.
                $Ui.assignmentGrid.SelectedItem = @($Ui.assignmentGrid.ItemsSource | Where-Object Granted -EQ 'Modify the membership of a group')[0]
                $null = & $Ui.UpdateAssignmentMenu
                $Ui.assignmentRepairMenuItem.IsVisible | Should -BeFalse -Because 'all its entries are there'
                Invoke-Click $Ui.assignmentRevokeMenuItem
                $Ui.Rbac.ActionWindow.Tag.Ui.actionMessageTextBlock.Text | Should -Be 'Take back Modify the membership of a group from CORP\GG-Paris-Helpdesk on corp.contoso.com/Sites/Lyon/Users? Its entries are removed from the container.'
                Invoke-Click $Ui.Rbac.ActionWindow.Tag.Ui.actionOkButton
                @($Ui.assignmentGrid.ItemsSource | Where-Object Granted -EQ 'Modify the membership of a group').Count | Should -Be 0
                @(Get-PSGPODelegation -Directory $Directory -Identity $LyonUsers).Task | Should -Not -Contain 'ModifyGroupMembership'

                # Delegate Control on the container of the row.
                $Ui.assignmentGrid.SelectedItem = @($Ui.assignmentGrid.ItemsSource)[0]
                Invoke-Click $Ui.assignmentDelegateMenuItem
                $Ui.Rbac.DelegationWindow.Tag.Container.DistinguishedName | Should -Be $LyonUsers
            }

            # Nothing changed in a directory read only, and an account greys what it does not manage.
            $Directory.IsReadOnly = $true
            Start-PSGPODelegationConsole -Directory $Directory -StartView Assignments -OnShown {
                param($Ui)
                $Ui.assignmentGrid.SelectedItem = @($Ui.assignmentGrid.ItemsSource)[0]
                & $Ui.UpdateAssignmentMenu | Should -BeFalse
                & $Ui.ShowView 'Roles'
                $Ui.rolesList.SelectedItem = @($Ui.rolesList.ItemsSource)[0]
                $null = & $Ui.UpdateRoleMenu
                $Ui.roleNewMenuItem.IsVisible | Should -BeFalse
                $Ui.roleDelegateMenuItem.IsVisible | Should -BeFalse
            }
        }

        It 'Opens on the sample as a demonstration, and speaks French' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.IsDemonstration = $true
            try {
                Start-PSGPODelegationConsole -Directory $Directory -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.demoBanner.IsVisible | Should -BeTrue
                    $Ui.Window.Title | Should -BeLike 'HGPM - *'
                    $Ui.rolesEmptyTextBlock.IsVisible | Should -BeTrue
                    $Ui.roleNewMenuItem.Header | Should -Be "Nouveau r`u{F4}le..."
                    $Ui.rolePredefinedMenuItem.Header | Should -Be "Ajouter les r`u{F4}les pr`u{E9}d`u{E9}finis"
                    $Ui.rolesEmptyTextBlock.Text | Should -BeLike "*ajouter les r`u{F4}les pr`u{E9}d`u{E9}finis*"
                    @($Ui.assignmentGrid.Columns.Header) | Should -Be @('Conteneur', 'Compte', "R`u{F4}le ou t`u{E2}che", 'Type', "`u{C9}tat")
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }
    }

    Describe 'DNS Manager window' -Skip:$AvaloniaMissing {
        It 'Shows the zones of the domain, the folders and records of a zone as the DNS Manager does' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODnsManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Root = @($Ui.dnsTreeView.ItemsSource)[0]
                $Root.Header | Should -Be 'corp.contoso.com'
                @($Root.Children.Header) | Should -Be @('Forward Lookup Zones', 'Reverse Lookup Zones')
                @($Root.Children[0].Children.Header) | Should -Be @('_msdcs.corp.contoso.com', 'corp.contoso.com')
                @($Ui.recordGrid.ItemsSource.Name) | Should -Be @('_msdcs.corp.contoso.com', 'corp.contoso.com', '0.10.in-addr.arpa') -Because 'the domain lists its zones'
                @($Ui.recordGrid.ItemsSource.Type | Select-Object -Unique) | Should -Be @('Active Directory-Integrated Primary')

                # A zone: its folders, then its records; the line of the zone.
                $Zone = & $Ui.SelectZone -Name 'corp.contoso.com'
                $Ui.nodeTitleTextBlock.Text | Should -Be 'corp.contoso.com'
                $Ui.nodePathTextBlock.Text | Should -Be 'Active Directory-Integrated Primary - All DNS servers in this domain - Dynamic updates: Secure only - Aging: no-refresh 168 h, refresh 168 h'
                @($Zone.Children.Header) | Should -Be @('_sites', '_tcp', '_udp')
                $Rows = @($Ui.recordGrid.ItemsSource)
                @($Rows | Where-Object Kind -EQ 'Folder' | ForEach-Object Name) | Should -Be @('_sites', '_tcp', '_udp')
                $Soa = @($Rows | Where-Object Kind -EQ 'Record')[0]
                "$($Soa.Name) | $($Soa.Type) | $($Soa.Data) | $($Soa.TimeStamp)" | Should -Be '(same as parent folder) | Start of Authority (SOA) | [214], dc01.corp.contoso.com., hostmaster.corp.contoso.com. | static'
                @($Rows | Where-Object Name -EQ 'fs01').TimeStamp | Should -Be 'static'
                @($Rows | Where-Object Name -EQ 'par-ws-001').TimeStamp | Should -Not -Be 'static' -Because 'a record its computer refreshes'
                @($Rows | Where-Object Name -EQ 'dc01' | ForEach-Object Type) | Should -Be @('Host (A)', 'IPv6 Host (AAAA)')
                @($Rows | Where-Object Name -EQ 'intranet').Data | Should -Be 'fs01.corp.contoso.com.'

                # A folder opened from the list: its records by their first label.
                & $Ui.OpenRow @($Rows | Where-Object Name -EQ '_tcp')[0]
                $Ui.nodeTitleTextBlock.Text | Should -Be '_tcp'
                $Ui.nodePathTextBlock.Text | Should -Be '_tcp.corp.contoso.com'
                @($Ui.recordGrid.ItemsSource | ForEach-Object { "$($_.Name) $($_.Data)" }) | Should -Be @(
                    '_gc [0][100][3268] dc01.corp.contoso.com.', '_kerberos [0][100][88] dc01.corp.contoso.com.', '_kerberos [0][100][88] dc02.corp.contoso.com.'
                    '_kpasswd [0][100][464] dc01.corp.contoso.com.', '_ldap [0][100][389] dc01.corp.contoso.com.', '_ldap [0][100][389] dc02.corp.contoso.com.')

                # The zone of the forest, a folder below a folder; the reverse zone and its folders.
                $null = & $Ui.SelectZone -Name '_msdcs.corp.contoso.com' -Folder '_tcp.dc'
                $Ui.nodePathTextBlock.Text | Should -Be '_tcp.dc._msdcs.corp.contoso.com'
                @($Ui.recordGrid.ItemsSource.Name) | Should -Be @('_kerberos', '_ldap', '_ldap')
                $Reverse = & $Ui.SelectZone -Name '0.10.in-addr.arpa'
                @($Reverse.Children.Header) | Should -Be @('0', '1')
                $null = & $Ui.SelectZone -Name '0.10.in-addr.arpa' -Folder '1'
                @($Ui.recordGrid.ItemsSource | ForEach-Object { "$($_.Name) $($_.Type) $($_.Data)" }) | Should -Be @('101 Pointer (PTR) par-ws-001.corp.contoso.com.', '102 Pointer (PTR) par-ws-002.corp.contoso.com.')

                # Refresh: the folder shown stays.
                & $Ui.Refresh
                $Ui.nodePathTextBlock.Text | Should -Be '1.0.10.in-addr.arpa'
                $Ui.demoBanner.IsVisible | Should -BeFalse
            }
        }

        It 'Changes the replication scope of a zone from its menu or its properties, and its type to a file and back' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            New-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com'
            Mock Write-PSGPOAuditEntry { }
            Start-PSGPODnsManagerWindow -Directory $Directory -Zone 'apps.corp.contoso.com' -OnShown {
                param($Ui)
                $Shown = {
                    param($Prefix)
                    $null = & $Ui.UpdateMenu -Prefix $Prefix
                    @(foreach ($Name in 'NewHost', 'Delegate', 'Scope', 'ZoneType', 'Delete', 'Properties') { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } })
                }
                & $Shown 'tree' | Should -Be @('NewHost', 'Delegate', 'Scope', 'ZoneType', 'Delete', 'Properties')
                Invoke-Click $Ui.treeScopeMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Storage = $Window.Tag.Ui
                @($Window.Title, $Storage.storageTitleTextBlock.Text, $Storage.storageCurrentTextBlock.Text) | Should -Be @('Change Zone Replication Scope', 'apps.corp.contoso.com', 'Active Directory-Integrated Primary - All DNS servers in this domain')
                @([bool]$Storage.storageDomainRadio.IsChecked, [bool]$Storage.storageFilePanel.IsVisible, [bool]$Storage.storageCriticalCheckBox.IsVisible) | Should -Be @($true, $false, $false)
                # The partition it is in: said in the window, which stays open.
                Invoke-Click $Storage.storageOkButton
                $Storage.storageErrorTextBlock.Text | Should -BeLike '*in this partition already*'
                $Storage.storageForestRadio.IsChecked = $true
                Invoke-Click $Storage.storageOkButton
                @([bool]$Window.Tag.Running, [bool]$Storage.storageProgressPanel.IsVisible, [bool]$Storage.storageOkButton.IsEnabled) | Should -Be @($true, $true, $false)
                $Window.Close()
                $Window.IsVisible | Should -BeTrue -Because 'a change that runs is not left halfway'
                Invoke-UiLoop -Until { -not $Window.IsVisible }
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -BeLike 'The zone apps.corp.contoso.com is changed: Active Directory-Integrated Primary - All DNS servers in this forest.*'
                $Ui.nodePathTextBlock.Text | Should -BeLike '*All DNS servers in this forest*'
                (Get-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com').Partition | Should -Be 'Forest'

                # Its properties lead to both windows.
                Invoke-Click $Ui.treePropertiesMenuItem
                $Properties = $Ui.Dns.EditorWindow
                Invoke-Click $Properties.Tag.Ui.zoneChangeTypeButton
                $Properties.IsVisible | Should -BeFalse
                $Window = $Ui.Dns.EditorWindow
                $Storage = $Window.Tag.Ui
                @($Window.Title, $Storage.storageFileTextBox.Text, [bool]$Storage.storagePartitionPanel.IsVisible) | Should -Be @('Change Zone Type', 'apps.corp.contoso.com.dns', $false)
                $Storage.storageFileTextBox.Text = 'C:\apps.dns'
                Invoke-Click $Storage.storageOkButton
                $Storage.storageErrorTextBlock.Text | Should -BeLike '*is not a name of a file*'
                $Storage.storageFileTextBox.Text = 'apps.dns'
                Invoke-Click $Storage.storageOkButton
                Invoke-UiLoop -Until { -not $Window.IsVisible }

                # A zone in a file: in the tree, its records not shown, only its type changed.
                $Ui.nodeTitleTextBlock.Text | Should -Be 'apps.corp.contoso.com'
                $Ui.nodePathTextBlock.Text | Should -BeLike 'Primary - File apps.dns of dc01.corp.contoso.com, not replicated*'
                $Ui.rowEmptyTextBlock.IsVisible | Should -BeTrue
                $Ui.rowEmptyTextBlock.Text | Should -BeLike 'This zone is not stored in Active Directory*'
                & $Shown 'tree' | Should -Be @('ZoneType')
                & $Shown 'record' | Should -BeNullOrEmpty
                Invoke-Click $Ui.treeZoneTypeMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Storage = $Window.Tag.Ui
                @([bool]$Storage.storagePartitionPanel.IsVisible, [bool]$Storage.storageFilePanel.IsVisible, [bool]$Storage.storageDomainRadio.IsChecked) | Should -Be @($true, $false, $true)
                Invoke-Click $Storage.storageOkButton
                Invoke-UiLoop -Until { -not $Window.IsVisible }
                (Get-PSGPODnsZone -Directory $Directory -Name 'apps.corp.contoso.com').Partition | Should -Be 'Domain'
                & $Shown 'tree' | Should -Be @('NewHost', 'Delegate', 'Scope', 'ZoneType', 'Delete', 'Properties')

                # A zone the domain needs: the box is to be checked.
                $null = & $Ui.SelectZone -Name '_msdcs.corp.contoso.com'
                Invoke-Click $Ui.treeScopeMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Storage = $Window.Tag.Ui
                $Storage.storageCriticalCheckBox.IsVisible | Should -BeTrue
                $Storage.storageDomainRadio.IsChecked = $true
                Invoke-Click $Storage.storageOkButton
                $Storage.storageErrorTextBlock.Text | Should -BeLike '*is what the domain needs to work: check the box*'
                $Storage.storageCriticalCheckBox.IsChecked = $true
                Invoke-Click $Storage.storageOkButton
                Invoke-UiLoop -Until { -not $Window.IsVisible }
                (Get-PSGPODnsZone -Directory $Directory -Name '_msdcs.corp.contoso.com').Partition | Should -Be 'Domain'
            }
        }

        It 'Makes, changes and deletes records from the menus where they are clicked, the pointer of a host with it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODnsManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                # What a menu shows, as its opening sets it.
                $Shown = {
                    param($Prefix)
                    $null = & $Ui.UpdateMenu -Prefix $Prefix
                    @(foreach ($Name in 'NewZone', 'NewHost', 'NewAlias', 'NewMail', 'NewOther', 'Delete', 'Properties') { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } })
                }
                & $Shown 'tree' | Should -Be @('NewZone') -Because 'the domain makes zones'
                $null = & $Ui.SelectZone -Name 'corp.contoso.com'
                & $Shown 'tree' | Should -Be @('NewHost', 'NewAlias', 'NewMail', 'NewOther', 'Delete', 'Properties')
                $Ui.recordGrid.SelectedItem = $null
                & $Shown 'record' | Should -Be @('NewHost', 'NewAlias', 'NewMail', 'NewOther') -Because 'a click beside the records makes one'

                # New Host, with its pointer in the reverse zone.
                Invoke-Click $Ui.recordNewHostMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Window.Title | Should -Be 'New Host'
                $Record = $Window.Tag.Ui
                @($Record.recordNameLabel.Text, $Record.recordDataLabel.Text, [bool]$Record.recordPtrCheckBox.IsVisible, [bool]$Record.recordPreferencePanel.IsVisible) | Should -Be @('Name (uses parent domain name if blank):', 'IP address:', $true, $false)
                $Record.recordNameTextBox.Text = 'www'
                $Record.recordFqdnTextBox.Text | Should -Be 'www.corp.contoso.com.'
                $Record.recordDataTextBox.Text = '10.0.1.80'
                $Record.recordPtrCheckBox.IsChecked = $true
                Invoke-Click $Record.recordOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: www.corp.contoso.com A 10.0.1.80.'
                @($Ui.recordGrid.ItemsSource | Where-Object Name -EQ 'www').Data | Should -Be '10.0.1.80'
                (Get-PSGPODnsRecord -Directory $Directory -Zone '0.10.in-addr.arpa' -Name '80.1').Data | Should -Be 'www.corp.contoso.com.'

                # A refusal stays in the window: an alias would share the name of the host.
                Invoke-Click $Ui.recordNewAliasMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Record = $Window.Tag.Ui
                $Record.recordDataLabel.Text | Should -Be 'Fully qualified domain name (FQDN) for target host:'
                $Record.recordNameTextBox.Text = 'www'
                $Record.recordDataTextBox.Text = 'fs01.corp.contoso.com'
                Invoke-Click $Record.recordOkButton
                $Window.IsVisible | Should -BeTrue
                $Record.recordErrorTextBlock.Text | Should -BeLike 'Not saved: *may not share its name*'
                $Window.Close()

                # Other New Records: the type chosen; a service location in a folder.
                $null = & $Ui.SelectZone -Name 'corp.contoso.com' -Folder '_tcp'
                Invoke-Click $Ui.recordNewOtherMenuItem
                $Record = $Ui.Dns.EditorWindow.Tag.Ui
                $Record.recordTypePanel.IsVisible | Should -BeTrue
                $Record.recordTypeComboBox.SelectedIndex = 6
                @([bool]$Record.recordServicePanel.IsVisible, $Record.recordNameLabel.Text) | Should -Be @($true, 'Service and protocol (_service._protocol):')
                $Record.recordNameTextBox.Text = '_sip'
                $Record.recordFqdnTextBox.Text | Should -Be '_sip._tcp.corp.contoso.com.' -Because 'made in the folder _tcp'
                $Record.recordDataTextBox.Text = 'sip.corp.contoso.com'
                $Record.recordPortUpDown.Value = 5060
                Invoke-Click $Record.recordOkButton
                @($Ui.recordGrid.ItemsSource | Where-Object Name -EQ '_sip').Data | Should -Be '[0][100][5060] sip.corp.contoso.com.'

                # Its properties: the host moved, its pointer with it; its name kept.
                $null = & $Ui.SelectZone -Name 'corp.contoso.com'
                $Ui.recordGrid.SelectedItem = @($Ui.recordGrid.ItemsSource | Where-Object Name -EQ 'www')[0]
                & $Shown 'record' | Should -Be @('Delete', 'Properties')
                Invoke-Click $Ui.recordPropertiesMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Window.Title | Should -Be 'www.corp.contoso.com Properties'
                $Record = $Window.Tag.Ui
                @($Record.recordNameTextBox.IsReadOnly, $Record.recordDataTextBox.Text, $Record.recordPtrCheckBox.Content) | Should -Be @($true, '10.0.1.80', 'Update associated pointer (PTR) record')
                # Its Security page: the permissions of its node, inherited from the partition of the DNS.
                $Record.recordSecurityTab.IsVisible | Should -BeTrue
                $Record.recordTabs.SelectedItem = $Record.recordSecurityTab
                $Security = $Window.Tag.Security
                $Security.Owner.Text | Should -Be 'CORP\Domain Admins'
                @($Security.Grid.ItemsSource | Where-Object Principal -EQ 'CORP\Domain Admins').InheritedFrom | Should -Be 'corp.contoso.com/DomainDnsZones'
                $Record.recordTabs.SelectedItem = $Record.recordGeneralTab
                $Record.recordDataTextBox.Text = '10.0.1.81'
                $Record.recordTtlUpDown.Value = 600
                $Record.recordPtrCheckBox.IsChecked = $true
                Invoke-Click $Record.recordOkButton
                $Www = @(Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Name 'www')
                @($Www.Count, $Www[0].Data, $Www[0].TimeToLive) | Should -Be @(1, '10.0.1.81', 600)
                @(Get-PSGPODnsRecord -Directory $Directory -Zone '0.10.in-addr.arpa' -Type PTR | Where-Object Target -EQ 'www.corp.contoso.com').Name | Should -Be '81.1'

                # The SOA is not deleted; the properties of the SOA are those of the zone.
                $Ui.recordGrid.SelectedItem = @($Ui.recordGrid.ItemsSource | Where-Object { $_.Kind -eq 'Record' -and $_.Item.Type -eq 'SOA' })[0]
                & $Shown 'record' | Should -Be @('Properties')

                # Delete, with the pointer of the host.
                $Ui.recordGrid.SelectedItem = @($Ui.recordGrid.ItemsSource | Where-Object Name -EQ 'www')[0]
                Invoke-Click $Ui.recordDeleteMenuItem
                $Action = $Ui.Dns.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the record www.corp.contoso.com Host (A) 10.0.1.81 from the server?'
                @($Action.actionOptionCheckBox.IsVisible, $Action.actionOptionCheckBox.IsChecked) | Should -Be @($true, $true)
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: www.corp.contoso.com A 10.0.1.81.'
                @($Ui.recordGrid.ItemsSource | Where-Object Name -EQ 'www') | Should -BeNullOrEmpty
                @(Get-PSGPODnsRecord -Directory $Directory -Zone '0.10.in-addr.arpa' -Type PTR | Where-Object Target -EQ 'www.corp.contoso.com') | Should -BeNullOrEmpty
                (Get-PSGPODnsRecord -Directory $Directory -Zone 'corp.contoso.com' -Type SOA).SerialNumber | Should -Be 218 -Because 'four changes of the zone'
            }
        }

        It 'Makes a zone, changes its properties and its SOA, deletes it; the zone of the domain kept' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODnsManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Root = @($Ui.dnsTreeView.ItemsSource)[0]
                $Ui.dnsTreeView.SelectedItem = $Root.Children[1]
                Invoke-Click $Ui.treeNewZoneMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Zone = $Window.Tag.Ui
                @($Window.Title, $Zone.zoneReverseRadio.IsChecked, $Zone.zonePartitionComboBox.SelectedIndex) | Should -Be @('New Zone', $true, 1) -Because 'from the reverse lookup zones, replicated in the domain'
                $Zone.zoneSecurityTab.IsVisible | Should -BeFalse -Because 'a zone not made yet has no permissions'
                $Zone.zoneNetworkTextBox.Text = '10.0.2.0/24'
                $Zone.zoneReverseNameTextBox.Text | Should -Be '2.0.10.in-addr.arpa'
                Invoke-Click $Zone.zoneOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.nodeTitleTextBlock.Text | Should -Be '2.0.10.in-addr.arpa'
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: 2.0.10.in-addr.arpa.'
                & $Ui.UpdateMenu -Prefix 'tree' | Out-Null
                @($Ui.treeNewHostMenuItem.Header, $Ui.treeNewMailMenuItem.IsVisible) | Should -Be @('New Pointer (PTR)...', $false) -Because 'a reverse zone has pointers'

                Invoke-Click $Ui.treePropertiesMenuItem
                $Window = $Ui.Dns.EditorWindow
                $Zone = $Window.Tag.Ui
                @($Window.Title, $Zone.zoneSerialTextBlock.Text, $Zone.zonePrimaryTextBox.Text, $Zone.zoneNameServersTextBlock.Text) | Should -Be @(
                    '2.0.10.in-addr.arpa Properties', 'Serial number: 1', 'dc01.corp.contoso.com', 'Name servers: dc01.corp.contoso.com')
                # Its Security page: the entries it inherits from the partition of the DNS.
                $Zone.zoneTabs.SelectedItem = $Zone.zoneSecurityTab
                $Security = $Window.Tag.Security
                @($Security.Grid.ItemsSource).Count | Should -Be 5 -Because 'the entries of the partition of the DNS'
                $Security.Owner.Text | Should -Be 'CORP\Domain Admins'
                $Zone.zoneTabs.SelectedItem = $Zone.zoneGeneralTab
                $Zone.zoneNoRefreshUpDown.IsEnabled | Should -BeFalse -Because 'the aging is off'
                $Zone.zoneAgingCheckBox.IsChecked = $true
                $Zone.zoneNoRefreshUpDown.IsEnabled | Should -BeTrue
                $Zone.zoneNoRefreshUpDown.Value = 72
                $Zone.zoneUpdateComboBox.SelectedIndex = 2
                $Zone.zoneSoaMinimumUpDown.Value = 600
                Invoke-Click $Zone.zoneOkButton
                $Changed = @(Get-PSGPODnsZone -Directory $Directory -Name '2.0.10.in-addr.arpa')[0]
                @($Changed.AgingEnabled, $Changed.NoRefreshInterval, $Changed.DynamicUpdate) | Should -Be @($true, 72, 'None')
                $Soa = Get-PSGPODnsRecord -Directory $Directory -Zone '2.0.10.in-addr.arpa' -Type SOA
                @($Soa.SerialNumber, $Soa.MinimumTimeToLive) | Should -Be @(2, 600)

                # The zone of the domain is not deleted here.
                $null = & $Ui.SelectZone -Name 'corp.contoso.com'
                Invoke-Click $Ui.treeDeleteMenuItem
                $Ui.Dns.ActionWindow | Should -BeNullOrEmpty
                $Ui.errorBannerTextBlock.Text | Should -BeLike 'The zone corp.contoso.com is what the domain needs to work*'

                $null = & $Ui.SelectZone -Name '2.0.10.in-addr.arpa'
                Invoke-Click $Ui.treeDeleteMenuItem
                $Action = $Ui.Dns.ActionWindow.Tag.Ui
                $Action.actionOptionCheckBox.IsVisible | Should -BeFalse
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: 2.0.10.in-addr.arpa.'
                @(@($Ui.dnsTreeView.ItemsSource)[0].Children[1].Children.Header) | Should -Be @('0.10.in-addr.arpa')
            }
        }

        It 'Delegates the control of a zone, and of the zones of the domain, with the tasks of the DNS only; the console of the delegation says it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODnsManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                $Ui.treeDelegateMenuItem.IsVisible | Should -BeTrue -Because 'the zones of the partition of the domain'
                Invoke-Click $Ui.treeDelegateMenuItem
                @($Ui.Dns.ActionWindow.Tag.Tasks.Keys) | Should -Be @('ManageDnsZones')
                $Ui.Dns.ActionWindow.Close()
                $null = & $Ui.SelectZone -Name 'corp.contoso.com'
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                $Ui.treeDelegateMenuItem.IsVisible | Should -BeTrue
                Invoke-Click $Ui.treeDelegateMenuItem
                $Window = $Ui.Dns.ActionWindow
                $Window.Title | Should -Be 'Delegation of Control: corp.contoso.com'
                $State = $Window.Tag
                $State.Ui.delegationMessageTextBlock.Text | Should -Be 'Delegate the control of corp.contoso.com/DomainDnsZones/MicrosoftDNS/corp.contoso.com to the users or groups below, for the tasks of the DNS checked.'
                @($State.Tasks.Keys) | Should -Be @('ManageDnsRecords', 'ManageDnsZone') -Because 'a zone has the tasks of the DNS only'
                @($State.Ui.delegationRoleBorder.IsVisible, $State.Ui.delegationLapsTextBlock.IsVisible) | Should -Be @($false, $false) -Because 'no role on a zone'
                $State.Tasks['ManageDnsRecords'].IsChecked = $true
                Invoke-Click $State.Ui.delegationAddButton
                $Select = $State.SelectWindow.Tag
                $Select.Ui.selectSearchTextBox.Text = 'GG-Paris'
                Invoke-PSGPOSelectObjectFind -State $Select
                $Select.Ui.selectGrid.SelectedItems.Add(@($Select.Ui.selectGrid.ItemsSource)[0])
                Invoke-Click $Select.Ui.selectOkButton
                Invoke-Click $State.Ui.delegationOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'The control of corp.contoso.com is delegated.'
            }
            @(Get-PSGPODelegation -Directory $Directory -Identity 'DC=corp.contoso.com,CN=MicrosoftDNS,DC=DomainDnsZones,DC=corp,DC=contoso,DC=com' | ForEach-Object { "$($_.Principal) $($_.Task) $($_.State)" }) | Should -Be @('CORP\GG-Paris-Helpdesk ManageDnsRecords Granted')
            Start-PSGPODelegationConsole -Directory $Directory -OnShown {
                param($Ui)
                & $Ui.ShowView 'Assignments'
                @($Ui.assignmentGrid.ItemsSource | Where-Object Container -Like '*MicrosoftDNS*' | ForEach-Object { "$($_.Container) | $($_.Account) | $($_.Kind) | $($_.State)" }) | Should -Be @(
                    'corp.contoso.com/DomainDnsZones/MicrosoftDNS/corp.contoso.com | CORP\GG-Paris-Helpdesk | Task | Granted')
            }
        }

        It 'Opens on a zone, speaks French, and says when the domain has no zone' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                Start-PSGPODnsManagerWindow -Directory $Directory -Zone 'corp.contoso.com' -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.Window.Title | Should -BeLike 'HGPM - *'
                    $Ui.nodeTitleTextBlock.Text | Should -Be 'corp.contoso.com'
                    @(@($Ui.dnsTreeView.ItemsSource)[0].Children.Header) | Should -Be @('Zones de recherche directe', "Zones de recherche invers`u{E9}e")
                    @($Ui.recordGrid.ItemsSource | Where-Object Name -EQ 'fs01').Type | Should -Be "H`u{F4}te (A)"
                    @($Ui.recordGrid.Columns.Header) | Should -Be @('Nom', 'Type', "Donn`u{E9}es", 'Horodateur')
                    @($Ui.treeNewHostMenuItem.Header, $Ui.treeNewOtherMenuItem.Header) | Should -Be @("Nouvel h`u{F4}te (A ou AAAA)...", 'Nouveaux autres enregistrements...')
                    Invoke-Click $Ui.treeNewHostMenuItem
                    $Record = $Ui.Dns.EditorWindow.Tag.Ui
                    @($Ui.Dns.EditorWindow.Title, $Record.recordDataLabel.Text, $Record.recordPtrCheckBox.Content) | Should -Be @("Nouvel h`u{F4}te", 'Adresse IP :', "Cr`u{E9}er un pointeur d'enregistrement PTR associ`u{E9}")
                    $Ui.Dns.EditorWindow.Close()
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
            $Empty = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'PasswordPolicy.sample.json')
            Start-PSGPODnsManagerWindow -Directory $Empty -OnShown {
                param($Ui)
                @(@($Ui.dnsTreeView.ItemsSource)[0].Children | ForEach-Object { $_.Children.Count }) | Should -Be @(0, 0)
                $Ui.rowEmptyTextBlock.IsVisible | Should -BeTrue
            }
        }
    }

    Describe 'DHCP window' -Skip:$AvaloniaMissing {
        BeforeAll {
            # The actions a menu of the DHCP console shows, as its opening sets them.
            $DhcpActions = 'NewScope', 'NewExclusion', 'NewReservation', 'AddReservation', 'NewPolicy', 'NewDefinition', 'NewClass', 'Options', 'Activate', 'Deactivate', 'EnablePolicy', 'DisablePolicy', 'MoveUp', 'MoveDown', 'Credential', 'Authorize', 'Unauthorize', 'Delete', 'Properties'
        }

        It 'Says why the DHCP servers OADUC left in the domain are not there' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.OaducConfigurationBytes = [System.Text.Encoding]::UTF8.GetBytes("@{ Dhcp = @{ Servers = @(@{ Name = 'Kea lab'; Kind = 'Other' }) } }")
            Use-PSGPODomainConfiguration -Directory $Directory -Force
            Start-PSGPODhcpManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                @(@($Ui.dhcpTreeView.ItemsSource)[0].Children.Header) | Should -Be @('dhcp01.corp.contoso.com', 'http://kea01.corp.contoso.com:8000/')
                $Ui.errorBannerTextBlock.Text | Should -BeLike 'The DHCP servers of OADUC are left out, its configuration cannot be used: *'
                $Ui.errorBanner.IsVisible | Should -BeTrue
                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'dhcp01.corp.contoso.com' }
                $Ui.errorBanner.IsVisible | Should -BeFalse -Because 'said on the root of the tree only'
            }
        }

        It 'Shows the DHCP servers of the domain, their scopes, pools, leases, reservations and options as the DHCP console does' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODhcpManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Root = @($Ui.dhcpTreeView.ItemsSource)[0]
                $Root.Header | Should -Be 'DHCP - corp.contoso.com'
                @($Root.Children.Header) | Should -Be @('dhcp01.corp.contoso.com', 'http://kea01.corp.contoso.com:8000/')
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Name', 'Kind', 'Version', 'Source')
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column2) | $($_.Column3)" }) | Should -Be @(
                    'dhcp01.corp.contoso.com | Windows Server 2025 (10.0) | in memory (Windows)', 'http://kea01.corp.contoso.com:8000/ | Kea 2.6.3 | in memory (Kea)')
                $Ui.rowCountTextBlock.Text | Should -Be '2 item(s)'

                # A server: its scopes, an inactive one greyed, its server options, policies, option
                # definitions and classes.
                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'dhcp01.corp.contoso.com' }
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Name', 'State', 'Address range', 'Description')
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2) | $($_.Column3) | $($_.Opacity)" }) | Should -Be @(
                    'Scope [10.0.1.0] Paris - Workstations | Active | 10.0.1.50 - 10.0.1.250 | Floors 1 to 3 | 1'
                    'Scope [10.0.2.0] Paris - Guests | Inactive | 10.0.2.10 - 10.0.2.200 |  | 0.55'
                    'Server Options |  |  |  | 1'
                    'Policies |  |  |  | 1'
                    'Option Definitions |  |  |  | 1'
                    'User and Vendor Classes |  |  |  | 1')

                # A scope: its folders, opened from the list.
                $null = & $Ui.SelectPath @{ Kind = 'Scope'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Scope [10.0.1.0] Paris - Workstations'
                $Ui.nodePathTextBlock.Text | Should -Be 'dhcp01.corp.contoso.com - 10.0.1.0/24 - Lease duration: 8 day(s) - Active'
                @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('Address Pool', 'Address Leases', 'Reservations', 'Scope Options', 'Policies')
                & $Ui.OpenRow @($Ui.dhcpGrid.ItemsSource)[0]
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Address Pool'
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Kind) $($_.Name) - $($_.Column1)" }) | Should -Be @('Range 10.0.1.50 - 10.0.1.250', 'Exclusion 10.0.1.200 - 10.0.1.219')

                # Its leases: a reservation without a lease, an expired lease and a declined address greyed.
                $null = & $Ui.SelectPath @{ Kind = 'Leases'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Client IP Address', 'Name', 'Lease Expiration', 'Unique ID')
                $Leases = @($Ui.dhcpGrid.ItemsSource)
                @($Leases.Name) | Should -Be @('10.0.1.60', '10.0.1.61', '10.0.1.101', '10.0.1.102', '10.0.1.103', '10.0.1.104')
                @($Leases | Where-Object Name -EQ '10.0.1.61').Column2 | Should -Be 'Reservation (inactive)'
                @($Leases | Where-Object Name -EQ '10.0.1.103').Column2 | Should -BeLike '* (expired)'
                @($Leases | Where-Object Name -EQ '10.0.1.104').Column2 | Should -Be 'Declined (BAD_ADDRESS)'
                @($Leases | Where-Object Opacity -LT 1 | ForEach-Object Name) | Should -Be @('10.0.1.103', '10.0.1.104')

                # Its reservations, a reservation and its options; the options of the scope and the server.
                $null = & $Ui.SelectPath @{ Kind = 'Reservations'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2) | $($_.Column3)" }) | Should -Be @(
                    '10.0.1.60 | par-prn-001 | 00-15-5d-01-02-60 | Printer, 2nd floor', '10.0.1.61 | par-prn-002 | 00-15-5d-01-02-61 | Printer, 3rd floor')
                & $Ui.OpenRow @($Ui.dhcpGrid.ItemsSource)[0]
                $Ui.nodeTitleTextBlock.Text | Should -Be '[10.0.1.60] par-prn-001'
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2)" }) | Should -Be @('015 DNS Domain Name | Standard | print.corp.contoso.com')
                $null = & $Ui.SelectPath @{ Kind = 'ScopeOptions'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Option Name', 'Vendor', 'Value', 'Class', 'Policy Name')
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2)" }) | Should -Be @('003 Router | Standard | 10.0.1.1')
                $null = & $Ui.SelectPath @{ Kind = 'ServerOptions'; Server = 'dhcp01.corp.contoso.com' }
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column2)" }) | Should -Be @('006 DNS Servers | 10.0.0.10, 10.0.0.11', '015 DNS Domain Name | corp.contoso.com')

                # Refresh: the node shown stays.
                & $Ui.Refresh
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Server Options'
                $Ui.errorBannerTextBlock.Text | Should -BeLike 'The DHCP servers are read again, at *'
                $Ui.demoBanner.IsVisible | Should -BeFalse
            }
        }

        It 'Makes a scope, changes it, deactivates and activates it, excludes addresses and deletes it from the menus where they are clicked' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODhcpManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Shown = { param($Prefix) $null = & $Ui.UpdateMenu -Prefix $Prefix; @(foreach ($Name in $DhcpActions) { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } }) }
                & $Shown 'tree' | Should -Be @('Authorize') -Because 'the domain authorizes the DHCP servers of Windows'
                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'dhcp01.corp.contoso.com' }
                & $Shown 'tree' | Should -Be @('NewScope', 'Unauthorize')
                $Ui.dhcpGrid.SelectedItem = $null
                & $Shown 'row' | Should -Be @('NewScope', 'Unauthorize') -Because 'a click beside the scopes'

                # New Scope: its network from its range and length; a refusal stays in the window.
                Invoke-Click $Ui.rowNewScopeMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'New Scope'
                $Scope = $Window.Tag.Ui
                @($Scope.scopeLengthUpDown.Value, $Scope.scopeMaskTextBox.Text, $Scope.scopeDaysUpDown.Value, $Scope.scopeActiveCheckBox.IsVisible) | Should -Be @(24, '255.255.255.0', 8, $true)
                $Scope.scopeStartTextBox.Text = '10.0.4.10'
                $Scope.scopeEndTextBox.Text = '10.0.4.99'
                $Scope.scopeNetworkTextBlock.Text | Should -Be 'Network: 10.0.4.0/24'
                Invoke-Click $Scope.scopeOkButton
                $Window.IsVisible | Should -BeTrue
                $Scope.scopeErrorTextBlock.Text | Should -Be 'Not saved: The name of the scope is required.'
                $Scope.scopeNameTextBox.Text = 'Paris - Printers'
                $Scope.scopeExclusionTextBox.Text = '10.0.4.50 - 10.0.4.59'
                $Scope.scopeDaysUpDown.Value = 2
                Invoke-Click $Scope.scopeOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: Scope [10.0.4.0] Paris - Printers.'
                $Ui.nodePathTextBlock.Text | Should -Be 'dhcp01.corp.contoso.com - 10.0.4.0/24 - Lease duration: 2 day(s) - Active'
                $Server = @($Ui.Dhcp.Servers)[0]
                $Made = $Server.FindScope('10.0.4.0')
                @($Made.StartRange, $Made.EndRange, "$($Made.Exclusions)", $Made.State) | Should -Be @('10.0.4.10', '10.0.4.99', '10.0.4.50 - 10.0.4.59', 'Active')

                # Its properties: its network kept; deactivated.
                & $Shown 'tree' | Should -Be @('NewReservation', 'Deactivate', 'Delete', 'Properties')
                Invoke-Click $Ui.treePropertiesMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'Scope [10.0.4.0] Paris - Printers Properties'
                $Scope = $Window.Tag.Ui
                @($Scope.scopeLengthUpDown.IsEnabled, $Scope.scopeNetworkTextBlock.Text, $Scope.scopeExclusionTextBox.Text) | Should -Be @($false, 'Network: 10.0.4.0/24', '10.0.4.50 - 10.0.4.59')
                $Scope.scopeDescriptionTextBox.Text = 'Printers of the 4th floor'
                $Scope.scopeActiveCheckBox.IsChecked = $false
                Invoke-Click $Scope.scopeOkButton
                $Ui.nodePathTextBlock.Text | Should -BeLike '* - Inactive'
                @($Server.FindScope('10.0.4.0').Description, $Server.FindScope('10.0.4.0').State) | Should -Be @('Printers of the 4th floor', 'Inactive')
                & $Shown 'tree' | Should -Be @('NewReservation', 'Activate', 'Delete', 'Properties')
                Invoke-Click $Ui.treeActivateMenuItem
                $Ui.errorBannerTextBlock.Text | Should -Be 'Scope [10.0.4.0] Paris - Printers: Active.'
                $Server.FindScope('10.0.4.0').State | Should -Be 'Active'

                # Its address pool: New Exclusion Range, then one deleted.
                $null = & $Ui.SelectPath @{ Kind = 'Pool'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.4.0' }
                $Ui.dhcpGrid.SelectedItem = $null
                & $Shown 'row' | Should -Be @('NewExclusion')
                Invoke-Click $Ui.rowNewExclusionMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'Add Exclusion'
                $Field = $Window.Tag.Ui
                @($Field.fieldFirstTextBlock.Text, $Field.fieldFirstTextBox.Text, $Field.fieldSecondTextBlock.Text) | Should -Be @('Start IP address:', '10.0.4.', 'End IP address:')
                $Field.fieldFirstTextBox.Text = '10.0.4.60'
                $Field.fieldSecondTextBox.Text = '10.0.4.69'
                Invoke-Click $Field.fieldOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Excluded: 10.0.4.60 - 10.0.4.69.'
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Kind) $($_.Name)" }) | Should -Be @('Range 10.0.4.10', 'Exclusion 10.0.4.50', 'Exclusion 10.0.4.60')
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.4.50')[0]
                & $Shown 'row' | Should -Be @('NewExclusion', 'Delete')
                Invoke-Click $Ui.rowDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the exclusion range 10.0.4.50 - 10.0.4.59? Its addresses are given again.'
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: 10.0.4.50 - 10.0.4.59.'
                "$($Server.FindScope('10.0.4.0').Exclusions)" | Should -Be '10.0.4.60 - 10.0.4.69'

                # Delete the scope, from the tree: the server shown.
                $null = & $Ui.SelectPath @{ Kind = 'Scope'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.4.0' }
                Invoke-Click $Ui.treeDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the scope Scope [10.0.4.0] Paris - Printers? Its reservations, leases and options are deleted with it, and its clients get no address from it anymore.'
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: Scope [10.0.4.0] Paris - Printers.'
                $Ui.nodeTitleTextBlock.Text | Should -Be 'dhcp01.corp.contoso.com'
                $Server.FindScope('10.0.4.0') | Should -BeNullOrEmpty
            }
        }

        It 'Adds a reservation from a lease, changes it, configures the options of each level and deletes them' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODhcpManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Shown = { param($Prefix) $null = & $Ui.UpdateMenu -Prefix $Prefix; @(foreach ($Name in $DhcpActions) { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } }) }
                $Server = @($Ui.Dhcp.Servers)[0]

                # Add to Reservation: the lease of a workstation.
                $null = & $Ui.SelectPath @{ Kind = 'Leases'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                & $Shown 'tree' | Should -BeNullOrEmpty -Because 'the leases are made by the clients'
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.101')[0]
                & $Shown 'row' | Should -Be @('AddReservation', 'Delete')
                Invoke-Click $Ui.rowAddReservationMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'New Reservation'
                $Reservation = $Window.Tag.Ui
                @($Reservation.reservationNameTextBox.Text, $Reservation.reservationAddressTextBox.Text, $Reservation.reservationClientTextBox.Text, $Reservation.reservationTypePanel.IsVisible) | Should -Be @(
                    'par-ws-001', '10.0.1.101', '00-15-5d-01-01-01', $true)
                Invoke-Click $Reservation.reservationOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: [10.0.1.101] par-ws-001.'

                # A refusal stays in the window: an address reserved already.
                $null = & $Ui.SelectPath @{ Kind = 'Reservations'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('10.0.1.60', '10.0.1.61', '10.0.1.101')
                Invoke-Click $Ui.treeNewReservationMenuItem
                $Reservation = $Ui.Dhcp.EditorWindow.Tag.Ui
                $Reservation.reservationAddressTextBox.Text | Should -Be '10.0.1.'
                $Reservation.reservationNameTextBox.Text = 'par-prn-003'
                $Reservation.reservationAddressTextBox.Text = '10.0.1.60'
                $Reservation.reservationClientTextBox.Text = '00-15-5d-01-02-63'
                Invoke-Click $Reservation.reservationOkButton
                $Ui.Dhcp.EditorWindow.IsVisible | Should -BeTrue
                $Reservation.reservationErrorTextBlock.Text | Should -BeLike 'Not saved: *'
                $Ui.Dhcp.EditorWindow.Close()

                # Its properties, then its options.
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.101')[0]
                & $Shown 'row' | Should -Be @('NewReservation', 'Options', 'Delete', 'Properties')
                Invoke-Click $Ui.rowPropertiesMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be '[10.0.1.101] par-ws-001 Properties'
                $Window.Tag.Ui.reservationDescriptionTextBox.Text = 'Workstation, 1st floor'
                Invoke-Click $Window.Tag.Ui.reservationOkButton
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.101').Column3 | Should -Be 'Workstation, 1st floor'
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.101')[0]
                Invoke-Click $Ui.rowOptionsMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'Configure Options'
                $Option = $Window.Tag.Ui
                $Option.optionLevelTextBlock.Text | Should -Be 'Reservation [10.0.1.101] par-ws-001 of Scope [10.0.1.0] Paris - Workstations'
                $Option.optionComboBox.SelectedIndex = @($Option.optionComboBox.ItemsSource).IndexOf('003 Router')
                $Option.optionTypeTextBlock.Text | Should -BeLike 'Value: *'
                Invoke-Click $Option.optionOkButton
                $Option.optionErrorTextBlock.Text | Should -Be 'Give a value to the option.'
                $Option.optionValueTextBox.Text = '10.0.1.254'
                Invoke-Click $Option.optionOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: 003 Router.'

                # The reservation opened: its option, deleted; then the reservation, from the tree.
                $null = & $Ui.SelectPath @{ Kind = 'Reservation'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0'; Reservation = '10.0.1.101' }
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2)" }) | Should -Be @('003 Router | Standard | 10.0.1.254')
                & $Shown 'tree' | Should -Be @('Options', 'Delete', 'Properties')
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource)[0]
                & $Shown 'row' | Should -Be @('Options', 'Delete', 'Properties')
                Invoke-Click $Ui.rowDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the option 003 Router?'
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: 003 Router.'
                @($Ui.dhcpGrid.ItemsSource) | Should -BeNullOrEmpty
                Invoke-Click $Ui.treeDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the reservation [10.0.1.101] par-ws-001?'
                Invoke-Click $Action.actionOkButton
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Reservations' -Because 'the folder of the reservation deleted'
                @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('10.0.1.60', '10.0.1.61')

                # A server option changed from its properties; a lease deleted.
                $null = & $Ui.SelectPath @{ Kind = 'ServerOptions'; Server = 'dhcp01.corp.contoso.com' }
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '015 DNS Domain Name')[0]
                Invoke-Click $Ui.rowPropertiesMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Option = $Window.Tag.Ui
                @($Window.Title, $Option.optionComboBox.IsEnabled, $Option.optionValueTextBox.Text, $Option.optionLevelTextBlock.Text) | Should -Be @(
                    '015 DNS Domain Name Properties', $false, 'corp.contoso.com', 'Server options of dhcp01.corp.contoso.com')
                $Option.optionValueTextBox.Text = 'paris.corp.contoso.com'
                Invoke-Click $Option.optionOkButton
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '015 DNS Domain Name').Column2 | Should -Be 'paris.corp.contoso.com'
                $null = & $Ui.SelectPath @{ Kind = 'Leases'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.103')[0]
                Invoke-Click $Ui.rowDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the lease of 10.0.1.103 par-ws-003.corp.contoso.com? Its address is free again.'
                Invoke-Click $Action.actionOkButton
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.103') | Should -BeNullOrEmpty
                @($Server.ReadLeases($Server.FindScope('10.0.1.0')) | Where-Object IPAddress -EQ '10.0.1.103') | Should -BeNullOrEmpty
            }
        }

        It 'Makes the policies of a scope and of the server, their options; moves, disables and deletes them; defines an option and a class' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODhcpManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Shown = { param($Prefix) $null = & $Ui.UpdateMenu -Prefix $Prefix; @(foreach ($Name in $DhcpActions) { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } }) }
                $Server = @($Ui.Dhcp.Servers)[0]
                $Scope = $Server.FindScope('10.0.1.0')

                # The classes of the server of Windows: a user class added; a refusal stays in the window.
                $null = & $Ui.SelectPath @{ Kind = 'Classes'; Server = 'dhcp01.corp.contoso.com' }
                $Ui.nodeTitleTextBlock.Text | Should -Be 'User and Vendor Classes'
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Class Name', 'Type', 'Data', 'Description')
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'Microsoft Windows 2000 Options' | ForEach-Object { "$($_.Column1) | $($_.Column2)" }) | Should -Be 'Vendor class | MSFT 5.0'
                $Ui.dhcpGrid.SelectedItem = $null
                & $Shown 'row' | Should -Be @('NewClass')
                Invoke-Click $Ui.rowNewClassMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'New Class'
                $Class = $Window.Tag.Ui
                $Class.classNameTextBox.Text = 'IP Phones'
                Invoke-Click $Class.classOkButton
                $Class.classErrorTextBlock.Text | Should -Be 'Not saved: Give what the clients of the class send.'
                $Class.classDataTextBox.Text = 'PHONE'
                Invoke-Click $Class.classOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: IP Phones.'
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'IP Phones' | ForEach-Object { "$($_.Column1) | $($_.Column2)" }) | Should -Be 'User class | PHONE'
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'IP Phones')[0]
                & $Shown 'row' | Should -Be @('NewClass', 'Delete', 'Properties')
                Invoke-Click $Ui.rowPropertiesMenuItem
                $Class = $Ui.Dhcp.EditorWindow.Tag.Ui
                @($Class.classNameTextBox.IsEnabled, $Class.classDataTextBox.Text, $Class.classHexTextBlock.Text) | Should -Be @($false, 'PHONE', 'In hexadecimal: 50-48-4f-4e-45')
                $Class.classDescriptionTextBox.Text = 'The phones of the floors'
                Invoke-Click $Class.classOkButton
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'IP Phones').Column3 | Should -Be 'The phones of the floors'

                # The definitions of the options: a standard one kept, one of its own added.
                $null = & $Ui.SelectPath @{ Kind = 'Definitions'; Server = 'dhcp01.corp.contoso.com' }
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Option Name', 'Data Type', 'Vendor Class', 'Origin', 'Description')
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '006 DNS Servers' | ForEach-Object { "$($_.Column1) | $($_.Column2) | $($_.Column3)" }) | Should -Be 'IP address, one or more | Standard | Standard'
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '006 DNS Servers')[0]
                & $Shown 'row' | Should -Be @('NewDefinition', 'Properties') -Because 'a standard option keeps its definition'
                $Ui.dhcpGrid.SelectedItem = $null
                Invoke-Click $Ui.rowNewDefinitionMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Definition = $Window.Tag.Ui
                @($Window.Title, $Definition.definitionTypeComboBox.SelectedItem, $Definition.definitionVendorPanel.IsVisible, $Definition.definitionDefaultPanel.IsVisible) | Should -Be @('New Option Definition', 'String', $true, $true)
                $Definition.definitionCodeUpDown.Value | Should -BeGreaterOrEqual 224
                $Definition.definitionCodeUpDown.Value = 252
                $Definition.definitionNameTextBox.Text = 'WPAD'
                $Definition.definitionDescriptionTextBox.Text = 'Proxy autodiscovery'
                Invoke-Click $Definition.definitionOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: 252 WPAD.'
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '252 WPAD' | ForEach-Object { "$($_.Column1) | $($_.Column2) | $($_.Column3) | $($_.Column4)" }) | Should -Be 'Text | Standard | Custom | Proxy autodiscovery'

                # Configure Options of the server: the option defined, a vendor option of Microsoft, an
                # option of a user class.
                $null = & $Ui.SelectPath @{ Kind = 'ServerOptions'; Server = 'dhcp01.corp.contoso.com' }
                Invoke-Click $Ui.treeOptionsMenuItem
                $Option = $Ui.Dhcp.EditorWindow.Tag.Ui
                @($Option.optionVendorPanel.IsVisible, $Option.optionUserPanel.IsVisible) | Should -Be @($true, $true)
                @($Option.optionUserComboBox.ItemsSource) | Should -Contain 'IP Phones'
                $Option.optionComboBox.SelectedIndex = @($Option.optionComboBox.ItemsSource).IndexOf('252 WPAD')
                $Option.optionValueTextBox.Text = 'http://wpad.corp.contoso.com/wpad.dat'
                Invoke-Click $Option.optionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: 252 WPAD.'
                Invoke-Click $Ui.treeOptionsMenuItem
                $Option = $Ui.Dhcp.EditorWindow.Tag.Ui
                $Option.optionVendorComboBox.SelectedIndex = @($Option.optionVendorComboBox.ItemsSource).IndexOf('Microsoft Windows 2000 Options')
                @($Option.optionComboBox.ItemsSource)[0] | Should -Be '001 Microsoft Disable Netbios Option'
                $Option.optionComboBox.SelectedIndex = 0
                $Option.optionValueTextBox.Text = '1'
                Invoke-Click $Option.optionOkButton
                Invoke-Click $Ui.treeOptionsMenuItem
                $Option = $Ui.Dhcp.EditorWindow.Tag.Ui
                $Option.optionUserComboBox.SelectedIndex = @($Option.optionUserComboBox.ItemsSource).IndexOf('IP Phones')
                $Option.optionComboBox.SelectedIndex = @($Option.optionComboBox.ItemsSource).IndexOf('003 Router')
                $Option.optionValueTextBox.Text = '10.0.0.254'
                Invoke-Click $Option.optionOkButton
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2) | $($_.Column3)" }) | Should -Be @(
                    '001 Microsoft Disable Netbios Option | Microsoft Windows 2000 Options | 1 | '
                    '003 Router | Standard | 10.0.0.254 | IP Phones'
                    '006 DNS Servers | Standard | 10.0.0.10, 10.0.0.11 | '
                    '015 DNS Domain Name | Standard | corp.contoso.com | '
                    '252 WPAD | Standard | http://wpad.corp.contoso.com/wpad.dat | ')

                # The policies of a scope: New Policy from its folder, its conditions, range and lease.
                $null = & $Ui.SelectPath @{ Kind = 'Policies'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Policies'
                $Ui.rowEmptyTextBlock.Text | Should -Be 'No policy here: New Policy... in the menu.'
                & $Shown 'tree' | Should -Be @('NewPolicy')
                Invoke-Click $Ui.treeNewPolicyMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Policy = $Window.Tag.Ui
                @($Window.Title, $Policy.policyRangePanel.IsVisible, $Policy.policyEnabledCheckBox.IsChecked, $Policy.policyLeasePanel.IsEnabled) | Should -Be @('New Policy', $true, $true, $false)
                $Policy.policyHintTextBlock.Text | Should -BeLike '*user classes *IP Phones*'
                $Policy.policyUserClassTextBox.Text = 'IP Phones'
                Invoke-Click $Policy.policyOkButton
                $Policy.policyErrorTextBlock.Text | Should -Be 'Not saved: The name of the policy is required.'
                $Policy.policyNameTextBox.Text = 'Phones'
                $Policy.policyRangeTextBox.Text = '10.0.1.220 - 10.0.1.239'
                $Policy.policyLeaseCheckBox.IsChecked = $true
                $Policy.policyLeasePanel.IsEnabled | Should -BeTrue
                $Policy.policyDaysUpDown.Value = 1
                Invoke-Click $Policy.policyOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: Phones.'
                @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Policy Name', 'Processing Order', 'Status', 'Conditions', 'Description')
                Invoke-Click $Ui.treeNewPolicyMenuItem
                $Policy = $Ui.Dhcp.EditorWindow.Tag.Ui
                $Policy.policyNameTextBox.Text = 'Hyper-V'
                $Policy.policyMacAddressTextBox.Text = '00:15:5D*'
                Invoke-Click $Policy.policyOkButton
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column2) | $($_.Column3)" }) | Should -Be @(
                    'Phones | 1 | Enabled | User Class = IP Phones', 'Hyper-V | 2 | Enabled | MAC Address = 00-15-5d*')
                @($Ui.dhcpTreeView.SelectedItem.Children.Header) | Should -Be @('Phones', 'Hyper-V')

                # A policy from its row: moved up, disabled.
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'Hyper-V')[0]
                & $Shown 'row' | Should -Be @('NewPolicy', 'Options', 'DisablePolicy', 'MoveUp', 'Delete', 'Properties')
                Invoke-Click $Ui.rowMoveUpMenuItem
                $Ui.errorBannerTextBlock.Text | Should -Be 'Hyper-V: processing order 1.'
                @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('Hyper-V', 'Phones')
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'Hyper-V')[0]
                & $Shown 'row' | Should -Be @('NewPolicy', 'Options', 'DisablePolicy', 'MoveDown', 'Delete', 'Properties')
                Invoke-Click $Ui.rowDisablePolicyMenuItem
                $Ui.errorBannerTextBlock.Text | Should -Be 'Hyper-V: disabled.'
                @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'Hyper-V' | ForEach-Object { "$($_.Column2) $($_.Opacity)" }) | Should -Be 'Disabled 0.55'

                # A policy opened: its options, in those of the scope too.
                & $Ui.OpenRow @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ 'Phones')[0]
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Phones'
                $Ui.nodePathTextBlock.Text | Should -Be 'dhcp01.corp.contoso.com - Scope [10.0.1.0] Paris - Workstations - User Class = IP Phones - Lease duration: 1 day(s)'
                & $Shown 'tree' | Should -Be @('Options', 'DisablePolicy', 'MoveUp', 'Delete', 'Properties')
                Invoke-Click $Ui.treeOptionsMenuItem
                $Option = $Ui.Dhcp.EditorWindow.Tag.Ui
                @($Option.optionLevelTextBlock.Text, $Option.optionUserPanel.IsVisible) | Should -Be @('Policy Phones of Scope [10.0.1.0] Paris - Workstations', $false)
                $Option.optionComboBox.SelectedIndex = @($Option.optionComboBox.ItemsSource).IndexOf('066 Boot Server Host Name')
                $Option.optionValueTextBox.Text = 'tftp.corp.contoso.com'
                Invoke-Click $Option.optionOkButton
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column2) | $($_.Column4)" }) | Should -Be @('066 Boot Server Host Name | tftp.corp.contoso.com | Phones')
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource)[0]
                Invoke-Click $Ui.rowPropertiesMenuItem
                $Option = $Ui.Dhcp.EditorWindow.Tag.Ui
                @($Ui.Dhcp.EditorWindow.Title, $Option.optionValueTextBox.Text) | Should -Be @('066 Boot Server Host Name Properties', 'tftp.corp.contoso.com')
                $Ui.Dhcp.EditorWindow.Close()
                $null = & $Ui.SelectPath @{ Kind = 'ScopeOptions'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column4)" }) | Should -Be @('003 Router | ', '066 Boot Server Host Name | Phones')

                # Its properties: renamed, its lease that of the scope again; its node shown again.
                $null = & $Ui.SelectPath @{ Kind = 'Policy'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0'; Policy = 'Phones' }
                Invoke-Click $Ui.treePropertiesMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Policy = $Window.Tag.Ui
                $Window.Title | Should -Be 'Phones Properties'
                @($Policy.policyUserClassTextBox.Text, $Policy.policyRangeTextBox.Text, $Policy.policyLeaseCheckBox.IsChecked, $Policy.policyDaysUpDown.Value) | Should -Be @('IP Phones', '10.0.1.220 - 10.0.1.239', $true, 1)
                $Policy.policyNameTextBox.Text = 'VoIP'
                $Policy.policyLeaseCheckBox.IsChecked = $false
                Invoke-Click $Policy.policyOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.nodeTitleTextBlock.Text | Should -Be 'VoIP'
                $Saved = @($Server.ReadPolicies($Scope) | Where-Object Name -EQ 'VoIP')[0]
                $Saved.LeaseDuration | Should -BeNullOrEmpty
                @($Server.ReadOptions($Scope, '') | Where-Object PolicyName -EQ 'VoIP').OptionId | Should -Be @(66)

                # A policy of the server: no range; its conditions, one of them holding.
                $null = & $Ui.SelectPath @{ Kind = 'Policies'; Server = 'dhcp01.corp.contoso.com' }
                $Ui.nodePathTextBlock.Text | Should -Be 'dhcp01.corp.contoso.com'
                Invoke-Click $Ui.treeNewPolicyMenuItem
                $Policy = $Ui.Dhcp.EditorWindow.Tag.Ui
                $Policy.policyRangePanel.IsVisible | Should -BeFalse
                $Policy.policyNameTextBox.Text = 'Microsoft'
                $Policy.policyConditionComboBox.SelectedIndex = 1
                $Policy.policyVendorClassTextBox.Text = 'Microsoft Windows 2000 Options'
                $Policy.policyFqdnOperatorComboBox.SelectedIndex = 1
                $Policy.policyFqdnTextBox.Text = '*.lab.corp.contoso.com'
                Invoke-Click $Policy.policyOkButton
                @($Ui.dhcpGrid.ItemsSource | ForEach-Object { "$($_.Name) | $($_.Column1) | $($_.Column3)" }) | Should -Be @(
                    'Microsoft | 1 | Vendor Class = Microsoft Windows 2000 Options OR Fully Qualified Domain Name <> *.lab.corp.contoso.com')
                @($Server.ReadPolicies($null)).Name | Should -Be @('Microsoft')

                # A policy deleted from its node, with its options: its folder shown.
                $null = & $Ui.SelectPath @{ Kind = 'Policy'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0'; Policy = 'VoIP' }
                Invoke-Click $Ui.treeDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the policy VoIP? Its options are deleted with it.'
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: VoIP.'
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Policies'
                @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('Hyper-V')
                @($Server.ReadOptions($Scope, '')).OptionId | Should -Be @(3)

                # The definition of its own deleted with its value.
                $null = & $Ui.SelectPath @{ Kind = 'Definitions'; Server = 'dhcp01.corp.contoso.com' }
                $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '252 WPAD')[0]
                & $Shown 'row' | Should -Be @('NewDefinition', 'Delete', 'Properties')
                Invoke-Click $Ui.rowDeleteMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to delete the definition of the option 252 WPAD? Its values are deleted with it.'
                Invoke-Click $Action.actionOkButton
                @($Server.ReadOptions($null, '')).OptionId | Should -Not -Contain 252

                # Kea: its policies and definitions, no classes.
                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'http://kea01.corp.contoso.com:8000/' }
                @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('Scope [10.0.3.0] Lyon - Workstations', 'Server Options', 'Policies', 'Option Definitions')
            }
        }

        It 'Authorizes and unauthorizes a DHCP server of Windows; Kea has neither, nor inactive scopes' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODhcpManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $Shown = { param($Prefix) $null = & $Ui.UpdateMenu -Prefix $Prefix; @(foreach ($Name in $DhcpActions) { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } }) }
                Invoke-Click $Ui.treeAuthorizeMenuItem
                $Window = $Ui.Dhcp.EditorWindow
                $Window.Title | Should -Be 'Authorize a DHCP Server'
                $Field = $Window.Tag.Ui
                $Field.fieldFirstTextBox.Text = 'dhcp02.corp.contoso.com'
                $Field.fieldSecondTextBox.Text = '10.0.0.13'
                Invoke-Click $Field.fieldOkButton
                $Window.IsVisible | Should -BeFalse
                $Ui.errorBannerTextBlock.Text | Should -Be 'Authorized: dhcp02.corp.contoso.com (10.0.0.13).'
                @(Get-PSGPODhcpAuthorizedServer -Directory $Directory | ForEach-Object { "$_" }) | Should -Be @('dhcp01.corp.contoso.com (10.0.0.12)', 'dhcp02.corp.contoso.com (10.0.0.13)')

                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'dhcp01.corp.contoso.com' }
                Invoke-Click $Ui.treeUnauthorizeMenuItem
                $Action = $Ui.Dhcp.ActionWindow.Tag.Ui
                $Action.actionMessageTextBlock.Text | Should -Be 'Do you want to take the authorization of dhcp01.corp.contoso.com (10.0.0.12) out of corp.contoso.com? A DHCP server of Windows not authorized gives no address anymore.'
                Invoke-Click $Action.actionOkButton
                $Ui.errorBannerTextBlock.Text | Should -Be 'Unauthorized: dhcp01.corp.contoso.com.'
                @(Get-PSGPODhcpAuthorizedServer -Directory $Directory | ForEach-Object { "$_" }) | Should -Be @('dhcp02.corp.contoso.com (10.0.0.13)')
                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'dhcp01.corp.contoso.com' }
                Invoke-Click $Ui.treeUnauthorizeMenuItem
                $Ui.Dhcp.ActionWindow | Should -BeNullOrEmpty
                $Ui.errorBannerTextBlock.Text | Should -Be 'The DHCP server dhcp01.corp.contoso.com is not authorized in corp.contoso.com.'

                # Kea: no authorization in the domain, no inactive scope, no types of clients.
                $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = 'http://kea01.corp.contoso.com:8000/' }
                & $Shown 'tree' | Should -Be @('NewScope')
                $null = & $Ui.SelectPath @{ Kind = 'Scope'; Server = 'http://kea01.corp.contoso.com:8000/'; ScopeId = '10.0.3.0' }
                & $Shown 'tree' | Should -Be @('NewReservation', 'Delete', 'Properties')
                Invoke-Click $Ui.treePropertiesMenuItem
                $Ui.Dhcp.EditorWindow.Tag.Ui.scopeActiveCheckBox.IsVisible | Should -BeFalse
                $Ui.Dhcp.EditorWindow.Close()
                Invoke-Click $Ui.treeNewReservationMenuItem
                $Ui.Dhcp.EditorWindow.Tag.Ui.reservationTypePanel.IsVisible | Should -BeFalse
                $Ui.Dhcp.EditorWindow.Close()
            }
        }

        It 'Reads an ISC dhcpd from its dhcpd.conf, its scopes not changed; the key of OMAPI given for the session' {
            $Configuration = Join-Path $TestDrive 'dhcpd.conf'
            [System.IO.File]::WriteAllText($Configuration, "# Workstations`nsubnet 192.168.252.0 netmask 255.255.255.0 {`n    range 192.168.252.100 192.168.252.149;`n}`n")
            $Isc = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -ConfigurationPath $Configuration
            try {
                Start-PSGPODhcpManagerWindow -DhcpServer $Isc -OnShown {
                    param($Ui)
                    $Shown = { param($Prefix) $null = & $Ui.UpdateMenu -Prefix $Prefix; @(foreach ($Name in $DhcpActions) { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } }) }
                    & $Shown 'tree' | Should -BeNullOrEmpty -Because 'no domain to authorize a server in'
                    $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = '127.0.0.1' }
                    @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @('Scope [192.168.252.0] Workstations', 'Server Options', 'Policies', 'Option Definitions')
                    & $Shown 'tree' | Should -Be @('Credential') -Because 'dhcpd.conf is not written'
                    $null = & $Ui.SelectPath @{ Kind = 'Scope'; Server = '127.0.0.1'; ScopeId = '192.168.252.0' }
                    & $Shown 'tree' | Should -Be @('NewReservation', 'Properties')
                    Invoke-Click $Ui.treePropertiesMenuItem
                    $Scope = $Ui.Dhcp.EditorWindow.Tag.Ui
                    @($Scope.scopeOkButton.IsEnabled, $Scope.scopeErrorTextBlock.Text) | Should -Be @($false, "The scopes of 127.0.0.1 are read here, not changed (ISC dhcpd 127.0.0.1 (OMAPI, dhcpd.conf)).")
                    $Ui.Dhcp.EditorWindow.Close()

                    $null = & $Ui.SelectPath @{ Kind = 'Server'; Server = '127.0.0.1' }
                    Invoke-Click $Ui.treeCredentialMenuItem
                    $Window = $Ui.Dhcp.EditorWindow
                    $Window.Title | Should -Be 'Credentials'
                    $Field = $Window.Tag.Ui
                    @($Field.fieldFirstTextBlock.Text, $Field.fieldFirstTextBox.Text, $Field.fieldSecondTextBlock.Text, [int]$Field.fieldSecondTextBox.PasswordChar) | Should -Be @('Key name:', 'omapi_key', 'Secret:', 0x25CF)
                    $Field.fieldSecondTextBox.Text = 'c2VjcmV0LW9mLW9hZHVjLXRlc3Rz'
                    Invoke-Click $Field.fieldOkButton
                    $Window.IsVisible | Should -BeFalse
                    $Ui.errorBannerTextBlock.Text | Should -Be 'The credentials of 127.0.0.1 are kept for this session.'
                }
                $Isc.OmapiKey.UserName | Should -Be 'omapi_key'
                $Isc.OmapiKey.GetNetworkCredential().Password | Should -Be 'c2VjcmV0LW9mLW9hZHVjLXRlc3Rz'
            } finally { $script:PSGPODhcpCredential.Remove('127.0.0.1') }
        }

        It 'Speaks French, and says when the domain has no DHCP server' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                Start-PSGPODhcpManagerWindow -Directory $Directory -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $null = & $Ui.SelectPath @{ Kind = 'Scope'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                    $Ui.nodeTitleTextBlock.Text | Should -Be "`u{C9}tendue [10.0.1.0] Paris - Workstations"
                    @($Ui.dhcpGrid.ItemsSource.Name) | Should -Be @("Pool d'adresses", 'Baux d''adresses', "R`u{E9}servations", "Options d'`u{E9}tendue", "Strat`u{E9}gies")
                    $null = & $Ui.SelectPath @{ Kind = 'Leases'; Server = 'dhcp01.corp.contoso.com'; ScopeId = '10.0.1.0' }
                    @($Ui.dhcpGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @("Adresse IP du client", 'Nom', "Expiration du bail", 'ID unique')
                    @($Ui.rowAddReservationMenuItem.Header, $Ui.treeNewScopeMenuItem.Header, $Ui.treeNewPolicyMenuItem.Header, $Ui.treeMoveUpMenuItem.Header) | Should -Be @("Ajouter `u{E0} la r`u{E9}servation", "Nouvelle `u{E9}tendue...", "Nouvelle strat`u{E9}gie...", 'Monter')
                    $Ui.dhcpGrid.SelectedItem = @($Ui.dhcpGrid.ItemsSource | Where-Object Name -EQ '10.0.1.101')[0]
                    Invoke-Click $Ui.rowAddReservationMenuItem
                    @($Ui.Dhcp.EditorWindow.Title, $Ui.Dhcp.EditorWindow.Tag.Ui.reservationOkButton.Content) | Should -Be @("Nouvelle r`u{E9}servation", 'OK')
                    $Ui.Dhcp.EditorWindow.Close()
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
            $Empty = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'PasswordPolicy.sample.json')
            Start-PSGPODhcpManagerWindow -Directory $Empty -OnShown {
                param($Ui)
                @(@($Ui.dhcpTreeView.ItemsSource)[0].Children) | Should -BeNullOrEmpty
                $Ui.rowEmptyTextBlock.IsVisible | Should -BeTrue
            }
        }
    }

    Describe 'Sites and Services window' -Skip:$AvaloniaMissing {
        It 'Shows the sites of the forest, their transports, subnets, servers and connections as Active Directory Sites and Services does' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOSitesWindow -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Root = @($Ui.siteTreeView.ItemsSource)[0]
                $Root.Header | Should -Be 'corp.contoso.com'
                @($Root.Children.Header) | Should -Be @('Sites')
                @($Root.Children[0].Children.Header) | Should -Be @('Inter-Site Transports', 'Subnets', 'Default-First-Site-Name', 'Lyon', 'Paris')
                $Ui.siteTreeView.SelectedItem.Header | Should -Be 'Sites' -Because 'the console opens on the sites'
                $Ui.nodePathTextBlock.Text | Should -Be '3 sites, 6 subnets, 2 site links, 2 servers'
                @($Ui.siteGrid.ItemsSource | ForEach-Object { "$($_.Name)|$($_.Column1)|$($_.Column2)" }) | Should -Be @(
                    'Inter-Site Transports|Folder|', 'Subnets|Folder|', 'Default-First-Site-Name|Site|FR/Paris/Datacenter', 'Lyon|Site|FR/Lyon', 'Paris|Site|FR/Paris')
                @($Ui.siteGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Name', 'Type', 'Location', 'Description')

                # A transport: its site links and its bridge, their sites, cost and interval.
                & $Ui.OpenRow @($Ui.siteGrid.ItemsSource)[0]
                $Ui.nodeTitleTextBlock.Text | Should -Be 'Inter-Site Transports'
                & $Ui.OpenRow @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'IP')[0]
                $Ui.nodePathTextBlock.Text | Should -Be 'Bridge all site links: No - Ignore schedules: No'
                @($Ui.siteGrid.ItemsSource | ForEach-Object { "$($_.Name)|$($_.Column1)|$($_.Column2)|$($_.Column3)|$($_.Column4)" }) | Should -Be @(
                    'Datacenter-Lyon|Site Link|Default-First-Site-Name, Lyon|200|60 min', 'DEFAULTIPSITELINK|Site Link|Default-First-Site-Name, Paris|100|180 min'
                    'Paris-Lyon|Site Link Bridge|Datacenter-Lyon, DEFAULTIPSITELINK||')

                # The subnets: one in no site greyed.
                $null = & $Ui.SelectNode -Key 'Subnets'
                @($Ui.siteGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Name', 'Site', 'Location', 'Description')
                @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ '10.0.9.0/24' | ForEach-Object { "$($_.Column1) $($_.Opacity)" }) | Should -Be @('(no site) 0.6')

                # A site, its servers, a domain controller and its connections.
                $Site = & $Ui.SelectNode -Key 'Site|CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                $Ui.nodePathTextBlock.Text | Should -Be 'Paris - datacenter - Location: FR/Paris/Datacenter - Subnets: 10.0.0.0/24, fd00:10::/64 - Site links: Datacenter-Lyon, DEFAULTIPSITELINK'
                @($Ui.siteGrid.ItemsSource | ForEach-Object { "$($_.Name)|$($_.Column2)" }) | Should -Be @('Servers|', 'NTDS Site Settings|Inter-site topology generator: DC01 - Universal group membership caching: No')
                & $Ui.OpenRow @($Ui.siteGrid.ItemsSource)[0]
                @($Ui.siteGrid.ItemsSource | ForEach-Object { "$($_.Name)|$($_.Column1)|$($_.Column2)|$($_.Column3)" }) | Should -Be @(
                    'DC01|Domain controller, global catalog|dc01.corp.contoso.com|IP', 'DC02|Domain controller, global catalog|dc02.corp.contoso.com|')
                & $Ui.OpenRow @($Ui.siteGrid.ItemsSource)[1]
                $Ui.nodeTitleTextBlock.Text | Should -Be 'DC02'
                & $Ui.OpenRow @($Ui.siteGrid.ItemsSource)[0]
                $Ui.nodeTitleTextBlock.Text | Should -Be 'NTDS Settings'
                @($Ui.siteGrid.Columns | Where-Object IsVisible | ForEach-Object Header) | Should -Be @('Name', 'From Server', 'From Site', 'Transport', 'Schedule')
                @($Ui.siteGrid.ItemsSource | ForEach-Object { "$($_.Name)|$($_.Column1)|$($_.Column2)|$($_.Column3)|$($_.Column4)" }) | Should -Be @(
                    'From DC01 (by hand)|DC01|Default-First-Site-Name|(same site)|Always')
                $Ui.siteTreeView.SelectedItem.Parent.Header | Should -Be 'DC02'

                # Refresh: the node shown stays.
                & $Ui.Refresh
                $Ui.nodeTitleTextBlock.Text | Should -Be 'NTDS Settings'
                $Ui.siteTreeView.SelectedItem.Parent.Header | Should -Be 'DC02'
                $Ui.demoBanner.IsVisible | Should -BeFalse
            }
        }

        It 'Shows in its menus what can be done where they are opened' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOSitesWindow -Directory $Directory -OnShown {
                param($Ui)
                $Shown = { param([string]$Prefix) @(foreach ($Name in 'NewSite', 'NewSubnet', 'NewSiteLink', 'NewSiteLinkBridge', 'NewConnection', 'Move', 'Rename', 'Delete', 'Properties') { if ($Ui["$Prefix$($Name)MenuItem"].IsVisible) { $Name } }) }
                $null = & $Ui.SelectNode -Key 'Sites'
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                & $Shown 'tree' | Should -Be @('NewSite')
                $Ui.siteGrid.SelectedItem = @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'Lyon')[0]
                $null = & $Ui.UpdateMenu -Prefix 'row'
                & $Shown 'row' | Should -Be @('NewSite', 'Rename', 'Delete', 'Properties')
                $null = & $Ui.SelectNode -Key 'Transport|CN=IP,CN=Inter-Site Transports,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                & $Shown 'tree' | Should -Be @('NewSiteLink', 'NewSiteLinkBridge', 'Properties')
                $Ui.siteGrid.SelectedItem = @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'DEFAULTIPSITELINK')[0]
                $null = & $Ui.UpdateMenu -Prefix 'row'
                & $Shown 'row' | Should -Be @('NewSiteLink', 'NewSiteLinkBridge', 'Rename', 'Delete', 'Properties')
                $null = & $Ui.SelectNode -Key 'Server|CN=DC02,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                & $Shown 'tree' | Should -Be @('Move', 'Properties')
                $null = & $Ui.SelectNode -Key 'NtdsSettings|CN=DC02,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                & $Shown 'tree' | Should -Be @('NewConnection', 'Properties')
                $Directory.IsReadOnly = $true
                $null = & $Ui.UpdateMenu -Prefix 'tree'
                & $Shown 'tree' | Should -Be @('Properties') -Because 'a directory read only is changed in no way'
            }
        }

        It 'Replicates now from a connection, a domain controller, a site or the sites, and shows what came of it' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }
            Start-PSGPOSitesWindow -Directory $Directory -OnShown {
                param($Ui)
                $Settings = 'NtdsSettings|CN=DC02,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                $Header = {
                    param([string]$Prefix)
                    $null = & $Ui.UpdateMenu -Prefix $Prefix
                    if ($Ui["$($Prefix)ReplicateMenuItem"].IsVisible) { $Ui["$($Prefix)ReplicateMenuItem"].Header }
                }
                & $Header 'tree' | Should -Be 'Replicate Now All the Domain Controllers' -Because 'the console opens on the sites'
                $null = & $Ui.SelectNode -Key 'Subnets'
                & $Header 'tree' | Should -BeNullOrEmpty
                $null = & $Ui.SelectNode -Key 'Site|CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                & $Header 'tree' | Should -Be 'Replicate Now All the Domain Controllers of the Site'
                $null = & $Ui.SelectNode -Key 'Site|CN=Lyon,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                & $Header 'tree' | Should -BeNullOrEmpty -Because 'the site has no domain controller'
                $null = & $Ui.SelectNode -Key $Settings
                & $Header 'tree' | Should -Be 'Replicate Now from All Its Partners'

                # A connection: its two domain controllers only.
                $Ui.siteGrid.SelectedItem = @($Ui.siteGrid.ItemsSource)[0]
                & $Header 'row' | Should -Be 'Replicate Now'
                Invoke-Click $Ui.rowReplicateMenuItem
                $Window = $Ui.Sites.ActionWindow
                $Replication = $Window.Tag.Ui
                @($Window.Title, $Replication.replicationTitleTextBlock.Text) | Should -Be @('Replicate Now', 'DC02 replicates from DC01')
                Invoke-UiLoop -Until { $Window.Tag.Results.Count -and -not $Window.Tag.Running }
                $Rows = @($Replication.replicationGrid.ItemsSource)
                @($Rows | ForEach-Object { "$($_.Source)>$($_.Destination) $($_.Status)" } | Select-Object -Unique) | Should -Be @('DC01>DC02 Replicated')
                @($Rows.Partition)[0..2] | Should -Be @('CN=Schema,CN=Configuration,DC=corp,DC=contoso,DC=com', 'CN=Configuration,DC=corp,DC=contoso,DC=com', 'DC=corp,DC=contoso,DC=com')
                $Replication.replicationStatusTextBlock.Text | Should -Be "$($Rows.Count) replication(s) done."
                @([bool]$Replication.replicationProgressBar.IsVisible, [bool]$Replication.replicationStopButton.IsVisible) | Should -Be @($false, $false)
                $Ui.errorBannerTextBlock.Text | Should -Be "$($Rows.Count) replication(s) done."
                $Ui.nodeTitleTextBlock.Text | Should -Be 'NTDS Settings' -Because 'the node shown stays'
                Invoke-Click $Replication.replicationCloseButton
                $Ui.Sites.ActionWindow | Should -BeNullOrEmpty

                # Every domain controller, one of them refusing.
                Mock Write-PSGPOReplicationAudit { if ($Result[0].Destination -eq 'DC01') { throw 'refused by DC01' } }
                Mock Write-PSGPOLogEntry { }
                $null = & $Ui.SelectNode -Key 'Sites'
                & $Ui.InvokeMenu -Prefix 'tree' -Action 'Replicate'
                $Window = $Ui.Sites.ActionWindow
                Invoke-UiLoop -Until { $Window.Tag.Results.Count -and -not $Window.Tag.Running }
                @($Window.Tag.Ui.replicationGrid.ItemsSource | ForEach-Object { "$($_.Destination) $($_.Status)" } | Select-Object -Unique) | Should -Be @('DC01 refused by DC01', 'DC02 Replicated')
                $Window.Tag.Ui.replicationStatusTextBlock.Text | Should -Be "$($Rows.Count) replication(s) done, $($Rows.Count) failed."
                $Ui.errorBannerTextBlock.Text | Should -Be "$($Rows.Count) replication(s) done, $($Rows.Count) failed."
                $Window.Close()
                $Directory.IsReadOnly = $true
                & $Header 'tree' | Should -BeNullOrEmpty
            }
        }

        It 'Creates a site in its window, changes a site link and its schedule, deletes the site' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }
            Start-PSGPOSitesWindow -Directory $Directory -OnShown {
                param($Ui)
                $null = & $Ui.SelectNode -Key 'Sites'
                & $Ui.InvokeMenu -Prefix 'tree' -Action 'NewSite'
                $Editor = $Ui.Sites.EditorWindow.Tag
                $Editor.Window.Title | Should -Be 'New Object - Site'
                $Editor.Controls.Name.Text = 'Marseille'
                $Editor.Controls.Description.Text = 'Marseille - office'
                @($Editor.Controls.SiteLink.Tag.Children | Where-Object IsChecked | ForEach-Object Content) | Should -Be @('DEFAULTIPSITELINK (IP)') -Because 'a new site is in DEFAULTIPSITELINK by default'
                Invoke-Click $Editor.Ui.siteObjectOkButton
                $Editor.Ui.siteObjectErrorTextBlock.Text | Should -BeNullOrEmpty
                @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'Marseille').Count | Should -Be 1
                $Ui.errorBannerTextBlock.Text | Should -Be 'Saved: Marseille.'
                (Get-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK).Sites | Should -Contain 'Marseille'

                # A site link: its cost and its schedule, by the editor of the schedule.
                $null = & $Ui.SelectNode -Key 'Transport|CN=IP,CN=Inter-Site Transports,CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com'
                & $Ui.OpenRow @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'DEFAULTIPSITELINK')[0]
                $Editor = $Ui.Sites.EditorWindow.Tag
                $Editor.Window.Title | Should -Be 'DEFAULTIPSITELINK Properties'
                $Editor.Controls.Cost.Value = 50
                $Button = $Editor.Controls.Schedule.Children[0]
                Invoke-Click $Button
                $Schedule = $Editor.ScheduleWindow.Tag
                $Schedule.Window.Title | Should -Be 'Schedule for the Site Link'
                $Schedule.Paint = [byte]0
                Set-PSGPOScheduleCell -State $Schedule -Day 1 -Hour 9
                Invoke-PSGPOScheduleHeader -Tag @{ State = $Schedule; Days = @(0); Hours = 0..23 }
                $Schedule.Ui.scheduleSummaryTextBlock.Text | Should -Be '143 hours of 168 a week'
                Invoke-Click $Schedule.Ui.scheduleOkButton
                $Editor.Controls.Schedule.Children[1].Text | Should -Be '143 hours of 168 a week'
                Invoke-Click $Editor.Ui.siteObjectOkButton
                $Link = Get-PSGPOReplicationSiteLink -Directory $Directory -Name DEFAULTIPSITELINK
                @($Link.Cost, $Link.Schedule.GetHour(1, 9), $Link.Schedule.GetHour(1, 10)) | Should -Be @(50, 0, 15)
                Should -Invoke Write-PSGPOAuditEntry -Times 1 -Exactly -ParameterFilter { $Action -eq 'SetReplicationSiteLink' -and $Details.Cost -eq 50 -and $Details.Schedule -eq '143 hours of 168' }

                # The site deleted, once confirmed.
                $null = & $Ui.SelectNode -Key 'Sites'
                $Ui.siteGrid.SelectedItem = @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'Marseille')[0]
                & $Ui.InvokeMenu -Prefix 'row' -Action 'Delete'
                $Action = $Ui.Sites.ActionWindow.Tag
                $Action.Ui.actionMessageTextBlock.Text | Should -BeLike 'Do you want to delete the site Marseille?*'
                Invoke-Click $Action.Ui.actionOkButton
                @($Ui.siteGrid.ItemsSource | Where-Object Name -EQ 'Marseille').Count | Should -Be 0
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: Marseille.'
            }
        }

        It 'Says in its window why a change is refused, and keeps it open' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOSitesWindow -Directory $Directory -OnShown {
                param($Ui)
                $null = & $Ui.SelectNode -Key 'Subnets'
                & $Ui.InvokeMenu -Prefix 'tree' -Action 'NewSubnet'
                $Editor = $Ui.Sites.EditorWindow.Tag
                $Editor.Controls.Name.Text = '10.0.4.1/24'
                Invoke-Click $Editor.Ui.siteObjectOkButton
                $Editor.Ui.siteObjectErrorTextBlock.Text | Should -BeLike 'Not saved: *not the address of its network*'
                $Editor.Window.IsVisible | Should -BeTrue
                $Editor.Window.Close()
            }
        }

        It 'Opens on a site, and speaks French' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                $null = Set-PSGPOLanguage -Language 'fr-FR'
                Start-PSGPOSitesWindow -Directory $Directory -Site 'lyon' -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.Window.Title | Should -BeLike 'HGPM - *'
                    $Ui.nodeTitleTextBlock.Text | Should -Be 'Lyon'
                    $Ui.nodePathTextBlock.Text | Should -Be "Lyon - office - Emplacement : FR/Lyon - Sous-r`u{E9}seaux : 10.0.3.0/24 - Liens de sites : Datacenter-Lyon"
                    @($Ui.siteGrid.ItemsSource)[1].Column2 | Should -Be "G`u{E9}n`u{E9}rateur de topologie intersite : (aucun) - Mise en cache de l'appartenance aux groupes universels : Oui" -Because 'a site without a domain controller has no generator'
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }
    }

    Describe 'Directory Editor window' -Skip:$AvaloniaMissing {
        It 'Shows the naming contexts of the forest, the children of an entry read when it is opened, as ADSI Edit does' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPODirectoryEditorWindow -Directory $Directory -OnShown {
                param($Ui)
                $Configuration = 'CN=Configuration,DC=corp,DC=contoso,DC=com'
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                @($Ui.entryTreeView.ItemsSource.Header) | Should -Be @('Default naming context', 'Configuration', 'Schema', 'DC=DomainDnsZones,DC=corp,DC=contoso,DC=com', 'DC=ForestDnsZones,DC=corp,DC=contoso,DC=com')
                $Ui.entryTreeView.SelectedItem.Header | Should -Be 'Default naming context' -Because 'the editor opens on the domain'
                $Ui.nodePathTextBlock.Text | Should -Be 'DC=corp,DC=contoso,DC=com'
                @($Ui.entryGrid.ItemsSource | Where-Object Name -EQ 'CN=Users' | ForEach-Object { "$($_.Class)|$($_.DistinguishedName)" }) | Should -Be @('container|CN=Users,DC=corp,DC=contoso,DC=com')
                $Ui.allowChangesToggle.IsChecked | Should -BeFalse -Because 'the editor opens read only'

                # An entry of the configuration: its parents read and opened.
                $Lyon = & $Ui.SelectEntry -DistinguishedName "CN=Lyon,CN=Sites,$Configuration"
                $Lyon.Header | Should -Be 'CN=Lyon'
                $Lyon.Parent.IsExpanded | Should -BeTrue
                $Ui.nodePathTextBlock.Text | Should -Be "CN=Lyon,CN=Sites,$Configuration"
                @($Ui.entryGrid.ItemsSource | ForEach-Object { "$($_.Name)|$($_.Class)" }) | Should -Be @('CN=NTDS Site Settings|nTDSSiteSettings', 'CN=Servers|serversContainer')

                # Its menu, read only: no change offered; its properties, not changed.
                & $Ui.UpdateMenu -Prefix 'tree' | Should -BeTrue
                @('NewObject', 'Move', 'Rename', 'Delete' | Where-Object { $Ui["tree$($_)MenuItem"].IsVisible }) | Should -BeNullOrEmpty
                $Ui.treePropertiesMenuItem.IsVisible | Should -BeTrue
                & $Ui.InvokeMenu -Prefix 'tree' -Action 'Properties'
                $Properties = $Ui.Editor.EditorWindow
                $Properties.Title | Should -Be 'Properties of Lyon'
                $Properties.Tag.Editable | Should -BeFalse
                @($Properties.Tag.Ui.propertyTabs.Items | ForEach-Object { $_.Header }) | Should -Be @('Attributes', 'Security')
                $Properties.Close()

                # The schema, made in memory when it is opened.
                $null = & $Ui.SelectEntry -DistinguishedName "CN=Schema,$Configuration"
                @($Ui.entryGrid.ItemsSource | Where-Object Name -EQ 'CN=user' | ForEach-Object Class) | Should -Be @('classSchema')
                & $Ui.OpenRow @($Ui.entryGrid.ItemsSource | Where-Object Name -EQ 'CN=user')[0]
                $Ui.Editor.EditorWindow.Title | Should -Be 'Properties of user'
                $Ui.Editor.EditorWindow.Close()
            }
        }

        It 'Unlocks the changes for the session: creates, renames and deletes an entry of the configuration, never the schema' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Mock Write-PSGPOAuditEntry { }
            Start-PSGPODirectoryEditorWindow -Directory $Directory -OnShown {
                param($Ui)
                $Configuration = 'CN=Configuration,DC=corp,DC=contoso,DC=com'
                $Ui.allowChangesToggle.IsChecked = $true
                $Ui.Editor.AllowChanges | Should -BeTrue
                $Ui.allowChangesText.Text | Should -Be 'Changes allowed'
                $null = & $Ui.SelectEntry -DistinguishedName $Configuration
                & $Ui.UpdateMenu -Prefix 'tree' | Should -BeTrue
                $Ui.treeNewObjectMenuItem.IsVisible | Should -BeTrue
                $Ui.treeDeleteMenuItem.IsVisible | Should -BeFalse -Because 'the head of a naming context'

                # New Object: its class, its name.
                & $Ui.InvokeMenu -Prefix 'tree' -Action 'NewObject'
                $New = $Ui.Editor.ActionWindow.Tag
                $New.Ui.newEntryClassComboBox.SelectedItem | Should -Be 'container'
                $New.Ui.newEntryNameLabel.Text | Should -Be 'Value of cn:'
                $New.Ui.newEntryNameTextBox.Text = 'HGPM Box'
                Invoke-Click $New.Ui.newEntryOkButton
                $New.Done | Should -BeTrue
                $Row = @($Ui.entryGrid.ItemsSource | Where-Object Name -EQ 'CN=HGPM Box')[0]
                $Row.Class | Should -Be 'container'
                $Ui.errorBannerTextBlock.Text | Should -Be "Created: CN=HGPM Box,$Configuration."

                # Rename from its row.
                $Ui.entryGrid.SelectedItem = $Row
                & $Ui.UpdateMenu -Prefix 'row' | Should -BeTrue
                @('NewObject', 'Move', 'Rename', 'Delete' | Where-Object { $Ui["row$($_)MenuItem"].IsVisible }) | Should -Be @('NewObject', 'Move', 'Rename', 'Delete')
                & $Ui.InvokeMenu -Prefix 'row' -Action 'Rename'
                $Rename = $Ui.Editor.ActionWindow.Tag
                $Rename.Ui.actionNameTextBox.Text = 'HGPM Boxes'
                Invoke-Click $Rename.Ui.actionOkButton
                @($Ui.entryGrid.ItemsSource.Name) | Should -Contain 'CN=HGPM Boxes'

                # Delete, with the count of what goes with it.
                $null = New-PSGPODirectoryEditorEntry -Directory $Directory -Parent "CN=HGPM Boxes,$Configuration" -ObjectClass container -Name 'Inside'
                $Ui.entryGrid.SelectedItem = @($Ui.entryGrid.ItemsSource | Where-Object Name -EQ 'CN=HGPM Boxes')[0]
                & $Ui.InvokeMenu -Prefix 'row' -Action 'Delete'
                $Confirm = $Ui.Editor.ActionWindow.Tag
                $Confirm.Ui.actionMessageTextBlock.Text | Should -Be 'Do you want to delete HGPM Boxes and the 1 entries below it? They are deleted with it.'
                Invoke-Click $Confirm.Ui.actionOkButton
                @($Ui.entryGrid.ItemsSource.Name) | Should -Not -Contain 'CN=HGPM Boxes'
                $Ui.errorBannerTextBlock.Text | Should -Be 'Deleted: HGPM Boxes.'

                # The schema: nothing to change there, its properties read only.
                $null = & $Ui.SelectEntry -DistinguishedName "CN=Schema,$Configuration"
                & $Ui.UpdateMenu -Prefix 'tree' | Should -BeTrue
                @('NewObject', 'Move', 'Rename', 'Delete' | Where-Object { $Ui["tree$($_)MenuItem"].IsVisible }) | Should -BeNullOrEmpty
                & $Ui.InvokeMenu -Prefix 'tree' -Action 'Properties'
                $Ui.Editor.EditorWindow.Tag.Editable | Should -BeFalse -Because 'the schema stays read only'
                $Ui.Editor.EditorWindow.Close()

                # Locked again: no change offered.
                $Ui.allowChangesToggle.IsChecked = $false
                $null = & $Ui.SelectEntry -DistinguishedName "CN=Sites,$Configuration"
                & $Ui.UpdateMenu -Prefix 'tree' | Should -BeTrue
                $Ui.treeNewObjectMenuItem.IsVisible | Should -BeFalse
            }
        }

        It 'Opens on an entry, and speaks French' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                $null = Set-PSGPOLanguage -Language 'fr-FR'
                Start-PSGPODirectoryEditorWindow -Directory $Directory -Path 'CN=Sites,CN=Configuration,DC=corp,DC=contoso,DC=com' -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.Window.Title | Should -BeLike 'HGPM - *'
                    $Ui.nodeTitleTextBlock.Text | Should -Be 'CN=Sites'
                    @($Ui.entryTreeView.ItemsSource.Header)[0] | Should -Be "Contexte de nommage par d`u{E9}faut"
                    $Ui.allowChangesText.Text | Should -Be 'Autoriser les modifications'
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }
    }

    Describe 'Configuration window of its own' -Skip:$AvaloniaMissing {
        AfterEach { Use-PSGPODomainConfiguration -Directory $null }

        It 'Lists the settings of the domain, adds groups chosen in it, and saves them, the roles kept' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            New-PSGPODelegationRole -Directory $Directory -Predefined -Confirm:$false
            Start-PSGPOConfigurationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Title | Should -BeLike 'HGPM - *'
                $Ui.pathTextBlock.Text | Should -BeLike 'Configuration of the domain corp.contoso.com, for every console of the domain: SYSVOL\corp.contoso.com\PSGPOTools\Configuration.psd1*'
                $Ui.saveButton.IsEnabled | Should -BeTrue
                $Rows = @($Ui.settingsList.ItemsSource)
                @($Rows.Key) | Should -Not -Contain 'Delegation.Roles' -Because 'the console Delegation and Roles defines the roles'
                @($Rows.Key) | Should -Not -Contain 'Dhcp.Servers' -Because 'the console DHCP keeps its servers'
                @($Rows.Key) | Should -Contain 'View.HideUnmanagedFor'

                $Ui.settingsList.SelectedItem = $Rows | Where-Object Key -EQ 'Password.Kind'
                $Ui.groupsButton.IsVisible | Should -BeFalse
                @($Ui.valueComboBox.ItemsSource) | Should -Be @('Password', 'Passphrase')
                $Ui.valueComboBox.SelectedItem = 'Passphrase'
                Invoke-Click $Ui.setButton

                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Log.RetentionDays'
                $Ui.valueTextBox.Text = ' 45 '
                Invoke-Click $Ui.setButton
                $Ui.State.Values['Log.RetentionDays'] | Should -BeOfType [int]

                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'View.HideUnmanagedFor'
                $Ui.groupsButton.IsVisible | Should -BeTrue
                $Ui.valueTextBox.Text = 'GG-Tier1-Admins'
                Invoke-Click $Ui.groupsButton
                $Select = $Ui.State.SelectWindow.Tag
                $Select.Ui.selectSearchTextBox.Text = 'GG-Paris'
                Invoke-PSGPOSelectObjectFind -State $Select
                $Select.Ui.selectGrid.SelectedItems.Add(@($Select.Ui.selectGrid.ItemsSource)[0])
                Invoke-Click $Select.Ui.selectOkButton
                $Ui.valueTextBox.Text | Should -Be 'GG-Tier1-Admins, GG-Paris-Helpdesk'
                $Ui.statusTextBlock.Text | Should -Be 'Set the value to keep the groups of View.HideUnmanagedFor.'
                Invoke-Click $Ui.setButton

                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Log.RetentionDays'
                Invoke-Click $Ui.removeButton
                $Ui.State.Dirty | Should -BeTrue
                Invoke-Click $Ui.saveButton
                $Ui.statusTextBlock.Text | Should -BeLike 'Saved: SYSVOL\corp.contoso.com\PSGPOTools\Configuration.psd1*'
                $Ui.State.Dirty | Should -BeFalse
            }
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $Directory.ReadConfigurationFile()
            "$($Saved.Password.Kind) $($Saved.View.HideUnmanagedFor) $($Saved.Log.Count)" | Should -Be 'Passphrase GG-Tier1-Admins, GG-Paris-Helpdesk 0'
            @(Get-PSGPODelegationRole -Directory $Directory).Count | Should -Be 16 -Because 'the roles are kept as they are'
        }

        It 'Saves its changes only: what another tool wrote since, and the settings it does not show, stay' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Save-PSGPODomainConfiguration -Directory $Directory -Values @{ 'Log.Level' = 'Error'; 'Password.Length' = 20 } -AddOns @{ Contoso = @{ Level = 2 } } -Confirm:$false
            Start-PSGPOConfigurationConsole -Directory $Directory -OnShown {
                param($Ui)
                # Another tool of the window, with a directory of its own on the same domain.
                $Other = Import-PSGPODirectory -Path $SamplePath
                $Other.WriteConfigurationFile($Directory.ReadConfigurationFile())
                New-PSGPODelegationRole -Directory $Other -Predefined -Confirm:$false
                $Directory.WriteConfigurationFile($Other.ReadConfigurationFile())
                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Password.Kind'
                $Ui.valueComboBox.SelectedItem = 'Passphrase'
                Invoke-Click $Ui.setButton
                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Password.Length'
                Invoke-Click $Ui.removeButton
                Invoke-Click $Ui.saveButton
                $Ui.statusTextBlock.Text | Should -BeLike 'Saved: *'
            }
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $Directory.ReadConfigurationFile()
            "$($Saved.Log.Level) $($Saved.Password.Kind) $($Saved.Password.ContainsKey('Length')) $($Saved.AddOns.Contoso.Level)" | Should -Be 'Error Passphrase False 2'
            @($Saved.Delegation.Roles).Count | Should -Be 16
            # One that cannot be read any more is not replaced.
            Start-PSGPOConfigurationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Broken = [System.Text.Encoding]::UTF8.GetBytes('@{ Log = ')
                $Directory.WriteConfigurationFile($Broken)
                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Password.Kind'
                Invoke-Click $Ui.removeButton
                Invoke-Click $Ui.saveButton 3>$null
                $Ui.statusTextBlock.Text | Should -BeLike 'Not saved: *'
                $Directory.ReadConfigurationFile() | Should -Be $Broken
            }
        }

        It 'Keeps <Case> of the domain as it is, through two saves' -ForEach @(
            @{ Case = 'the only role and the only DHCP server'; Content = "@{ Delegation = @{ Roles = @(@{ Name = 'Printers'; Tasks = @('ReadUsers') }) }; Dhcp = @{ Servers = @(@{ Name = 'kea1'; Kind = 'Kea'; Uri = 'http://dhcp1.contoso.com:8000/' }) } }"; Expected = 'Printers|kea1' }
            @{ Case = 'the empty lists of roles and of DHCP servers'; Content = '@{ Delegation = @{ Roles = @() }; Dhcp = @{ Servers = @() } }'; Expected = '|' }
        ) {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Directory.WriteConfigurationFile([System.Text.Encoding]::UTF8.GetBytes($Content))
            Start-PSGPOConfigurationConsole -Directory $Directory -OnShown {
                param($Ui)
                foreach ($Kind in 'Passphrase', 'Password') {
                    $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Password.Kind'
                    $Ui.valueComboBox.SelectedItem = $Kind
                    Invoke-Click $Ui.setButton
                    Invoke-Click $Ui.saveButton
                    $Ui.statusTextBlock.Text | Should -BeLike 'Saved: *'
                    (Get-PSGPOConfigurationState).Problem | Should -BeNullOrEmpty
                }
            }
            $Saved = ConvertFrom-PSGPOConfigurationByte -Bytes $Directory.ReadConfigurationFile()
            $Saved.Password.Kind | Should -Be 'Password'
            , $Saved.Delegation.Roles | Should -BeOfType [array]
            , $Saved.Dhcp.Servers | Should -BeOfType [array]
            "$($Saved.Delegation.Roles.Name)|$($Saved.Dhcp.Servers.Name)" | Should -Be $Expected
            New-PSGPODelegationRole -Directory $Directory -Name 'Another' -Task ReadUsers -Confirm:$false
            @(Get-PSGPODelegationRole -Directory $Directory).Count | Should -Be $(if ($Expected -eq '|') { 1 } else { 2 })
        }

        It 'Asks once more before closing with changes not saved' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Start-PSGPOConfigurationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeFalse -Because 'nothing changed'
            }
            Start-PSGPOConfigurationConsole -Directory $Directory -OnShown {
                param($Ui)
                $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'Log.SystemLog'
                $Ui.valueComboBox.SelectedIndex = 1
                Invoke-Click $Ui.setButton
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeTrue
                $Ui.statusTextBlock.Text | Should -Be 'Your changes are not saved: Save them, or Close again to drop them.'
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeFalse
            }
            $Directory.ReadConfigurationFile() | Should -BeNullOrEmpty -Because 'closing drops the changes'
        }

        It 'Says why without a domain, and shows the defaults' {
            Start-PSGPOConfigurationConsole -Directory $null -DirectoryError 'The server is not operational.' -OnShown {
                param($Ui)
                $Ui.saveButton.IsEnabled | Should -BeFalse
                $Ui.statusTextBlock.Text | Should -Be 'The domain could not be read: The server is not operational.'
                @($Ui.settingsList.ItemsSource | Where-Object { $_.Setting.IsSet }) | Should -BeNullOrEmpty
                @($Ui.settingsList.ItemsSource).Count | Should -BeGreaterThan 15
            }
        }

        It 'Speaks French: the descriptions of the settings, the button of the groups' {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            try {
                Start-PSGPOConfigurationConsole -Directory $Directory -Language 'fr-FR' -OnShown {
                    param($Ui)
                    $Ui.settingsList.SelectedItem = @($Ui.settingsList.ItemsSource) | Where-Object Key -EQ 'View.HideUnmanagedFor'
                    $Ui.descriptionTextBlock.Text | Should -BeLike "Groupes dont les membres ne voient que ce qu'ils g`u{E8}rent*"
                    @($Ui.groupsButton.Content, $Ui.setButton.Content, $Ui.saveButton.Content) | Should -Be @('Ajouter des groupes...', "D`u{E9}finir la valeur", 'Enregistrer')
                }
            } finally { $null = Set-PSGPOLanguage -Language 'en-US' }
        }
    }
}
