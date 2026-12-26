<#
    What OADUC left in a domain. OADUC (the users and computers, the delegation, LAPS, DNS and DHCP)
    is part of HGPM since 0.4.0: its former users find here their roles, their DHCP servers and their
    history, without copying anything.

    Its configuration, SYSVOL\<domain>\OADUC\Configuration.psd1, has the form of the one of HGPM: its
    roles (Delegation.Roles), its DHCP servers (Dhcp.Servers) and the folder of its audit log
    (Audit.Path) are read as they are, beside those of HGPM, which wins when both have a role or a
    server of the same name. The first change of a role or of a server in HGPM copies them all in the
    configuration of HGPM, with that change (Add-PSGPOOaducTakeOver): it reads those of OADUC no
    more (Oaduc.Read), else a role deleted would come back.

    HGPM never writes the configuration of OADUC. One that cannot be read, or that holds a wrong
    value, is said and left out: the configuration of HGPM is used without it, and nothing is
    copied.

    Its audit log has the form of the one of HGPM (PSGPOAudit.ps1), in the same folder most often.
#>

# What the configuration of OADUC gives the domain of the configuration in use: Path, Read
# (Oaduc.Read), Exists ($null when it is not read), Roles and Servers (as they are written, those a
# role or a server of HGPM hides too), AuditPath, and Problem (why it is not used). Read when it is
# first asked, once for a configuration of the domain read (its table Oaduc, shared with the worker
# of the window).
function Get-PSGPOOaducConfiguration {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    $state = $script:PSGPOConfigurationState
    $directory = $state.Directory
    $found = @{ Path = $null; Read = $false; Exists = $null; Roles = @(); Servers = @(); AuditPath = ''; Problem = $null }
    if (-not $directory) { return $found }
    $found.Path = $directory.GetOaducConfigurationPath()
    # The configuration of HGPM that cannot be read does not say whether that of OADUC is still used.
    if ($state.Problem -or -not (Get-PSGPOConfigurationData).Oaduc.Read) { return $found }
    if ($null -eq $state.Oaduc) { $state.Oaduc = @{} }
    $last = $state.Oaduc.Last
    if ($last -and [object]::ReferenceEquals($last.Directory, $directory)) { return $last.Found }
    $found.Read = $true
    $found.Exists = $false
    try {
        $bytes = $directory.ReadOaducConfigurationFile()
        if ($bytes) {
            $found.Exists = $true
            $data = ConvertFrom-PSGPOConfigurationByte -Bytes $bytes
            foreach ($name in 'Delegation', 'Dhcp', 'Audit') {
                if ($data.ContainsKey($name) -and $data[$name] -isnot [hashtable]) { throw "$name must be a table (@{ ... })." }
            }
            # One role, or one server, may be written without its list.
            $roles = @(if ($data.Delegation) { $data.Delegation['Roles'] | Where-Object { $null -ne $_ } })
            $servers = @(if ($data.Dhcp) { $data.Dhcp['Servers'] | Where-Object { $null -ne $_ } })
            $audit = if ($data.Audit) { "$($data.Audit['Path'])".Trim() } else { '' }
            $problems = @(
                Test-PSGPODelegationRoleData -Role $roles
                Test-PSGPODhcpServerData -Server $servers
                if ($audit -and -not (Test-PSGPOFullPath -Path $audit)) { "Audit.Path must be a full path (a share: \\server\gpo-audit), not '$audit'." }
            )
            if ($problems.Count) { throw ($problems -join ' ') }
            $found.Roles = $roles
            $found.Servers = $servers
            $found.AuditPath = $audit
        }
    } catch {
        $found.Problem = $_.Exception.GetBaseException().Message
        $message = "The configuration of OADUC $($found.Path) is not used, its roles and its DHCP servers are left out: $($found.Problem)"
        Write-PSGPOLogEntry -Level Warning -Source 'Configuration' -Message $message -ErrorRecord $_
        Write-Warning $message
    }
    $state.Oaduc.Last = @{ Directory = $directory; Found = $found }
    $found
}

# The entries of OADUC (its roles or its servers) whose name HGPM does not have: HGPM wins.
function Select-PSGPOOaducEntry {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param(
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Entry,
        # The names HGPM has.
        [Parameter(Mandatory)] [AllowEmptyCollection()] [AllowEmptyString()] [string[]]$Name,
        # What they are, for the message.
        [Parameter(Mandatory)] [string]$Kind
    )

    $names = [System.Collections.Generic.HashSet[string]]::new($Name, [System.StringComparer]::OrdinalIgnoreCase)
    foreach ($each in $Entry) {
        $own = "$($each['Name'])".Trim()
        if ($names.Contains($own)) { Write-Verbose "The $Kind '$own' of OADUC is left out: HGPM has one of the same name."; continue }
        $each
    }
}

# Before a role or a DHCP server changed is saved: the values to write ($Value, by key) get the
# others of OADUC, and that its configuration is read no more; its audit log stays shown
# (Oaduc.AuditPath, when it is not in the folder of the one of HGPM). $Key: the list that is
# changed, whole in $Value already. Nothing when OADUC left none, or when it cannot be read.
function Add-PSGPOOaducTakeOver {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [hashtable]$Value,
        [Parameter(Mandatory)] [ValidateSet('Delegation.Roles', 'Dhcp.Servers')] [string]$Key
    )

    $oaduc = Get-PSGPOOaducConfiguration
    if (-not $oaduc.Roles.Count -and -not $oaduc.Servers.Count) { return }
    if ($Key -ne 'Delegation.Roles') {
        $roles = @(Get-PSGPODelegationRoleList | ForEach-Object { ConvertTo-PSGPODelegationRoleData -Role $_ })
        if ($roles.Count) { $Value['Delegation.Roles'] = [object[]]$roles }
    }
    if ($Key -ne 'Dhcp.Servers') {
        $servers = @(Get-PSGPODhcpServerEntry | ForEach-Object { ConvertTo-PSGPODhcpServerData -Entry $_ })
        if ($servers.Count) { $Value['Dhcp.Servers'] = [object[]]$servers }
    }
    $Value['Oaduc.Read'] = $false
    if ($oaduc.AuditPath -and -not "$($Value['Oaduc.AuditPath'])".Trim() -and -not (Test-PSGPOFolderInside -Path $oaduc.AuditPath -Folder "$($Value['Audit.Path'])")) { $Value['Oaduc.AuditPath'] = $oaduc.AuditPath }
    Write-Verbose "The roles and the DHCP servers of OADUC ($($oaduc.Path)) are copied in the configuration of HGPM, which reads them there no more."
}

# What -WhatIf and -Confirm add for a change that copies the roles and the servers of OADUC.
function Get-PSGPOOaducTakeOverText {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $oaduc = Get-PSGPOOaducConfiguration
    if (-not $oaduc.Roles.Count -and -not $oaduc.Servers.Count) { return '' }
    ", and copy there the roles ($($oaduc.Roles.Count)) and the DHCP servers ($($oaduc.Servers.Count)) of OADUC"
}

# A full path: a share (\\server\share, //server/share on Linux too) or a folder of the computer.
function Test-PSGPOFullPath {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [string]$Path)

    $Path -match '^(\\\\|//)[^\\/]+[\\/][^\\/]+' -or [System.IO.Path]::IsPathRooted($Path)
}

# Whether a path is a folder, or below it, as they are written.
function Test-PSGPOFolderInside {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [string]$Path, [Parameter(Mandatory)] [AllowEmptyString()] [string]$Folder)

    if (-not $Folder.Trim()) { return $false }
    $form = { param($Text) ($Text.Trim() -replace '/', '\').TrimEnd('\') + '\' }
    (& $form $Path).StartsWith((& $form $Folder), [System.StringComparison]::OrdinalIgnoreCase)
}

# The folder of the audit log OADUC wrote when it is not in the one of HGPM ($Path): the one of the
# configuration (Oaduc.AuditPath), else the one its configuration names, else that of the data of
# the account (OADUC without a central log), when it is there. Nothing: HGPM reads it already, or
# there is none.
function Get-PSGPOOaducAuditPath {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Path)

    $folder = "$((Get-PSGPOConfigurationData).Oaduc.AuditPath)".Trim()
    if (-not $folder) { $folder = (Get-PSGPOOaducConfiguration).AuditPath }
    if (-not $folder) {
        # OADUC_DATA_PATH: the tests of OADUC, and those of HGPM (CI/Invoke-Tests.ps1).
        $data = $env:OADUC_DATA_PATH
        if (-not $data) {
            $data = if ($IsWindows) { [Environment]::GetFolderPath([Environment+SpecialFolder]::LocalApplicationData) } elseif ($env:XDG_DATA_HOME) { $env:XDG_DATA_HOME } else { Join-Path $HOME '.local' 'share' }
            $data = Join-Path $(if ($data) { $data } else { $HOME }) 'OADUC'
        }
        $folder = Join-Path $data 'Audit'
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) { return }
    }
    if (-not (Test-PSGPOFolderInside -Path $folder -Folder $Path)) { $folder }
}

# The entries of OADUC in its own folder ($Path, Get-PSGPOOaducAuditPath), newest first, without
# those already read ($Known: the same folder under another name of its server); an error when the
# folder is not there.
function Read-PSGPOOaducAuditEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Path,
        [string]$Domain,
        [AllowEmptyCollection()] [object[]]$Known = @()
    )

    if (-not (Test-PSGPOAuditFolder -Path $Path)) { throw "the folder $Path is not there." }
    $form = { param($Entry) '{0}|{1}|{2}|{3}|{4}' -f $Entry.Time.ToUniversalTime().Ticks, $Entry.File, $Entry.Account, $Entry.Action, $Entry.Target }
    $seen = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($entry in $Known) { if ($entry.Module -eq 'OADUC') { $null = $seen.Add((& $form $entry)) } }
    foreach ($entry in @(Read-PSGPOAuditEntry -Path $Path -Domain $Domain)) {
        if ($entry.Module -eq 'OADUC' -and -not $seen.Contains((& $form $entry))) { $entry }
    }
}
