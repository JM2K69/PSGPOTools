function Register-PSGPOEventSource {
    <#
    .SYNOPSIS
        Registers the event source HMAD in the Windows event log of this computer, once.
    .DESCRIPTION
        The consoles send each change of the audit log and each error of their technical log to the
        log of the system (Log.SystemLog of the configuration), for a SIEM: on Windows, the
        Application event log, source HMAD, an event ID per action. Only an administrator creates an
        event source: run Register-PSGPOEventSource once per computer, in PowerShell run as an
        administrator (a deployment script, a GPO startup script). Until then, the consoles of the
        computer write nothing to the event log, and say so in their technical log.

        A computer where only the source of the module up to 0.5.2 is registered (HGPM, the name of
        HMAD then) goes on writing with it, so that nothing is lost: its events go to the source HMAD
        once this command has registered it. The source HGPM can then be removed, as an
        administrator: [System.Diagnostics.EventLog]::DeleteEventSource('HGPM').

        On Linux there is nothing to register: the consoles send their events to syslog/journald
        with logger (tag hmad), as any account may.
    .EXAMPLE
        Register-PSGPOEventSource
    .EXAMPLE
        # The events of HMAD, newest first
        Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'HMAD' } -MaxEvents 20
    .OUTPUTS
        PSGPOTools.EventSource
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/register-psgpoeventsource/
    .LINK
        Invoke-PSGPOAuditRetention
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('PSGPOTools.EventSource')]
    param()

    if (-not $IsWindows) { throw 'The event log is the one of Windows: on Linux the consoles send their events to syslog/journald (logger -t hmad), nothing to register.' }
    $exists = $false
    try { $exists = [System.Diagnostics.EventLog]::SourceExists('HMAD') } catch { Write-Verbose "The event sources cannot be read: $($_.Exception.Message)" }
    if (-not $exists) {
        if (-not $PSCmdlet.ShouldProcess('Application', 'Register the event source HMAD')) { return }
        try {
            [System.Diagnostics.EventLog]::CreateEventSource('HMAD', 'Application')
        } catch {
            throw "The event source HMAD is not registered: $($_.Exception.GetBaseException().Message) Run PowerShell as an administrator."
        }
    }
    # The consoles of this session write with it from now on.
    $script:PSGPOLogState.EventSource = $null
    $script:PSGPOLogState.EventSourceMissing = $false
    [pscustomobject]@{ PSTypeName = 'PSGPOTools.EventSource'; Source = 'HMAD'; Log = 'Application'; Created = -not $exists }
}
