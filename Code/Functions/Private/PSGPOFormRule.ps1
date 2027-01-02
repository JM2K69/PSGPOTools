<#
    The rules of a form: what a command of Forms.json calculates for a field. Visible and readOnly give
    true or false, default a value, list the values to choose from.

    A command runs away from the window, which stays drawn and answers: in a worker (a runspace of its own
    with HMAD imported, New-PSGPOWindowWorker), one for every form, one command at a time, the others
    wait. It runs in the global scope, as if it was typed at a prompt: it finds the commands of HMAD
    and of the modules of the computer, not the private functions of HMAD. It gets $Request, what the
    form holds (Get-PSGPOFormRequest), which a param($Request) block gets too.

    When a field changes, half a second after the last key, the rules of the other fields that
    read it ($Request.l) are calculated again; every rule of the others when the field says
    "recalculate": true, none when it says false. What a rule changes counts as a change too, a few
    times only until the next change of the user: two fields that never agree end.

    A command that fails, or that takes more than its timeout, is said under its field. A field is then
    shown, and read only: what is not known is not open.

    In a test without a worker ($script:PSGPOFormInline), the commands run at once on the thread of the
    window.
#>

$script:PSGPOFormWorker = $null
$script:PSGPOFormQueue = [System.Collections.Generic.List[hashtable]]::new()
$script:PSGPOFormRun = $null
$script:PSGPOFormTimer = $null
$script:PSGPOFormInline = $false
# The most values a list shows: more is a command without a filter.
$script:PSGPOFormItemLimit = 5000
# How many times a field changed by the rules has the others calculated, before the next change of the user.
$script:PSGPOFormWaveLimit = 8
# The commands of the forms: Auto (those of the domain of the computer or of the account), Always, Never.
$script:PSGPOFormCommandMode = 'Auto'

# What runs in the worker.
$script:PSGPOFormRunner = {
    param([string]$Command, $Request, [int]$Limit, [bool]$Own)
    $ErrorActionPreference = 'Stop'
    # Here only: a command of HMAD looks at the code of the programs it runs itself (klist -s).
    $PSNativeCommandUseErrorActionPreference = $true
    $ProgressPreference = 'SilentlyContinue'
    $ConfirmPreference = 'None'
    # A command of a module reads the preferences of the session, not those of here: without them, its error
    # would be no error but nothing, and nothing is an answer. Only in the runspace of the rules.
    if ($Own) { $global:ErrorActionPreference = 'Stop'; $global:ConfirmPreference = 'None' }
    $block = [scriptblock]::Create($Command)
    $(if ($block.Ast.ParamBlock -and $block.Ast.ParamBlock.Parameters.Count) { & $block $Request } else { & $block }) | Select-Object -First $Limit
}

# Forms.json is code of its domain: it runs for the domain of this computer or of the account, not for
# any domain an administrator connects to (Start-HMAD -FormCommand changes it). A local file was
# chosen by the administrator.
function Test-PSGPOFormCommandAllowed {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] $Directory)

    if ($script:PSGPOFormCommandMode -ne 'Auto') { return $script:PSGPOFormCommandMode -eq 'Always' }
    if ($script:PSGPOFormPath -or ($Directory -isnot [GPOToolsLdapDirectory] -and $Directory -isnot [GPOToolsLdapDirectory])) { return $true }
    $domain = "$($Directory.DomainName)"
    $own = $domain -and ($domain -in @((Get-PSGPOPlatform).DomainName, $(if ($IsWindows) { $env:USERDNSDOMAIN }) | Where-Object { $_ }) -or (-not $IsWindows -and $domain -eq (Get-PSGPOFormTicketDomain)))
    $own -and (Test-PSGPOFormServerName -Directory $Directory)
}

# The server says itself of which domain it is: one of another domain could name ours, and have its commands
# run. Forms.json is read from the name of the directory ($Directory.Server): that name must be in the domain too, one
# label before it, and Kerberos checks who answers to it.
function Test-PSGPOFormServerName {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] $Directory)

    "$($Directory.Server)" -match ('^[\w-]+\.' + [regex]::Escape("$($Directory.DomainName)") + '\z')
}

# Linux and macOS: the domain of the account, from its Kerberos ticket (MIT and Heimdal); nothing without one.
function Get-PSGPOFormTicketDomain {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if (-not (Get-Command -Name 'klist' -CommandType Application -ErrorAction SilentlyContinue)) { return '' }
    try { $result = Invoke-PSGPONativeCommand -FilePath '/usr/bin/env' -ArgumentList 'LC_ALL=C', 'klist' -TimeoutSeconds 10 } catch { return '' }
    if ($result.ExitCode -eq 0 -and (@($result.Output) -join "`n") -match '(?m)^\s*(?:Default principal|Principal):[ \t]*\S.*@([^@\s]+)\s*$') { $Matches[1].ToLowerInvariant() } else { '' }
}

# A rule of a field of a window.
function New-PSGPOFormRule {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Makes an object in memory.')]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$Field, [Parameter(Mandatory)] [ValidateSet('visible', 'readOnly', 'default', 'list')] [string]$Type, [Parameter(Mandatory)] [hashtable]$Source)

    # Known: calculated once at least. Stale: not calculated while the field is hidden. Missing: its
    # value is not in the list of the field. Failed: what it gave last was an error, also while it is asked again.
    @{
        Field = $Field; Type = $Type; Command = $Source.Command; Timeout = $Source.Timeout; DependsOn = $Source.DependsOn; DependsOnAll = $Source.DependsOnAll
        Reading = $false; Known = $false; Stale = $false; Problem = ''; Missing = $false; Failed = $false
    }
}

# The rules to calculate again when $Name changes: never those of the field itself (one that is read
# only once it has a value would be at the first letter).
function Get-PSGPOFormDependent {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [hashtable]$Form, [Parameter(Mandatory)] [string]$Name)

    $recalculate = $Form.Fields[$Name].Recalculate
    if ($recalculate -eq $false) { return }
    foreach ($field in $Form.Fields.Values) {
        if ($field.Name -eq $Name) { continue }
        foreach ($rule in $field.Rules.Values) { if ($recalculate -or $rule.DependsOnAll -or $Name -in $rule.DependsOn) { $rule } }
    }
}

# A field changed: the rules that depend on it are calculated again, once the typing stops.
function Update-PSGPOFormDependent {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Form, [Parameter(Mandatory)] [string]$Name)

    if ($Form.Closed -or $Form.Starting) { return }
    # A change of the user starts again; one a rule makes goes on, until the rules agree.
    if (-not $Form.Applying) { $Form.Wave.Clear() }
    $rules = @(Get-PSGPOFormDependent -Form $Form -Name $Name)
    if (-not $rules.Count) { return }
    $Form.Wave[$Name] = 1 + $Form.Wave[$Name]
    if ($Form.Wave[$Name] -gt $script:PSGPOFormWaveLimit) {
        if ($Form.Wave[$Name] -eq $script:PSGPOFormWaveLimit + 1) { Write-PSGPOLogEntry -Level Warning -Source 'Forms' -Message "The rules of $($Form.Name) change $Name again and again: they are not calculated any more until the next change." }
        return
    }
    foreach ($rule in $rules) {
        if (Test-PSGPOFormRuleStale -Rule $rule) { $rule.Stale = $true; continue }
        # A rule that waits for its turn will read what the form has then.
        if (@($script:PSGPOFormQueue | Where-Object { [object]::ReferenceEquals($_.Rule, $rule) }).Count) { continue }
        # What a rule changed is whole: nobody is typing it.
        if ($script:PSGPOFormInline -or $Form.Applying) { Start-PSGPOFormRule -Rule $rule; continue }
        if (-not $Form.Waiting.Contains($rule)) { $Form.Waiting.Add($rule) }
        # OK waits for it from now on.
        $rule.Reading = $true
        Update-PSGPOFormLook -Field $rule.Field
    }
    if (-not $Form.Waiting.Count) { return }
    if (-not $Form.Timer) {
        $Form.Timer = [Avalonia.Threading.DispatcherTimer]::new()
        $Form.Timer.Interval = [TimeSpan]::FromMilliseconds(500)
        $Form.Timer.Tag = $Form
        $Form.Timer.Add_Tick({
                param($clock)
                $clock.Stop()
                $waiting = @($clock.Tag.Waiting)
                $clock.Tag.Waiting.Clear()
                if ($clock.Tag.Closed) { return }
                foreach ($each in $waiting) { Start-PSGPOFormRule -Rule $each }
            })
    }
    $Form.Timer.Stop()
    $Form.Timer.Start()
}

# The list of a field that is not shown, and whether it is read only, wait until it is.
function Test-PSGPOFormRuleStale {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [hashtable]$Rule)

    if ($Rule.Type -notin 'list', 'readOnly') { return $false }
    $visible = $Rule.Field.Rules['visible']
    -not $Rule.Field.Visible -or [bool]($visible -and -not $visible.Known)
}

# Calculates a rule: its command waits for its turn in the worker.
function Start-PSGPOFormRule {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A rule of a window.')]
    param([Parameter(Mandatory)] [hashtable]$Rule)

    $field = $Rule.Field
    if ($field.Form.Closed) { return }
    $Rule.Problem = ''
    $Rule.Missing = $false
    # It reads what the form has when its turn comes: nothing else to wait for.
    $null = $field.Form.Waiting.Remove($Rule)
    $Rule.Stale = Test-PSGPOFormRuleStale -Rule $Rule
    $Rule.Reading = -not $Rule.Stale
    Update-PSGPOFormMessage -Field $field
    Update-PSGPOFormLook -Field $field
    if ($Rule.Stale) { return }
    if ($script:PSGPOFormInline) { Invoke-PSGPOFormRuleInline -Rule $Rule; return }
    # The same rule asked again: what it was before is not wanted any more.
    foreach ($old in @($script:PSGPOFormQueue | Where-Object { [object]::ReferenceEquals($_.Rule, $Rule) })) { $null = $script:PSGPOFormQueue.Remove($old) }
    if ($script:PSGPOFormRun -and [object]::ReferenceEquals($script:PSGPOFormRun.Rule, $Rule)) { Stop-PSGPOFormRun }
    $script:PSGPOFormQueue.Add(@{ Rule = $Rule; Handle = $null; Until = $null; Stopped = $false; Late = $false })
    if (-not $script:PSGPOFormWorker) { $script:PSGPOFormWorker = New-PSGPOWindowWorker; $script:PSGPOFormWorker.Since = [datetime]::UtcNow }
    if (-not $script:PSGPOFormTimer) {
        $script:PSGPOFormTimer = [Avalonia.Threading.DispatcherTimer]::new()
        $script:PSGPOFormTimer.Add_Tick({ Update-PSGPOFormRun })
    }
    $script:PSGPOFormTimer.Interval = [TimeSpan]::FromMilliseconds(40)
    $script:PSGPOFormTimer.Start()
}

# The command on the thread of the window.
function Invoke-PSGPOFormRuleInline {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Rule)

    $shell = [powershell]::Create([System.Management.Automation.RunspaceMode]::CurrentRunspace)
    $output = @()
    $problem = ''
    try {
        $null = $shell.AddScript($script:PSGPOFormRunner.ToString(), $true).AddArgument($Rule.Command).AddArgument((Get-PSGPOFormRequest -Form $Rule.Field.Form -FieldName $Rule.Field.Name)).AddArgument($script:PSGPOFormItemLimit + 1)
        $output = @($shell.Invoke())
    } catch { $problem = Get-PSGPOFormErrorText -ErrorRecord $_ } finally { $shell.Dispose() }
    Complete-PSGPOFormRule -Rule $Rule -Output $output -Problem $problem
}

# The error of a command, not the one of the call that carries it.
function Get-PSGPOFormErrorText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [System.Management.Automation.ErrorRecord]$ErrorRecord)

    $text = $ErrorRecord.Exception.Message
    for ($inner = $ErrorRecord.Exception; $inner; $inner = $inner.InnerException) {
        if ($inner -is [System.Management.Automation.RuntimeException] -and $inner -isnot [System.Management.Automation.MethodInvocationException]) { $text = $inner.Message }
    }
    "$text".Trim()
}

# Stops the command that runs: what it gives is not used.
function Stop-PSGPOFormRun {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A rule of a window.')]
    param()

    $run = $script:PSGPOFormRun
    if (-not $run -or $run.Stopped) { return }
    $run.Stopped = $true
    # How long it has to stop: a command that does not (a call that hangs) is left with its worker.
    $run.Until = [datetime]::UtcNow.AddSeconds(5)
    try { $null = $script:PSGPOFormWorker.PowerShell.BeginStop($null, $null) } catch { Write-Verbose "The command is not stopped: $($_.Exception.Message)" }
}

# The rules of a form that is closed are not calculated any more.
function Stop-PSGPOFormRule {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A rule of a window.')]
    param([Parameter(Mandatory)] [hashtable]$Form)

    if ($Form.Timer) { $Form.Timer.Stop() }
    foreach ($old in @($script:PSGPOFormQueue | Where-Object { [object]::ReferenceEquals($_.Rule.Field.Form, $Form) })) { $null = $script:PSGPOFormQueue.Remove($old) }
    if ($script:PSGPOFormRun -and [object]::ReferenceEquals($script:PSGPOFormRun.Rule.Field.Form, $Form)) { Stop-PSGPOFormRun }
}

# The worker closed: nothing uses it (some minutes without a rule, HMAD closed).
function Remove-PSGPOFormWorker {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A rule of a window.')]
    param()

    if ($script:PSGPOFormTimer) { $script:PSGPOFormTimer.Stop(); $script:PSGPOFormTimer = $null }
    $script:PSGPOFormQueue.Clear()
    $script:PSGPOFormRun = $null
    $worker = $script:PSGPOFormWorker
    $script:PSGPOFormWorker = $null
    if ($worker) { Remove-PSGPOWindowWorker -Worker $worker }
}

# One step of the worker, on the thread of the window: its import, the command that runs, the next one.
function Update-PSGPOFormRun {
    [CmdletBinding()]
    param()

    $worker = $script:PSGPOFormWorker
    if (-not $worker) { if ($script:PSGPOFormTimer) { $script:PSGPOFormTimer.Stop() }; return }
    # The calls of the worker to the methods of the classes, taken here (PSGPOWindowOperation.ps1).
    Start-Sleep -Milliseconds 0
    if (-not $worker.Ready) {
        if (-not $worker.Handle.IsCompleted) { return }
        $worker.Ready = $true
        try { [void]$worker.PowerShell.EndInvoke($worker.Handle) } catch { Write-PSGPOLogEntry -Level Warning -Source 'Forms' -Message 'HMAD is not imported where the rules are calculated.' -ErrorRecord $_ }
        $worker.PowerShell.Streams.ClearStreams()
    }
    $run = $script:PSGPOFormRun
    if ($run) {
        $now = [datetime]::UtcNow
        $late = Get-PSGPOText 'The command takes more than {0} seconds.' $run.Rule.Timeout
        if (-not $run.Handle.IsCompleted) {
            if (-not $run.Stopped -and $now -gt $run.Until) { $run.Late = $true; Stop-PSGPOFormRun; return }
            if (-not $run.Stopped -or $now -le $run.Until) { return }
            # It does not stop: its worker is left, another one is made for the next rule.
            $script:PSGPOFormRun = $null
            $script:PSGPOFormWorker = $null
            Remove-PSGPOWindowWorker -Worker $worker
            if ($run.Late) { Complete-PSGPOFormRule -Rule $run.Rule -Problem $late }
            if ($script:PSGPOFormQueue.Count -and -not $script:PSGPOFormWorker) { $script:PSGPOFormWorker = New-PSGPOWindowWorker; $script:PSGPOFormWorker.Since = $now }
            return
        }
        $script:PSGPOFormRun = $null
        $worker.Since = $now
        $output = @()
        $problem = ''
        try { $output = @($worker.PowerShell.EndInvoke($run.Handle)) } catch { $problem = Get-PSGPOFormErrorText -ErrorRecord $_ }
        $worker.PowerShell.Streams.ClearStreams()
        if ($run.Late) { Complete-PSGPOFormRule -Rule $run.Rule -Problem $late }
        elseif (-not $run.Stopped) { Complete-PSGPOFormRule -Rule $run.Rule -Output $output -Problem $problem }
    }
    while ($script:PSGPOFormQueue.Count) {
        $next = $script:PSGPOFormQueue[0]
        $script:PSGPOFormQueue.RemoveAt(0)
        $field = $next.Rule.Field
        if ($field.Form.Closed) { continue }
        # Another one in the same runspace: after a stop, the next call of the same one gives nothing.
        $shell = [powershell]::Create()
        $shell.Runspace = $worker.Runspace
        $worker.PowerShell.Dispose()
        $worker.PowerShell = $shell
        $request = Get-PSGPOFormRequest -Form $field.Form -FieldName $field.Name
        $null = $worker.PowerShell.AddScript($script:PSGPOFormRunner.ToString(), $true).AddArgument($next.Rule.Command).AddArgument($request).AddArgument($script:PSGPOFormItemLimit + 1).AddArgument($true)
        $next.Until = [datetime]::UtcNow.AddSeconds($next.Rule.Timeout)
        $next.Handle = $worker.PowerShell.BeginInvoke()
        $script:PSGPOFormRun = $next
        $script:PSGPOFormTimer.Interval = [TimeSpan]::FromMilliseconds(40)
        return
    }
    # Nothing to calculate: the worker is kept some minutes for the next form, then closed.
    if (([datetime]::UtcNow - $worker.Since).TotalMinutes -ge 5) { Remove-PSGPOFormWorker; return }
    $script:PSGPOFormTimer.Interval = [TimeSpan]::FromSeconds(1)
}

# True or false from what a command gave, as an if reads it: nothing, $false, 0 and an empty text are
# false; the text false too.
function ConvertTo-PSGPOFormFlag {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [AllowEmptyCollection()] [object[]]$Output = @())

    if (@($Output).Count -eq 1 -and "$($Output[0])" -match '^\s*(true|false)\s*$') { return $Matches[1] -eq 'true' }
    [System.Management.Automation.LanguagePrimitives]::IsTrue($Output)
}

# What a command gave, or why it gave nothing: what it says of its field applied to the form.
function Complete-PSGPOFormRule {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [hashtable]$Rule, [AllowNull()] [AllowEmptyCollection()] [object[]]$Output = @(), [AllowEmptyString()] [string]$Problem = '')

    $field = $Rule.Field
    $form = $field.Form
    if ($form.Closed) { return }
    # Asked again since (something was typed while the command ran): this answer is the one of before, and OK
    # still waits.
    if ($form.Waiting.Contains($Rule) -or @($script:PSGPOFormQueue | Where-Object { [object]::ReferenceEquals($_.Rule, $Rule) }).Count) { return }
    $Rule.Reading = $false
    $first = -not $Rule.Known
    $Rule.Known = $true
    $Rule.Failed = [bool]$Problem
    $before = $form.Applying
    $form.Applying = $true
    try {
        $items = [System.Collections.Generic.List[hashtable]]::new()
        if (-not $Problem -and $Rule.Type -in 'default', 'list') {
            try {
                if ($Output.Count -gt $script:PSGPOFormItemLimit) { throw (Get-PSGPOText 'The command gives more than {0} values: filter them.' $script:PSGPOFormItemLimit) }
                $seen = [System.Collections.Generic.HashSet[string]]::new()
                if ($Rule.Type -eq 'list' -or $field.Kind -ne 'Check') {
                    foreach ($value in $Output) {
                        $item = ConvertTo-PSGPOFormItem -Value $value -What 'What the command gives'
                        if (-not $item -or -not $item.Value) { continue }
                        if ($field.Kind -eq 'Number') {
                            $number = ConvertTo-PSGPOFormNumber -Text $item.Value
                            if (-not $number) { throw (Get-PSGPOText '{0} does not have the value {1}.' (Get-PSGPOFormFieldName -Field $field) $item.Value) }
                            $item.Value = $number
                        }
                        if ($seen.Add($item.Value)) { $items.Add($item) }
                    }
                }
                if ($Rule.Type -eq 'default') { Set-PSGPOFormComputed -Field $field -Output $Output -Item $items.ToArray() }
            } catch { $Problem = $_.Exception.Message }
        }
        $missing = $Rule.Problem
        $Rule.Problem = $Problem
        $Rule.Failed = [bool]$Problem
        if ($Problem) { $Rule.Missing = $false; Write-PSGPOLogEntry -Level Warning -Source 'Forms' -Message "The rule '$($Rule.Type)' of $($field.Name) of $($form.Name) cannot be calculated: $Problem" }
        elseif ($Rule.Missing) { $Rule.Problem = $missing }
        switch ($Rule.Type) {
            # Not known: shown, and read only.
            'visible' { Set-PSGPOFormFieldVisible -Field $field -Visible ([bool]$Problem -or (ConvertTo-PSGPOFormFlag -Output $Output)) }
            # Read only, it has the value of its command, its default, the one of the window or of the object: not the one
            # typed before. Not known, it keeps it: it can be typed again once it is, or is given up then, also when it was
            # read only before the failure.
            'readOnly' {
                $was = $field.Settled
                $field.ReadOnly = [bool]$Problem -or (ConvertTo-PSGPOFormFlag -Output $Output)
                if (-not $Problem) {
                    $field.Settled = $field.ReadOnly
                    if ($field.ReadOnly -and (-not $was -or $field.Typed) -and ($field.Computed -or $field.Spec.Filled -or (-not $first -and ($field.Kept -or (Get-PSGPOFormGiven -Field $field))))) { Restore-PSGPOFormStart -Field $field }
                }
            }
            # An object that exists keeps its value; nothing can be chosen for a new one.
            'list' { if ($Problem) { $items.Clear() }; Set-PSGPOFormItem -Field $field -Item $items.ToArray() }
        }
    } finally { $form.Applying = $before }
    Update-PSGPOFormMessage -Field $field
    Update-PSGPOFormLook -Field $field
}

# The value a command gives to a field: while the user has not typed another one there.
function Set-PSGPOFormComputed {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A value of a window.')]
    param([Parameter(Mandatory)] [hashtable]$Field, [AllowEmptyCollection()] [object[]]$Output = @(), [AllowEmptyCollection()] [hashtable[]]$Item = @())

    $value = switch ($Field.Kind) {
        'Check' { ConvertTo-PSGPOFormFlag -Output $Output }
        'Values' { , [string[]]@($Item | ForEach-Object { $_.Value }) }
        default {
            if ($Item.Count -gt 1) { throw (Get-PSGPOText 'The command gives {0} values: the field has one.' $Item.Count) }
            if ($Item.Count) { $Item[0].Value } else { '' }
        }
    }
    # Nothing, for buttons: the one of the window. A choice and a number take it too (Set-PSGPOFormValue), once their list
    # says which: the command did not give it.
    if ($Field.Kind -eq 'Radio' -and -not $value) { $value = Get-PSGPOFormOwnChoice -Field $Field }
    $Field.Computed = @{ Value = $value; Label = $(if ($Item.Count) { "$($Item[0].Label)" } else { '' }) }
    # What is typed stays, also while nobody knows any more whether the field is shown or read only (the command that says
    # it failed): it is given up once the field really is (Restore-PSGPOFormStart).
    $failed = @('visible', 'readOnly' | Where-Object { $Field.Rules[$_] -and $Field.Rules[$_].Failed })
    $unsure = $failed.Count -and -not ($Field.ReadOnly -and 'readOnly' -notin $failed)
    if ($Field.Typed -and $Field.Visible -and ($unsure -or -not (Test-PSGPOFormLocked -Field $Field))) { return }
    $Field.Typed = $false
    Set-PSGPOFormComputedValue -Field $Field
}

# The field does not have the value its command calculated: an error, said under it; without a value, it has it. An
# error of the command itself stays: what was calculated is the value of before.
function Set-PSGPOFormMissing {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A rule of a window.')]
    param([Parameter(Mandatory)] [hashtable]$Field, [AllowEmptyString()] [string]$Value = '')

    $rule = $Field.Rules['default']
    if (-not $rule -or $rule.Failed) { return }
    if (-not $Value) {
        if ($rule.Missing) { $rule.Missing = $false; $rule.Problem = '' }
        return
    }
    $rule.Missing = $true
    $rule.Problem = Get-PSGPOText '{0} does not have the value {1}.' (Get-PSGPOFormFieldName -Field $Field) $Value
    Write-PSGPOLogEntry -Level Warning -Source 'Forms' -Message "$($Field.Name) of $($Field.Form.Name) does not have the value its command gives: $Value"
}

# The field gets what its command calculated. Its list must have it, and so must the window: an error else, never the
# one calculated before.
function Set-PSGPOFormComputedValue {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A value of a window.')]
    param([Parameter(Mandatory)] [hashtable]$Field)

    $value = $Field.Computed.Value
    Set-PSGPOFormMissing -Field $Field
    if ($Field.List -and $Field.Visible -and $Field.Kind -ne 'Radio' -and "$value") {
        # A list gives the value once it has it.
        $Field.Default = $value
        if ($Field.Loaded) { Set-PSGPOFormItem -Field $Field -Item $Field.Items }
        return
    }
    $Field.Default = $null
    # Buttons: those the list leaves, once they are seen.
    $taken = $Field.Kind -ne 'Radio' -or -not $Field.List -or -not $Field.Visible -or $value -in @($Field.List.Items | ForEach-Object { $_.Value })
    if ($taken -and (Set-PSGPOFormValue -Field $Field -Value $value -Label $Field.Computed.Label)) { return }
    # Not the one calculated before.
    $null = Set-PSGPOFormValue -Field $Field -Value ''
    Set-PSGPOFormMissing -Field $Field -Value "$value"
}
