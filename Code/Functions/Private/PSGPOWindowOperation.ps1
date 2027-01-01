<#
    The long operations of a console in the background: a worker (a runspace of its own, HMAD
    imported in it once) runs them one at a time, while the window stays drawn and answers; the
    window says what runs and can cancel it. What an operation returns comes back to the window on
    its thread (-Done), or its error (-Failed), or its cancellation (-Cancelled).

    The block of an operation runs in the worker, in the scope of the module there: it finds the
    functions of HMAD, not the variables of the window; what it needs is given with -ArgumentList.
    The objects of the module go to the worker and back as they are (the classes of HMAD are the
    same types in both runspaces), and the worker gets the state of the module the window has when
    the operation starts: the language and the configuration of the domain. The ADMX files loaded
    are static members of GPOToolsUtility, shared already.

    A method of a class of HMAD that calls the module runs in the runspace where its object was
    made. The domain of the window, given with -ArgumentList, is an object of the window: its
    methods run there, even when the worker calls them (a GPO copied, a Starter GPO written), with
    the add-ons of the window; the worker waits until that runspace takes the call, which it does
    between two commands of its pipeline, not while it runs the loop of the window. The timer of an
    operation runs Start-Sleep -Milliseconds 0 every 5 ms, which lets it take them. An object made
    in the worker has its methods in the worker, as the functions of the module the block calls:
    they ask the add-ons the worker loaded, which get the values typed in the fields of the window
    (ConsoleField) at the start of each operation. (NoRunspaceAffinity on the classes is not the
    way: their methods would then look for the functions of the module in the session of the
    caller, where a closure or a script of the user does not have them.)

    An operation that keeps a domain controller busy (a DNS zone moved, a replication) is given
    -OwnDirectory: the domain is made again in the worker (Copy-PSGPOWorkerDirectory), so that its
    methods run there and the window answers all along; and what the operation returns is made again
    in the window (Copy-PSGPOWorkerResult), where its methods still answer once the worker is closed.
    What the operation changed is not in the domain the window has: -Done forgets what it had read of
    it. The add-ons asked for its changes are then those the worker loaded.

    Without a worker (-Inline: the GUI tests, whose mocks are in the runspace of the window), the
    block runs on the thread of the window, posted, as before.
#>

# A worker: its runspace opened and HMAD imported in it, started at once (some seconds on Windows,
# where the module is scanned); the first operation waits for the import.
function New-PSGPOWindowWorker {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    $modulePath = $MyInvocation.MyCommand.Module.Path -replace '\.psm1$', '.psd1'
    $runspace = [runspacefactory]::CreateRunspace()
    $runspace.Open()
    $powershell = [powershell]::Create()
    $powershell.Runspace = $runspace
    [void]$powershell.AddScript('param($Path) $global:PSGPOWorker = $true; Import-Module $Path -WarningAction SilentlyContinue -InformationAction SilentlyContinue | Out-Null').AddArgument($modulePath)
    @{ PowerShell = $powershell; Runspace = $runspace; Handle = $powershell.BeginInvoke(); Ready = $false; Operation = $null }
}

# The domain of a window made again in the worker: where it is read and written, with what account;
# what the window has read of it is not taken, it is read again when it is needed.
function Copy-PSGPOWorkerDirectory {
    [CmdletBinding()]
    [OutputType([GPOToolsLdapDirectory])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    $copy = [GPOToolsLdapDirectory]::new($Directory.DomainName, $Directory.Domain.DistinguishedName, $Directory.Server, $Directory.ServerType)
    foreach ($name in 'NetBiosName', 'Source', 'IsReadOnly', 'IsDemonstration', 'Account', 'AccountSid', 'IsDomainAdministrator', 'ManagerSids', 'AuditTier', 'ServerVersion', 'PdcEmulator', 'Credential', 'UseSsl', 'Port') { $copy.$name = $Directory.$name }
    $copy.IsGpoSkipped = $true
    $copy
}

# What an operation returned, made again in the runspace of the window: an object of a class of
# HMAD, or a table of them, with the same values; anything else as it is.
function Copy-PSGPOWorkerResult {
    [CmdletBinding()]
    param([AllowNull()] [object]$Value)

    if ($null -eq $Value) { return }
    $object = $Value.PSObject.BaseObject
    if ($object -is [hashtable]) {
        $copy = @{}
        foreach ($key in $object.Keys) { $copy[$key] = $object[$key]; if ($null -ne $copy[$key] -and $copy[$key].GetType().Name -like 'GPOTools*') { $copy[$key] = Copy-PSGPOWorkerResult -Value $object[$key] } }
        return $copy
    }
    $type = $object.GetType()
    if ($type.Name -notlike 'GPOTools*' -or $type.IsArray -or $type.IsEnum -or -not $type.GetConstructor([type]::EmptyTypes)) { return $Value }
    $copy = $type::new()
    foreach ($property in $type.GetProperties([System.Reflection.BindingFlags]'Public, Instance')) { if ($property.CanWrite) { $property.SetValue($copy, $property.GetValue($object)) } }
    $copy
}

# The values typed in the fields of the add-ons (ConsoleField), for the add-ons of the worker: one
# that asks for a value before a change finds it there too.
function Get-PSGPOWorkerFieldValue {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    foreach ($field in @(Get-PSGPOAddOnConsoleField)) {
        try { @{ Name = $field.Name; Edition = $field.Edition; Value = "$(& $field.Get)" } }
        catch { Write-Verbose "The field $($field.Name) of $($field.Edition) is not read: $($_.Exception.Message)" }
    }
}

# The same values given to the add-ons of this runspace, the worker.
function Set-PSGPOWorkerFieldValue {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the memory of the add-ons of a worker.')]
    param([AllowNull()] [AllowEmptyCollection()] [object[]]$Value)

    if (-not @($Value | Where-Object { $_ }).Count) { return }
    foreach ($field in @(Get-PSGPOAddOnConsoleField)) {
        $given = @($Value | Where-Object { $_.Name -eq $field.Name -and $_.Edition -eq $field.Edition })[0]
        if (-not $given) { continue }
        try { $null = & $field.Set $given.Value } catch { Write-Verbose "The field $($field.Name) of $($field.Edition) is not set: $($_.Exception.Message)" }
    }
}

# Stops what the worker runs and closes its runspace (the window is closed). What it runs ends first
# (a call to a domain controller): it is waited for on another thread, the other windows go on.
function Remove-PSGPOWindowWorker {
    [CmdletBinding()]
    param([AllowNull()] [hashtable]$Worker)

    if (-not $Worker) { return }
    if ($Worker.Operation -and $Worker.Operation.Timer) { $Worker.Operation.Timer.Stop() }
    if ($Worker.PowerShell.InvocationStateInfo.State -in 'Running', 'Stopping') {
        try { [void]$Worker.PowerShell.BeginStop($null, $null) } catch { Write-Verbose "The worker is not stopped: $($_.Exception.Message)" }
        $null = [System.Threading.Tasks.Task]::Run([System.Action][System.Delegate]::CreateDelegate([System.Action], $Worker.Runspace, 'Dispose'))
        return
    }
    $Worker.PowerShell.Dispose()
    $Worker.Runspace.Dispose()
}

# Runs $ScriptBlock in the worker; -Done gets what it returned, -Failed its error (an ErrorRecord),
# -Cancelled is called once Stop-PSGPOWindowOperation stopped it. All three on the thread of the
# window, with -Context last (the state of a window: a handler that is no closure finds it there,
# and still finds the functions of the module). -OwnDirectory: see above. Throws when an operation
# runs already.
function Start-PSGPOWindowOperation {
    [CmdletBinding()]
    param(
        # $null: the block runs on the thread of the window (-Inline).
        [AllowNull()] [hashtable]$Worker,
        [Parameter(Mandatory)] [scriptblock]$ScriptBlock,
        [object[]]$ArgumentList = @(),
        [Parameter(Mandatory)] [scriptblock]$Done,
        [Parameter(Mandatory)] [scriptblock]$Failed,
        [scriptblock]$Cancelled = {},
        [object]$Context,
        # The domain among the arguments is made again in the worker, and what it returns here.
        [switch]$OwnDirectory,
        # The language of the interface, given to the worker.
        [string]$Language
    )

    if (-not $Worker) {
        # Posted: what the window shows first (the banner) is drawn before the block runs.
        $inline = @{ ScriptBlock = $ScriptBlock; ArgumentList = $ArgumentList; Done = $Done; Failed = $Failed; Context = $Context }
        [Avalonia.Threading.Dispatcher]::UIThread.Post([System.Action] {
                $result = $null
                $arguments = @($inline.ArgumentList)
                try { $result = @(& $inline.ScriptBlock @arguments) } catch { & $inline.Failed $_ $inline.Context; return }
                & $inline.Done $result $inline.Context
            }.GetNewClosure(), [Avalonia.Threading.DispatcherPriority]::Background)
        return
    }
    if ($Worker.Operation) { throw 'An operation of the console runs already: wait for it, or cancel it.' }

    $operation = @{ Done = $Done; Failed = $Failed; Cancelled = $Cancelled; Context = $Context; Stopped = $false; Handle = $null; Timer = $null; Started = $false }
    $Worker.Operation = $operation
    $state = @{
        Configuration = (Get-PSGPOConfigurationState).Clone()
        Language      = $(if ($Language) { $Language } else { $script:PSGPOLanguage })
        OwnDirectory  = [bool]$OwnDirectory
        Fields        = @(Get-PSGPOWorkerFieldValue)
    }
    $start = {
        $Worker.PowerShell.Commands.Clear()
        [void]$Worker.PowerShell.AddScript({
                param($Body, $Arguments, $State)
                $module = Get-Module HMAD
                & $module { param($State) Set-PSGPOConfigurationState -State $State.Configuration; $null = Set-PSGPOLanguage -Language $State.Language; Set-PSGPOWorkerFieldValue -Value $State.Fields } $State
                if ($State.OwnDirectory) {
                    for ($i = 0; $i -lt $Arguments.Count; $i++) {
                        if (& $module { param($Value) $Value -is [GPOToolsLdapDirectory] } $Arguments[$i]) { $Arguments[$i] = & $module { param($Value) Copy-PSGPOWorkerDirectory -Directory $Value } $Arguments[$i] }
                    }
                }
                & $module ([scriptblock]::Create($Body)) @Arguments
            }.ToString()).AddArgument($ScriptBlock.ToString()).AddArgument(@($ArgumentList)).AddArgument($state)
        $operation.Handle = $Worker.PowerShell.BeginInvoke()
        $operation.Started = $true
    }.GetNewClosure()

    # The timer of the window: the import first, then the operation, then what it gives. A closure
    # does not find the functions of the module by their names: the one it calls goes with it.
    $copyResult = if ($OwnDirectory) { ${function:Copy-PSGPOWorkerResult} }
    $operation.Timer = [Avalonia.Threading.DispatcherTimer]::new()
    $operation.Timer.Interval = [TimeSpan]::FromMilliseconds(5)
    $operation.Timer.Add_Tick({
            # The calls of the worker to the methods of the classes, taken here (see above).
            Start-Sleep -Milliseconds 0
            if (-not $Worker.Ready) {
                if (-not $Worker.Handle.IsCompleted) { return }
                $Worker.Ready = $true
                try { [void]$Worker.PowerShell.EndInvoke($Worker.Handle) } catch { Write-Verbose "Import of the worker: $($_.Exception.Message)" }
                $Worker.PowerShell.Streams.ClearStreams()
            }
            if ($operation.Stopped -and -not $operation.Started) {
                $operation.Timer.Stop(); $Worker.Operation = $null
                & $operation.Cancelled $operation.Context
                return
            }
            if (-not $operation.Started) { & $start; return }
            if (-not $operation.Handle.IsCompleted) { return }
            $operation.Timer.Stop()
            $Worker.Operation = $null
            $result = $null
            $failure = $null
            try {
                $result = @($Worker.PowerShell.EndInvoke($operation.Handle))
                if ($copyResult) { $result = @(foreach ($each in $result) { & $copyResult -Value $each }) }
                if ($Worker.PowerShell.HadErrors -and $Worker.PowerShell.Streams.Error.Count) { $failure = $Worker.PowerShell.Streams.Error[0] }
            } catch {
                $failure = $_
            }
            $Worker.PowerShell.Streams.ClearStreams()
            if ($operation.Stopped) { & $operation.Cancelled $operation.Context; return }
            if ($failure) {
                # The error of the block, not the one of EndInvoke that carries it.
                $record = $failure
                $inner = $failure.Exception
                while ($inner) {
                    if ($inner -is [System.Management.Automation.IContainsErrorRecord] -and $inner.ErrorRecord -and $inner -isnot [System.Management.Automation.MethodInvocationException]) { $record = $inner.ErrorRecord; break }
                    $inner = $inner.InnerException
                }
                & $operation.Failed $record $operation.Context
                return
            }
            & $operation.Done $result $operation.Context
        }.GetNewClosure())
    $operation.Timer.Start()
}

# Cancels the operation the worker runs: the pipeline is stopped (between two commands: a call to
# a domain controller ends first), then -Cancelled is called.
function Stop-PSGPOWindowOperation {
    [CmdletBinding()]
    param([AllowNull()] [hashtable]$Worker)

    if (-not $Worker -or -not $Worker.Operation -or $Worker.Operation.Stopped) { return }
    $Worker.Operation.Stopped = $true
    if ($Worker.Operation.Started) { [void]$Worker.PowerShell.BeginStop($null, $null) }
}
