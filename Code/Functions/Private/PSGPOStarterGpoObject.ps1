<#
    The Starter GPOs as the commands of the GroupPolicy module of Microsoft give them, from those HGPM
    reads (Get-PSGPOStarterGpoData). A Starter GPO has no object in the directory: its folder only.
#>

# A Starter GPO by its GUID or its exact name, without its case: @{ StarterGpo; Error }.
function Find-PSGPOStarterGpo {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Nullable[guid]]$Guid,
        [AllowEmptyString()] [string]$Name
    )

    $id = [guid]::Empty
    if (-not $Guid -and [guid]::TryParse($Name, [ref]$id)) { $Guid = $id }
    $all = @(Get-PSGPOStarterGpoData -Directory $Directory)
    $found = @(if ($Guid) { $all | Where-Object { $_.Id -eq $Guid } } else { $all | Where-Object { [string]::Equals($_.DisplayName, $Name, [System.StringComparison]::OrdinalIgnoreCase) } })
    if ($found.Count -eq 1) { return @{ StarterGpo = $found[0]; Error = $null } }
    $what = if ($Guid) { "with the ID {$Guid}" } else { "'$Name'" }
    $problem = if ($found.Count) {
        New-PSGPOGpoError -Message "$($found.Count) Starter GPOs are named '$Name' in the domain $($Directory.DomainName): give the GUID of one of them." -Id 'StarterGpoNameNotUnique' -Category InvalidArgument -Target $Name
    } else {
        New-PSGPOGpoError -Message "The Starter GPO $what was not found in the domain $($Directory.DomainName)." -Id $(if ($Guid) { 'StarterGpoWithIdNotFound' } else { 'StarterGpoWithNameNotFound' }) -Category ObjectNotFound -Target $(if ($Guid) { $Guid } else { $Name })
    }
    @{ StarterGpo = $null; Error = $problem }
}

# The object of Get-GPStarterGPO for a Starter GPO of HGPM.
function ConvertTo-PSGPOStarterGpo {
    [CmdletBinding()]
    [OutputType('PSGPOStarterGpo')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] $StarterGpo
    )

    if ($StarterGpo.Problem) { Write-Warning $StarterGpo.Problem }
    $object = [PSGPOStarterGpo]::new()
    $object.Directory = $Directory
    $object.Source = $StarterGpo
    $object.Id = $StarterGpo.Id
    foreach ($name in 'DisplayName', 'Author', 'Description', 'Product') { $object.$name = $StarterGpo.$name }
    $object.UserVersion = [int]$StarterGpo.UserVersion
    $object.ComputerVersion = [int]$StarterGpo.ComputerVersion
    $object.StarterGpoType = $StarterGpo.Type
    $object.StarterGpoVersion = '1.0'
    $object.PSObject.TypeNames.Insert(1, 'Microsoft.GroupPolicy.StarterGpo')
    $object
}

# The owner and the dates of the folder of a Starter GPO in SYSVOL: Owner, Created, Modified, $null for
# what cannot be read.
function Read-PSGPOStarterGpoFolder {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [guid]$Id
    )

    $result = [pscustomobject]@{ Owner = $null; Created = $null; Modified = $null }
    if ($Directory -isnot [GPOToolsLdapDirectory]) { return $result }
    $path = "$($Directory.DomainName)\StarterGPOs\{$($Id.ToString().ToUpperInvariant())}"
    try {
        $owner = (Get-PSGPOSysvolItemAcl -Directory $Directory -Share 'SYSVOL' -Path $path).Owner
        if ($owner) { $result.Owner = (Get-PSGPOGpoAccount -Directory $Directory -Sid $owner)[$owner].QualifiedName }
    } catch { Write-Verbose "The owner of the Starter GPO {$Id} is not read: $($_.Exception.GetBaseException().Message)" }
    try {
        if ($IsWindows) {
            Use-PSGPOSysvolCredential -Directory $Directory -Share 'SYSVOL'
            $item = Get-Item -LiteralPath "\\$($Directory.Server)\SYSVOL\$path" -Force -ErrorAction Stop
            $result.Created = $item.CreationTime
            $result.Modified = $item.LastWriteTime
        } else {
            Assert-PSGPOKerberosOnly -Directory $Directory
            # smbclient gives the dates in the language of the session, but in this order: Fri Oct  9 10:11:12 2026 CEST
            foreach ($line in @(Invoke-PSGPOSmbClient -Server $Directory.Server -Share 'SYSVOL' -Command "allinfo ""$path""")) {
                if ("$line" -notmatch '^(create_time|write_time):\s+\S+\s+(\S+)\s+(\d+)\s+(\d\d:\d\d:\d\d)\s+(\d{4})') { continue }
                $date = [datetime]::MinValue
                if (-not [datetime]::TryParseExact("$($Matches[2]) $($Matches[3]) $($Matches[4]) $($Matches[5])", 'MMM d HH:mm:ss yyyy', [cultureinfo]::InvariantCulture, 'AssumeLocal', [ref]$date)) { continue }
                if ($Matches[1] -eq 'create_time') { $result.Created = $date } else { $result.Modified = $date }
            }
        }
    } catch { Write-Verbose "The dates of the Starter GPO {$Id} are not read: $($_.Exception.GetBaseException().Message)" }
    $result
}
