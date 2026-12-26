<#
    What the commands of the registry values of a GPO share: Get-, Set- and Remove-GPRegistryValue
    (Registry.pol, the policies), Get-, Set- and Remove-GPPrefRegistryValue (Registry.xml, the
    preferences: PSGPOGpoPrefRegistry.ps1). A key as it is written, the data of a value from what a
    script gives, and the changes of a Registry.pol.
#>

# The hives by their short name: the name of Windows and the one of [Microsoft.Win32.RegistryHive].
$script:PSGPORegistryHives = [ordered]@{
    HKLM = @{ Name = 'HKEY_LOCAL_MACHINE'; Hive = 'LocalMachine' }
    HKCU = @{ Name = 'HKEY_CURRENT_USER'; Hive = 'CurrentUser' }
    HKCR = @{ Name = 'HKEY_CLASSES_ROOT'; Hive = 'ClassesRoot' }
    HKU = @{ Name = 'HKEY_USERS'; Hive = 'Users' }
    HKCC = @{ Name = 'HKEY_CURRENT_CONFIG'; Hive = 'CurrentConfig' }
}

# A registry key as -Key gives it: HKLM\..., HKEY_LOCAL_MACHINE\..., HKLM:\... or Registry::HKLM\... .
# Hive (LocalMachine), HiveName (HKEY_LOCAL_MACHINE), KeyPath (without the hive), FullKeyPath. Throws
# what a user reads.
function ConvertTo-PSGPORegistryKey {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Key,
        # The hives of the policies only: HKLM and HKCU
        [switch]$PolicyOnly,
        # HKLM alone is accepted: to read what it has
        [switch]$AllowRoot
    )

    $text = $Key.Trim() -replace '^(?:Microsoft\.PowerShell\.Core\\)?Registry::', ''
    $first, $rest = $text -split '\\', 2
    $first = $first.TrimEnd(':')
    $short = @($script:PSGPORegistryHives.Keys | Where-Object { $_ -eq $first -or $script:PSGPORegistryHives[$_].Name -eq $first })[0]
    if (-not $short -or ($PolicyOnly -and $short -notin 'HKLM', 'HKCU')) {
        $hives = @($script:PSGPORegistryHives.Keys | Where-Object { -not $PolicyOnly -or $_ -in 'HKLM', 'HKCU' } | ForEach-Object { "$_ ($($script:PSGPORegistryHives[$_].Name))" })
        throw "The registry key '$Key' must begin with $($hives -join ' or ')."
    }
    $path = @("$rest" -split '\\' | Where-Object { $_ -ne '' }) -join '\'
    if (-not $path -and -not $AllowRoot) { throw "Give a key of $first, not the hive itself: '$Key'." }
    $hive = $script:PSGPORegistryHives[$short]
    [pscustomobject]@{
        Hive = $hive.Hive
        HiveName = $hive.Name
        KeyPath = $path
        FullKeyPath = $(if ($path) { "$($hive.Name)\$path" } else { $hive.Name })
    }
}

# '(default)', as regedit shows it, and an empty name are the default value of a key.
function ConvertTo-PSGPORegistryValueName {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [AllowEmptyString()] [string]$Name)

    if ($Name -eq '(default)') { '' } else { "$Name" }
}

# The number of a DWORD or a QWORD from what a script gives: a number, its text, 0x1F; a negative one
# is what its bits are (-1: 0xFFFFFFFF), as [Microsoft.Win32.Registry] does.
function ConvertTo-PSGPORegistryNumber {
    [CmdletBinding()]
    [OutputType([uint64])]
    param(
        [AllowNull()] $Value,
        [Parameter(Mandatory)] [ValidateSet(32, 64)] [int]$Bits
    )

    $kind = if ($Bits -eq 32) { 'DWord' } else { 'QWord' }
    $number = [System.Numerics.BigInteger]::Zero
    $text = if ($Value -is [enum]) { $Value.ToString('d') } elseif ($Value -is [bool]) { "$([int]$Value)" } elseif ($null -eq $Value) { '' } else { [string]::Format([cultureinfo]::InvariantCulture, '{0}', $Value).Trim() }
    $isNumber = if ($text -match '^0x([0-9A-Fa-f]+)$') { [System.Numerics.BigInteger]::TryParse("0$($Matches[1])", [System.Globalization.NumberStyles]::AllowHexSpecifier, [cultureinfo]::InvariantCulture, [ref]$number) }
        else { [System.Numerics.BigInteger]::TryParse($text, [System.Globalization.NumberStyles]::AllowLeadingSign, [cultureinfo]::InvariantCulture, [ref]$number) }
    $limit = [System.Numerics.BigInteger]::Pow(2, $Bits)
    if (-not $isNumber -or $number -ge $limit -or $number -lt - ($limit / 2)) { throw "'$Value' is not a value of the type $kind." }
    if ($number -lt 0) { $number += $limit }
    [uint64]$number
}

# The data of a registry value of a type from what -Value gives: a string, strings (MultiString), a
# number (DWord as UInt32, QWord as UInt64) or bytes (Binary, given as bytes or as 01 AF FF).
function ConvertTo-PSGPORegistryData {
    [CmdletBinding()]
    param(
        [AllowNull()] $Value,
        [Parameter(Mandatory)] [Microsoft.Win32.RegistryValueKind]$Type
    )

    if ($Value -is [psobject]) { $Value = $Value.PSObject.BaseObject }
    $isList = $Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]
    if ($isList) { $Value = @($Value | ForEach-Object { if ($_ -is [psobject]) { $_.PSObject.BaseObject } else { $_ } }) }
    if ($isList -and $Type -notin 'MultiString', 'Binary') {
        if ($Value.Count -ne 1) { throw "A value of the type $Type has one value, not $($Value.Count)." }
        $Value = $Value[0]
    }
    switch ("$Type") {
        { $_ -in 'String', 'ExpandString' } { return "$Value" }
        'MultiString' { return , [string[]]@($Value | ForEach-Object { "$_" }) }
        'DWord' { return [uint32](ConvertTo-PSGPORegistryNumber -Value $Value -Bits 32) }
        'QWord' { return [uint64](ConvertTo-PSGPORegistryNumber -Value $Value -Bits 64) }
        'Binary' {
            if ($Value -is [string]) {
                $hex = $Value -replace '^0x', '' -replace '[\s,-]', ''
                if ($hex.Length % 2 -or $hex -notmatch '^[0-9A-Fa-f]*$') { throw "'$Value' is not a value of the type Binary: give bytes, or their hexadecimal digits." }
                return , [byte[]][Convert]::FromHexString($hex)
            }
            try { return , [byte[]]@($Value | Where-Object { $null -ne $_ }) } catch { throw "A value of the type Binary is made of bytes, from 0 to 255: $($_.Exception.GetBaseException().Message)" }
        }
    }
    throw "The registry type $Type cannot be written: String, ExpandString, Binary, DWord, MultiString or QWord."
}

# The values as [Microsoft.Win32.Registry], and so Microsoft, gives them: a signed number.
function ConvertFrom-PSGPORegistryData {
    [CmdletBinding()]
    param([AllowNull()] $Data)

    if ($Data -is [uint32]) { return [BitConverter]::ToInt32([BitConverter]::GetBytes($Data), 0) }
    if ($Data -is [uint64]) { return [BitConverter]::ToInt64([BitConverter]::GetBytes($Data), 0) }
    , $Data
}

# The entry of Registry.pol that sets a value.
function ConvertTo-PSGPOPolicyEntry {
    [CmdletBinding()]
    [OutputType([GPOToolsPolEntry])]
    param(
        [Parameter(Mandatory)] [string]$Key,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$ValueName,
        [Parameter(Mandatory)] [Microsoft.Win32.RegistryValueKind]$Type,
        [AllowNull()] $Value
    )

    $data = ConvertTo-PSGPORegistryData -Value $Value -Type $Type
    if ($Type -eq 'Binary') { return [GPOToolsPolEntry]::new($Key, $ValueName, [GPOToolsPolType]::Binary, [byte[]]$data) }
    [GPOToolsPolEntry]::FromRegistryValue([GPOToolsRegistryValue]::new($Key, $ValueName, [GPOToolsRegistryValueType]"$Type", $data))
}

# Puts an entry in a Registry.pol: in place of the one of the same value, set or deleted, else after
# the entries of its key, else at the end.
function Set-PSGPOPolicyEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsRegistryPol]$Policy,
        [Parameter(Mandatory)] [GPOToolsPolEntry]$Entry
    )

    $position = -1
    for ($i = $Policy.Entries.Count - 1; $i -ge 0; $i--) {
        $existing = $Policy.Entries[$i]
        if ($existing.Key -ne $Entry.Key) { continue }
        if ($position -lt 0) { $position = $i + 1 }
        if (-not $existing.IsDeleteAllValues() -and $existing.GetTargetValueName() -eq $Entry.GetTargetValueName()) {
            $Policy.Entries.RemoveAt($i)
            $position = $i
        }
    }
    if ($position -lt 0) { $position = $Policy.Entries.Count }
    $Policy.Entries.Insert($position, $Entry)
}

# "Delete all the values of the key first" of a list, or of a key that is disabled: before the other
# entries of the key, which are set after it; $Delete $false takes it away.
function Set-PSGPOPolicyKeyDeletion {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsRegistryPol]$Policy,
        [Parameter(Mandatory)] [string]$Key,
        [Parameter(Mandatory)] [bool]$Delete
    )

    [void]$Policy.Entries.RemoveAll([Predicate[GPOToolsPolEntry]] { param($Entry) $Entry.Key -eq $Key -and $Entry.IsDeleteAllValues() })
    if (-not $Delete) { return }
    $position = $Policy.Entries.FindIndex([Predicate[GPOToolsPolEntry]] { param($Entry) $Entry.Key -eq $Key })
    if ($position -lt 0) { $position = $Policy.Entries.Count }
    $Policy.Entries.Insert($position, [GPOToolsPolEntry]::FromRegistryValue([GPOToolsRegistryValue]::new($Key, '', [GPOToolsRegistryValueType]::DeleteAllValues, $null)))
}

# Sets a list of values in a Registry.pol, as a list of an ADMX: named by a prefix and their number
# (Site1, Site2...; 1, 2... with an empty prefix), or each by its own text ($Prefix $null). The values
# of the list of before are replaced; without -Additive the client deletes those of its key first.
function Set-PSGPOPolicyList {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsRegistryPol]$Policy,
        [Parameter(Mandatory)] [string]$Key,
        [AllowNull()] $Prefix,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [AllowEmptyString()] [string[]]$Value,
        [Parameter(Mandatory)] [Microsoft.Win32.RegistryValueKind]$Type,
        [switch]$Additive
    )

    $isMember = {
        param($Entry)
        if ($Entry.Key -ne $Key -or $Entry.IsDeleteAllValues()) { return $false }
        $name = $Entry.GetTargetValueName()
        if ($null -ne $Prefix) { return $name -match "^$([regex]::Escape("$Prefix"))\d+$" }
        -not $Entry.IsDelete() -and $Entry.Type -in 'String', 'ExpandString' -and $name -ceq $Entry.GetValue()
    }
    [void]$Policy.Entries.RemoveAll([Predicate[GPOToolsPolEntry]]$isMember)
    $number = 0
    foreach ($text in $Value) {
        $number++
        $name = if ($null -ne $Prefix) { "$Prefix$number" } else { $text }
        Set-PSGPOPolicyEntry -Policy $Policy -Entry (ConvertTo-PSGPOPolicyEntry -Key $Key -ValueName $name -Type $Type -Value $text)
    }
    Set-PSGPOPolicyKeyDeletion -Policy $Policy -Key $Key -Delete (-not $Additive)
}

# The direct subkeys of a key among keys: those that have something, or under which something has.
function Get-PSGPORegistrySubKey {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Key,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [AllowEmptyString()] [string[]]$Among
    )

    $start = if ($Key) { "$Key\" } else { '' }
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($path in $Among) {
        if (-not $path -or -not $path.StartsWith($start, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
        $child = $path.Substring(0, $start.Length) + ($path.Substring($start.Length) -split '\\')[0]
        if ($child.Length -gt $start.Length -and $seen.Add($child)) { $child }
    }
}

# A key with nothing but subkeys, as Get-GPRegistryValue and Get-GPPrefRegistryValue give it.
function New-PSGPORegistryKeyItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Key,
        [Parameter(Mandatory)] [string]$KeyPath,
        [Parameter(Mandatory)] [string]$TypeName
    )

    $item = [pscustomobject]@{ KeyPath = $KeyPath; FullKeyPath = "$($Key.HiveName)\$KeyPath"; Hive = [Microsoft.Win32.RegistryHive]$Key.Hive }
    $item.PSObject.TypeNames.Insert(0, 'Microsoft.GroupPolicy.RegistryItem')
    $item.PSObject.TypeNames.Insert(0, $TypeName)
    $item
}

# The setting of an entry of Registry.pol, as Get-GPRegistryValue gives it. The one that deletes all
# the values of its key has no name, no type and no value.
function ConvertTo-PSGPOPolicySetting {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Key,
        [Parameter(Mandatory)] [GPOToolsPolEntry]$Entry
    )

    $item = [ordered]@{ KeyPath = $Entry.Key; FullKeyPath = "$($Key.HiveName)\$($Entry.Key)"; Hive = [Microsoft.Win32.RegistryHive]$Key.Hive }
    if ($Entry.IsDeleteAllValues()) {
        $item.PolicyState = 'Delete'
        $item.HasValue = $false
    } else {
        $item.PolicyState = if ($Entry.IsDelete()) { 'Delete' } else { 'Set' }
        $item.Value = if ($Entry.IsDelete()) { $null } else { ConvertFrom-PSGPORegistryData -Data $Entry.GetValue() }
        $kind = "$($Entry.Type)" -as [Microsoft.Win32.RegistryValueKind]
        $item.Type = if ($null -eq $kind) { [Microsoft.Win32.RegistryValueKind]::Unknown } else { $kind }
        $item.ValueName = $Entry.GetTargetValueName()
        $item.HasValue = $true
    }
    $object = [pscustomobject]$item
    $object.PSObject.TypeNames.Insert(0, 'Microsoft.GroupPolicy.PolicyRegistrySetting')
    $object.PSObject.TypeNames.Insert(0, 'PSGPOPolicyRegistrySetting')
    $object
}

# The Registry.pol of a GPO for a hive: @{ Policy; Scope }.
function Read-PSGPOGpoPolicy {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [ValidateSet('LocalMachine', 'CurrentUser')] [string]$Hive
    )

    $scope = if ($Hive -eq 'LocalMachine') { 'Machine' } else { 'User' }
    @{ Scope = $scope; Policy = [GPOToolsRegistryPol]::Parse($Directory.ReadPolicyFile($Gpo, $scope)) }
}

# What a command says it found for a value or a key it was asked: the error, not terminating.
function New-PSGPORegistryNotFoundError {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] $Key,
        [AllowNull()] $ValueName,
        [string]$What = 'registry-based policy setting'
    )

    $path = if ($null -ne $ValueName) { "$($Key.FullKeyPath):$(if ($ValueName) { $ValueName } else { '(default)' })" } else { $Key.FullKeyPath }
    New-PSGPOGpoError -Message "The GPO '$($Gpo.DisplayName)' has no $What for $path." -Id 'GpoRegistryValueNotFound' -Category ObjectNotFound -Target $path
}
