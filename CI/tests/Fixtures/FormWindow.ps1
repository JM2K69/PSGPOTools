# What the tests of the forms share (PSGPOTools.FormWindow, PSGPOTools.FormValue, PSGPOTools.FormCatalog): the sample directory with a
# Forms.json, its windows, and the loop of Avalonia. Dot-sourced in the scope of the module.
$script:SamplePath = Join-Path $PSScriptRoot '..' '..' '..' 'HMAD' 'Samples' 'UsersAndComputers.sample.json'
$script:Paris = 'OU=Users,OU=Paris,OU=Sites,DC=hardenbox,DC=labo'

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
    Restore-PSGPOWindowTimer
    [Avalonia.Threading.Dispatcher]::UIThread.PushFrame($Frame)
}

function Invoke-Click {
    param($Control)
    $Control.RaiseEvent([Avalonia.Interactivity.RoutedEventArgs]::new([Avalonia.Controls.Button]::ClickEvent))
}

# The sample directory with the fields of one form.
function New-TestDirectory {
    param([string]$Form, [string]$Fields)
    $Directory = Import-PSGPODirectory -Path $script:SamplePath
    if ($Form) { $Directory.WriteFormFile([System.Text.Encoding]::UTF8.GetBytes("{ `"version`": 1, `"forms`": { `"$Form`": { `"fields`": [ $Fields ] } } }")) }
    $Directory
}

# The window New Object shown; its state.
function Show-TestNewObject {
    param($Directory, [string]$Kind = 'User')
    $Window = New-PSGPONewObjectWindow -Directory $Directory -Kind $Kind -Container $script:Paris
    $Window.Show()
    Invoke-UiLoop -TimeoutMilliseconds 30
    $script:Shown.Add($Window)
    $Window.Tag
}

function Close-TestWindow {
    foreach ($Window in $script:Shown) { if ($Window.IsVisible) { $Window.Close() } }
    $script:Shown.Clear()
}

# The texts of a drop-down list of a field.
function Get-TestList {
    param($Field)
    @($Field.Link.Box.ItemsSource)
}

# A control and everything it is in is shown.
function Test-TestVisible {
    param($Control)
    [bool]$Control.IsEffectivelyVisible
}
