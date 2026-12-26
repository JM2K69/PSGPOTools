Function Backup-GPO {
    <#
    .SYNOPSIS
        Backs up a GPO, or every GPO of the domain, in the format of GPMC.
    .DESCRIPTION
        Same name, parameters and output as Backup-GPO of the GroupPolicy module of Microsoft. The
        backup is a folder {ID} of -Path, listed in its manifest.xml, with the files, the permissions,
        the status, the WMI filter link and the XML report of the GPO: GPMC, Import-GPO and Restore-GPO
        of Microsoft read it, as do those of HGPM. The links of the GPO are in its report only, as in
        the backups of GPMC.

        Backup-PSGPO writes the backups of HGPM instead, which keep the history of each GPO.

        What differs: the packages of the software installation are in the directory for a part, which is
        not backed up (a warning says so).
    .PARAMETER Guid
        GUID of the GPO, with or without braces.
    .PARAMETER Name
        Exact display name of the GPO, whatever its case.
    .PARAMETER All
        Backs up every GPO of the domain. One that fails is an error, and the others are backed up.
    .PARAMETER Path
        Folder of the backups, which exists.
    .PARAMETER Comment
        Comment of the backup, 2047 characters at most.
    .PARAMETER Domain
        DNS name of the domain; the one of the computer by default.
    .PARAMETER Server
        Domain controller to work on; the PDC emulator of the domain by default.
    .EXAMPLE
        Backup-GPO -Name 'Workstations' -Path C:\Backups -Comment 'Before the change of March'
    .EXAMPLE
        Backup-GPO -All -Path /srv/gpo-backups
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/backup-gpo/
    .LINK
        Backup-PSGPO
    #>
    [CmdletBinding(DefaultParameterSetName = 'BackupOne(GUID)', SupportsShouldProcess)]
    [OutputType('PSGPOGpoBackup')]
    param(
        [Parameter(ParameterSetName = 'BackupOne(GUID)', Mandatory, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [guid]$Guid,

        # Not Mandatory: with two mandatory sets, PowerShell refuses a name given by the pipeline.
        [Parameter(ParameterSetName = 'BackupOne(Name)', Position = 0, ValueFromPipeline)]
        [Alias('DisplayName')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ParameterSetName = 'BackupAll')]
        [switch]$All,

        [Parameter(Mandatory)]
        [Alias('BackupLocation', 'BackupDirectory')]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [ValidateLength(0, 2047)]
        [string]$Comment,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('DomainName')]
        [string]$Domain,

        [Alias('DC')]
        [string]$Server
    )

    begin {
        Use-PSGPOGpoCallerPreference -Cmdlet $PSCmdlet
        $folder = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.IO.DirectoryNotFoundException]::new("The folder '$folder' does not exist."), 'BackupDirectoryNotFound', 'ObjectNotFound', $Path))
        }
    }
    process {
        $directory = Resolve-PSGPOGpoDirectory -Cmdlet $PSCmdlet -Domain $Domain -Server $Server
        $gpos = @(if ($All) { $directory.Gpos } else { Resolve-PSGPOGpo -Cmdlet $PSCmdlet -Directory $directory -Guid $PSBoundParameters['Guid'] -Name $Name })
        foreach ($gpo in $gpos) {
            if (-not $PSCmdlet.ShouldProcess("GPO '$($gpo.DisplayName)' of $($directory.DomainName)", "Back it up in $folder")) { continue }
            try {
                Save-PSGPOGpmcBackup -Directory $directory -Gpo $gpo -Path $folder -Comment $Comment
            } catch {
                $PSCmdlet.WriteError((New-PSGPOGpoError -Message "The GPO '$($gpo.DisplayName)' is not backed up: $($_.Exception.GetBaseException().Message)" -Id 'BackupGpoFailed' -Category OperationStopped -Target $gpo.DisplayName -InnerException $_.Exception))
            }
        }
    }
}
