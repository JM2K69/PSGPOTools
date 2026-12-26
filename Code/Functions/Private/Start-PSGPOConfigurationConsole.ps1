<#
    Private implementation of Show-ConfigurationAvalonia: the window of the configuration of HGPM
    for a domain (New-PSGPOConfigurationWindow, the one the console of the GPOs opens) in a window
    of its own, or in the page Configuration of the window of Start-HGPM.

    -OnShown exists for the GUI tests, as for the other windows: the scriptblock receives a
    hashtable of the named controls and of the state, runs inside the loop once the window is
    shown, and the window is then closed.
#>

function Start-PSGPOConfigurationConsole {
    [CmdletBinding()]
    param(
        # The domain (Get-PSGPODirectory, Import-PSGPODirectory); $null when it could not be read.
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Why the domain could not be read.
        [string]$DirectoryError,

        # Server, Credential, UseSsl: given to the other tools of the window.
        [hashtable]$DomainParameters = @{},

        # Language of the interface; English by default, so that the tests do not depend on the
        # language of the computer: Show-ConfigurationAvalonia gives the one of the session.
        [string]$Language = 'en-US',

        [scriptblock]$OnShown
    )

    # HGPM has one window: this console is a page of it (PSGPOConsoleHost.ps1).
    if (-not (Test-PSGPOConsoleBuilding)) { Show-PSGPOConsolePage -Name $MyInvocation.MyCommand.Name -Parameter $PSBoundParameters; return }

    Initialize-PSGPOAvaloniaRuntime
    $null = Set-PSGPOLanguage -Language $Language

    $configuration = New-PSGPOConfigurationWindow -Directory $Directory
    $window = $configuration.Window
    if (-not (Test-PSGPOHostWindow -Window $window)) { $window.WindowStartupLocation = [Avalonia.Controls.WindowStartupLocation]::CenterScreen }
    if ($DirectoryError) {
        $configuration.Controls.statusTextBlock.Text = Get-PSGPOText 'The domain could not be read: {0}' $DirectoryError
        $configuration.Controls.statusTextBlock.Foreground = [Avalonia.Media.SolidColorBrush]::new([Avalonia.Media.Color]::Parse('#D13438'))
    } elseif ($Directory -and $Directory.IsDemonstration) {
        $configuration.Controls.statusTextBlock.Text = Get-PSGPOText 'Demonstration: the sample domain {0}' $Directory.DomainName
    }
    Show-PSGPOWindow -Window $window

    $onShownState = @{ Error = $null }
    if ($OnShown) {
        $controls = @{ State = $configuration.State }
        foreach ($controlName in $configuration.Controls.Keys) { $controls[$controlName] = $configuration.Controls[$controlName] }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                try { & $OnShown $controls } catch { $onShownState.Error = $_ } finally {
                    if ($configuration.State.SelectWindow -and $configuration.State.SelectWindow.IsVisible) { $configuration.State.SelectWindow.Close() }
                    $configuration.State.Dirty = $false
                    $window.Close()
                }
            })
    }

    Invoke-PSGPOWindowLoop -Window $window -KeepOpenOnError:(-not $OnShown)

    if ($onShownState.Error) { throw $onShownState.Error }
}
