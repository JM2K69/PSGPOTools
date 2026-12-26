function Invoke-PSGPOAuditRetention {
    <#
    .SYNOPSIS
        Archives the months of the audit log older than its retention, then deletes their files.
    .DESCRIPTION
        The audit log keeps Audit.RetentionMonths months (13 by default; 0 keeps everything): this
        month and the ones before it. The files of an older month, in every folder of the log (the
        tiers of the central log), go to a .zip of the folder Archive of the log,
        Archive\audit-<yyyy-MM>.zip, with their folder in it; once the archive holds them, they are
        deleted. A month already archived gets the files written since added to its archive. The
        archives are kept: delete them, or copy them away, as the policy of the company says.

        The files OADUC, now part of HGPM, wrote are kept as many months and archived apart, as it
        did: Archive\audit-oaduc-<yyyy-MM>.zip. When its log is in another folder (Oaduc.AuditPath,
        else Audit.Path of the configuration OADUC left in the domain, else the folder of its data on
        this computer), its files are archived there.

        Run it as an account that deletes files of the log: a member of Audit.Purgers (the group
        of a gMSA, which Initialize-PSGPOAuditShare gives the deletion of the files and the
        archives), or an administrator of the domain; the accounts of the tiers do not delete. By
        hand or planned: a scheduled task of the gMSA on Windows (no password stored), a systemd
        timer or cron with the keytab of a dedicated account on Linux. The folder Archive is read
        by Tier 0 and the readers. On Linux a share is reached with smbclient (Kerberos). The
        retention is written to the audit log itself (PurgeAuditLog).
    .PARAMETER Path
        The folder of the log, archived alone. By default Audit.Path of the configuration of the
        domain, else the folder Audit of the backups of the account, then the folder of the log of
        OADUC when it is another one.
    .PARAMETER RetentionMonths
        Months kept; Audit.RetentionMonths of the configuration by default.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory), already read: its configuration gives the log and its
        retention.
    .PARAMETER Server
        Domain controller to read the domain from. Without -Directory nor -Server, the domain of the
        computer when there is one.
    .EXAMPLE
        Invoke-PSGPOAuditRetention -WhatIf
    .EXAMPLE
        Invoke-PSGPOAuditRetention -Path \\files\gpo-audit -RetentionMonths 24
    .OUTPUTS
        PSGPOTools.AuditRetention
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/invoke-psgpoauditretention/
    .LINK
        Get-PSGPOAuditLog
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType('PSGPOTools.AuditRetention')]
    param(
        [string]$Path,

        [ValidateRange(0, 1200)]
        [int]$RetentionMonths = -1,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server
    )

    if (-not $Directory -and ($Server -or (Get-PSGPOPlatform).DomainName)) {
        $read = @{}
        if ($Server) { $read.Server = $Server }
        $Directory = Get-PSGPODirectory @read -ErrorAction Stop -WarningAction SilentlyContinue
    }
    if ($Directory) { Use-PSGPODomainConfiguration -Directory $Directory }
    # The folders of the log: that of HGPM, where OADUC wrote too most often, then that of OADUC when
    # it had its own (its files only).
    $folders = @(
        if ($Path) { @{ Path = $Path; Module = 'HGPM', 'OADUC' } }
        else {
            $Path = Get-PSGPOAuditPath
            @{ Path = $Path; Module = 'HGPM', 'OADUC' }
            $oaduc = Get-PSGPOOaducAuditPath -Path $Path
            if ($oaduc) { @{ Path = $oaduc; Module = @('OADUC') } }
        }
    )
    if (-not $PSBoundParameters.ContainsKey('RetentionMonths')) { $RetentionMonths = [int]"$((Get-PSGPOConfigurationData).Audit.RetentionMonths)" }
    if ($RetentionMonths -le 0) { Write-Verbose 'Audit.RetentionMonths is 0: everything is kept.'; return }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.ZipFile

    # The first month kept: this one and the ones before it, $RetentionMonths in all.
    $now = [datetime]::UtcNow
    $first = [datetime]::new($now.Year, $now.Month, 1, 0, 0, 0, [System.DateTimeKind]::Utc).AddMonths( - ($RetentionMonths - 1))
    $kept = $first.ToString('yyyy-MM', [cultureinfo]::InvariantCulture)

    foreach ($folder in $folders) {
        $share = if (-not $IsWindows) { Get-PSGPOAuditShare -Path $folder.Path }
        $local = $folder.Path
        if ($share) {
            # Linux: the files of the share copied first, the old ones deleted on the share.
            $local = Join-Path ([System.IO.Path]::GetTempPath()) "PSGPOTools-retention-$([guid]::NewGuid())"
            # Even under -WhatIf (it says what it would archive and delete): a copy to read.
            $null = New-Item -ItemType Directory -Path $local -WhatIf:$false
            $command = 'prompt OFF; recurse ON; lcd "{0}"; {1}mget *' -f $local, $(if ($share.Folder) { 'cd "{0}"; ' -f $share.Folder })
            $null = Invoke-PSGPOSmbClient -Server $share.Server -Share $share.Share -TimeoutSeconds 600 -AllowMissing -IgnoreExitCode -IgnoreStatus 'NT_STATUS_ACCESS_DENIED', 'NT_STATUS_NO_SUCH_FILE' -Command $command
        }
        try {
            if (-not (Test-Path -LiteralPath $local -PathType Container)) { continue }
            $archiveFolder = Join-Path $local 'Archive'
            $files = @(Get-ChildItem -LiteralPath $local -File -Recurse -Filter '*.jsonl' -ErrorAction SilentlyContinue | Where-Object { -not $_.FullName.StartsWith($archiveFolder, [System.StringComparison]::OrdinalIgnoreCase) })
            # The old files by module and month: those of OADUC have archives of their own; a file of
            # neither is left.
            $old = @{}
            foreach ($file in $files) {
                $match = [regex]::Match($file.Name, '-(\d{4}-\d{2})(?:-[^\\/]*)?\.jsonl$')
                if (-not $match.Success -or [string]::CompareOrdinal($match.Groups[1].Value, $kept) -ge 0) { continue }
                $module = Get-PSGPOAuditFileModule -File $file
                if ($module -notin $folder.Module) { continue }
                $key = "$module $($match.Groups[1].Value)"
                if (-not $old.ContainsKey($key)) { $old[$key] = [System.Collections.Generic.List[System.IO.FileInfo]]::new() }
                $old[$key].Add($file)
            }
            $done = [System.Collections.Generic.List[object]]::new()
            foreach ($key in @($old.Keys | Sort-Object)) {
                $module, $month = $key -split ' '
                $monthFiles = $old[$key]
                $zipName = if ($module -eq 'OADUC') { "audit-oaduc-$month.zip" } else { "audit-$month.zip" }
                # Not Join-Path: it refuses the path of a share on Linux.
                $target = "$($folder.Path.TrimEnd('\', '/'))$(if ($share) { '\' } else { [System.IO.Path]::DirectorySeparatorChar })$($monthFiles[0].Name)"
                if (-not $PSCmdlet.ShouldProcess($target, "Archive $($monthFiles.Count) file(s) of $month in Archive\$zipName, then delete them")) { continue }
                $null = New-Item -ItemType Directory -Path $archiveFolder -Force
                $zip = Join-Path $archiveFolder $zipName
                # The archive of the month as it is on the share, to add to it.
                if ($share) {
                    $remoteZip = (@($share.Folder, 'Archive', $zipName) | Where-Object { $_ }) -join '\'
                    $null = Invoke-PSGPOSmbClient -Server $share.Server -Share $share.Share -AllowMissing -Command ('get "{0}" "{1}"' -f $remoteZip, $zip)
                }
                $archive = [System.IO.Compression.ZipFile]::Open($zip, [System.IO.Compression.ZipArchiveMode]::Update)
                try {
                    foreach ($file in $monthFiles) {
                        $entryName = $file.FullName.Substring($local.TrimEnd('\', '/').Length + 1) -replace '\\', '/'
                        $existing = $archive.GetEntry($entryName)
                        if ($existing) { $existing.Delete() }
                        $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entryName, [System.IO.Compression.CompressionLevel]::Optimal)
                    }
                } finally {
                    $archive.Dispose()
                }
                # Checked before anything is deleted: every file in the archive.
                $check = [System.IO.Compression.ZipFile]::OpenRead($zip)
                try { $names = @($check.Entries.FullName) } finally { $check.Dispose() }
                $relative = @($monthFiles | ForEach-Object { $_.FullName.Substring($local.TrimEnd('\', '/').Length + 1) -replace '\\', '/' })
                if (@($relative | Where-Object { $_ -notin $names }).Count) { throw "The archive $zip does not hold every file of ${month}: nothing deleted." }
                if ($share) {
                    $null = Invoke-PSGPOSmbClient -Server $share.Server -Share $share.Share -IgnoreStatus 'NT_STATUS_OBJECT_NAME_COLLISION' -Command ('mkdir "{0}"' -f ((@($share.Folder, 'Archive') | Where-Object { $_ }) -join '\'))
                    $null = Invoke-PSGPOSmbClient -Server $share.Server -Share $share.Share -Command ('put "{0}" "{1}"' -f $zip, $remoteZip)
                    foreach ($name in $relative) {
                        $null = Invoke-PSGPOSmbClient -Server $share.Server -Share $share.Share -Command ('del "{0}"' -f ((@($share.Folder, ($name -replace '/', '\')) | Where-Object { $_ }) -join '\'))
                    }
                } else {
                    foreach ($file in $monthFiles) { Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop }
                }
                $done.Add([pscustomobject]@{
                        PSTypeName = 'PSGPOTools.AuditRetention'
                        Module = $module
                        Month = $month
                        Files = $monthFiles.Count
                        Archive = if ($share) { "$($folder.Path.TrimEnd('\', '/'))\Archive\$zipName" } else { $zip }
                    })
            }
            $done
            if ($done.Count -and $Directory) {
                Write-PSGPOAuditEntry -Directory $Directory -Action 'PurgeAuditLog' -Target $folder.Path -Details ([ordered]@{ RetentionMonths = $RetentionMonths; Months = @($done.Month | Select-Object -Unique); Files = ($done | Measure-Object Files -Sum).Sum })
            }
        } catch {
            # The log of HGPM is archived already: what OADUC left cannot be, said apart.
            if ($folder -eq $folders[0]) { throw }
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("The audit log of OADUC in $($folder.Path) is not archived: $($_.Exception.GetBaseException().Message)", $_.Exception), 'PSGPOAuditRetentionOaduc', 'WriteError', $folder.Path))
        } finally {
            if ($share) { Remove-Item -LiteralPath $local -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false }
        }
    }
}
