<#
    Versions of HMAD, as semantic versions (0.1.4-alpha): the one loaded, and those of the PowerShell
    Gallery (Test-PSGPOUpdate). A prerelease comes before its release (0.1.4-alpha < 0.1.4), and the
    prereleases sort by their label (alpha < beta < rc).
#>

# A semantic version from the version and the prerelease label of a manifest or of the Gallery.
function ConvertTo-PSGPOSemanticVersion {
    [CmdletBinding()]
    [OutputType([semver])]
    param(
        [Parameter(Mandatory)] [version]$Version,
        [AllowNull()] [AllowEmptyString()] [string]$Prerelease
    )

    $label = "$Prerelease".Trim().TrimStart('-')
    [semver]::new($Version.Major, [Math]::Max($Version.Minor, 0), [Math]::Max($Version.Build, 0), $(if ($label) { $label } else { $null }))
}

# The version of the module loaded, and the folder it is loaded from.
function Get-PSGPOModuleVersion {
    [CmdletBinding()]
    param()

    # The manifest itself: while the module is imported, its PSModuleInfo has no version yet (0.0).
    $manifest = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'HMAD.psd1')
    [pscustomobject]@{
        Version = ConvertTo-PSGPOSemanticVersion -Version $manifest.ModuleVersion -Prerelease $manifest.PrivateData.PSData.Prerelease
        Path = $PSScriptRoot
    }
}

# Whether a folder is the module of the Debian package (CI/debian), given as such or by the link of the
# package in the folder of the modules of every user.
function Test-PSGPODebianPackage {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [string]$Path)

    $target = try { [System.IO.Directory]::ResolveLinkTarget($Path, $true).FullName } catch { Write-Verbose "$Path is not a link: $($_.Exception.Message)" }
    if (-not $target) { $target = $Path }
    $target.StartsWith('/usr/lib/hmad/', [System.StringComparison]::Ordinal)
}

# Whether apt has a source that offers the package of HMAD: a package installed from the file of a
# release has none, and apt then answers that HMAD is up to date; the suite stable never has a
# prerelease.
function Test-PSGPOAptSource {
    [CmdletBinding()]
    [OutputType([bool])]
    param([switch]$Prerelease, [string]$Path = '/etc/apt')

    $files = @(Join-Path $Path 'sources.list') + @(Get-ChildItem -LiteralPath (Join-Path $Path 'sources.list.d') -File -ErrorAction Ignore | Where-Object Extension -In '.list', '.sources' | ForEach-Object { $_.FullName })
    foreach ($file in $files) {
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { continue }
        try {
            $lines = @([System.IO.File]::ReadAllLines($file) | Where-Object { $_ -notmatch '^\s*#' })
        } catch {
            # The file the documentation makes is taken for a source of HMAD; another one is not its.
            Write-Verbose "$file cannot be read: $($_.Exception.Message)"
            if ([System.IO.Path]::GetFileNameWithoutExtension($file) -eq 'hmad') { return $true }
            continue
        }
        # A source is a paragraph in a .sources file, a line in the others.
        foreach ($source in $(if ($file.EndsWith('.sources')) { ($lines -join "`n") -split '\n\s*\n' } else { $lines })) {
            if ($source -notmatch '(?i)hmad-archive-keyring\.gpg|jm2k69\.github\.io/HMAD/apt') { continue }
            $suites = if ($file.EndsWith('.sources')) {
                if ($source -match '(?im)^Enabled:\s*(no|false|off|0)\s*$') { continue }
                [regex]::Match($source, '(?im)^Suites:(.*)$').Groups[1].Value
            } else {
                [regex]::Match($source, '^\s*deb\s+(?:\[[^\]]*\]\s*)?\S+\s+(\S+)').Groups[1].Value
            }
            $suites = @(-split $suites)
            if ($suites -contains 'preview' -or (-not $Prerelease -and $suites -contains 'stable')) { return $true }
        }
    }
    $false
}

# Whether Install-Module (PowerShellGet) installed this module from the PowerShell Gallery: the file
# it writes in the folder names that folder, where PSResourceGet names the one above. PSResourceGet
# does not find a prerelease installed this way.
function Test-PSGPOGalleryModule {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [string]$Path)

    # Not Join-Path: a path of another system (a drive C: on Linux) is a text here.
    $file = [System.IO.Path]::Combine($Path, 'PSGetModuleInfo.xml')
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $false }
    try {
        $information = Import-Clixml -LiteralPath $file
        $information.Repository -eq 'PSGallery' -and "$($information.InstalledLocation)".TrimEnd('\', '/') -eq $Path.TrimEnd('\', '/')
    } catch {
        Write-Verbose "$file cannot be read: $($_.Exception.Message)"
        $false
    }
}

# The command that installs a newer version, the one of what installed HMAD:
# - from the PowerShell Gallery: apt for the Debian package with the APT repository of HMAD among
#   its sources (the page of the release without it), Update-PSResource for a module of
#   PSResourceGet, Update-Module for one of PowerShellGet (Install-Module);
# - from another repository (-Repository): Update-PSResource when HMAD was installed from it;
# - else (an archive, a copy of the repository): Install-PSResource.
# The add-ons that follow the Gallery (Get-PSGPOGalleryAddOn) and were installed by PSResourceGet
# are updated with HMAD: Update-PSResource -Name HMAD, HMAD.Contoso. PSResourceGet reads and
# updates the modules of the user, or those of all the users when it is told to
# (-Scope AllUsers), never both: one command for each scope, the one of HMAD first.
function Get-PSGPOUpdateCommand {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [string]$InstalledPath,
        [Parameter(Mandatory)] [semver]$Latest,
        [string]$Repository = 'PSGallery'
    )

    $addOns = @()
    $found = @()
    try {
        $addOns = @(Get-PSGPOGalleryAddOn)
        $wanted = @('HMAD') + @($addOns | ForEach-Object { $_.Name })
        $found = @(foreach ($scope in 'CurrentUser', 'AllUsers') {
                # One name not installed is an error of PSResourceGet: the others are still listed.
                Get-InstalledPSResource -Name $wanted -Scope $scope -ErrorAction SilentlyContinue |
                    ForEach-Object { [pscustomobject]@{ Name = $_.Name; Location = "$($_.InstalledLocation)"; Scope = $scope } }
            })
    } catch {
        Write-Verbose "The modules installed by PSResourceGet cannot be read: $($_.Exception.Message)"
    }
    $find = { param([string]$Name, [string]$Path) $found | Where-Object { $_.Name -eq $Name -and $_.Location -and $Path.StartsWith($_.Location, [System.StringComparison]::OrdinalIgnoreCase) } | Select-Object -First 1 }
    $resource = & $find 'HMAD' $InstalledPath
    $group = @(foreach ($addOn in $addOns) { & $find $addOn.Name $addOn.ModuleBase })
    $label = if ($Latest.PreReleaseLabel) { ' -Prerelease' }
    $options = "$label$(if ($Repository -ne 'PSGallery') { " -Repository $Repository" })"
    $gallery = $Repository -eq 'PSGallery'

    $first = $null
    if ($gallery -and (Test-PSGPODebianPackage -Path $InstalledPath)) {
        $first = if (Test-PSGPOAptSource -Prerelease:([bool]$Latest.PreReleaseLabel)) { 'sudo apt update && sudo apt install hmad' }
        else { "Start-Process 'https://github.com/JM2K69/HMAD/releases/tag/v$Latest'" }
    } elseif ($resource) {
        $group = @($resource) + $group
    } elseif ($gallery -and (Test-PSGPOGalleryModule -Path $InstalledPath)) {
        $first = "Update-Module -Name HMAD$(if ($Latest.PreReleaseLabel) { ' -AllowPrerelease' })"
    } else {
        $group = @([pscustomobject]@{ Name = 'HMAD'; Scope = 'CurrentUser'; Missing = $true }) + $group
    }
    $others = foreach ($scope in @($group.Scope | Select-Object -Unique)) {
        $names = @($group | Where-Object Scope -EQ $scope)
        $verb = if ($names[0].PSObject.Properties['Missing']) { 'Install' } else { 'Update' }
        "$verb-PSResource -Name $($names.Name -join ', ')$options$(if ($scope -eq 'AllUsers') { ' -Scope AllUsers' })"
    }
    @(@($first) + @($others) | Where-Object { $_ }) -join '; '
}

# Whether a version is newer than another: its numbers first (four, the missing ones 0), then its
# prerelease label (a release comes after its prereleases). For the add-ons, whose version can
# have four numbers.
function Test-PSGPONewerVersion {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)] [version]$Version,
        [AllowNull()] [AllowEmptyString()] [string]$Prerelease,
        [Parameter(Mandatory)] [version]$Than,
        [AllowNull()] [AllowEmptyString()] [string]$ThanPrerelease
    )

    $numbers = ConvertTo-PSGPOCoreVersion "$Version"
    $thanNumbers = ConvertTo-PSGPOCoreVersion "$Than"
    if ($numbers -ne $thanNumbers) { return $numbers -gt $thanNumbers }
    (ConvertTo-PSGPOSemanticVersion -Version '0.0.0' -Prerelease $Prerelease) -gt (ConvertTo-PSGPOSemanticVersion -Version '0.0.0' -Prerelease $ThanPrerelease)
}

# Where the import of the module keeps what it last read of the PowerShell Gallery:
# <local data>/PSGPOTools/UpdateCheck.json.
function Get-PSGPOUpdateCheckPath {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $data = [Environment]::GetFolderPath([Environment+SpecialFolder]::LocalApplicationData)
    if (-not $data) { $data = Join-Path $HOME '.local' 'share' }
    Join-Path $data 'PSGPOTools' 'UpdateCheck.json'
}

# The versions of HMAD listed on the PowerShell Gallery, read from its feed (a few seconds at
# most: the import does not wait for a slow network).
function Get-PSGPOGalleryVersion {
    [CmdletBinding()]
    [OutputType([semver])]
    param([int]$TimeoutSeconds = 8)

    $response = Invoke-WebRequest -Uri "https://www.powershellgallery.com/api/v2/FindPackagesById()?id=%27HMAD%27" -TimeoutSec $TimeoutSeconds -UseBasicParsing -ErrorAction Stop
    $feed = [xml]$response.Content
    $namespaces = @{ m = 'http://schemas.microsoft.com/ado/2007/08/dataservices/metadata' }
    foreach ($node in @(Select-Xml -Xml $feed -XPath '//m:properties' -Namespace $namespaces | ForEach-Object { $_.Node })) {
        # An unlisted version is published in 1900.
        $published = [datetime]::MinValue
        if ([datetime]::TryParse("$($node.Published.InnerText)", [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::None, [ref]$published) -and $published.Year -le 1900) { continue }
        $version = $null
        if ([semver]::TryParse("$($node.Version)", [ref]$version)) { $version }
    }
}

# The latest version of the Gallery for this version of HMAD (the prereleases count for a
# prerelease), read at most once a day: the answer is kept in UpdateCheck.json. $null when the
# Gallery cannot be read; that is kept for an hour, so that a computer without network does not
# wait for the Gallery at each import and each console.
function Get-PSGPOLatestGalleryVersion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [semver]$Installed,
        [TimeSpan]$MaxAge = [TimeSpan]::FromDays(1),
        [TimeSpan]$FailedMaxAge = [TimeSpan]::FromHours(1)
    )

    $path = Get-PSGPOUpdateCheckPath
    $cache = $null
    try { $cache = Get-Content -LiteralPath $path -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop } catch { $cache = $null }
    # ConvertFrom-Json gives the date of the check as a DateTime (its time zone kept), else a text.
    $checked = [datetime]::MinValue
    $known = if ($cache.Checked -is [datetime]) { $checked = $cache.Checked; $true }
        else { [datetime]::TryParse("$($cache.Checked)", [cultureinfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind, [ref]$checked) }
    $fresh = $cache -and $known -and [datetime]::UtcNow - $checked.ToUniversalTime() -lt $(if ($cache.Failed) { $FailedMaxAge } else { $MaxAge })
    if (-not $fresh) {
        $failed = $false
        try {
            $versions = @(Get-PSGPOGalleryVersion)
        } catch {
            Write-Verbose "The PowerShell Gallery cannot be read: $($_.Exception.GetBaseException().Message)"
            $failed = $true
            $versions = @()
        }
        $cache = [pscustomobject]@{
            Checked = [datetime]::UtcNow.ToString('o')
            Failed = $failed
            Latest = "$($versions | Sort-Object -Descending | Select-Object -First 1)"
            LatestStable = "$($versions | Where-Object { -not $_.PreReleaseLabel } | Sort-Object -Descending | Select-Object -First 1)"
        }
        try {
            $null = New-Item -ItemType Directory -Path (Split-Path -Path $path -Parent) -Force -ErrorAction Stop
            Set-Content -LiteralPath $path -Value ($cache | ConvertTo-Json) -Encoding utf8 -ErrorAction Stop
        } catch {
            Write-Verbose "What the PowerShell Gallery has is not kept: $($_.Exception.Message)"
        }
    }
    if ($cache.Failed) { return $null }
    $latest = if ($Installed.PreReleaseLabel) { $cache.Latest } else { $cache.LatestStable }
    if ($latest) { [semver]$latest }
}

# The import does not read the Gallery: in a CI, in a non-interactive session, or with
# PSGPOTOOLS_SKIP_UPDATE_CHECK=1.
function Test-PSGPOUpdateCheckSkipped {
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    if ($env:PSGPOTOOLS_SKIP_UPDATE_CHECK -eq '1') { return $true }
    # The worker of a window: its runspace says so, since a variable of the environment is of the whole process.
    if (Get-Variable -Name 'PSGPOWorker' -Scope Global -ValueOnly -ErrorAction Ignore) { return $true }
    foreach ($name in 'CI', 'GITHUB_ACTIONS', 'TF_BUILD') { if ([Environment]::GetEnvironmentVariable($name)) { return $true } }
    if (-not [Environment]::UserInteractive) { return $true }
    [bool](@([Environment]::GetCommandLineArgs()) | Where-Object { $_ -match '^-(?i:noni|noninteractive)$' })
}

# What the import of the module says: its version, and the command that installs a newer one.
# Never fails the import.
function Write-PSGPOImportBanner {
    [CmdletBinding()]
    param()

    try {
        $installed = Get-PSGPOModuleVersion
        $message = "HMAD $($installed.Version)"
        $addOns = @(Find-PSGPOAddOn)
        foreach ($addOn in $addOns) { $message += " + $($addOn.Name -replace '^HMAD\.', '') $($addOn.Version)" }
        # An add-on whose package brings this HMAD: HMAD is updated with the package, not from the
        # Gallery. The add-ons that follow the Gallery are in its command.
        if (-not @(Get-PSGPOPackageAddOn).Count -and -not (Test-PSGPOUpdateCheckSkipped)) {
            $latest = Get-PSGPOLatestGalleryVersion -Installed $installed.Version
            if ($latest -and $latest -gt $installed.Version) {
                $message += "`nHMAD $latest is available on the PowerShell Gallery: $(Get-PSGPOUpdateCommand -InstalledPath $installed.Path -Latest $latest), then open a new PowerShell session. (Test-PSGPOUpdate for the details; PSGPOTOOLS_SKIP_UPDATE_CHECK=1 skips this check.)"
            }
        }
        Write-Information -MessageData $message -InformationAction Continue
    } catch {
        Write-Verbose "The version of HMAD is not shown: $($_.Exception.Message)"
    }
}
