<#
    The technical log of the console and the log of the system.

    - The technical log: what goes wrong where the console runs (LDAP, SYSVOL, samba-tool,
      smbclient, the commands with their output), to find the cause afterwards. One file per day in
      the data of the user (%LOCALAPPDATA%\PSGPOTools\Logs, ~/.local/share/PSGPOTools/Logs):
      hmad-<yyyy-MM-dd>.log, an entry per line, its details indented below it. Log.Level of the
      configuration says what it keeps; the files older than Log.RetentionDays are deleted the first
      time the console writes there.
    - The log of the system (Log.SystemLog), for a SIEM: each change of the audit log and each error
      of the technical log, in the Windows event log (Application, source HMAD: an event ID per
      action, Register-PSGPOEventSource once per computer) or in syslog/journald (logger, tag hmad).

    Writing a log never stops the console: a log that cannot be written is left aside.
#>

$script:PSGPOLogLevels = @{ Error = 1; Warning = 2; Information = 3; Verbose = 4 }
$script:PSGPOLogState = @{ Purged = $false; EventSourceMissing = $false; EventSource = $null; InSystemLog = $false }

# The event IDs of the system log: one per action of the audit log, 2000 the warnings, 3000 the
# errors of the technical log. Never changed once given: a SIEM filters on them.
$script:PSGPOAuditEventId = @{
    NewGpo = 1001; RenameGpo = 1002; SetGpoStatus = 1003; RemoveGpo = 1004; RemoveDeletedGpoBackup = 1005
    RestoreGpo = 1006; ImportGpo = 1007; SaveGpoFile = 1008; ImportPolicyRuleSet = 1009; PendingGpo = 1010; ApproveGpo = 1011; SetGpoComment = 1012; SaveStarterGpo = 1013; RemoveStarterGpo = 1014
    NewLink = 1020; SetLink = 1021; RemoveLink = 1022; SetBlockInheritance = 1023
    SetGpoPermission = 1030; SetGpoSecurityFiltering = 1031; NewFilteringGroups = 1032
    SetWmiFilter = 1040; NewWmiFilter = 1041; EditWmiFilter = 1042; RemoveWmiFilter = 1043; SetWmiFilterPermission = 1044
    NewPasswordPolicy = 1050; SetPasswordPolicy = 1051; RemovePasswordPolicy = 1052
    SaveConfiguration = 1060; InstallAdmx = 1061; InitializeAuditShare = 1062; InitializeBackupShare = 1063; PurgeAuditLog = 1064; SaveForms = 1065
    # The users and computers, from 1100.
    EnableAccount = 1101; DisableAccount = 1102; UnlockAccount = 1103; ResetPassword = 1104; ChangePassword = 1105
    NewUser = 1111; NewGroup = 1112; NewComputer = 1113; NewContact = 1114; NewOrganizationalUnit = 1115
    RenameObject = 1121; MoveObject = 1122; RemoveObject = 1123; SetDeletionProtection = 1124; SetAttributes = 1125
    AddGroupMember = 1131; RemoveGroupMember = 1132
    # LAPS: a password read, its expiration changed.
    ReadLapsPassword = 1141; SetLapsPasswordExpiration = 1142
    # The permissions of an object: an entry added or removed, its owner, its inheritance.
    AddPermission = 1151; RemovePermission = 1152; SetOwner = 1153; SetInheritance = 1154
    # The DNS: a record added, changed, deleted; a zone created, changed, deleted, moved to another
    # partition, converted (stored in Active Directory or in a file of the DNS server); the domain of
    # reference of a partition set.
    AddDnsRecord = 1161; SetDnsRecord = 1162; RemoveDnsRecord = 1163; NewDnsZone = 1164; SetDnsZone = 1165; RemoveDnsZone = 1166
    MoveDnsZone = 1167; ConvertDnsZone = 1168; RepairDnsPartition = 1169
    # The DHCP: a scope created, changed, deleted; a reservation added, changed, deleted; a lease
    # deleted; an option set, deleted; a server authorized in the domain, or no longer; an option
    # defined, its definition changed, deleted; a class added, changed, deleted; a policy created,
    # changed, deleted.
    NewDhcpScope = 1171; SetDhcpScope = 1172; RemoveDhcpScope = 1173; AddDhcpReservation = 1174; SetDhcpReservation = 1175; RemoveDhcpReservation = 1176
    RemoveDhcpLease = 1177; SetDhcpOption = 1178; RemoveDhcpOption = 1179; AuthorizeDhcpServer = 1180; UnauthorizeDhcpServer = 1181
    AddDhcpOptionDefinition = 1182; SetDhcpOptionDefinition = 1183; RemoveDhcpOptionDefinition = 1184; AddDhcpClass = 1185; SetDhcpClass = 1186; RemoveDhcpClass = 1187
    NewDhcpPolicy = 1188; SetDhcpPolicy = 1189; RemoveDhcpPolicy = 1190
    # The sites: a site, a subnet, a site link, a site link bridge created, changed, deleted; a
    # server moved to another site, changed; a connection created, changed, deleted; an inter-site
    # transport changed; a domain controller asked to replicate now.
    NewReplicationSite = 1201; SetReplicationSite = 1202; RemoveReplicationSite = 1203; NewReplicationSubnet = 1204; SetReplicationSubnet = 1205; RemoveReplicationSubnet = 1206
    NewReplicationSiteLink = 1207; SetReplicationSiteLink = 1208; RemoveReplicationSiteLink = 1209
    NewReplicationSiteLinkBridge = 1210; SetReplicationSiteLinkBridge = 1211; RemoveReplicationSiteLinkBridge = 1212; MoveReplicationServer = 1213; SetReplicationServer = 1214
    NewReplicationConnection = 1215; SetReplicationConnection = 1216; RemoveReplicationConnection = 1217; SetReplicationTransport = 1218; SyncReplication = 1219
    # The Directory Editor: an entry created (renamed, moved, deleted: as the objects, 1121-1123).
    NewDirectoryObject = 1221
}

# The folder of the technical log: PSGPOTOOLS_LOG_PATH, else the data of the user.
function Get-PSGPOLogPath {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if ($env:PSGPOTOOLS_LOG_PATH) { return $env:PSGPOTOOLS_LOG_PATH }
    $data = if ($IsWindows) { [Environment]::GetFolderPath([Environment+SpecialFolder]::LocalApplicationData) } elseif ($env:XDG_DATA_HOME) { $env:XDG_DATA_HOME } else { Join-Path $HOME '.local' 'share' }
    if (-not $data) { $data = $HOME }
    Join-Path $data 'PSGPOTools' 'Logs'
}

# Adds an entry to the technical log when Log.Level keeps it, and an error or a warning to the log
# of the system. $Detail: what explains it (the command, its output, the server...), one line each.
function Write-PSGPOLogEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [ValidateSet('Error', 'Warning', 'Information', 'Verbose')] [string]$Level,
        # What wrote it: LDAP, SYSVOL, smbclient, samba-tool, the GPO console...
        [Parameter(Mandatory)] [string]$Source,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Message,
        [System.Collections.IDictionary]$Detail,
        [System.Management.Automation.ErrorRecord]$ErrorRecord
    )

    try {
        $setting = (Get-PSGPOConfigurationData).Log
        $kept = $script:PSGPOLogLevels["$($setting.Level)"]
        if (-not $kept) { $kept = $script:PSGPOLogLevels.Warning }
        $now = [datetime]::UtcNow
        if ($script:PSGPOLogLevels[$Level] -le $kept) {
            $lines = [System.Collections.Generic.List[string]]::new()
            $lines.Add(('{0} {1,-11} {2,-12} {3}' -f $now.ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [cultureinfo]::InvariantCulture), $Level.ToUpperInvariant(), $Source, $Message))
            if ($Detail) { foreach ($name in $Detail.Keys) { foreach ($text in @("$($Detail[$name])" -split '\r?\n' | Where-Object { $_ })) { $lines.Add("    ${name}: $text") } } }
            if ($ErrorRecord) {
                $lines.Add("    Exception: $($ErrorRecord.Exception.GetType().FullName): $($ErrorRecord.Exception.GetBaseException().Message)")
                foreach ($text in @("$($ErrorRecord.ScriptStackTrace)" -split '\r?\n' | Where-Object { $_ })) { $lines.Add("    at $text") }
            }
            $folder = Get-PSGPOLogPath
            $null = New-Item -ItemType Directory -Path $folder -Force -ErrorAction Stop -WhatIf:$false
            if (-not $script:PSGPOLogState.Purged) {
                $script:PSGPOLogState.Purged = $true
                $days = 30
                if ([int]::TryParse("$($setting.RetentionDays)", [ref]$days) -and $days -gt 0) {
                    # hgpm-*.log: the files of the module up to 0.5.2, named HGPM.
                    Get-ChildItem -LiteralPath $folder -File -Filter '*.log' -ErrorAction SilentlyContinue |
                        Where-Object Name -Match '^(hmad|hgpm)-\d{4}-\d{2}-\d{2}\.log$' |
                        Where-Object { $_.LastWriteTimeUtc -lt $now.AddDays(-$days) } | Remove-Item -Force -ErrorAction SilentlyContinue
                }
            }
            $file = Join-Path $folder ('hmad-{0}.log' -f $now.ToString('yyyy-MM-dd', [cultureinfo]::InvariantCulture))
            $bytes = [System.Text.Encoding]::UTF8.GetBytes((($lines -join "`n") + "`n"))
            $stream = [System.IO.FileStream]::new($file, [System.IO.FileMode]::Append, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
            try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
        }
    } catch {
        Write-Verbose "The technical log is not written: $($_.Exception.Message)"
    }
    if ($Level -in 'Error', 'Warning') {
        $id = if ($Level -eq 'Error') { 3000 } else { 2000 }
        $text = "HMAD $($Level.ToLowerInvariant()) ($Source): $Message"
        if ($ErrorRecord) { $text += " - $($ErrorRecord.Exception.GetBaseException().Message)" }
        Write-PSGPOSystemLog -Level $Level -EventId $id -Message $text
    }
}

# The source the events of the Windows event log are written with: HMAD, or HGPM on a computer where
# only the source of the module up to 0.5.2 (named HGPM) is registered, so that nothing is lost until
# an administrator runs Register-PSGPOEventSource there. $null: neither is registered.
function Get-PSGPOEventSourceName {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    foreach ($name in 'HMAD', 'HGPM') {
        # A standard account cannot search every log: a source it does not find is not registered.
        try { if ([System.Diagnostics.EventLog]::SourceExists($name)) { return $name } }
        catch { Write-Verbose "The event source $name is not found: $($_.Exception.Message)" }
    }
    $null
}

# Sends an event to the log of the system when Log.SystemLog is on: the Windows event log (source
# HMAD, or HGPM where only it is registered: Get-PSGPOEventSourceName; Application), else
# syslog/journald (logger -t hmad).
function Write-PSGPOSystemLog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [ValidateSet('Error', 'Warning', 'Information')] [string]$Level,
        [Parameter(Mandatory)] [int]$EventId,
        [Parameter(Mandatory)] [string]$Message
    )

    # The tests (CI/Invoke-Tests.ps1) write nothing there.
    if ($script:PSGPOLogState.InSystemLog -or $env:PSGPOTOOLS_SKIP_SYSTEM_LOG) { return }
    try {
        if ((Get-PSGPOConfigurationData).Log.SystemLog -eq $false) { return }
    } catch { return }
    $script:PSGPOLogState.InSystemLog = $true
    try {
        if ($IsWindows) {
            if ($script:PSGPOLogState.EventSourceMissing) { return }
            try {
                if (-not $script:PSGPOLogState.EventSource) { $script:PSGPOLogState.EventSource = Get-PSGPOEventSourceName }
                if (-not $script:PSGPOLogState.EventSource) { throw 'Neither the source HMAD nor the source HGPM is registered.' }
                $type = [System.Diagnostics.EventLogEntryType]$Level
                # 32766 characters at most in an event.
                [System.Diagnostics.EventLog]::WriteEntry($script:PSGPOLogState.EventSource, $Message.Substring(0, [Math]::Min($Message.Length, 31000)), $type, $EventId)
            } catch {
                # Not registered: only an administrator creates the source.
                $script:PSGPOLogState.EventSourceMissing = $true
                Write-PSGPOLogEntry -Level Information -Source 'Event log' -Message 'The event source HMAD is not registered on this computer: nothing goes to the event log until an administrator runs Register-PSGPOEventSource.' -Detail @{ Error = $_.Exception.GetBaseException().Message }
            }
            return
        }
        $logger = Get-Command -Name 'logger' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $logger) { return }
        $priority = switch ($Level) { 'Error' { 'user.err' } 'Warning' { 'user.warning' } default { 'user.notice' } }
        $null = Invoke-PSGPONativeCommand -FilePath $logger.Source -TimeoutSeconds 10 -ArgumentList '-t', 'hmad', '-p', $priority, '--', "[$EventId] $Message"
    } catch {
        Write-Verbose "The log of the system is not written: $($_.Exception.Message)"
    } finally {
        $script:PSGPOLogState.InSystemLog = $false
    }
}
