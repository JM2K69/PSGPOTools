<#
    Files of a GPO in SYSVOL (Registry.pol, GPT.INI) for a GPOToolsLdapDirectory, on the domain
    controller the directory was read from: with Samba, SYSVOL is not replicated between domain
    controllers, so the changes go where the directory comes from.

    - Windows: the UNC path \\<server>\<share>\..., with the identity of the session.
    - Linux/macOS: smbclient with Kerberos (kinit), as .NET has no SMB client there.

    Saving a file of the GPO (Registry.pol, GptTmpl.inf) also increases the version of the GPO
    for its scope, in GPT.INI and in the versionNumber of the group policy container, and
    declares the client-side extension of the file (gPCMachineExtensionNames /
    gPCUserExtensionNames): without them the computers would not apply the change, as with GPMC.

    A file is written aside, then renamed over the former one: a computer reading the GPO
    meanwhile reads the former file or the new one, never half of it. When the directory refuses
    the change (or a file cannot be written), the files written are put back as they were: SYSVOL
    and the directory stay at the same version.
#>

# Share and path of the GPO folder: SysVol and <domain>\Policies\{GUID}, as its gPCFileSysPath
# writes them. Never another share or folder: whoever writes the GPO writes its gPCFileSysPath
# (IsGpoRedirected), and the console would read and write there with the rights of its account,
# an approver giving that folder the permissions of the GPO. A redirected GPO throws.
function Get-PSGPOSysvolLocation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    $redirected = $Directory.GetRedirectedProblem($Gpo)
    if ($redirected) { throw $redirected }
    # Not redirected: the canonical path, in the case the domain wrote it (Samba writes sysvol).
    $match = [regex]::Match("$($Gpo.FileSysPath)", '^\\\\[^\\]+\\([^\\]+)\\(.+?)\\?$')
    if ($match.Success) {
        [pscustomobject]@{ Share = $match.Groups[1].Value; Path = $match.Groups[2].Value }
    } else {
        [pscustomobject]@{ Share = 'SysVol'; Path = '{0}\Policies\{{{1}}}' -f $Directory.DomainName, $Gpo.Id.ToString().ToUpperInvariant() }
    }
}

# Runs smbclient commands on a share; returns its output, $null when the file is missing and
# -AllowMissing is set, and throws on any other error.
function Invoke-PSGPOSmbClient {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string]$Server,
        [Parameter(Mandatory)] [string]$Share,
        [Parameter(Mandatory)] [string]$Command,
        [switch]$AllowMissing,
        # NT_STATUS errors that are not failures (an existing folder for mkdir).
        [string[]]$IgnoreStatus = @(),
        # The exit code of smbclient is not a failure when its only errors are those ignored (a
        # folder it cannot read in a recursive copy).
        [switch]$IgnoreExitCode,
        [int]$TimeoutSeconds = 120
    )

    $smbclient = Get-Command -Name 'smbclient' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $smbclient) { throw 'Reading SYSVOL needs smbclient on this computer (Debian/Ubuntu: apt install smbclient; RHEL/Fedora: dnf install samba-client).' }
    # Never a password prompt: no standard input, Kerberos only. Not --no-pass: with it,
    # smbclient does not use the Kerberos ticket ("No password for user principal").
    $result = Invoke-PSGPONativeCommand -FilePath $smbclient.Source -TimeoutSeconds $TimeoutSeconds `
        -ArgumentList "//$Server/$Share", '--use-kerberos=required', '-c', $Command
    $output = @($result.Output) + @("$($result.Error)" -split '\r?\n' | Where-Object { $_ })
    $status = @($output | Select-String -Pattern 'NT_STATUS_[A-Z_]+' -AllMatches | ForEach-Object { $_.Matches.Value } | Where-Object { $_ -notin $IgnoreStatus })
    $missing = @($status | Where-Object { $_ -in 'NT_STATUS_OBJECT_NAME_NOT_FOUND', 'NT_STATUS_OBJECT_PATH_NOT_FOUND', 'NT_STATUS_NO_SUCH_FILE' })
    if ($AllowMissing -and $missing.Count) { return $null }
    if ($status.Count -or ($result.ExitCode -ne 0 -and -not $IgnoreExitCode)) {
        throw "smbclient //$Server/$Share failed: $(($output | Where-Object { $_ }) -join ' ')"
    }
    , $output
}

# A file of a SYSVOL share of the domain controller (path with \ from the root of the share):
# its bytes, $null when it does not exist.
function Read-PSGPOSysvolItem {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Share,
        [Parameter(Mandatory)] [string]$Path,
        # On Linux, how long smbclient may take.
        [int]$TimeoutSeconds = 120
    )

    if ($IsWindows) {
        Use-PSGPOSysvolCredential -Directory $Directory -Share $Share
        $file = "\\$($Directory.Server)\$Share\$Path"
        # Not Test-Path: it says that a file is not there when the share does not answer, or refuses.
        try { return , [System.IO.File]::ReadAllBytes($file) } catch {
            $base = $_.Exception.GetBaseException()
            if ($base -is [System.IO.FileNotFoundException] -or $base -is [System.IO.DirectoryNotFoundException]) { return $null }
            throw
        }
    }
    Assert-PSGPOKerberosOnly -Directory $Directory
    $local = [System.IO.Path]::GetTempFileName()
    try {
        $result = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -AllowMissing -TimeoutSeconds $TimeoutSeconds -Command ('get "{0}" "{1}"' -f $Path, $local)
        if ($null -eq $result) { return $null }
        return , [System.IO.File]::ReadAllBytes($local)
    } finally {
        Remove-Item -LiteralPath $local -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false
    }
}

# Writes a file of a SYSVOL share: $Path in the folder $Base (which exists), the folders of
# $Path created when needed.
function Write-PSGPOSysvolItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Share,
        [Parameter(Mandatory)] [string]$Base,
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [byte[]]$Bytes
    )

    # Not Split-Path: on Linux it turns the \ of the path into /.
    $separator = $Path.LastIndexOfAny([char[]]'\/')
    $folder = if ($separator -gt 0) { $Path.Substring(0, $separator) } else { '' }
    # Written aside, then renamed over the file (see the header of this file).
    $aside = '{0}.{1}.tmp' -f $Path, [guid]::NewGuid().ToString('N').Substring(0, 8)
    if ($IsWindows) {
        Use-PSGPOSysvolCredential -Directory $Directory -Share $Share
        $file = "\\$($Directory.Server)\$Share\$Base\$Path"
        $temporary = "\\$($Directory.Server)\$Share\$Base\$aside"
        $null = New-Item -ItemType Directory -Path (Split-Path -Path $file -Parent) -Force -WhatIf:$false -Confirm:$false
        try {
            [System.IO.File]::WriteAllBytes($temporary, $Bytes)
            [System.IO.File]::Move($temporary, $file, $true)
        } catch {
            try { [System.IO.File]::Delete($temporary) } catch { Write-Verbose "$temporary not deleted: $($_.Exception.Message)" }
            throw
        }
        return
    }
    Assert-PSGPOKerberosOnly -Directory $Directory
    $local = [System.IO.Path]::GetTempFileName()
    try {
        [System.IO.File]::WriteAllBytes($local, $Bytes)
        # smbclient creates one folder at a time: each level of the path.
        $level = ''
        foreach ($part in @($folder -split '[\\/]' | Where-Object { $_ })) {
            $level = if ($level) { "$level\$part" } else { $part }
            $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -IgnoreStatus 'NT_STATUS_OBJECT_NAME_COLLISION' -Command ('mkdir "{0}\{1}"' -f $Base, $level)
        }
        try {
            # rename -f replaces the file (smbclient 4.x).
            $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -Command ('put "{3}" "{0}\{2}"; rename "{0}\{2}" "{0}\{1}" -f' -f $Base, $Path, $aside, $local)
        } catch {
            # An smbclient without rename -f: the file written over, as before.
            Write-Verbose "smbclient did not rename $aside over ${Path}: $($_.Exception.Message)"
            $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -AllowMissing -Command ('del "{0}\{1}"' -f $Base, $aside)
            $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -Command ('put "{2}" "{0}\{1}"' -f $Base, $Path, $local)
        }
    } finally {
        Remove-Item -LiteralPath $local -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false
    }
}

# Deletes a file of a SYSVOL share; nothing when it is not there.
function Remove-PSGPOSysvolItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Share,
        [Parameter(Mandatory)] [string]$Path
    )

    if ($IsWindows) {
        Use-PSGPOSysvolCredential -Directory $Directory -Share $Share
        $file = "\\$($Directory.Server)\$Share\$Path"
        if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file -Force -ErrorAction Stop }
        return
    }
    Assert-PSGPOKerberosOnly -Directory $Directory
    $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -AllowMissing -Command ('del "{0}"' -f $Path)
}

# A file of the GPO folder: its bytes, $null when it does not exist.
function Read-PSGPOSysvolFile {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        # Path in the GPO folder, with \ (Machine\Registry.pol)
        [Parameter(Mandatory)] [string]$Path
    )

    $location = Get-PSGPOSysvolLocation -Directory $Directory -Gpo $Gpo
    $bytes = Read-PSGPOSysvolItem -Directory $Directory -Share $location.Share -Path "$($location.Path)\$Path"
    if ($null -eq $bytes) { return $null }
    , [byte[]]$bytes
}

# Every file of the GPO folder, by path in the folder (Machine\Registry.pol), sorted: for a
# backup.
function Read-PSGPOSysvolFolder {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    $location = Get-PSGPOSysvolLocation -Directory $Directory -Gpo $Gpo
    $files = Read-PSGPOSysvolTree -Directory $Directory -Share $location.Share -Path $location.Path -AllowMissing
    if ($null -eq $files) { throw "The folder of the GPO '$($Gpo.DisplayName)' is not in SYSVOL: \\$($Directory.Server)\$($location.Share)\$($location.Path)" }
    , $files
}

# Every file of a folder of a SYSVOL share (path with \ from the root of the share), by path in
# the folder, sorted; with -AllowMissing, $null when the folder does not exist. Linux copies the
# folder with smbclient into a temporary folder first.
function Read-PSGPOSysvolTree {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Share,
        [Parameter(Mandatory)] [string]$Path,
        [switch]$AllowMissing
    )

    $local = $null
    if ($IsWindows) {
        Use-PSGPOSysvolCredential -Directory $Directory -Share $Share
        $root = "\\$($Directory.Server)\$Share\$Path"
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            if ($AllowMissing) { return $null }
            throw "The folder is not in SYSVOL: $root"
        }
    } else {
        Assert-PSGPOKerberosOnly -Directory $Directory
        $local = Join-Path ([System.IO.Path]::GetTempPath()) "PSGPOTools-$([guid]::NewGuid())"
        # Even under -WhatIf (Approve-PSGPO -WhatIf reads the GPO): a copy to read, no change.
        $null = New-Item -ItemType Directory -Path $local -WhatIf:$false -Confirm:$false
        $root = $local
    }
    try {
        if ($local) {
            $copied = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -TimeoutSeconds 600 -AllowMissing:$AllowMissing `
                -Command ('prompt OFF; recurse ON; lcd "{0}"; cd "{1}"; mget *' -f $local, $Path)
            if ($AllowMissing -and $null -eq $copied) { return $null }
        }
        $files = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
        $prefix = $root.TrimEnd('\', '/').Length + 1
        foreach ($file in @(Get-ChildItem -LiteralPath $root -File -Recurse -Force | Sort-Object FullName)) {
            $files[($file.FullName.Substring($prefix) -replace '/', '\')] = [System.IO.File]::ReadAllBytes($file.FullName)
        }
        , $files
    } finally {
        if ($local) { Remove-Item -LiteralPath $local -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false }
    }
}

# Deletes a folder of a SYSVOL share and everything in it; nothing when it is not there.
function Remove-PSGPOSysvolTree {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Share,
        [Parameter(Mandatory)] [string]$Path
    )

    if ($IsWindows) {
        Use-PSGPOSysvolCredential -Directory $Directory -Share $Share
        $folder = "\\$($Directory.Server)\$Share\$Path"
        if (Test-Path -LiteralPath $folder -PathType Container) { Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction Stop }
        return
    }
    Assert-PSGPOKerberosOnly -Directory $Directory
    $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $Share -AllowMissing -Command ('deltree "{0}"' -f $Path)
}

# Writes a file of the GPO folder, creating its folder when needed.
function Write-PSGPOSysvolFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [byte[]]$Bytes
    )

    Assert-PSGPOGpoFilePath -Path $Path
    $location = Get-PSGPOSysvolLocation -Directory $Directory -Gpo $Gpo
    Write-PSGPOSysvolItem -Directory $Directory -Share $location.Share -Base $location.Path -Path $Path -Bytes $Bytes
}

# A path of a file in a GPO folder (Machine\Registry.pol): relative, below the folder. A path from
# a backup comes from a file anyone with write access to the backups could change; .. or a rooted
# path would write outside the GPO, and a quote would end the smbclient command.
function Assert-PSGPOGpoFilePath {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [AllowEmptyString()] [string]$Path)

    $segments = @("$Path" -split '[\\/]')
    $bad = -not $Path -or $Path -match '^[\\/]' -or $segments.Where({ $_ -in '', '.', '..' -or $_ -match '[\x00-\x1f:*?"<>|]' -or $_.EndsWith('.') -or $_.EndsWith(' ') }).Count
    if ($bad) { throw "Not a path of a file in a GPO folder: '$Path'." }
}

# Windows, a directory read with -Credential: SYSVOL is reached with that account too, as LDAP is,
# through an SMB connection to the share with it (as net use \\server\SYSVOL /user:...), opened
# once. Without it, SYSVOL would be written with the identity of the session, and the directory
# with another account. Nothing to do without -Credential, nor on Linux (Kerberos only).
$script:PSGPOSysvolConnections = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
function Use-PSGPOSysvolCredential {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [string]$Share
    )

    if (-not $IsWindows -or -not $Directory.Credential) { return }
    $root = "\\$($Directory.Server)\$Share"
    $key = "$root|$($Directory.Credential.UserName)"
    if ($script:PSGPOSysvolConnections.Contains($key)) { return }
    try {
        $null = New-PSDrive -Name ('PSGPO' + [guid]::NewGuid().ToString('N').Substring(0, 8)) -PSProvider FileSystem -Root $root -Credential $Directory.Credential -Scope Global -ErrorAction Stop
    } catch {
        $message = $_.Exception.GetBaseException().Message
        # ERROR_SESSION_CREDENTIAL_CONFLICT: Windows has one account per server and session.
        if ($message -match '1219|multiple connections|plusieurs connexions') {
            throw "$root is already reached with another account in this Windows session: close those connections (net use \\$($Directory.Server)\* /delete), or read the domain without -Credential. $message"
        }
        throw "$root cannot be reached as $($Directory.Credential.UserName): $message"
    }
    [void]$script:PSGPOSysvolConnections.Add($key)
    Write-Verbose "$root reached as $($Directory.Credential.UserName)."
}

function Assert-PSGPOKerberosOnly {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    if ($Directory.Credential) {
        throw "SYSVOL is reached with Kerberos: run kinit $($Directory.Credential.UserName), then read the domain without -Credential."
    }
    Assert-PSGPOKerberosTicket
}

# Linux and macOS: the Kerberos ticket of the session is still valid (klist -s, MIT and Heimdal),
# checked at most once a minute. An expired ticket fails SYSVOL and LDAP with errors that do not
# say it ("Local error", NT_STATUS_...), half of a change written.
$script:PSGPOKerberosChecked = [datetime]::MinValue
function Assert-PSGPOKerberosTicket {
    [CmdletBinding()]
    param()

    if ($IsWindows -or ([datetime]::UtcNow - $script:PSGPOKerberosChecked).TotalSeconds -lt 60) { return }
    $klist = Get-Command -Name 'klist' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $klist) { return }
    $result = Invoke-PSGPONativeCommand -FilePath $klist.Source -ArgumentList '-s' -TimeoutSeconds 10
    if ($result.ExitCode -ne 0) {
        $cache = if ($env:KRB5CCNAME) { " ($env:KRB5CCNAME)" } else { '' }
        throw "The Kerberos ticket of this session$cache has expired, or there is none: run kinit with your account, then do it again. Nothing was changed."
    }
    $script:PSGPOKerberosChecked = [datetime]::UtcNow
}

# Puts files of the GPO folder back as they were before a change that failed: the bytes read
# before it, or no file when there was none. The newest first; what could not be put back.
function Undo-PSGPOSysvolWrite {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        # Path in the GPO folder -> bytes before the change ($null: no file)
        [Parameter(Mandatory)] [System.Collections.IDictionary]$Previous,
        # The paths changed, in the order they were
        [Parameter(Mandatory)] [AllowEmptyCollection()] [string[]]$Changed
    )

    for ($i = $Changed.Count - 1; $i -ge 0; $i--) {
        $name = $Changed[$i]
        try {
            if ($null -eq $Previous[$name]) { Remove-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path $name }
            else { Write-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path $name -Bytes ([byte[]]$Previous[$name]) }
        } catch {
            "${name}: $($_.Exception.GetBaseException().Message)"
        }
    }
}

# The error of a change put back: why it failed, and the files left as they were (or not).
function Get-PSGPOUndoneMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$Message,
        [AllowEmptyCollection()] [string[]]$Problems = @()
    )

    if ($Problems.Count) { return "$Message The files of the GPO could not all be put back as they were ($($Problems -join '; ')): the version of SYSVOL may differ from the one of the directory, save the GPO again." }
    "$Message The files of the GPO were put back as they were."
}

# The version of GPT.INI (Version= of [General]): the user version in the high word, the
# computer version in the low word, as versionNumber; $null without GPT.INI or version.
function Get-PSGPOGptIniVersion {
    [CmdletBinding()]
    [OutputType([long])]
    param([AllowNull()] [AllowEmptyCollection()] [byte[]]$Bytes)

    if (-not $Bytes) { return $null }
    $unicode = $Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE
    $text = if ($unicode) { [System.Text.Encoding]::Unicode.GetString($Bytes, 2, $Bytes.Length - 2) } else { [System.Text.Encoding]::ASCII.GetString($Bytes) }
    $section = ''
    foreach ($line in $text -split '\r?\n') {
        if ($line -match '^\s*\[(.+)\]\s*$') { $section = $Matches[1]; continue }
        if ($section -eq 'General' -and $line -match '^\s*Version\s*=\s*(\d+)\s*$') { return [long]$Matches[1] }
    }
    $null
}

# The version of a GPO in SYSVOL, the one the computers apply, read once for each version of the
# GPO in the directory: @{ Version (as versionNumber, $null when not read); Problem }. A problem
# is not kept: the next time reads again.
$script:PSGPOSysvolVersions = @{}
function Get-PSGPOSysvolVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo
    )

    $key = "$($Directory.Server)|$($Gpo.Id)|$($Gpo.Version)"
    if ($script:PSGPOSysvolVersions.ContainsKey($key)) { return $script:PSGPOSysvolVersions[$key] }
    try {
        $bytes = Read-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path 'GPT.INI'
    } catch {
        return @{ Version = $null; Problem = $_.Exception.GetBaseException().Message }
    }
    if ($null -eq $bytes) { return @{ Version = $null; Problem = (Get-PSGPOText 'the folder of the GPO has no GPT.INI') } }
    $version = Get-PSGPOGptIniVersion -Bytes $bytes
    if ($null -eq $version) { return @{ Version = $null; Problem = (Get-PSGPOText 'GPT.INI has no version') } }
    $script:PSGPOSysvolVersions[$key] = @{ Version = $version; Problem = $null }
    $script:PSGPOSysvolVersions[$key]
}

# GPT.INI with the given version (Version= of [General]), in the encoding it had.
function Set-PSGPOGptIniVersion {
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [AllowNull()] [AllowEmptyCollection()] [byte[]]$Bytes,
        [Parameter(Mandatory)] [int]$Version
    )

    $unicode = $Bytes -and $Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE
    $encoding = if ($unicode) { [System.Text.Encoding]::Unicode } else { [System.Text.Encoding]::ASCII }
    $text = if ($Bytes) { $encoding.GetString($Bytes, $(if ($unicode) { 2 } else { 0 }), $Bytes.Length - $(if ($unicode) { 2 } else { 0 })) } else { '' }

    $lines = [System.Collections.Generic.List[string]]::new()
    foreach ($line in ($text -split '\r?\n')) { $lines.Add($line) }
    while ($lines.Count -and $lines[$lines.Count - 1] -eq '') { $lines.RemoveAt($lines.Count - 1) }
    $general = -1; $versionLine = -1; $section = ''
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\s*\[(.+)\]\s*$') { $section = $Matches[1]; if ($section -eq 'General') { $general = $i }; continue }
        if ($section -eq 'General' -and $lines[$i] -match '^\s*Version\s*=') { $versionLine = $i }
    }
    if ($versionLine -ge 0) { $lines[$versionLine] = "Version=$Version" }
    elseif ($general -ge 0) { $lines.Insert($general + 1, "Version=$Version") }
    else { $lines.Insert(0, '[General]'); $lines.Insert(1, "Version=$Version") }

    $result = $encoding.GetBytes(($lines -join "`r`n") + "`r`n")
    if ($unicode) { $result = [byte[]](0xFF, 0xFE) + $result }
    , [byte[]]$result
}

# gPC*ExtensionNames with an extension and its tool: [{extension}{tool}...] sorted by GUID.
function Add-PSGPOExtensionName {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowEmptyString()] [AllowNull()] [string]$Current,
        [Parameter(Mandatory)] [string]$Extension,
        [Parameter(Mandatory)] [string]$Tool
    )

    $groups = [ordered]@{}
    foreach ($group in [regex]::Matches("$Current", '\[([^\]]*)\]')) {
        $guids = @([regex]::Matches($group.Groups[1].Value, '\{[0-9A-Fa-f-]{36}\}') | ForEach-Object { $_.Value.ToUpperInvariant() })
        if (-not $guids.Count) { continue }
        if (-not $groups.Contains($guids[0])) { $groups[$guids[0]] = [System.Collections.Generic.List[string]]::new() }
        foreach ($guid in $guids | Select-Object -Skip 1) { if (-not $groups[$guids[0]].Contains($guid)) { $groups[$guids[0]].Add($guid) } }
    }
    $extensionKey = $Extension.ToUpperInvariant()
    if (-not $groups.Contains($extensionKey)) { $groups[$extensionKey] = [System.Collections.Generic.List[string]]::new() }
    if (-not $groups[$extensionKey].Contains($Tool.ToUpperInvariant())) { $groups[$extensionKey].Add($Tool.ToUpperInvariant()) }

    (@($groups.Keys | Sort-Object | ForEach-Object { '[' + $_ + ((@($groups[$_]) | Sort-Object) -join '') + ']' })) -join ''
}

# Modify request that replaces an attribute value only if it is still the value read.
function Add-PSGPOLdapValueChange {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [System.DirectoryServices.Protocols.ModifyRequest]$Request,
        [Parameter(Mandatory)] [string]$Name,
        [AllowNull()] [string]$Old,
        # Empty: the attribute is removed.
        [Parameter(Mandatory)] [AllowEmptyString()] [AllowNull()] [string]$New
    )

    # A [string] parameter turns $null into '': an attribute absent from the entry is empty here.
    if ($Old -ceq $New) { return }
    if (-not [string]::IsNullOrEmpty($Old)) {
        $remove = [System.DirectoryServices.Protocols.DirectoryAttributeModification]::new()
        $remove.Name = $Name
        $remove.Operation = [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Delete
        [void]$remove.Add($Old)
        [void]$Request.Modifications.Add($remove)
    }
    if ([string]::IsNullOrEmpty($New)) { return }
    $add = [System.DirectoryServices.Protocols.DirectoryAttributeModification]::new()
    $add.Name = $Name
    $add.Operation = [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Add
    [void]$add.Add($New)
    [void]$Request.Modifications.Add($add)
}

# Saves a file of the GPO, or several (the scripts and scripts.ini), then increases the version of
# the GPO for its scope once and declares the client-side extension that applies them.
function Save-PSGPODomainGpoFile {
    [CmdletBinding(DefaultParameterSetName = 'File')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        # Path in the GPO folder (Machine\Registry.pol)
        [Parameter(Mandatory, ParameterSetName = 'File')] [string]$Path,
        [Parameter(Mandatory, ParameterSetName = 'File')] [AllowEmptyCollection()] [byte[]]$Bytes,
        # Several files: path in the GPO folder, bytes; written in this order
        [Parameter(Mandatory, ParameterSetName = 'Files')] [System.Collections.IDictionary]$Files,
        # Scope whose version increases
        [Parameter(Mandatory)] [ValidateSet('Machine', 'User')] [string]$Folder,
        # Client-side extension(s) under which the tool is declared
        [Parameter(Mandatory)] [string[]]$Extension,
        [Parameter(Mandatory)] [string]$Tool
    )

    if ($PSCmdlet.ParameterSetName -eq 'File') {
        $Files = [System.Collections.Specialized.OrderedDictionary]::new()
        $Files[$Path] = $Bytes
    }
    $saved = @($Files.Keys) -join ', '
    $extensionAttribute = if ($Folder -eq 'Machine') { 'gPCMachineExtensionNames' } else { 'gPCUserExtensionNames' }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Gpo.DistinguishedName -Scope Base -Attribute 'versionNumber', $extensionAttribute -AllowMissing
        if (-not $entry) { throw "The GPO $($Gpo.DisplayName) is not in the domain anymore." }
        $oldVersion = Get-PSGPOLdapValue $entry 'versionNumber'
        # $Bytes is the whole file, from the copy read with the GPO: if the GPO changed since
        # (another console, GPMC), writing it would undo those changes without a word.
        if ([int]$oldVersion -ne $Gpo.Version) {
            throw "The GPO $($Gpo.DisplayName) changed since it was read (version $($Gpo.Version), now $([int]$oldVersion)): $saved is not saved, so that those changes are not lost. Read the domain again (Refresh, F5, in the console) and make the change again."
        }
        $version = [GPOToolsDirectory]::GetNextVersion([int]$oldVersion, $Folder)
        $oldExtensions = Get-PSGPOLdapValue $entry $extensionAttribute
        $extensions = $oldExtensions
        foreach ($guid in $Extension) { $extensions = Add-PSGPOExtensionName -Current $extensions -Extension $guid -Tool $Tool }

        # The files as they are, to put them back when the change fails.
        $previous = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($name in @($Files.Keys) + 'GPT.INI') {
            if (-not $previous.Contains($name)) { $previous[$name] = Read-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path $name }
        }
        $changed = [System.Collections.Generic.List[string]]::new()
        try {
            # SYSVOL first, then the version in GPT.INI and in the directory, as GPMC does.
            foreach ($name in $Files.Keys) {
                $changed.Add($name)
                Write-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path $name -Bytes ([byte[]]$Files[$name])
            }
            $changed.Add('GPT.INI')
            Write-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path 'GPT.INI' -Bytes (Set-PSGPOGptIniVersion -Bytes $previous['GPT.INI'] -Version $version)

            $request = [System.DirectoryServices.Protocols.ModifyRequest]::new()
            $request.DistinguishedName = $Gpo.DistinguishedName
            Add-PSGPOLdapValueChange -Request $request -Name 'versionNumber' -Old $oldVersion -New "$version"
            if ($extensions -ne $oldExtensions) {
                Add-PSGPOLdapValueChange -Request $request -Name $extensionAttribute -Old $oldExtensions -New $extensions
            }
            Send-PSGPOLdapChange -Connection $connection -Request $request
        } catch {
            $base = $_.Exception.GetBaseException()
            $problems = @(Undo-PSGPOSysvolWrite -Directory $Directory -Gpo $Gpo -Previous $previous -Changed $changed)
            if ($base.PSObject.Properties['Response'] -and $base.Response.ResultCode -in 'NoSuchAttribute', 'AttributeOrValueExists') {
                throw (Get-PSGPOUndoneMessage -Message "The GPO $($Gpo.DisplayName) changed in the domain meanwhile: $saved is not saved. Read the domain again and make the change again." -Problems $problems)
            }
            throw (Get-PSGPOUndoneMessage -Message "$saved of the GPO $($Gpo.DisplayName) is not saved: $($base.Message)" -Problems $problems)
        }
    } finally {
        $connection.Dispose()
    }
    $Gpo.Version = $version
    if ($Folder -eq 'Machine') { $Gpo.MachineExtensionNames = $extensions } else { $Gpo.UserExtensionNames = $extensions }
    Write-Verbose "$saved of $($Gpo.DisplayName) saved, version $version."
}

# Deletes a file of the GPO folder; nothing when it is not there.
function Remove-PSGPOSysvolFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [string]$Path
    )

    Assert-PSGPOGpoFilePath -Path $Path
    $location = Get-PSGPOSysvolLocation -Directory $Directory -Gpo $Gpo
    if ($IsWindows) {
        Use-PSGPOSysvolCredential -Directory $Directory -Share $($location.Share)
        # A file that is not deleted is an error: the restored GPO would keep it.
        $file = "\\$($Directory.Server)\$($location.Share)\$($location.Path)\$Path"
        if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file -Force -ErrorAction Stop }
        return
    }
    Assert-PSGPOKerberosOnly -Directory $Directory
    $null = Invoke-PSGPOSmbClient -Server $Directory.Server -Share $location.Share -AllowMissing -Command ('del "{0}\{1}"' -f $location.Path, $Path)
}

# Puts a GPO of the domain back as a backup has it (GPOToolsDirectory.RestoreGpo): its files
# in SYSVOL, then its version (both scopes increased), status and client-side extensions in the
# directory, refused if the version changed meanwhile.
function Restore-PSGPODomainGpo {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$Files,
        [int]$Flags,
        [AllowEmptyString()] [AllowNull()] [string]$MachineExtensionNames,
        [AllowEmptyString()] [AllowNull()] [string]$UserExtensionNames
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $entry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $Gpo.DistinguishedName -Scope Base `
            -Attribute 'versionNumber', 'flags', 'gPCMachineExtensionNames', 'gPCUserExtensionNames' -AllowMissing
        if (-not $entry) { throw "The GPO $($Gpo.DisplayName) is not in the domain anymore." }
        $oldVersion = Get-PSGPOLdapValue $entry 'versionNumber'
        $version = [GPOToolsDirectory]::GetNextVersion([GPOToolsDirectory]::GetNextVersion([int]$oldVersion, 'Machine'), 'User')

        # SYSVOL first: the files of the backup, without those it does not have, then GPT.INI. The
        # folder as it was is put back when the restore fails.
        $current = Read-PSGPOSysvolFolder -Directory $Directory -Gpo $Gpo
        $previous = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($name in $current.Keys) { $previous[$name] = $current[$name] }
        foreach ($name in $Files.Keys) { if (-not $previous.Contains($name)) { $previous[$name] = $null } }
        $changed = [System.Collections.Generic.List[string]]::new()
        try {
            foreach ($name in $Files.Keys) {
                if ($name -eq 'GPT.INI') { continue }
                $changed.Add($name)
                Write-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path $name -Bytes ([byte[]]$Files[$name])
            }
            foreach ($name in @($current.Keys)) {
                if ($name -eq 'GPT.INI' -or $Files.Contains($name)) { continue }
                $changed.Add($name)
                Remove-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path $name
            }
            $gptIni = if ($Files.Contains('GPT.INI')) { [byte[]]$Files['GPT.INI'] } else { [byte[]]$current['GPT.INI'] }
            $changed.Add('GPT.INI')
            Write-PSGPOSysvolFile -Directory $Directory -Gpo $Gpo -Path 'GPT.INI' -Bytes (Set-PSGPOGptIniVersion -Bytes $gptIni -Version $version)

            $request = [System.DirectoryServices.Protocols.ModifyRequest]::new()
            $request.DistinguishedName = $Gpo.DistinguishedName
            Add-PSGPOLdapValueChange -Request $request -Name 'versionNumber' -Old $oldVersion -New "$version"
            Add-PSGPOLdapValueChange -Request $request -Name 'flags' -Old (Get-PSGPOLdapValue $entry 'flags') -New "$Flags"
            Add-PSGPOLdapValueChange -Request $request -Name 'gPCMachineExtensionNames' -Old (Get-PSGPOLdapValue $entry 'gPCMachineExtensionNames') -New $MachineExtensionNames
            Add-PSGPOLdapValueChange -Request $request -Name 'gPCUserExtensionNames' -Old (Get-PSGPOLdapValue $entry 'gPCUserExtensionNames') -New $UserExtensionNames
            Send-PSGPOLdapChange -Connection $connection -Request $request
        } catch {
            $base = $_.Exception.GetBaseException()
            $problems = @(Undo-PSGPOSysvolWrite -Directory $Directory -Gpo $Gpo -Previous $previous -Changed $changed)
            if ($base.PSObject.Properties['Response'] -and $base.Response.ResultCode -in 'NoSuchAttribute', 'AttributeOrValueExists') {
                throw (Get-PSGPOUndoneMessage -Message "The GPO $($Gpo.DisplayName) changed in the domain meanwhile: it is not restored. Read the domain again and restore it again." -Problems $problems)
            }
            if ($base.PSObject.Properties['Response'] -and $base.Response.ResultCode -eq 'InsufficientAccessRights') {
                throw (Get-PSGPOUndoneMessage -Message "The account cannot edit the GPO '$($Gpo.DisplayName)': $($base.Message)" -Problems $problems)
            }
            throw (Get-PSGPOUndoneMessage -Message "The GPO $($Gpo.DisplayName) is not restored: $($base.Message)" -Problems $problems)
        }
    } finally {
        $connection.Dispose()
    }
    $Gpo.Version = $version
    $Gpo.Flags = $Flags
    $Gpo.MachineExtensionNames = $MachineExtensionNames
    $Gpo.UserExtensionNames = $UserExtensionNames
    Write-Verbose "GPO $($Gpo.DisplayName) restored, version $version."
}
