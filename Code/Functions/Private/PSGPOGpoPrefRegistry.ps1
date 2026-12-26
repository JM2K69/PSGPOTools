<#
    What Get-, Set- and Remove-GPPrefRegistryValue share: the items of the Registry preferences of a
    GPO (Registry.xml), read and written by the code of the preferences of HGPM, with the values,
    the types and the order of the commands of Microsoft.
#>

# The types of the items by [Microsoft.Win32.RegistryValueKind].
$script:PSGPOPreferenceRegistryTypes = @{
    String = 'REG_SZ'; ExpandString = 'REG_EXPAND_SZ'; MultiString = 'REG_MULTI_SZ'; DWord = 'REG_DWORD'; QWord = 'REG_QWORD'; Binary = 'REG_BINARY'
}

# The Registry preferences of a GPO for -Context: File, Scope, Extension and Items, in their order,
# those of the collections too. File is $null, and created with -Create, when the GPO has none.
function Read-PSGPOGpoPrefRegistry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        [Parameter(Mandatory)] [ValidateSet('User', 'Computer')] [string]$Context,
        [switch]$Create
    )

    $extension = Get-PSGPOPreferenceExtension -Id Registry
    $scope = if ($Context -eq 'Computer') { 'Machine' } else { 'User' }
    $bytes = $Directory.ReadPreferenceFile($Gpo, $scope, $extension.Path)
    $file = if ($bytes -and $bytes.Length) { [GPOToolsPreferenceFile]::Parse($bytes) } elseif ($Create) { [GPOToolsPreferenceFile]::Create($extension.Root, $extension.RootClsid) }
    $items = if ($file) { @(Get-PSGPOPreferenceItem -File $file -Extension $extension | Where-Object ElementName -EQ 'Registry') } else { @() }
    [pscustomobject]@{ File = $file; Scope = $scope; Extension = $extension; Items = @($items) }
}

# Writes them back: the version of the GPO and its client-side extensions follow.
function Write-PSGPOGpoPrefRegistry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [GPOToolsGpo]$Gpo,
        # Of Read-PSGPOGpoPrefRegistry
        [Parameter(Mandatory)] $Preference
    )

    $extension = $Preference.Extension
    $Directory.WritePreferenceFile($Gpo, $Preference.Scope, $extension.Path, $Preference.File.ToBytes(), $extension.Cse, $extension.Tool)
}

# What an item is about: Hive (HKEY_LOCAL_MACHINE), KeyPath and ValueName, $null for the key only.
function Get-PSGPOPrefRegistryTarget {
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Item)

    $name = "$($Item.Properties['name'])"
    [pscustomobject]@{
        HiveName = "$($Item.Properties['hive'])"
        KeyPath = @("$($Item.Properties['key'])" -split '\\' | Where-Object { $_ -ne '' }) -join '\'
        ValueName = $(if ($name) { $name } elseif ($Item.Properties['default'] -eq '1') { '' } else { $null })
    }
}

# The items of a key ($ValueName $null: the key itself and its values), or of one of its values, as
# @{ Item; Target; Order }.
function Select-PSGPOPrefRegistryItem {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Item,
        [Parameter(Mandatory)] $Key,
        [AllowNull()] $ValueName
    )

    $order = 0
    foreach ($one in $Item) {
        $order++
        $target = Get-PSGPOPrefRegistryTarget -Item $one
        if ($target.HiveName -ne $Key.HiveName -or $target.KeyPath -ne $Key.KeyPath) { continue }
        if ($null -ne $ValueName -and ($null -eq $target.ValueName -or $target.ValueName -ne $ValueName)) { continue }
        [pscustomobject]@{ Item = $one; Target = $target; Order = $order }
    }
}

# The data of an item as a script reads it: numbers and bytes are hexadecimal in the file.
function Get-PSGPOPrefRegistryData {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Item,
        [Parameter(Mandatory)] [string]$Type
    )

    $text = "$($Item.Properties['value'])"
    switch ($Type) {
        'MultiString' {
            $lines = @($Item.Element.SelectNodes('Properties/Values/Value') | ForEach-Object { $_.InnerText })
            return , [string[]]$(if ($lines.Count) { $lines } elseif ($text) { @($text) } else { @() })
        }
        { $_ -in 'DWord', 'QWord', 'Binary' } {
            # What cannot be read is given as it is written.
            try {
                if ($Type -eq 'Binary') { return , [byte[]](ConvertTo-PSGPORegistryData -Value $text -Type Binary) }
                return ConvertFrom-PSGPORegistryData -Data (ConvertTo-PSGPORegistryData -Value "0x$(if ($text) { $text -replace '^0x', '' } else { '0' })" -Type $Type)
            } catch { return $text }
        }
    }
    $text
}

# The object of Get-GPPrefRegistryValue for an item: a key only has no value, no type and no name.
function ConvertTo-PSGPOPrefRegistrySetting {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Key,
        # Of Select-PSGPOPrefRegistryItem
        [Parameter(Mandatory)] $Selected
    )

    $source = $Selected.Item
    $byAncestor = $false
    for ($parent = $source.Element.ParentNode; $parent -is [System.Xml.XmlElement]; $parent = $parent.ParentNode) { if ($parent.GetAttribute('disabled') -eq '1') { $byAncestor = $true } }
    $item = [ordered]@{
        KeyPath = $Selected.Target.KeyPath
        FullKeyPath = "$($Key.HiveName)\$($Selected.Target.KeyPath)"
        Hive = [Microsoft.Win32.RegistryHive]$Key.Hive
        # Update when the file says nothing, as the clients do.
        Action = $(if ($source.Action) { $script:PSGPOPreferenceActions[$source.Action] } else { 'Update' })
        Order = $Selected.Order
        DisabledDirectly = $source.Disabled
        DisabledByAncestor = $byAncestor
    }
    if ($null -ne $Selected.Target.ValueName) {
        $type = "$($source.Properties['type'])"
        $kind = @($script:PSGPOPreferenceRegistryTypes.Keys | Where-Object { $script:PSGPOPreferenceRegistryTypes[$_] -eq $type })[0]
        $item.Value = if ($kind) { Get-PSGPOPrefRegistryData -Item $source -Type $kind } else { "$($source.Properties['value'])" }
        $item.Type = if ($kind) { [Microsoft.Win32.RegistryValueKind]$kind } else { [Microsoft.Win32.RegistryValueKind]::Unknown }
        $item.ValueName = $Selected.Target.ValueName
    }
    $item.HasValue = $null -ne $Selected.Target.ValueName
    # Its identity in the file: what Remove-GPPrefRegistryValue deletes when it is given this object.
    $item.Uid = $source.Uid
    $object = [pscustomobject]$item
    $object.PSObject.TypeNames.Insert(0, 'Microsoft.GroupPolicy.PreferenceRegistrySetting')
    $object.PSObject.TypeNames.Insert(0, 'PSGPOPreferenceRegistrySetting')
    $object
}

# Adds an item to the file; $Order its place among the items, the last one by default or when it is
# beyond. In a collection an item gets its targeting: the new one goes before the collection.
function Add-PSGPOPrefRegistryItem {
    [CmdletBinding()]
    param(
        # Of Read-PSGPOGpoPrefRegistry
        [Parameter(Mandatory)] $Preference,
        [Parameter(Mandatory)] $Key,
        # $null for the key only, '' for its default value
        [AllowNull()] $ValueName,
        [Parameter(Mandatory)] [ValidateSet('Create', 'Replace', 'Update', 'Delete')] [string]$Action,
        [Nullable[Microsoft.Win32.RegistryValueKind]]$Type,
        [AllowNull()] $Value,
        [int]$Order = 0,
        [switch]$Disabled
    )

    $values = [ordered]@{ action = $Action.Substring(0, 1).ToUpperInvariant(); hive = $Key.HiveName; key = $Key.KeyPath; name = "$ValueName"; type = ''; value = ''; default = '0' }
    if ($null -ne $ValueName -and $ValueName -eq '') { $values.default = '1' }
    $data = $null
    if ($null -ne $ValueName -and $null -ne $Type) {
        $data = ConvertTo-PSGPORegistryData -Value $Value -Type $Type
        $values.type = $script:PSGPOPreferenceRegistryTypes["$Type"]
        $values.value = switch ("$Type") {
            'DWord' { $data.ToString('X8') }
            'QWord' { $data.ToString('X16') }
            'Binary' { [Convert]::ToHexString($data) }
            'MultiString' { $data -join ' ' }
            default { $data }
        }
    }
    $kind = @($Preference.Extension.Items | Where-Object Element -EQ 'Registry')[0]
    $element = New-PSGPOPreferenceItem -File $Preference.File -Type $kind -Values $values
    if ($values.default -eq '1') { foreach ($attribute in 'name', 'status') { $element.SetAttribute($attribute, '(Default)') } }
    if ("$Type" -eq 'MultiString') {
        $document = $element.OwnerDocument
        $list = $document.CreateElement('Values')
        foreach ($text in $data) {
            $line = $document.CreateElement('Value')
            $line.InnerText = $text
            [void]$list.AppendChild($line)
        }
        [void]$element.SelectSingleNode('Properties').AppendChild($list)
    }
    if ($Disabled) { $element.SetAttribute('disabled', '1') }
    if ($Order -and $Order -le $Preference.Items.Count) {
        $root = $Preference.File.GetRoot()
        $next = $Preference.Items[$Order - 1].Element
        while (-not [object]::ReferenceEquals($next.ParentNode, $root)) { $next = $next.ParentNode }
        [void]$root.InsertBefore($element, $next)
    }
}

# The object of the pipeline a command is given, when it is a setting of one of these commands:
# $null for a GPO, or when nothing comes from the pipeline ($_ would be the one of the caller).
function Get-PSGPOPipedRegistrySetting {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [System.Management.Automation.PSCmdlet]$Cmdlet,
        [AllowNull()] $InputObject,
        [Parameter(Mandatory)] [string[]]$TypeName
    )

    if (-not $Cmdlet.MyInvocation.ExpectingInput -or $null -eq $InputObject) { return }
    if (@($InputObject.PSObject.TypeNames | Where-Object { $_ -in $TypeName }).Count) { $InputObject }
}
