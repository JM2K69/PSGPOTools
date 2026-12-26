Function Restore-GPO {
    <#
    .SYNOPSIS
        Puts a GPO of the domain back as it was in a backup.
    .DESCRIPTION
        Same name, parameters and output as Restore-GPO of the GroupPolicy module of Microsoft. It
        restores the settings, the name, the status, the WMI filter link and the permissions of the GPO,
        from a backup of GPMC (Backup-GPO, of Microsoft or of HGPM) or of HGPM (Backup-PSGPO). The links
        of the GPO are not in a backup: they stay as they are.

        A backup is restored in its own domain only, on the GPO it was made from, found by its GUID. A
        GPO deleted since is an error, as Microsoft documents it: Import-GPO -CreateIfNeeded makes a new
        one of its settings, and Restore-PSGPO creates it again from a backup of HGPM.

        What differs: -BackupId also takes the name of the folder of a backup of HGPM; the owner is not
        restored; with the approval workflow of HGPM, which gives the permissions, they are not restored
        either. A warning says what is not restored.
    .PARAMETER BackupId
        ID of the backup, the name of its folder, with or without braces.
    .PARAMETER Guid
        GUID of the GPO: its newest backup is restored.
    .PARAMETER Name
        Exact name of the GPO when it was backed up: its newest backup is restored.
    .PARAMETER All
        Restores the newest backup of every GPO of the domain.
    .PARAMETER Path
        Folder of the backups.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Restore-GPO -Name 'Workstations' -Path C:\Backups
    .EXAMPLE
        Restore-GPO -BackupId '{74781AA6-E994-4EF7-A5AC-EFB8AB9373CF}' -Path /srv/gpo-backups
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/restore-gpo/
    .LINK
        Restore-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'RestoreFromBackupId', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'RestoreFromBackupId', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$BackupId,

        [Parameter(ParameterSetName = 'RestoreFromGpo(GUID)', Mandatory)]
        [guid]$Guid,

        [Parameter(ParameterSetName = 'RestoreFromGpo(Name)', Mandatory, Position = 0)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ParameterSetName = 'RestoreAll', Mandatory)]
        [switch]$All,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('BackupLocation', 'BackupDirectory')]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        try {
            $folder = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
            $sources = @(Get-PSGPOGpoBackupSource -Path $folder -BackupId $BackupId -GpoId $PSBoundParameters['Guid'] -Name $Name)
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'BackupNotRead' -Target $Path))
            return
        }
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $ofDomain = @($sources | Where-Object { $_.Domain -eq $directory.DomainName })
        if (-not $ofDomain.Count) {
            $target = if ($BackupId) { $BackupId } elseif ($Name) { $Name } elseif ($All) { $Path } else { $Guid }
            if ($sources.Count) {
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The backup of '$($sources[0].DisplayName)' is of a GPO of $($sources[0].Domain), not of $($directory.DomainName): it is not restored here. Import-GPO takes its settings." -Id 'BackupOfAnotherDomain' -Category InvalidArgument -Target $target))
            } else {
                $what = if ($BackupId) { "with the ID $BackupId" } elseif ($Name) { "of a GPO named '$Name'" } elseif ($All) { 'of a GPO' } else { "of the GPO {$Guid}" }
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "No backup $what was found in '$folder'." -Id 'BackupNotFound' -Category ObjectNotFound -Target $target))
            }
            return
        }
        # The newest first: one backup for each GPO with -All, the first one else.
        $chosen = if ($All) { @($ofDomain | Group-Object { "$($_.Id)" } | ForEach-Object { $_.Group[0] }) } else { @($ofDomain[0]) }
        foreach ($source in $chosen) {
            $found = Find-PSGPOGpo -Directory $directory -Guid $source.Id
            if (-not $found.Gpo) {
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$($source.DisplayName)', {$($source.Id)}, does not exist anymore in the domain $($directory.DomainName): it cannot be restored. Import-GPO -CreateIfNeeded creates a GPO with its settings." -Id 'GpoWithIdNotFound' -Category ObjectNotFound -Target $source.Id))
                continue
            }
            $gpo = $found.Gpo
            $date = if ($source.BackedUp) { " of $((([datetime]$source.BackedUp).ToLocalTime()).ToString('g'))" }
            if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", "Restore its backup$date")) { continue }
            try {
                $left = @(Restore-PSGPOGpoBackup -Directory $directory -Gpo $gpo -Source $source)
                foreach ($item in $left) { Write-Warning "Not restored on the GPO '$($gpo.DisplayName)': $item." }
            } catch {
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$($gpo.DisplayName)' is not restored: $($_.Exception.GetBaseException().Message)" -Id 'RestoreGpoFailed' -Category OperationStopped -Target $gpo.DisplayName -InnerException $_.Exception))
                continue
            }
            ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
        }
    }
}
