Function Invoke-GPUpdate {
    <#
    .SYNOPSIS
        Makes a computer apply its GPOs now.
    .DESCRIPTION
        Same name and parameters as Invoke-GPUpdate of the GroupPolicy module of Microsoft.

        What differs: the GPOs are applied at once, the command waits for the end, and says so when it
        failed; nothing is scheduled. On Windows, gpupdate on this computer; on another one, the command
        of Microsoft when RSAT is there, which schedules it with no delay, else gpupdate through
        PowerShell remoting. On Linux, samba-gpupdate as root, on this computer only, for the computer
        part: Invoke-PSGPOUpdate -User applies the one of a user.

        -RandomDelayInMinutes, -Boot, -LogOff and -Sync are accepted and do nothing, with a warning.
    .PARAMETER Computer
        The computer: name, DNS name, DOMAIN\name or contoso.com\name; this one by default.
    .PARAMETER RandomDelayInMinutes
        Not honoured: the GPOs are applied at once, as with 0.
    .PARAMETER Force
        Applies all the settings again, not only those that changed.
    .PARAMETER Target
        User or Computer: this part only; the two of them by default.
    .PARAMETER AsJob
        Gives a job for each computer, and does not wait: Receive-Job says what failed.
    .PARAMETER Boot
        Not honoured: the computer is not restarted.
    .PARAMETER LogOff
        Not honoured: the user is not logged off.
    .PARAMETER Sync
        Not honoured: the next startup and logon apply the GPOs as they do.
    .EXAMPLE
        Invoke-GPUpdate -Force
    .EXAMPLE
        'srv1.contoso.com', 'srv2.contoso.com' | Invoke-GPUpdate -Target Computer -RandomDelayInMinutes 0
    .EXAMPLE
        Get-ADComputer -Filter "Name -like 'SRV*'" | Invoke-GPUpdate -AsJob | Wait-Job | Receive-Job
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/invoke-gpupdate/
    .LINK
        Invoke-PSGPOUpdate
    #>
    [CmdletBinding(DefaultParameterSetName = 'NonSyncSet', SupportsShouldProcess)]
    [OutputType([void], [System.Management.Automation.Job])]
    param(
        # DNSHostName: the computers of Get-ADComputer, through the pipeline.
        [Parameter(Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DNSHostName')]
        [string]$Computer,

        [Parameter(Position = 1)]
        [Alias('RandomnessInMinutes')]
        [ValidateRange(0, 44640)]
        [int]$RandomDelayInMinutes,

        [Parameter(ParameterSetName = 'NonSyncSet')]
        [switch]$Force,

        [ValidateSet('User', 'Computer')]
        [string]$Target,

        [switch]$AsJob,

        [switch]$Boot,

        [switch]$LogOff,

        [Parameter(ParameterSetName = 'SyncSet')]
        [switch]$Sync
    )

    begin {
        Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet
        $ignored = @(
            if ($RandomDelayInMinutes) { '-RandomDelayInMinutes' }
            if ($Boot) { '-Boot' }
            if ($LogOff) { '-LogOff' }
            if ($Sync) { '-Sync' }
        )
        if ($ignored.Count) { Write-Warning "$($ignored -join ', ') $(if ($ignored.Count -gt 1) { 'are' } else { 'is' }) not honoured: the GPOs are applied at once, and nothing is restarted." }
    }
    process {
        $name = if ($Computer) { $Computer } else { [Environment]::MachineName }
        $reached = Resolve-PSGPOGpoComputer -Name $Computer
        if (-not $PSCmdlet.ShouldProcess($name, "Apply its $(if ($Target) { "$($Target.ToLowerInvariant()) " })GPOs$(if ($Force) { ', all the settings again' })")) { return }
        if ($AsJob) {
            $again = @{ Force = [bool]$Force }
            if ($Computer) { $again.Computer = $Computer }
            if ($Target) { $again.Target = $Target }
            $module = Join-Path $PSCmdlet.MyInvocation.MyCommand.Module.ModuleBase 'HGPM.psd1'
            Start-ThreadJob -Name "Invoke-GPUpdate $name" -ScriptBlock {
                Import-Module -Name $using:module -WarningAction SilentlyContinue 6>$null
                $update = $using:again
                HGPM\Invoke-GPUpdate @update
            }
            return
        }
        $update = @{ Target = $(if ($Target) { $Target } else { 'All' }); Force = [bool]$Force; Confirm = $false }
        if ($reached) { $update.ComputerName = $reached }
        try {
            if (-not $IsWindows) {
                if ($reached) { throw "On Linux the GPOs of this computer only are applied, not those of $reached`: run the command there." }
                if ($Target -eq 'User') { throw 'samba-gpupdate applies the user part for a user it is told: Invoke-PSGPOUpdate -Target User -User <name>.' }
            }
            $rows = @(Invoke-PSGPOUpdate @update)
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'InvokeGpoUpdateFailed' -Target $name))
            return
        }
        foreach ($row in $rows) {
            if ($row.Succeeded) { Write-Verbose "$($row.Computer): $($row.Output)"; continue }
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPOs are not applied on $($row.Computer): $($row.Output)" -Id 'InvokeGpoUpdateFailed' -Category OperationStopped -Target $name))
        }
    }
}
