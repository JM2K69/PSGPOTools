<#
    Private helpers backing Show-GPOManagerAvalonia. Not exported by the module.
#>

function Get-PSGPOAvaloniaRid {
    [CmdletBinding()]
    param()

    $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
    if ($null -eq $IsWindows -or $IsWindows) {
        if ($arch -eq 'Arm64') { 'win-arm64' } else { 'win-x64' }
    } elseif ($IsLinux) {
        if ($arch -eq 'Arm64') { 'linux-arm64' } else { 'linux-x64' }
    } else {
        'osx'
    }
}

# The working directory of this process, when it no longer exists: deleted, or replaced by a folder
# of the same path, while the shell was in it (the module updated or copied again from its own
# folder). The native libraries of the windows read it: Fontconfig resolves the relative globs of
# fonts.conf against it, and without it writes "Fontconfig error: ... out of memory" and loads no
# configuration of the fonts. It becomes the location of PowerShell when that folder exists (the
# folder of the same path), else the home folder. The location of PowerShell is left as it is.
function Repair-PSGPOWorkingDirectory {
    [CmdletBinding()]
    param()

    try {
        $null = [System.IO.Directory]::GetCurrentDirectory()
        return
    } catch {
        Write-Verbose "The working directory of this process no longer exists: $($_.Exception.GetBaseException().Message)"
    }
    $location = $ExecutionContext.SessionState.Path.CurrentFileSystemLocation.ProviderPath
    foreach ($folder in $location, $HOME, [System.IO.Path]::GetTempPath()) {
        if (-not $folder -or -not [System.IO.Directory]::Exists($folder)) { continue }
        try {
            [System.IO.Directory]::SetCurrentDirectory($folder)
            Write-Verbose "Working directory of this process: $folder"
            return
        } catch {
            Write-Verbose "$folder cannot be the working directory: $($_.Exception.GetBaseException().Message)"
        }
    }
}

function Initialize-PSGPOAvaloniaRuntime {
    [CmdletBinding()]
    param()

    # Before any window, and before the consoles started from here, which inherit it.
    Repair-PSGPOWorkingDirectory
    if ($script:PSGPOAvaloniaInitialized) { return }

    # Avalonia can only be set up once per process. Re-importing the module (Import-Module -Force,
    # rebuild) resets $script:PSGPOAvaloniaInitialized but not Avalonia: reuse the running application.
    $applicationType = 'Avalonia.Application' -as [type]
    if ($null -ne $applicationType -and $null -ne $applicationType::Current) {
        Write-Verbose 'Avalonia is already set up in this process: reusing the current application.'
        $script:PSGPOAvaloniaInitialized = $true
        return
    }

    $rid = Get-PSGPOAvaloniaRid
    # The module or the data folder of the user; installed from nuget.org (or the source of
    # PSGPOTOOLS_NUGET_SOURCE) on first use.
    $avaloniaPath = Get-PSGPOAvaloniaPath -Rid $rid
    if (-not $avaloniaPath) {
        Write-Information -InformationAction Continue "HMAD: the Avalonia runtime of the window ($rid) is not installed; installing it once from $(Get-PSGPONuGetSource) (checked packages)..."
        $avaloniaPath = Install-PSGPOAvaloniaRuntime -Rid $rid
        Write-Information -InformationAction Continue "HMAD: Avalonia runtime installed in $avaloniaPath."
    }
    # Its files are those pinned, and nothing else is next to them: a library changed in a folder
    # others can write to would run in the console of an administrator.
    Assert-PSGPOAvaloniaRuntime -Path $avaloniaPath -Rid $rid

    # Common managed assemblies, plus the platform-specific windowing backend.
    $assemblies = @(
        'Avalonia.Base.dll', 'Avalonia.dll', 'Avalonia.Controls.dll', 'Avalonia.Desktop.dll',
        'Avalonia.Dialogs.dll', 'Avalonia.Markup.dll', 'Avalonia.Markup.Xaml.dll',
        'Avalonia.Markup.Xaml.Loader.dll', 'Avalonia.Metal.dll', 'Avalonia.MicroCom.dll',
        'Avalonia.OpenGL.dll', 'Avalonia.Remote.Protocol.dll', 'Avalonia.Skia.dll',
        'Avalonia.Themes.Fluent.dll', 'Avalonia.Controls.DataGrid.dll', 'HarfBuzzSharp.dll', 'SkiaSharp.dll'
    )
    switch -Wildcard ($rid) {
        'win-*' { $assemblies += 'Avalonia.Win32.dll' }
        'linux-*' { $assemblies += 'Tmds.DBus.Protocol.dll', 'Avalonia.X11.dll', 'Avalonia.FreeDesktop.dll' }
        'osx' { $assemblies += 'Avalonia.Native.dll' }
    }

    foreach ($dll in $assemblies) {
        $full = Join-Path -Path $avaloniaPath -ChildPath $dll
        if (Test-Path -Path $full) {
            [System.Reflection.Assembly]::LoadFrom($full) | Out-Null
        } else {
            Write-Warning "Avalonia assembly not found: $full"
        }
    }

    # The X server is usually running in a Linux desktop session, but DISPLAY may not be
    # inherited by every process. Default it rather than fail platform initialization.
    if (-not $IsWindows -and [string]::IsNullOrWhiteSpace($env:DISPLAY)) {
        $env:DISPLAY = ':0'
    }

    $builder = [Avalonia.AppBuilder]::Configure[Avalonia.Application]()
    $builder = [Avalonia.AppBuilderDesktopExtensions]::UsePlatformDetect($builder)
    $builder.SetupWithoutStarting() | Out-Null
    [Avalonia.Application]::Current.Styles.Add([Avalonia.Themes.Fluent.FluentTheme]::new())

    # The DataGrid control ships its Fluent theme resources separately from Avalonia.Themes.Fluent;
    # without this StyleInclude, DataGrid/DataGridTextColumn cannot be resolved from XAML.
    $dataGridStyle = [Avalonia.Markup.Xaml.Styling.StyleInclude]::new([Uri]::new('resm:Styles?assembly=Avalonia.Controls.DataGrid'))
    $dataGridStyle.Source = [Uri]::new('avares://Avalonia.Controls.DataGrid/Themes/Fluent.xaml')
    [Avalonia.Application]::Current.Styles.Add($dataGridStyle)

    $script:PSGPOAvaloniaInitialized = $true
}

function Get-PSGPOAvaloniaControl {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Root,
        [Parameter(Mandatory)] [string]$Name
    )

    # Avalonia has no FindName(); resolve through the parsed document's name scope instead.
    $nameScope = Get-PSGPONameScope -Root $Root
    if ($null -eq $nameScope) { throw "No name scope on the root element." }
    $control = $nameScope.Find($Name)
    if ($null -eq $control) { throw "Control not found: $Name" }
    return $control
}

# Every named control of a window, by its name: the names of its XAML (Name='...') that the name
# scope of the window holds (a name inside a template is not in it). A window puts each one in a
# variable of its name, rather than one line per control.
function Get-PSGPOAvaloniaNamedControl {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)] $Root,
        [Parameter(Mandatory)] [string]$Xaml
    )

    $nameScope = Get-PSGPONameScope -Root $Root
    if ($null -eq $nameScope) { throw "No name scope on the root element." }
    $controls = [ordered]@{}
    foreach ($match in [regex]::Matches($Xaml, '\bName\s*=\s*[''"]([A-Za-z_]\w*)[''"]')) {
        $name = $match.Groups[1].Value
        $control = $nameScope.Find($name)
        if ($null -ne $control) { $controls[$name] = $control }
    }
    $controls
}

# The state of the window a control is in: the Tag of the window. What follows a change of a control
# reads it here: Forms.json gives the fields their values before the window is shown, when Avalonia
# has no top level for them yet.
function Get-PSGPOWindowState {
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Control)

    $each = $Control
    while ($each -and $each -isnot [Avalonia.Controls.TopLevel]) { $each = $each.Parent }
    if ($each) { $each.Tag }
}
