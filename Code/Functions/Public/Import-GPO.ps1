Function Import-GPO {
    <#
    .SYNOPSIS
        Replaces the settings of a GPO with those of a backup, of this domain or of another one.
    .DESCRIPTION
        Same name, parameters and output as Import-GPO of the GroupPolicy module of Microsoft. It reads
        the backups of GPMC (Backup-GPO, of Microsoft or of HGPM) and those of HGPM (Backup-PSGPO).

        The settings of the target are replaced, all of them. Its name, its links, its permissions, its
        status and its WMI filter do not change. A migration table names the accounts and the UNC paths
        of this domain; it is read by its byte order mark, so a table rewritten in UTF-8 that still
        declares utf-16 is read. As with Microsoft's command, the target is not backed up first:
        Import-PSGPO does it.

        What differs: -BackupId also takes the name of the folder of a backup of HGPM.
    .PARAMETER BackupId
        ID of the backup, the name of its folder, with or without braces.
    .PARAMETER BackupGpoName
        Exact name of the GPO when it was backed up; its newest backup is read.
    .PARAMETER Path
        Folder of the backups.
    .PARAMETER TargetGuid
        GUID of the GPO that receives the settings.
    .PARAMETER TargetName
        Exact name of the GPO that receives the settings. One of -TargetName and -TargetGuid is needed.
    .PARAMETER MigrationTable
        Migration table (.migtable) for the accounts and the UNC paths the settings name.
    .PARAMETER CreateIfNeeded
        Creates the target when it does not exist: with the name of -TargetName, else with the one of the
        backup (it gets a GUID of its own, never the one of -TargetGuid).
    .PARAMETER Domain
        DNS name of the domain of the target; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Import-GPO -BackupGpoName 'Workstations' -Path C:\Backups -TargetName 'Workstations' -CreateIfNeeded
    .EXAMPLE
        Import-GPO -BackupId '{74781AA6-E994-4EF7-A5AC-EFB8AB9373CF}' -Path ./backups -TargetName 'Servers' -MigrationTable ./contoso.migtable
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/import-gpo/
    .LINK
        Import-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'ImportGUID', SupportsShouldProcess)]
    [OutputType('PSGPOGpo')]
    param(
        [Parameter(ParameterSetName = 'ImportGUID', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$BackupId,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'ImportName', ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$BackupGpoName,

        [Parameter(Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('BackupLocation', 'BackupDirectory')]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [guid]$TargetGuid,

        [string]$TargetName,

        [string]$MigrationTable,

        [switch]$CreateIfNeeded,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin { Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet }
    process {
        $title = "$TargetName".Trim()
        $byGuid = $PSBoundParameters.ContainsKey('TargetGuid')
        if (-not $title -and -not $byGuid) {
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message 'The GPO that receives the settings is missing: give -TargetName or -TargetGuid.' -Id 'TargetGpoRequired' -Category InvalidArgument))
            return
        }
        try {
            $folder = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
            $table = if ($MigrationTable) { $PSCmdlet.GetUnresolvedProviderPathFromPSPath($MigrationTable) }
            $source = @(Get-PSGPOGpoBackupSource -Path $folder -BackupId $BackupId -Name $BackupGpoName)[0]
            # A wrong table stops the import before anything changes.
            if ($table) { $entries = @(Read-PSGPOMigrationTable -Path $table) }
        } catch {
            $PSCmdlet.WriteError((ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'BackupNotRead' -Target $Path))
            return
        }
        if (-not $source) {
            $what = if ($BackupId) { "with the ID $BackupId" } else { "of a GPO named '$BackupGpoName'" }
            $PSCmdlet.WriteError((New-PSGPOGpoError -Message "No backup $what was found in '$folder'." -Id 'BackupNotFound' -Category ObjectNotFound -Target $(if ($BackupId) { $BackupId } else { $BackupGpoName })))
            return
        }

        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $found = Find-PSGPOGpo -Directory $directory -Guid $PSBoundParameters['TargetGuid'] -Name $title
        $gpo = $found.Gpo
        if (-not $gpo) {
            if (-not $CreateIfNeeded -or $found.Error.CategoryInfo.Category -ne 'ObjectNotFound') { $PSCmdlet.WriteError($found.Error); return }
            if (-not $title) { $title = $source.DisplayName }
            if ($byGuid -and $directory.FindGpo($title)) {
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "A GPO named '$title' already exists in the domain $($directory.DomainName)." -Id 'GpoAlreadyExists' -Category ResourceExists -Target $title))
                return
            }
        }
        $name = if ($gpo) { $gpo.DisplayName } else { $title }
        $date = if ($source.BackedUp) { " of $((([datetime]$source.BackedUp).ToLocalTime()).ToString('g'))" }
        $what = "$(if (-not $gpo) { 'Create it, then import' } else { 'Import' }) the settings of '$($source.DisplayName)' (backup$date)"
        if (-not $PSCmdlet.ShouldProcess("GPO '$name' of $($directory.DomainName)", $what)) { return }
        $created = $false
        try {
            if (-not $gpo) {
                # What the table names is looked for before the GPO is created: no empty GPO left.
                if ($table) {
                    $references = @(Get-PSGPOMigrationReference -Files (Read-PSGPOImportFile -Source $source) -SecurityGroups $source.SecurityGroups)
                    $null = Resolve-PSGPOMigrationPlan -Reference $references -Table $entries -Directory $directory
                }
                $gpo = $directory.NewGpo($title)
                $created = $true
            }
            $import = @{ Directory = $directory; Source = $source; Gpo = $gpo; NoBackup = $true }
            if ($table) { $import.MigrationTable = $table }
            $result = Invoke-PSGPOImport @import
            Write-PSGPOForeignAccountWarning -Result $result -Directory $directory -MigrationTable $table
            foreach ($item in @($result.Migration | Where-Object Mode -EQ 'None')) {
                if (@($item.Files | Where-Object { $_ -notmatch '\.inf$|\\Preferences\\' }).Count) { Write-Warning "'$($item.Source)' is kept where only a list or a member can lose it: $(@($item.Files) -join ', ')." }
            }
        } catch {
            $record = if ($created) { New-PSGPOGpoError -Message "The GPO '$name' is created, but the import failed: $($_.Exception.GetBaseException().Message)" -Id 'ImportGpoNotCompleted' -Category OperationStopped -Target $name -InnerException $_.Exception }
                else { ConvertTo-PSGPOGpoError -ErrorRecord $_ -Id 'ImportGpoFailed' -Target $name }
            $PSCmdlet.WriteError($record)
            return
        }
        ConvertTo-PSGPOGpo -Directory $directory -Gpo $gpo
    }
}
