<#
    What makes the consoles of HMAD the pages of one window: Start-HMAD opens it on a tool, and the
    command of a console (Show-GPOManagerAvalonia, Show-UsersAndComputersAvalonia...) on its page.

    A console is a function (Start-*Window) whose variables and inner functions are found by its
    handlers in the scope running when they run: its own, as it stays in its loop until the window
    is closed. Two consoles in the loop of one window would take the variables of each other. So
    each console of the window runs in a dynamic module of its own: the functions Start-* and
    Initialize-*, which are the consoles, are made again in it and dot-sourced, so that their
    variables are those of that module and stay; every other function is the one of HMAD, with the
    state of HMAD (the language, the theme, the caches, the add-ons).

    $script:PSGPOHost, while the window of Start-HMAD is open:
        Window     the window
        Building   the page being built (Open-PSGPOPageConsole), $null else
        Field      the fields of the add-ons in its header, by name (Get-PSGPOHostField)
    A page: Tool, Container (the control its console is in), Scope (its name scope), Module.
#>

$script:PSGPOHost = $null

# Opens a console (Start-PSGPOUsersWindow @Parameter): in the page being built, or in the window of
# HMAD opened on its page (Show-PSGPOConsolePage, which the console calls itself).
function Open-PSGPOConsole {
    [CmdletBinding()]
    param(
        # The function of the console (Start-*Window, Start-*Console).
        [Parameter(Mandatory)] [string]$Name,

        [hashtable]$Parameter = @{}
    )

    if (-not (Test-PSGPOConsoleBuilding)) { & $Name @Parameter; return }

    $page = $script:PSGPOHost.Building
    $functions = @{}
    foreach ($function in Get-ChildItem -Path 'function:') {
        if ($function.ModuleName -eq $MyInvocation.MyCommand.ModuleName) { $functions[$function.Name] = $function.ScriptBlock }
    }
    # An alias of the module (not one of PowerShell, which every module has; the mocks of the tests are
    # aliases): called in HMAD.
    $allScope = [System.Management.Automation.ScopedItemOptions]::AllScope
    foreach ($alias in Get-Alias -Scope Script -ErrorAction Ignore | Where-Object { $_.ResolvedCommand -is [System.Management.Automation.FunctionInfo] -and -not ($_.Options -band $allScope) }) {
        $functions[$alias.Name] = $MyInvocation.MyCommand.Module.NewBoundScriptBlock([scriptblock]::Create(@"
            `$call = Split-PSGPOArgument -Command (Get-Alias -Name '$($alias.Name)').ResolvedCommand -Argument `$args
            `$given, `$other = `$call.Given, `$call.Other
            if (`$MyInvocation.ExpectingInput) { `$input | $($alias.Name) @other @given } else { $($alias.Name) @other @given }
"@))
    }
    # Not New-Module: a module it makes here is a nested module of HMAD until the end of the session,
    # which would keep each window closed in memory, with its pages.
    $page.Module = [psmoduleinfo]::new($true)
    foreach ($key in @($functions.Keys)) {
        # The code of a console: its variables are those of the module of the page.
        if ($key -match '^(Start|Initialize)-PSGPO\w*(Window|Console|View)$' -and $key -ne 'Start-PSGPOMainWindow') { $functions[$key] = $page.Module.NewBoundScriptBlock($functions[$key]) }
    }
    # The variables of the module HMAD these functions read ($script:): the same ones.
    foreach ($variable in 'PSGPOLanguage', 'PSGPOScriptKind', 'PSGPODnsWritableType', 'PSGPODnsTypeText', 'PSGPOIconBrush', 'PSGPODelegationTask') {
        $shared = Get-Variable -Name $variable -Scope Script -ErrorAction Ignore
        if ($shared) { $page.Module.SessionState.PSVariable.Set($shared) }
    }
    . $page.Module {
        param([hashtable]$Functions)
        foreach ($key in $Functions.Keys) { Set-Item -LiteralPath "function:script:$key" -Value $Functions[$key] }
    } $functions
    . $page.Module { param([string]$Name, [hashtable]$Parameter) . $Name @Parameter } $Name $Parameter
}

# The window of HMAD opened on the page of a console, with the parameters given to it; until the
# window is closed. The other tools read the same domain.
function Show-PSGPOConsolePage {
    [CmdletBinding()]
    param(
        # The function of the console (Start-*Window, Start-*Console).
        [Parameter(Mandatory)] [string]$Name,

        [System.Collections.IDictionary]$Parameter = @{}
    )

    $consolePage = @((Get-PSGPOTool).Pages | Where-Object { $_.Console -eq $Name })[0]
    if (-not $consolePage) { throw "The console $Name is not a page of the window of HMAD." }
    $consoleGiven = @{}
    foreach ($consoleKey in $Parameter.Keys) { $consoleGiven[$consoleKey] = $Parameter[$consoleKey] }

    $consoleDomain = @{}
    if ($consoleGiven.DomainParameters) { foreach ($consoleKey in $consoleGiven.DomainParameters.Keys) { $consoleDomain[$consoleKey] = $consoleGiven.DomainParameters[$consoleKey] } }
    if ($consoleGiven.Directory -and -not $consoleGiven.Directory.IsDemonstration) {
        if (-not $consoleGiven.Directory.Server) { $consoleDomain.Directory = $consoleGiven.Directory }
        elseif (-not $consoleDomain.Server) { $consoleDomain.Server = $consoleGiven.Directory.Server }
    }

    # -OnShown (the GUI tests): its error is thrown here, and an error of a handler closes the window.
    $consoleShown = @{ Block = $consoleGiven.OnShown; Error = $null }
    if ($consoleShown.Block) {
        $consoleGiven.OnShown = { param($Controls) try { & $consoleShown.Block $Controls } catch { $consoleShown.Error = $_; throw } }.GetNewClosure()
    }
    $consoleLanguage = if ($consoleGiven.Language) { $consoleGiven.Language } else { 'en-US' }
    Start-PSGPOMainWindow -View $consolePage.Name -Language $consoleLanguage -DomainParameters $consoleDomain -Console @{ $consolePage.Name = $consoleGiven } -StopOnError:([bool]$consoleShown.Block)
    if ($consoleShown.Error) { throw $consoleShown.Error }
}

# The arguments of a call (`$args) as they are given to another command: by name in Given, by position in
# Other. @args would lose -Name:value.
function Split-PSGPOArgument {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.CommandInfo]$Command,

        [AllowNull()] [AllowEmptyCollection()] [object[]]$Argument
    )

    $given = @{}
    $other = [System.Collections.Generic.List[object]]::new()
    for ($i = 0; $i -lt $Argument.Count; $i++) {
        $value = $Argument[$i]
        if ($value -isnot [string] -or -not $value.PSObject.Properties['<CommandParameterName>']) { $other.Add($value); continue }
        $name = $value.TrimStart('-').TrimEnd(':')
        $isSwitch = $Command.Parameters[$name].ParameterType -eq [switch]
        $given[$name] = if ($isSwitch -and -not $value.EndsWith(':')) { $true } else { $Argument[++$i] }
    }
    @{ Given = $given; Other = $other.ToArray() }
}

# Whether a page of the window of Start-HMAD is being built: the console started now goes in it.
function Test-PSGPOConsoleBuilding {
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    [bool]($script:PSGPOHost -and $script:PSGPOHost.Building)
}

# The fields of the add-ons (their hook ConsoleField), in the header of the window of Start-HMAD for all
# its tools: addOnFieldPanel, addOnField<Name> (the box of each one), AddOnFields (Boxes) and
# SubmitAddOnField. Given to -OnShown by the window, and by the console of the GPOs, which had them.
function Get-PSGPOHostField {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    if ($script:PSGPOHost -and $script:PSGPOHost.Field) { $script:PSGPOHost.Field } else { @{} }
}

# Whether a window is the one of Start-HMAD.
function Test-PSGPOHostWindow {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] $Window)

    [bool]($script:PSGPOHost -and [object]::ReferenceEquals($Window, $script:PSGPOHost.Window))
}

# The window of a console from its XAML: the window of HMAD, the content of the XAML in the container
# of the page being built with its resources and styles. While no page is built, a window of its own
# (Settings, which the console of the GPOs opens over itself).
function New-PSGPOConsoleWindow {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string]$Xaml)

    $window = [Avalonia.Markup.Xaml.AvaloniaRuntimeXamlLoader]::Parse($Xaml)
    if (-not (Test-PSGPOConsoleBuilding)) { return $window }

    $page = $script:PSGPOHost.Building
    $page.Scope = [Avalonia.Controls.NameScope]::GetNameScope($window)
    $content = $window.Content
    $window.Content = $null
    $styles = @($window.Styles)
    $window.Styles.Clear()
    $resources = $window.Resources
    $window.Resources = [Avalonia.Controls.ResourceDictionary]::new()
    $page.Container.Resources = $resources
    foreach ($style in $styles) { $page.Container.Styles.Add($style) }
    $page.Container.Child = $content
    # Never shown: only the reader of its XAML.
    $window.Close()

    # What the window of Start-HMAD has already: its logo, its theme, its status bar.
    foreach ($name in 'logoImage', 'themeToggleButton', 'statusBar') {
        $control = $page.Scope.Find($name)
        if ($control) { $control.IsVisible = $false }
    }
    $script:PSGPOHost.Window
}

# Where the names of a window are: its own scope, or the one of the page being built.
function Get-PSGPONameScope {
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Root)

    if ((Test-PSGPOConsoleBuilding) -and (Test-PSGPOHostWindow -Window $Root)) { return $script:PSGPOHost.Building.Scope }
    [Avalonia.Controls.NameScope]::GetNameScope($Root)
}

# What gets the keys of a console (F5, Ctrl+F): its window, or the container of its page, so that the
# keys of a page are not those of another one.
function Get-PSGPOKeyTarget {
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Window)

    if ((Test-PSGPOConsoleBuilding) -and (Test-PSGPOHostWindow -Window $Window)) { return $script:PSGPOHost.Building.Container }
    $Window
}
