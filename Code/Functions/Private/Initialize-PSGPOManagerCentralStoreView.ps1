<#
    The central store of the domain in the GPO console: the window that proposes to create it when
    the domain has none (-ProposeCentralStore of Start-PSGPOManagerWindow), and that adds templates
    to it later (the menu of the domain). The files are downloaded and written in the background, a
    step for each product; the console goes on meanwhile, then reads its templates from the store.

    Dot-sourced by Start-PSGPOManagerWindow (. Initialize-PSGPOManagerCentralStoreView): its state
    and functions live in the scope of the window, which stays alive while the window is open: its
    handlers find them there, with the controls of the window (a variable per control) and the
    other views.
#>

function Initialize-PSGPOManagerCentralStoreView {
    # Ui: the controls of the window; Products, Languages: their boxes; Steps: what is left to do;
    # Failed: the steps that failed; Exists: the store has ADMX files; Running; Worker: its own, so
    # that the operations of the console (Refresh) go on; Created: what the last run wrote; Cancelled:
    # by the user.
    $centralStore = @{
        Ui = $null; Products = @(); Languages = @(); Steps = [System.Collections.Generic.Queue[hashtable]]::new(); Step = $null
        Failed = [System.Collections.Generic.List[hashtable]]::new(); Exists = $false; Running = $false; Worker = $null; Created = 0; Proposed = $false; Cancelled = $false
    }
    $window.add_Closed({ Remove-PSGPOWindowWorker -Worker $centralStore.Worker })

    function Set-CentralStoreStatus {
        param([string]$Text, [switch]$Problem)
        $status = $centralStore.Ui.storeStatusTextBlock
        $status.Text = $Text
        $status.IsVisible = [bool]$Text
        if ($Problem) { $status.Foreground = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438')) }
        else { $status.ClearValue([Avalonia.Controls.TextBlock]::ForegroundProperty) }
    }

    # The products chosen, their size, and whether there is something to do.
    function Update-CentralStoreChoice {
        $chosen = @($centralStore.Products | Where-Object IsChecked)
        $size = ($chosen | ForEach-Object { $_.Tag.Size } | Measure-Object -Sum).Sum
        $centralStore.Ui.storeSizeTextBlock.Text = Get-PSGPOText 'To download: {0} MB, from the sites of the publishers; each file is checked against the SHA-256 HGPM has for it.' ($size / 1MB).ToString('N1')
        $centralStore.Ui.storeCreateButton.IsEnabled = $chosen.Count -gt 0
    }

    # -Proposed: opened by the console, not asked for.
    function Open-CentralStoreWindow {
        param([switch]$Proposed)
        if ($Directory -isnot [GPOToolsLdapDirectory]) { return }
        if ($centralStore.Ui -and $centralStore.Ui.Window.IsVisible) { $centralStore.Ui.Window.Activate(); return }
        $present = @()
        if (-not $Proposed) {
            try {
                $present = @(Get-PSGPOAdmxCentralStoreFile -Directory $Directory)
            } catch {
                Show-DirectoryResult -Text (Get-PSGPOText 'The central store cannot be read: {0}' $_.Exception.GetBaseException().Message) -Problem
                return
            }
        }
        $xaml = Get-PSGPOCentralStoreWindowXaml
        $storeWindow = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse((ConvertTo-PSGPOLocalizedXaml -Xaml $xaml))
        Set-PSGPOWindowIcon -Window $storeWindow
        Register-PSGPOThemeWindow -Window $storeWindow
        $storeUi = Get-PSGPOAvaloniaNamedControl -Root $storeWindow -Xaml $xaml
        $storeUi.Window = $storeWindow
        $centralStore.Ui = $storeUi
        $centralStore.Proposed = [bool]$Proposed
        $centralStore.Exists = $present.Count -gt 0
        $centralStore.Steps.Clear()
        $centralStore.Failed.Clear()
        $centralStore.Created = 0

        $storeUi.storeIntroTextBlock.Text = if ($centralStore.Exists) {
            Get-PSGPOText 'The central store of {0} has {1} ADMX files. The files chosen here are added to it, or replaced; the others are kept.' $Directory.DomainName $present.Count
        } else {
            Get-PSGPOText 'The domain {0} has no central store. HGPM can create it and download the ADMX files into it: HGPM and GPMC then edit the GPOs with the same templates, on every computer of the domain.' $Directory.DomainName
        }
        $storeUi.storePathTextBlock.Text = "\\$($Directory.DomainName)\SYSVOL\$($Directory.DomainName)\Policies\PolicyDefinitions"
        if ($centralStore.Exists) { $storeUi.storeCreateButton.Content = Get-PSGPOText 'Add to the Central Store' }
        $storeUi.storeNeverCheckBox.IsVisible = $Proposed
        # No template at all after Later: a folder is the way without the central store.
        $storeUi.storeFolderButton.IsVisible = $Proposed -or ([GPOToolsUtility]::Policies.Count -eq 0 -and -not $admx.Source)
        # Not the default button of a window the user did not ask for: Enter was for something else.
        $storeUi.storeCreateButton.IsDefault = -not $Proposed

        # Windows first: the templates of the other products are made on its own.
        $centralStore.Products = @(foreach ($product in Get-PSGPOCentralStoreProduct -Present $present) {
                $box = [Avalonia.Controls.CheckBox]::new()
                $box.Tag = $product
                $size = [math]::Max(0.1, $product.Size / 1MB).ToString('N1')
                $box.Content = if ($product.Installed) { Get-PSGPOText '{0} ({1} MB) - in the store already' $product.Text $size } else { Get-PSGPOText '{0} ({1} MB)' $product.Text $size }
                $box.IsChecked = $product.Name -eq 'Windows' -and -not $product.Installed
                $box.IsEnabled = $product.Name -ne 'Windows' -or $product.Installed
                $box.add_IsCheckedChanged({ Update-CentralStoreChoice })
                $storeUi.storeProductPanel.Children.Add($box)
                $box
            })
        # English always: what GPMC and HGPM show for a language the files do not have.
        $available = @((Get-PSGPOAdmxCatalog).Name | Where-Object { $_ -ne '.' })
        $usual = @(Resolve-PSGPOAdmxLanguage -Available $available -Current ([cultureinfo]::GetCultureInfo($script:PSGPOLanguage))) + @(Resolve-PSGPOAdmxLanguage -Available $available)
        $centralStore.Languages = @(foreach ($culture in $available) {
                $box = [Avalonia.Controls.CheckBox]::new()
                $box.Tag = $culture
                $box.Content = $culture
                [Avalonia.Controls.ToolTip]::SetTip($box, [cultureinfo]::GetCultureInfo($culture).NativeName)
                $box.IsChecked = $usual -contains $culture
                $box.IsEnabled = $culture -ne 'en-US'
                $storeUi.storeLanguagePanel.Children.Add($box)
                $box
            })
        Update-CentralStoreChoice
        Set-CentralStoreStatus ''

        $storeUi.storeCreateButton.Add_Click({ Start-CentralStoreInstall })
        $storeUi.storeLaterButton.Add_Click({ if ($centralStore.Running) { Stop-CentralStoreInstall } else { $centralStore.Ui.Window.Close() } })
        $storeUi.storeFolderButton.Add_Click({
                $centralStore.Ui.Window.Close()
                Select-CentralStoreFolder
            })
        # Not half-way: the files being written are finished first. A download can be left.
        $storeWindow.add_Closing({
                param($control, $e)
                if (-not $centralStore.Running -or -not (Test-CentralStoreWriting) -or $e.CloseReason -eq [Avalonia.Controls.WindowCloseReason]::OSShutdown) { return }
                $e.Cancel = $true
                Set-CentralStoreStatus (Get-PSGPOText 'The central store is being written: wait for the end to close HGPM.') -Problem
                $centralStore.Ui.Window.Activate()
            })
        $storeWindow.add_Closed({
                if ($centralStore.Running) {
                    $centralStore.Steps.Clear()
                    Remove-PSGPOWindowWorker -Worker $centralStore.Worker
                    $centralStore.Worker = $null
                    $centralStore.Running = $false
                }
                if ($centralStore.Proposed -and -not $centralStore.Created) {
                    Set-PSGPOCentralStoreLater -DomainName $Directory.DomainName -Never:$centralStore.Ui.storeNeverCheckBox.IsChecked -Confirm:$false
                }
                Update-AdmxMissingBanner
            })
        # The buttons stay on the screen: the rest of the window scrolls.
        $screen = $window.Screens.ScreenFromWindow($window)
        if ($screen) { $storeWindow.MaxHeight = [math]::Max(320, [math]::Min(860, $screen.WorkingArea.Height / $screen.Scaling - 40)) }
        $storeWindow.Show($window)
    }

    # The window that asks for a folder, as when the console opens without a domain. The folder
    # chosen replaces the one of the last time, for this console and for the next ones.
    function Select-CentralStoreFolder {
        if (-not (Show-PSGPOAdmxWindow -CentralStore @() -Owner $window)) { return }
        Set-PSGPOUserSetting -Values @{ PolicyDefinitions = $null } -Confirm:$false
        Use-CentralStoreSource -Source $null
    }

    # The step writes in SYSVOL, or did: a progress of the worker names the folder there (they are
    # cleared after each step). Without a worker (the GUI tests), nothing can stop a step.
    function Test-CentralStoreWriting {
        if (-not $centralStore.Worker) { return $true }
        @($centralStore.Worker.PowerShell.Streams.Progress | Where-Object { "$($_.StatusDescription)" -like '\\*\SYSVOL\*' }).Count -gt 0
    }

    # Cancel: the step that downloads or extracts is stopped, those left are not started.
    function Stop-CentralStoreInstall {
        if (Test-CentralStoreWriting) {
            Set-CentralStoreStatus (Get-PSGPOText 'The files are being written in SYSVOL: this step ends first, then the others are not started.')
            Clear-CentralStoreStep
            return
        }
        $centralStore.Ui.storeLaterButton.IsEnabled = $false
        $centralStore.Cancelled = $true
        Stop-PSGPOWindowOperation -Worker $centralStore.Worker
    }

    # The steps left, cancelled.
    function Clear-CentralStoreStep {
        foreach ($left in $centralStore.Steps) {
            $left.Line.Text = Get-PSGPOText '{0}: cancelled' $left.Product.Text
            $centralStore.Failed.Add($left)
        }
        $centralStore.Steps.Clear()
    }

    # The steps: a product each, then the store read as the console reads it at its start.
    function Start-CentralStoreInstall {
        if ($centralStore.Running) { return }
        $languages = [string[]]@($centralStore.Languages | Where-Object IsChecked | ForEach-Object { $_.Tag })
        $products = if ($centralStore.Failed.Count) { @($centralStore.Failed | ForEach-Object { $_.Product }) } else { @($centralStore.Products | Where-Object IsChecked | ForEach-Object { $_.Tag }) }
        if (-not $products.Count) { return }
        $again = $centralStore.Exists -or $centralStore.Failed.Count -gt 0
        $centralStore.Failed.Clear()
        $centralStore.Steps.Clear()
        $centralStore.Ui.storeStepPanel.Children.Clear()
        foreach ($product in $products) {
            $line = [Avalonia.Controls.TextBlock]::new()
            $line.TextWrapping = [Avalonia.Media.TextWrapping]::Wrap
            $line.Text = Get-PSGPOText '{0}: waiting' $product.Text
            $centralStore.Ui.storeStepPanel.Children.Add($line)
            $centralStore.Steps.Enqueue(@{ Product = $product; Line = $line; Languages = $languages; Force = $again })
        }
        $centralStore.Ui.storeChoicePanel.IsVisible = $false
        $centralStore.Ui.storeNeverCheckBox.IsVisible = $false
        $centralStore.Ui.storeStepPanel.IsVisible = $true
        $centralStore.Ui.storeProgressBar.IsVisible = $true
        foreach ($button in $centralStore.Ui.storeCreateButton, $centralStore.Ui.storeFolderButton) { $button.IsEnabled = $false }
        $centralStore.Ui.storeLaterButton.Content = Get-PSGPOText 'Cancel'
        Set-CentralStoreStatus ''
        $centralStore.Running = $true
        $centralStore.Cancelled = $false
        # The GUI tests (-OnShown) have none: the steps run on the thread of the window.
        if (-not $centralStore.Worker -and $consoleOperation.Worker) { $centralStore.Worker = New-PSGPOWindowWorker }
        Step-CentralStoreInstall
    }

    function Step-CentralStoreInstall {
        if (-not $centralStore.Steps.Count) { Read-CentralStore; return }
        $centralStore.Step = $centralStore.Steps.Dequeue()
        $product = $centralStore.Step.Product
        $centralStore.Step.Line.Text = Get-PSGPOText '{0}: downloading and writing in SYSVOL...' $product.Text
        $install = {
            param($Directory, $Name, $Languages, $Force)
            $parameters = @{ CentralStore = $true; Directory = $Directory; UICulture = $Languages; Force = $Force; Confirm = $false; WarningAction = 'SilentlyContinue'; ErrorAction = 'Stop' }
            if ($Name -eq 'Windows') { Install-PSGPOAdmx @parameters } else { Install-PSGPOProductAdmx -Name $Name @parameters }
        }
        Start-PSGPOWindowOperation -Worker $centralStore.Worker -ScriptBlock $install -Language $script:PSGPOLanguage `
            -ArgumentList $Directory, $product.Name, $centralStore.Step.Languages, $centralStore.Step.Force `
            -Done {
                param($Result)
                $installed = @($Result | Where-Object { $_.Files })[0]
                $centralStore.Created += [int]$installed.Files
                $centralStore.Exists = $true
                $centralStore.Step.Line.Text = Get-PSGPOText '{0}: {1} files written ({2})' $centralStore.Step.Product.Text $installed.Files ($installed.Languages -join ', ')
                Step-CentralStoreInstall
            } -Failed {
                param($ErrorRecord)
                $message = $ErrorRecord.Exception.GetBaseException().Message
                $centralStore.Step.Line.Text = Get-PSGPOText '{0}: not installed. {1}' $centralStore.Step.Product.Text $message
                $centralStore.Step.Line.Foreground = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
                Write-PSGPOLogEntry -Level Error -Source 'GPO console' -Message "The ADMX files of $($centralStore.Step.Product.Text) are not in the central store: $message" -ErrorRecord $ErrorRecord
                $centralStore.Failed.Add($centralStore.Step)
                # Without the templates of Windows, those of the other products cannot be read.
                if ($centralStore.Step.Product.Name -eq 'Windows') {
                    foreach ($left in $centralStore.Steps) {
                        $left.Line.Text = Get-PSGPOText '{0}: not installed, it needs the templates of Windows' $left.Product.Text
                        $centralStore.Failed.Add($left)
                    }
                    $centralStore.Steps.Clear()
                }
                Step-CentralStoreInstall
            } -Cancelled {
                $centralStore.Step.Line.Text = Get-PSGPOText '{0}: cancelled' $centralStore.Step.Product.Text
                $centralStore.Failed.Add($centralStore.Step)
                Clear-CentralStoreStep
                Step-CentralStoreInstall
            }
    }

    # The store as the console finds it at its start (on Linux, its copy read through SMB).
    function Read-CentralStore {
        if (-not $centralStore.Created) { Complete-CentralStoreInstall -Source $null; return }
        Set-CentralStoreStatus (Get-PSGPOText 'Reading the central store...')
        Start-PSGPOWindowOperation -Worker $centralStore.Worker -Language $script:PSGPOLanguage -ArgumentList $Directory.DomainName, $Directory.Server `
            -ScriptBlock { param($DomainName, $Server) Set-PSGPOUserSetting -Values @{ AdmxFailed = $null } -Confirm:$false; Get-PSGPOAdmxStartSource -DomainName $DomainName -Server $Server } `
            -Done { param($Result) Complete-CentralStoreInstall -Source @($Result)[0] } `
            -Failed {
                param($ErrorRecord)
                Write-PSGPOLogEntry -Level Warning -Source 'GPO console' -Message "The central store is written, not read: $($ErrorRecord.Exception.GetBaseException().Message)" -ErrorRecord $ErrorRecord
                Complete-CentralStoreInstall -Source $null
            } -Cancelled { Complete-CentralStoreInstall -Source $null }
    }

    function Complete-CentralStoreInstall {
        param([AllowNull()] $Source)
        $centralStore.Running = $false
        $centralStore.Ui.storeProgressBar.IsVisible = $false
        $centralStore.Ui.storeLaterButton.IsEnabled = $true
        $centralStore.Ui.storeLaterButton.Content = Get-PSGPOText 'Close'
        $centralStore.Ui.storeFolderButton.IsVisible = $false
        $centralStore.Ui.storeCreateButton.IsVisible = $centralStore.Failed.Count -gt 0
        $centralStore.Ui.storeCreateButton.IsEnabled = $true
        $centralStore.Ui.storeCreateButton.Content = Get-PSGPOText 'Try again'
        if (-not $centralStore.Created -and $centralStore.Cancelled) {
            Set-CentralStoreStatus (Get-PSGPOText 'Cancelled: the files left are not installed.') -Problem
            return
        }
        if (-not $centralStore.Created -and $centralStore.Exists) {
            # In a store that was there, the files of a product are written one by one.
            Set-CentralStoreStatus (Get-PSGPOText 'The files chosen are not in the central store, or not all of them: Try again writes them again.') -Problem
            return
        }
        if (-not $centralStore.Created) {
            Set-CentralStoreStatus (Get-PSGPOText 'Nothing is written in the central store. Without internet on this computer: Install-PSGPOAdmx -CentralStore -MsiPath, with the package downloaded on another one.') -Problem
            return
        }
        $read = $Source -and @($Source.CentralStore | Where-Object { $_ }).Count -and $Source.Path
        if ($read) { Use-CentralStoreSource -Source $Source }
        if ($centralStore.Failed.Count) { Set-CentralStoreStatus (Get-PSGPOText 'The central store is written without the files that failed: the others are used now.') -Problem }
        elseif ($read) { Set-CentralStoreStatus (Get-PSGPOText 'The central store is ready: the console uses it now.') }
        else { Set-CentralStoreStatus (Get-PSGPOText 'The central store is written, but this computer cannot read it yet: the console uses it at its next start.') -Problem }
        Show-DirectoryResult -Text $centralStore.Ui.storeStatusTextBlock.Text -Problem:($centralStore.Failed.Count -gt 0 -or -not $read)
    }

    # The console on the templates of the store ($null: those a folder just gave, loaded already):
    # read at once when the editor is shown or when others were loaded, else when it needs them.
    function Use-CentralStoreSource {
        param([AllowNull()] $Source)
        if ($Source) {
            $loaded = [GPOToolsUtility]::Policies.Count -gt 0
            $admx.Source = @{ Path = $Source.Path; UICulture = $Source.UICulture }
            if ($loaded -or -not $managementView.IsVisible) { $null = Wait-ConsoleAdmx -Then { } }
        } else {
            # Not the folder the console was to load later (that of the last time).
            $admx.Source = $null
            $settingsCache.Clear()
            $history.Reports = @{}
            $history.Current = @{}
            Update-PolicyTree
        }
        Update-AdmxMissingBanner
    }

    # No template at all: the settings of the GPOs show as registry values, and the banner says it.
    function Update-AdmxMissingBanner {
        $admxMissingBanner.IsVisible = $Directory -is [GPOToolsLdapDirectory] -and -not $admx.Source -and -not $admx.Loading -and [GPOToolsUtility]::Policies.Count -eq 0
        $admxMissingButton.IsVisible = $centralStoreMenuItem.IsEnabled
        # The window of the central store has the same button.
        $admxMissingFolderButton.IsVisible = -not $centralStoreMenuItem.IsEnabled
    }

    # Those who can write in SYSVOL: the administrators of the domain.
    $centralStoreMenuItem.IsEnabled = $Directory -is [GPOToolsLdapDirectory] -and -not $Directory.IsReadOnly -and $Directory.IsDomainAdministrator
    $centralStoreMenuItem.Add_Click({ Open-CentralStoreWindow })
    $admxMissingButton.Add_Click({ Open-CentralStoreWindow })
    $admxMissingFolderButton.Add_Click({ Select-CentralStoreFolder })
    Update-AdmxMissingBanner
}
