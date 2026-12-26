<#
    The central store of the ADMX files (SYSVOL\<domain>\Policies\PolicyDefinitions), proposed when
    the GPO console opens on a domain that has none: GPMC and HGPM then edit the GPOs of the domain
    with the same administrative templates, on every computer. The window is
    Initialize-PSGPOManagerCentralStoreView; the files come from Install-PSGPOAdmx and
    Install-PSGPOProductAdmx (the packages of the publishers, their SHA-256 pinned in the module).
#>

# The domains whose proposal was closed (Later) since the module was imported.
$script:PSGPOCentralStoreLater = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

# What the console does about the central store of the domain it opens on:
#   None      nothing to propose: the store is there, or cannot be read (its problem is said
#             elsewhere), no domain, or an account that cannot create it
#   Propose   no store: the console proposes to create it
#   Later     no store, proposed already since the module was imported, or never to propose again
function Get-PSGPOCentralStoreState {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()] [GPOToolsDirectory]$Directory,

        # Get-PSGPOAdmxStartSource: the central store found, or what stopped its reading.
        [Parameter(Mandatory)] [hashtable]$Source
    )

    if ($Directory -isnot [GPOToolsLdapDirectory] -or $Directory.IsReadOnly -or -not $Directory.IsDomainAdministrator) { return 'None' }
    if (@($Source.CentralStore | Where-Object { $_ }).Count -or $Source.StoreProblem) { return 'None' }
    # Get-PSGPOAdmxStartSource finds no folder when it cannot be reached either: asked to SYSVOL.
    try {
        if (Test-PSGPOAdmxCentralStore -Directory $Directory) { return 'None' }
    } catch {
        Write-PSGPOLogEntry -Level Warning -Source 'SYSVOL' -Message "The central store of $($Directory.DomainName) is not proposed: SYSVOL cannot be read ($($_.Exception.GetBaseException().Message))." -ErrorRecord $_
        return 'None'
    }
    if ($script:PSGPOCentralStoreLater.Contains($Directory.DomainName) -or @((Get-PSGPOUserSetting).CentralStoreDeclined) -contains $Directory.DomainName) { return 'Later' }
    'Propose'
}

# The templates of Windows on this computer, what GPMC uses in a domain without a central store:
# %windir%\PolicyDefinitions; $null when there is none, or when the last load of the console failed.
function Get-PSGPOComputerAdmxSource {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string]$Path = $(if ($IsWindows -and $env:windir) { Join-Path $env:windir 'PolicyDefinitions' }))

    if (-not $Path -or (Get-PSGPOUserSetting).AdmxFailed) { return $null }
    $folder = @(Select-PSGPOAdmxFolder -Path $Path)[0]
    if (-not $folder) { return $null }
    $culture = try { (Resolve-PSGPOAdmxCulture -Path $folder -NameOnly).Culture } catch { $null }
    if ($culture) { @{ Path = $folder; UICulture = $culture } }
}

# The proposal of a domain was closed: not made again since then; -Never: nor the next times.
function Set-PSGPOCentralStoreLater {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)] [string]$DomainName,
        [switch]$Never
    )

    if (-not $PSCmdlet.ShouldProcess($DomainName, 'Do not propose the central store')) { return }
    [void]$script:PSGPOCentralStoreLater.Add($DomainName)
    if (-not $Never) { return }
    $declined = @(@((Get-PSGPOUserSetting).CentralStoreDeclined) + $DomainName | Where-Object { $_ } | Sort-Object -Unique)
    Set-PSGPOUserSetting -Values @{ CentralStoreDeclined = $declined } -Confirm:$false
}

# What can be in the central store: Windows first, then the products pinned by the module, with
# whether their files are in it already (-Present, the names of its .admx files).
function Get-PSGPOCentralStoreProduct {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowEmptyCollection()] [string[]]$Present = @())

    $package = Get-PSGPOAdmxPackage
    @{ Name = 'Windows'; Text = $package.Name; Size = [long]$package.Size; Installed = $Present -contains 'windows.admx' }
    $catalog = @(Get-PSGPOAdmxProductCatalog)
    foreach ($product in $catalog) {
        $own = @(Get-PSGPOAdmxProductOwnFile -Product $product -Catalog $catalog)
        @{
            Name      = $product.Name
            Text      = "$($product.DisplayName) $($product.Version)"
            Size      = [long]$product.Size
            Installed = $own.Count -and -not @($own | Where-Object { $Present -notcontains $_ }).Count
        }
    }
}
