#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The central store proposed when the GPO console opens on a domain that has none: when it is
# proposed, and the window that creates it (GUI, skipped without the Avalonia runtime). Nothing is
# downloaded nor written: the commands that install the ADMX files are mocked.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    $Rid = Get-PSGPOAvaloniaRid
    $AvaloniaMissing = -not (Get-PSGPOAvaloniaPath -Rid $Rid)

    BeforeAll {
        . (Join-Path $PSScriptRoot 'Fixtures' 'LdapDirectory.ps1')

        # A domain the account administers.
        function New-TestAdministeredDirectory {
            $Directory = New-TestLdapDirectory
            $Directory.IsReadOnly = $false
            $Directory.IsDomainAdministrator = $true
            $Directory
        }
        function Reset-TestCentralStore {
            Remove-Item -LiteralPath $env:PSGPOTOOLS_SETTINGS_PATH -ErrorAction Ignore
            $script:PSGPOCentralStoreLater.Clear()
            [GPOToolsUtility]::RemoveAll()
        }
        $script:TestSettings = $env:PSGPOTOOLS_SETTINGS_PATH
        $env:PSGPOTOOLS_SETTINGS_PATH = Join-Path $TestDrive 'settings.json'
        $NoStore = @{ Path = $null; UICulture = $null; CentralStore = @(); StoreProblem = $null }
    }
    AfterAll { $env:PSGPOTOOLS_SETTINGS_PATH = $script:TestSettings }
    Describe 'When the central store is proposed' {
        BeforeEach {
            Reset-TestCentralStore
            Mock Test-PSGPOAdmxCentralStore { $false }
        }

        It 'Proposes it to an administrator of a domain without one' {
            Get-PSGPOCentralStoreState -Directory (New-TestAdministeredDirectory) -Source $NoStore | Should -Be 'Propose'
            Should -Invoke Test-PSGPOAdmxCentralStore -Times 1 -Exactly
        }

        It 'Proposes it even when this computer has ADMX files of its own' {
            Get-PSGPOCentralStoreState -Directory (New-TestAdministeredDirectory) -Source @{ Path = '/x/PolicyDefinitions'; UICulture = 'en-US'; CentralStore = @(); StoreProblem = $null } | Should -Be 'Propose'
        }

        It 'Proposes nothing to an account that cannot create it, nor without a domain' {
            $Directory = New-TestAdministeredDirectory
            $Directory.IsDomainAdministrator = $false
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'None'
            $Directory = New-TestAdministeredDirectory
            $Directory.IsReadOnly = $true
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'None'
            Get-PSGPOCentralStoreState -Directory $null -Source $NoStore | Should -Be 'None'
            $Sample = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'Directory.sample.json')
            Get-PSGPOCentralStoreState -Directory $Sample -Source $NoStore | Should -Be 'None'
            Should -Invoke Test-PSGPOAdmxCentralStore -Times 0 -Exactly
        }

        It 'Proposes nothing when there is a store, or when SYSVOL cannot tell' {
            $Directory = New-TestAdministeredDirectory
            Get-PSGPOCentralStoreState -Directory $Directory -Source @{ Path = '/s'; UICulture = 'en-US'; CentralStore = @('/s'); StoreProblem = $null } | Should -Be 'None'
            Get-PSGPOCentralStoreState -Directory $Directory -Source @{ Path = $null; UICulture = $null; CentralStore = @(); StoreProblem = @{ Reason = 'NT_STATUS_ACCESS_DENIED' } } | Should -Be 'None'
            Mock Test-PSGPOAdmxCentralStore { $true }
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'None'
            Mock Test-PSGPOAdmxCentralStore { throw 'NT_STATUS_IO_TIMEOUT' }
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'None'
        }

        It 'Does not propose it again: until the module is imported again with Later, never when asked so, for that domain only' {
            $Directory = New-TestAdministeredDirectory
            Set-PSGPOCentralStoreLater -DomainName $Directory.DomainName
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'Later'
            $script:PSGPOCentralStoreLater.Clear()
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'Propose'
            Set-PSGPOCentralStoreLater -DomainName 'other.labo' -Never
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'Propose'
            Set-PSGPOCentralStoreLater -DomainName $Directory.DomainName.ToUpperInvariant() -Never
            $script:PSGPOCentralStoreLater.Clear()
            Get-PSGPOCentralStoreState -Directory $Directory -Source $NoStore | Should -Be 'Later' -Because 'the console opens without a store, and proposes nothing'
            @((Get-PSGPOUserSetting).CentralStoreDeclined).Count | Should -Be 2
        }

        It 'Reads a store of a share as a folder: a store out of reach is an error, not a domain without one' {
            $Policies = Join-Path $TestDrive 'Policies'
            $null = New-Item -ItemType Directory -Path (Join-Path $Policies 'PolicyDefinitions' 'en-US') -Force
            @(Get-PSGPOAdmxStoreFileName -PoliciesPath $Policies).Count | Should -Be 0
            Set-Content -LiteralPath (Join-Path $Policies 'PolicyDefinitions' 'windows.admx') -Value 'x'
            Set-Content -LiteralPath (Join-Path $Policies 'PolicyDefinitions' 'readme.txt') -Value 'x'
            Get-PSGPOAdmxStoreFileName -PoliciesPath $Policies | Should -Be 'windows.admx'
            $Empty = Join-Path $TestDrive 'EmptyPolicies'
            $null = New-Item -ItemType Directory -Path $Empty
            @(Get-PSGPOAdmxStoreFileName -PoliciesPath $Empty).Count | Should -Be 0
            { Get-PSGPOAdmxStoreFileName -PoliciesPath (Join-Path $TestDrive 'NoSuchServer') } | Should -Throw
        }

        It 'Has an error, not an empty store, when its folder cannot be opened' -Skip:($IsWindows -or [Environment]::UserName -eq 'root') {
            $Denied = Join-Path $TestDrive 'DeniedPolicies'
            $Folder = Join-Path $Denied 'PolicyDefinitions'
            $null = New-Item -ItemType Directory -Path $Folder -Force
            Set-Content -LiteralPath (Join-Path $Folder 'windows.admx') -Value 'x'
            chmod 000 $Folder
            try { { Get-PSGPOAdmxStoreFileName -PoliciesPath $Denied } | Should -Throw } finally { chmod 755 $Folder }
        }

        It 'Takes the templates of Windows of this computer meanwhile, unless their last load failed' {
            $Folder = Join-Path $TestDrive 'WindowsPolicyDefinitions'
            Get-PSGPOComputerAdmxSource -Path $Folder | Should -BeNullOrEmpty
            $null = New-Item -ItemType Directory -Path (Join-Path $Folder 'en-US') -Force
            Set-Content -LiteralPath (Join-Path $Folder 'windows.admx') -Value 'x'
            Set-Content -LiteralPath (Join-Path $Folder 'en-US' 'windows.adml') -Value 'x'
            $Source = Get-PSGPOComputerAdmxSource -Path $Folder
            $Source.Path | Should -Be $Folder
            $Source.UICulture | Should -Be 'en-US'
            Set-PSGPOUserSetting -Values @{ AdmxFailed = $true } -Confirm:$false
            Get-PSGPOComputerAdmxSource -Path $Folder | Should -BeNullOrEmpty
            if (-not $IsWindows) { Get-PSGPOComputerAdmxSource | Should -BeNullOrEmpty }
        }

        It 'Lists Windows first, then the products of the module, those in the store marked' {
            $Products = @(Get-PSGPOCentralStoreProduct)
            $Products[0].Name | Should -Be 'Windows'
            @($Products | Select-Object -Skip 1).Name | Should -Be @((Get-PSGPOProductAdmx).Name)
            @($Products | Where-Object { $_.Size -le 0 -or $_.Installed }) | Should -BeNullOrEmpty
            $Products = @(Get-PSGPOCentralStoreProduct -Present 'Windows.admx', 'firefox.admx', 'mozilla.admx')
            @($Products | Where-Object Installed).Name | Should -Be @('Windows', 'Firefox')
        }

        It 'Opens the console with the proposal, without asking for a folder when this computer has no ADMX file' {
            Mock Show-PSGPOAdmxWindow { $false }
            Mock Get-PSGPOComputerAdmxSource { }
            Mock Initialize-PSGPODomainConfiguration { $false }
            Mock Get-PSGPOAdmxStartSource { $NoStore }
            Mock Start-PSGPOManagerWindow { $script:Given = @{ Propose = [bool]$ProposeCentralStore; Admx = $AdmxSource } }
            $Directory = New-TestAdministeredDirectory
            Show-GPOManagerAvalonia -Directory $Directory -Language 'en-US'
            $script:Given.Propose | Should -BeTrue
            $script:Given.Admx | Should -BeNullOrEmpty
            # Later, then the console opened again (another language): it opens, nothing asked.
            Set-PSGPOCentralStoreLater -DomainName $Directory.DomainName
            Show-GPOManagerAvalonia -Directory $Directory -Language 'en-US'
            $script:Given.Propose | Should -BeFalse
            Should -Invoke Show-PSGPOAdmxWindow -Times 0 -Exactly
            Mock Get-PSGPOComputerAdmxSource { @{ Path = 'C:\Windows\PolicyDefinitions'; UICulture = 'en-US' } }
            Show-GPOManagerAvalonia -Directory $Directory -Language 'en-US'
            $script:Given.Admx.Path | Should -Be 'C:\Windows\PolicyDefinitions' -Because 'GPMC uses them too'
            # The files of this computer meanwhile.
            $script:PSGPOCentralStoreLater.Clear()
            Mock Get-PSGPOAdmxStartSource { @{ Path = '/x/PolicyDefinitions'; UICulture = 'fr-FR'; CentralStore = @(); StoreProblem = $null } }
            Show-GPOManagerAvalonia -Directory $Directory -Language 'en-US'
            $script:Given.Propose | Should -BeTrue
            $script:Given.Admx.Path | Should -Be '/x/PolicyDefinitions'
            # An account that cannot create it: the window that asks for a folder, as before.
            Mock Get-PSGPOAdmxStartSource { $NoStore }
            $Directory.IsDomainAdministrator = $false
            Show-GPOManagerAvalonia -Directory $Directory -Language 'en-US' 3>$null
            Should -Invoke Show-PSGPOAdmxWindow -Times 1 -Exactly
        }
    }

    Describe 'Window of the central store' -Skip:$AvaloniaMissing {
        BeforeAll {
            # Runs the Avalonia loop until $Until is true or the timeout.
            function Invoke-UiLoop {
                param([scriptblock]$Until = { $false }, [int]$TimeoutMilliseconds = 10000)
                $Frame = [Avalonia.Threading.DispatcherFrame]::new()
                $Timer = [Avalonia.Threading.DispatcherTimer]::new()
                $Timer.Interval = [TimeSpan]::FromMilliseconds(20)
                $Deadline = [DateTime]::UtcNow.AddMilliseconds($TimeoutMilliseconds)
                $Timer.Add_Tick({
                        if ((& $Until) -or [DateTime]::UtcNow -gt $Deadline) { $Timer.Stop(); $Frame.Continue = $false }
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
            function Get-Product {
                param($Store, [string]$Name)
                $Store.Products | Where-Object { $_.Tag.Name -eq $Name }
            }

            # A store with one policy, as the console finds it once written.
            $script:Store = Join-Path $TestDrive 'Store'
            $null = New-Item -ItemType Directory -Path (Join-Path $script:Store 'en-US') -Force
            Set-Content -LiteralPath (Join-Path $script:Store 'hgpmtest.admx') -Value @'
<?xml version="1.0" encoding="utf-8"?>
<policyDefinitions revision="1.0" schemaVersion="1.0" xmlns="http://schemas.microsoft.com/GroupPolicy/2006/07/PolicyDefinitions">
  <policyNamespaces><target prefix="hgpmtest" namespace="HGPM.Policies.Test"/></policyNamespaces>
  <resources minRequiredRevision="1.0"/>
  <categories><category name="Cat" displayName="$(string.Cat)"/></categories>
  <policies>
    <policy name="P1" class="Machine" displayName="$(string.P1)" explainText="$(string.P1)" key="Software\Policies\PSGPOTest" valueName="P1">
      <parentCategory ref="Cat"/><supportedOn ref="hgpmtest:None"/>
      <enabledValue><decimal value="1"/></enabledValue><disabledValue><decimal value="0"/></disabledValue>
    </policy>
  </policies>
</policyDefinitions>
'@
            Set-Content -LiteralPath (Join-Path $script:Store 'en-US' 'hgpmtest.adml') -Value @'
<?xml version="1.0" encoding="utf-8"?>
<policyDefinitionResources revision="1.0" schemaVersion="1.0" xmlns="http://schemas.microsoft.com/GroupPolicy/2006/07/PolicyDefinitions">
  <displayName>Test</displayName><description>Test</description>
  <resources><stringTable><string id="Cat">Test category</string><string id="P1">Test policy</string></stringTable></resources>
</policyDefinitionResources>
'@
            Mock Use-PSGPODomainConfiguration { }
            Mock Install-PSGPOAdmx { [pscustomobject]@{ Path = '\\dc\SYSVOL'; Languages = $UICulture; Files = 540; Package = 'Windows' } }
            Mock Install-PSGPOProductAdmx { [pscustomobject]@{ Path = '\\dc\SYSVOL'; Languages = $UICulture; Files = 4; Package = "$Name" } }
            Mock Get-PSGPOAdmxStartSource { @{ Path = $script:Store; UICulture = 'en-US'; CentralStore = @($script:Store); StoreProblem = $null } }
        }

        BeforeEach { Reset-TestCentralStore }

        It 'Opens over the console, Windows and the language of the interface chosen, and creates the store with the products chosen' {
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -Language 'fr-FR' -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                $StoreUi = $centralStore.Ui
                $StoreUi.Window.IsVisible | Should -BeTrue
                $Ui.admxMissingBanner.IsVisible | Should -BeTrue -Because 'no ADMX file is loaded'
                @($centralStore.Products | Where-Object IsChecked).Tag.Name | Should -Be 'Windows'
                (Get-Product $centralStore 'Windows').IsEnabled | Should -BeFalse -Because 'the other templates need it'
                @($centralStore.Languages | Where-Object IsChecked).Tag | Should -Be @('en-US', 'fr-FR')
                $StoreUi.storeCreateButton.Content | Should -Be 'Créer le magasin central'
                $StoreUi.storeCreateButton.IsDefault | Should -BeFalse -Because 'the user did not ask for this window: Enter was for something else'
                $Before = $StoreUi.storeSizeTextBlock.Text
                (Get-Product $centralStore 'Edge').IsChecked = $true
                $StoreUi.storeSizeTextBlock.Text | Should -Not -Be $Before
                Should -Invoke Install-PSGPOAdmx -Times 0 -Exactly

                Invoke-Click $StoreUi.storeCreateButton
                Invoke-UiLoop -Until { -not $centralStore.Running }
                Should -Invoke Install-PSGPOAdmx -Times 1 -Exactly -ParameterFilter { $CentralStore -and $Directory.DomainName -eq 'hardenbox.labo' -and "$UICulture" -eq 'en-US fr-FR' -and -not $Force }
                Should -Invoke Install-PSGPOProductAdmx -Times 1 -Exactly -ParameterFilter { $CentralStore -and "$Name" -eq 'Edge' -and "$UICulture" -eq 'en-US fr-FR' }
                @($StoreUi.storeStepPanel.Children).Count | Should -Be 2
                $StoreUi.storeStepPanel.Children[0].Text | Should -BeLike '*540 fichiers*'
                $StoreUi.storeCreateButton.IsVisible | Should -BeFalse
                # The console reads its templates from the store now.
                $Ui.admxMissingBanner.IsVisible | Should -BeFalse
                $Ui.Admx.Source.Path | Should -Be $script:Store
                & $Ui.OpenGpoEditor -Gpo $null
                Invoke-UiLoop -Until { -not $Ui.Admx.Loading -and -not $Ui.Admx.Source }
                @([GPOToolsUtility]::Policies).Count | Should -Be 1
                $Ui.breadcrumbTextBlock.Text | Should -Not -BeLike '*Initialize-PSGPOAdmx*' -Because 'they are loaded now'
                Invoke-Click $StoreUi.storeLaterButton
                $StoreUi.Window.IsVisible | Should -BeFalse
                $script:PSGPOCentralStoreLater.Count | Should -Be 0 -Because 'it was created'
            }
        }

        It 'Says what failed, goes on with the others, and tries again what failed only' {
            $script:Broken = $true
            Mock Install-PSGPOProductAdmx { throw 'The remote server returned an error: (404) Not Found.' } -ParameterFilter { $script:Broken -and "$Name" -eq 'Office' }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                foreach ($Name in 'Office', 'Firefox') { (Get-Product $centralStore $Name).IsChecked = $true }
                Invoke-Click $centralStore.Ui.storeCreateButton
                Invoke-UiLoop -Until { -not $centralStore.Running }
                $centralStore.Failed.Product.Name | Should -Be 'Office'
                Should -Invoke Install-PSGPOProductAdmx -Times 1 -Exactly -ParameterFilter { "$Name" -eq 'Firefox' }
                @($centralStore.Ui.storeStepPanel.Children.Text) -like '*404*' | Should -HaveCount 1
                $centralStore.Ui.storeCreateButton.Content | Should -Be 'Try again'

                $script:Broken = $false
                Invoke-Click $centralStore.Ui.storeCreateButton
                Invoke-UiLoop -Until { -not $centralStore.Running }
                $centralStore.Failed.Count | Should -Be 0
                Should -Invoke Install-PSGPOAdmx -Times 1 -Exactly
                Should -Invoke Install-PSGPOProductAdmx -Times 1 -Exactly -ParameterFilter { "$Name" -eq 'Office' -and $Force }
                $centralStore.Ui.storeCreateButton.IsVisible | Should -BeFalse
            }
        }

        It 'Installs nothing without the templates of Windows' {
            Mock Install-PSGPOAdmx { throw 'No such host is known.' }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                (Get-Product $centralStore 'Edge').IsChecked = $true
                Invoke-Click $centralStore.Ui.storeCreateButton
                Invoke-UiLoop -Until { -not $centralStore.Running }
                Should -Invoke Install-PSGPOProductAdmx -Times 0 -Exactly
                $centralStore.Failed.Product.Name | Should -Be @('Windows', 'Edge')
                $centralStore.Ui.storeStatusTextBlock.Text | Should -BeLike '*-MsiPath*'
                $Ui.admxMissingBanner.IsVisible | Should -BeTrue
                $Ui.Admx.Source | Should -BeNullOrEmpty
            }
        }

        It 'Closes with Later, kept for this domain when asked so; the menu of the domain opens it again' {
            Mock Get-PSGPOAdmxCentralStoreFile { 'windows.admx', 'firefox.admx', 'mozilla.admx' }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                $centralStore.Ui.storeNeverCheckBox.IsChecked = $true
                Invoke-Click $centralStore.Ui.storeLaterButton
                (Get-PSGPOUserSetting).CentralStoreDeclined | Should -Be 'hardenbox.labo'

                # In the menu of the domain, on a store that is there now.
                $Ui.domainTreeView.SelectedItem = @($Ui.domainTreeView.Items)[0]
                $Item = $Ui.centralStoreMenuItem
                $Item.IsEnabled | Should -BeTrue
                $Item.RaiseEvent([Avalonia.Interactivity.RoutedEventArgs]::new([Avalonia.Controls.MenuItem]::ClickEvent))
                $centralStore.Ui.Window.IsVisible | Should -BeTrue
                $centralStore.Ui.storeCreateButton.IsEnabled | Should -BeFalse -Because 'nothing is chosen'
                (Get-Product $centralStore 'Windows').IsEnabled | Should -BeTrue
                $centralStore.Ui.storeNeverCheckBox.IsVisible | Should -BeFalse
                (Get-Product $centralStore 'Chrome').IsChecked = $true
                Invoke-Click $centralStore.Ui.storeCreateButton
                Invoke-UiLoop -Until { -not $centralStore.Running }
                Should -Invoke Install-PSGPOAdmx -Times 0 -Exactly
                Should -Invoke Install-PSGPOProductAdmx -Times 1 -Exactly -ParameterFilter { "$Name" -eq 'Chrome' -and $Force }
            }
        }

        It 'Takes the folder chosen instead of the store, not the one of the last time' {
            $script:Old = Join-Path $TestDrive 'Old'
            Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $script:Old } -Confirm:$false
            Mock Show-PSGPOAdmxWindow { Initialize-PSGPOAdmx -Path $script:Store -UICulture 'en-US' -WarningAction SilentlyContinue; $true }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -AdmxSource @{ Path = $script:Old; UICulture = 'en-US' } -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                Invoke-Click $centralStore.Ui.storeFolderButton
                Should -Invoke Show-PSGPOAdmxWindow -Times 1 -Exactly -ParameterFilter { [object]::ReferenceEquals($Owner, $Ui.Window) }
                $Ui.Admx.Source | Should -BeNullOrEmpty
                & $Ui.OpenGpoEditor -Gpo $null
                Invoke-UiLoop -TimeoutMilliseconds 200
                @([GPOToolsUtility]::Policies).Count | Should -Be 1
                (Get-PSGPOUserSetting).PolicyDefinitions | Should -BeNullOrEmpty -Because 'the next start takes the folder just chosen'
            }
        }

        It 'Has a way to a folder after Later, when no template is loaded' {
            Mock Get-PSGPOAdmxCentralStoreFile { }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                Invoke-Click $centralStore.Ui.storeLaterButton
                $Ui.admxMissingBanner.IsVisible | Should -BeTrue
                Invoke-Click $Ui.admxMissingButton
                $centralStore.Ui.Window.IsVisible | Should -BeTrue
                $centralStore.Ui.storeFolderButton.IsVisible | Should -BeTrue
                $centralStore.Ui.storeCreateButton.IsDefault | Should -BeTrue -Because 'it was asked for'
            }
            # An account that cannot create the store: the folder is in the banner.
            $Directory = New-TestAdministeredDirectory
            $Directory.IsDomainAdministrator = $false
            Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                $Ui.admxMissingBanner.IsVisible | Should -BeTrue
                $Ui.admxMissingFolderButton.IsVisible | Should -BeTrue
            }
        }

        It 'Stops a download with Cancel, the steps left not started; not once it writes in SYSVOL' {
            $script:Progress = @()
            Mock Start-PSGPOWindowOperation { $script:Started = @{ Name = @($ArgumentList)[1]; Cancelled = $Cancelled; Done = $Done } }
            Mock Stop-PSGPOWindowOperation { & $script:Started.Cancelled }
            Mock Remove-PSGPOWindowWorker { }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                $centralStore.Worker = @{ PowerShell = @{ Streams = @{ Progress = [System.Collections.Generic.List[object]]::new() } } }
                (Get-Product $centralStore 'Edge').IsChecked = $true
                Invoke-Click $centralStore.Ui.storeCreateButton
                $centralStore.Running | Should -BeTrue
                $centralStore.Ui.storeLaterButton.Content | Should -Be 'Cancel'
                $centralStore.Ui.storeLaterButton.IsEnabled | Should -BeTrue
                $centralStore.Worker.PowerShell.Streams.Progress.Add(@{ StatusDescription = 'https://download.microsoft.com/x.msi' })
                Invoke-Click $centralStore.Ui.storeLaterButton
                Should -Invoke Stop-PSGPOWindowOperation -Times 1 -Exactly
                $centralStore.Running | Should -BeFalse
                $centralStore.Failed.Product.Name | Should -Be @('Windows', 'Edge')
                $centralStore.Ui.storeStatusTextBlock.Text | Should -BeLike 'Cancelled*'
                $centralStore.Ui.storeCreateButton.Content | Should -Be 'Try again'

                # In SYSVOL now: the step ends, the window waits for it.
                Invoke-Click $centralStore.Ui.storeCreateButton
                $script:Started.Name | Should -Be 'Windows'
                $centralStore.Worker.PowerShell.Streams.Progress.Add(@{ StatusDescription = '\\dc.hardenbox.labo\SYSVOL\hardenbox.labo\Policies\PolicyDefinitions' })
                Invoke-Click $centralStore.Ui.storeLaterButton
                Should -Invoke Stop-PSGPOWindowOperation -Times 1 -Exactly
                $centralStore.Steps.Count | Should -Be 0
                $centralStore.Running | Should -BeTrue
                $centralStore.Ui.Window.Close()
                $centralStore.Ui.Window.IsVisible | Should -BeTrue

                # A download is left with the window.
                $centralStore.Worker.PowerShell.Streams.Progress.Clear()
                $centralStore.Ui.Window.Close()
                $centralStore.Ui.Window.IsVisible | Should -BeFalse
                $centralStore.Running | Should -BeFalse
                $centralStore.Worker | Should -BeNullOrEmpty
                Should -Invoke Remove-PSGPOWindowWorker -Times 1 -Exactly
            }
        }

        It 'Keeps the domain controller while the store is written' {
            Mock Read-PSGPODirectoryFromDomain { throw 'not here' }
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                $centralStore.Running = $true
                & $Ui.RefreshDirectory -Server 'dc2.hardenbox.labo'
                $Ui.directoryResultTextBlock.Text | Should -BeLike 'The central store is being written*'
                $Ui.Operation.Running | Should -BeFalse
                $centralStore.Running = $false
            }
        }

        It 'Has its buttons on the screen, whatever its height' {
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                $StoreWindow = $centralStore.Ui.Window
                $Screen = $StoreWindow.Screens.ScreenFromWindow($StoreWindow)
                $StoreWindow.MaxHeight | Should -BeLessOrEqual ([math]::Max(320, $Screen.WorkingArea.Height / $Screen.Scaling - 40))
                $StoreWindow.MaxHeight = 400
                Invoke-UiLoop -TimeoutMilliseconds 300
                $Button = $centralStore.Ui.storeCreateButton
                $Bottom = [Avalonia.VisualExtensions]::TranslatePoint($Button, [Avalonia.Point]::new(0, $Button.Bounds.Height), $StoreWindow)
                $Bottom.Y | Should -BeLessOrEqual 400
                $Button.Bounds.Height | Should -BeGreaterThan 20
            }
        }

        It 'Keeps the console open while the store is written' {
            Start-PSGPOManagerWindow -Directory (New-TestAdministeredDirectory) -ProposeCentralStore -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -Until { $centralStore.Ui.Window.IsVisible }
                $centralStore.Running = $true
                $Ui.Window.Close()
                $Ui.Window.IsVisible | Should -BeTrue
                $centralStore.Ui.Window.IsVisible | Should -BeTrue
                $centralStore.Running = $false
            }
        }

        It 'Does not open without -ProposeCentralStore, and its menu is for the administrators of the domain' {
            $Directory = New-TestAdministeredDirectory
            $Directory.IsDomainAdministrator = $false
            Start-PSGPOManagerWindow -Directory $Directory -OnShown {
                param($Ui)
                $centralStore = $Ui.CentralStore
                Invoke-UiLoop -TimeoutMilliseconds 300
                $centralStore.Ui | Should -BeNullOrEmpty
                $Ui.centralStoreMenuItem.IsEnabled | Should -BeFalse
                $Ui.admxMissingButton.IsVisible | Should -BeFalse
            }
        }
    }
}
