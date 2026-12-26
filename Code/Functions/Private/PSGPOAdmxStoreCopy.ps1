<#
    The central store of a domain read through SMB on Linux and macOS, where there is no path to a
    share. When SYSVOL is not mounted and the SYSVOL of the disk cannot be read
    (Get-PSGPOAdmxCentralStore), the console copies the store into the cache of the user,
    <cache>/PSGPOTools/CentralStore/<domain>/Policies/PolicyDefinitions, with smbclient and the
    Kerberos ticket of the session, as it reads the GPOs. Each start lists the store (one
    smbclient) and copies again only the files whose size or date changed, deleting the files gone:
    the copy is the store, loaded as the central store (the node Administrative Templates is blue)
    and parsed once (the ADMX cache), and a store emptied or deleted takes its copy with it.
#>

# The copy of the central store of a domain: its folder, the store in it, and the list of the
# files of the store it was copied from (store.json). $null without a cache folder (no HOME).
function Get-PSGPOAdmxStoreCopyPath {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string]$DomainName)

    # A DNS name only: it is a folder of the cache.
    if ($DomainName -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]*$' -or $DomainName.Contains('..')) { throw "'$DomainName' is not the DNS name of a domain." }
    $cache = if ($env:PSGPOTOOLS_CACHE_PATH) { $env:PSGPOTOOLS_CACHE_PATH } else {
        $admx = Get-PSGPOAdmxCacheFolder
        if ($admx) { Split-Path -Parent $admx }
    }
    if (-not $cache) { return $null }
    $root = Join-Path $cache 'CentralStore' $DomainName.ToLowerInvariant()
    [pscustomobject]@{ Root = $root; Store = (Join-Path $root 'Policies' 'PolicyDefinitions'); List = (Join-Path $root 'store.json') }
}

# The files and folders of a recursive smbclient listing (recurse ON; ls "<folder>\*"), by path
# with \ from the folder listed. smbclient writes a line per item, then the path of each folder
# below before its items:
#   "  windows.admx                        A    12345  Mon Nov  2 10:00:00 2026"
#   ""
#   "\hbox.lab\Policies\PolicyDefinitions\en-US"
function ConvertFrom-PSGPOSmbListing {
    [CmdletBinding()]
    param(
        [AllowNull()] [AllowEmptyCollection()] [string[]]$Line,
        # The folder listed, with \ from the root of the share.
        [Parameter(Mandatory)] [string]$Folder
    )

    $base = '\' + $Folder.Trim('\')
    $current = ''
    foreach ($text in @($Line)) {
        if (-not $text) { continue }
        if ($text.StartsWith('\')) {
            $path = $text.TrimEnd().TrimEnd('*').TrimEnd('\')
            $current = if ($path.StartsWith("$base\", [System.StringComparison]::OrdinalIgnoreCase)) { $path.Substring($base.Length + 1) }
                elseif ([string]::Equals($path, $base, [System.StringComparison]::OrdinalIgnoreCase)) { '' }
                else { $path.TrimStart('\') }
            continue
        }
        # Two spaces, the name (spaces too), the attributes (D: a folder), the size, the date.
        $match = [regex]::Match($text, '^  (?<name>\S.*?)\s+(?<attributes>[A-Za-z]*)\s+(?<size>\d+)\s+(?<date>\S.*?)\s*$')
        if (-not $match.Success) { continue }
        $name = $match.Groups['name'].Value
        if ($name -in '.', '..') { continue }
        [pscustomobject]@{
            Path = if ($current) { "$current\$name" } else { $name }
            IsDirectory = $match.Groups['attributes'].Value.Contains('D')
            Size = [long]$match.Groups['size'].Value
            Date = $match.Groups['date'].Value
        }
    }
}

# Brings the copy of the central store of a domain up to date from the SYSVOL of a domain
# controller; returns the folder of the copy, nothing when the domain has no central store (no
# .admx file). Throws when the store cannot be read (no Kerberos ticket, no smbclient, the rights):
# the copy is left as it was.
function Sync-PSGPOAdmxStoreCopy {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$DomainName,
        [Parameter(Mandatory)] [string]$Server,
        # The folder in Policies (another than the central store for the tests).
        [string]$Folder = 'PolicyDefinitions'
    )

    $copy = Get-PSGPOAdmxStoreCopyPath -DomainName $DomainName
    if (-not $copy) { throw 'There is no cache folder for the copy of the central store (HOME is not set).' }
    # Without a ticket, smbclient fails with an error that does not say it.
    try { Assert-PSGPOKerberosTicket } catch { throw 'There is no valid Kerberos ticket in this session.' }

    $remote = '{0}\Policies\{1}' -f $DomainName, $Folder
    $listing = Invoke-PSGPOSmbClient -Server $Server -Share 'SYSVOL' -AllowMissing -TimeoutSeconds 300 -Command ('recurse ON; ls "{0}\*"' -f $remote)
    $files = @(ConvertFrom-PSGPOSmbListing -Line $listing -Folder $remote | Where-Object { -not $_.IsDirectory })
    if ($null -eq $listing -or -not @($files | Where-Object { -not $_.Path.Contains('\') -and $_.Path -like '*.admx' }).Count) {
        # No central store: no copy of a former one either.
        Remove-Item -LiteralPath $copy.Root -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false
        return
    }

    # What the copy was made from: the size and the date of each file in the store.
    $previous = @{}
    if (Test-Path -LiteralPath $copy.List -PathType Leaf) {
        try {
            $read = Get-Content -LiteralPath $copy.List -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable -ErrorAction Stop
            if ($read.Files -is [System.Collections.IDictionary]) { $previous = $read.Files }
        } catch {
            Write-Verbose "$($copy.List) ignored: $($_.Exception.Message)"
        }
    }
    $separator = [System.IO.Path]::DirectorySeparatorChar
    $wanted = [ordered]@{}
    $changed = [System.Collections.Generic.List[object]]::new()
    foreach ($file in $files) {
        # A quote or a ; would end the smbclient command.
        if ($file.Path -match '[";]') { Write-Verbose "$($file.Path) of the central store is not copied: its name holds a quote or a semicolon."; continue }
        $stamp = "$($file.Size)|$($file.Date)"
        $wanted[$file.Path] = $stamp
        $local = Get-Item -LiteralPath (Join-Path $copy.Store $file.Path.Replace('\', $separator)) -Force -ErrorAction SilentlyContinue
        if ("$($previous[$file.Path])" -ne $stamp -or -not $local -or $local.Length -ne $file.Size) { $changed.Add($file) }
    }

    if ($changed.Count) {
        $activity = "Copy of the central store of $DomainName from $Server"
        # Copied aside, then moved into the copy once every file is there: a copy that fails
        # leaves the copy as it was.
        $staging = Join-Path $copy.Root ('.copy-' + [guid]::NewGuid().ToString('N'))
        try {
            $null = New-Item -ItemType Directory -Path $staging -Force -ErrorAction Stop -WhatIf:$false -Confirm:$false
            # One smbclient for many files; an argument of Linux holds 128 KB at most.
            $batches = [System.Collections.Generic.List[object]]::new()
            $batch = [System.Collections.Generic.List[string]]::new()
            $length = 0
            foreach ($file in $changed) {
                $target = Join-Path $staging $file.Path.Replace('\', $separator)
                $parent = Split-Path -Parent $target
                if (-not (Test-Path -LiteralPath $parent -PathType Container)) { $null = New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop -WhatIf:$false -Confirm:$false }
                $command = 'get "{0}\{1}" "{2}"' -f $remote, $file.Path, $target
                if ($batch.Count -and $length + $command.Length -gt 60000) { $batches.Add($batch.ToArray()); $batch.Clear(); $length = 0 }
                $batch.Add($command)
                $length += $command.Length + 2
            }
            if ($batch.Count) { $batches.Add($batch.ToArray()) }
            $done = 0
            foreach ($commands in $batches) {
                Write-Progress -Activity $activity -Status "$done / $($changed.Count) files" -PercentComplete ([int](100 * $done / $changed.Count))
                $null = Invoke-PSGPOSmbClient -Server $Server -Share 'SYSVOL' -TimeoutSeconds 1800 -Command ($commands -join '; ')
                $done += $commands.Count
            }
            foreach ($file in $changed) {
                $target = Join-Path $copy.Store $file.Path.Replace('\', $separator)
                $parent = Split-Path -Parent $target
                if (-not (Test-Path -LiteralPath $parent -PathType Container)) { $null = New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop -WhatIf:$false -Confirm:$false }
                [System.IO.File]::Move((Join-Path $staging $file.Path.Replace('\', $separator)), $target, $true)
            }
        } finally {
            Write-Progress -Activity $activity -Completed
            Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false
        }
    }

    # The files gone from the store, then the folders left empty.
    $prefix = $copy.Store.TrimEnd('\', '/').Length + 1
    foreach ($local in @(Get-ChildItem -LiteralPath $copy.Store -File -Recurse -Force -ErrorAction SilentlyContinue)) {
        if (-not $wanted.Contains($local.FullName.Substring($prefix).Replace($separator, '\'))) { Remove-Item -LiteralPath $local.FullName -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false }
    }
    foreach ($empty in @(Get-ChildItem -LiteralPath $copy.Store -Directory -Recurse -Force -ErrorAction SilentlyContinue | Sort-Object { $_.FullName.Length } -Descending)) {
        if (-not (Get-ChildItem -LiteralPath $empty.FullName -Force -ErrorAction SilentlyContinue | Select-Object -First 1)) { Remove-Item -LiteralPath $empty.FullName -Force -ErrorAction SilentlyContinue -WhatIf:$false -Confirm:$false }
    }
    $null = New-Item -ItemType Directory -Path $copy.Root -Force -ErrorAction Stop -WhatIf:$false -Confirm:$false
    Set-Content -LiteralPath $copy.List -Value (@{ Server = $Server; Files = $wanted } | ConvertTo-Json -Depth 3) -Encoding utf8NoBOM -ErrorAction Stop -WhatIf:$false -Confirm:$false
    if ($changed.Count) {
        Write-PSGPOLogEntry -Level Information -Source 'SYSVOL' -Message "Central store of $DomainName copied from $Server`: $($changed.Count) of $($wanted.Count) files." -Detail @{ Copy = $copy.Store }
    }
    $copy.Store
}
