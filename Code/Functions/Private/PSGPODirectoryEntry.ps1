<#
    The directory read as LDAP entries (GPOToolsDirectoryEntry), whatever their class and partition:
    over LDAP, a search of the domain controller; in memory, the entries the directory keeps (its
    configuration partition: the sites, made from the JSON description), searched as a domain
    controller would (GPOToolsLdapFilter). And the naming contexts of the forest, as the rootDSE says
    them.
#>

# The time the entries made in memory say they were created.
$script:PSGPOMemoryEntryTime = '20261001080000.0Z'

# An entry from its DN and its attributes (each a value or several: texts, numbers, byte arrays);
# its name and class from them.
function New-PSGPODirectoryEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object in memory, made.')]
    [OutputType([GPOToolsDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [System.Collections.IDictionary]$Attributes = @{}
    )

    $entry = [GPOToolsDirectoryEntry]::new()
    $entry.DistinguishedName = $DistinguishedName
    foreach ($name in $Attributes.Keys) {
        $values = [System.Collections.Generic.List[object]]::new()
        $value = $Attributes[$name]
        # A byte array is one value, not a list of numbers.
        if ($value -is [byte[]]) { $values.Add($value) }
        else {
            # Not through $(): it would unroll a byte array into numbers.
            foreach ($each in @($value)) {
                if ($each -is [byte[]]) { $values.Add($each) }
                elseif ($null -ne $each -and "$each" -ne '') { $values.Add("$each") }
            }
        }
        if ($values.Count) { $entry.Attributes["$name"] = $values.ToArray() }
    }
    $entry.UpdateIdentity()
    $entry
}

# A search entry of Invoke-PSGPOLdapSearch as an entry of the directory.
function ConvertTo-PSGPODirectoryEntry {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectoryEntry])]
    param([Parameter(Mandatory)] $Entry)

    $converted = [GPOToolsDirectoryEntry]::new()
    $converted.DistinguishedName = $Entry.DistinguishedName
    foreach ($name in @($Entry.Attributes.Keys)) { $converted.Attributes["$name"] = [object[]]@($Entry.Attributes[$name]) }
    $converted.UpdateIdentity()
    $converted
}

# The entries of a directory in memory below $SearchBase, as a domain controller searches them:
# Base (the entry itself), OneLevel (its children), Subtree (it and all below it), in the naming
# context of the base only; those $Filter matches; with the attributes asked (* or none: all of
# them). The entries of its configuration and schema, and its containers and objects as entries of
# its domain. Copies: changing them changes nothing.
function Search-PSGPOMemoryEntry {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$SearchBase,
        [ValidateSet('Base', 'OneLevel', 'Subtree')] [string]$Scope = 'Subtree',
        [string]$Filter = '(objectClass=*)',
        [AllowEmptyCollection()] [string[]]$Attribute = @()
    )

    $parsed = [GPOToolsLdapFilter]::Parse($(if ($Filter) { $Filter } else { '(objectClass=*)' }))
    $all = -not @($Attribute | Where-Object { $_ -and $_ -ne '*' }).Count
    $wanted = [System.Collections.Generic.HashSet[string]]::new([string[]]@($Attribute | Where-Object { $_ }), [System.StringComparer]::OrdinalIgnoreCase)
    $contexts = Get-PSGPOMemoryNamingContext -Directory $Directory
    # The naming context of a DN: the longest one it ends with.
    $heads = @($contexts.All | Sort-Object Length -Descending)
    $contextOf = { param([string]$Dn) foreach ($head in $heads) { if ([string]::Equals($Dn, $head, [System.StringComparison]::OrdinalIgnoreCase) -or $Dn.EndsWith(",$head", [System.StringComparison]::OrdinalIgnoreCase)) { return $head } } '' }
    $baseContext = & $contextOf $SearchBase
    # The schema and the heads of the application partitions, made when they are first searched:
    # the sample imports faster without them.
    if ($baseContext -and $baseContext -ne $contexts.Default -and $baseContext -ne $contexts.Configuration) { Initialize-PSGPOMemoryPartitionEntry -Directory $Directory -NamingContext $baseContext }
    # The containers and the objects of the domain, by DN: entries made of their attributes when
    # they are in scope.
    $domainNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    if ($Directory.GetRootContainer() -and $baseContext -eq $contexts.Default) {
        foreach ($container in $Directory.GetContainers()) { $null = $domainNames.Add($container.DistinguishedName) }
        foreach ($list in @(if ($Directory.MemoryObjects) { $Directory.MemoryObjects.Values })) { foreach ($object in $list) { $null = $domainNames.Add($object.DistinguishedName) } }
    }
    $stored = if ($null -ne $Directory.MemoryEntries) { $Directory.MemoryEntries } else { @{} }
    if (-not $stored.ContainsKey($SearchBase) -and -not $domainNames.Contains($SearchBase)) { throw "$SearchBase is not in the directory." }
    $suffix = ",$SearchBase"
    $names = @($stored.Keys) + @($domainNames | Where-Object { -not $stored.ContainsKey($_) })
    foreach ($dn in $names) {
        $inScope = switch ($Scope) {
            'Base' { [string]::Equals($dn, $SearchBase, [System.StringComparison]::OrdinalIgnoreCase) }
            'OneLevel' { [string]::Equals([GPOToolsDirectory]::GetParentDistinguishedName($dn), $SearchBase, [System.StringComparison]::OrdinalIgnoreCase) }
            default { [string]::Equals($dn, $SearchBase, [System.StringComparison]::OrdinalIgnoreCase) -or $dn.EndsWith($suffix, [System.StringComparison]::OrdinalIgnoreCase) }
        }
        if (-not $inScope) { continue }
        # Another naming context below the base (the configuration below the domain): not searched.
        if ((& $contextOf $dn) -ne $baseContext) { continue }
        $entry = if ($stored.ContainsKey($dn)) { $stored[$dn] } else { New-PSGPODirectoryEntry -DistinguishedName $dn -Attributes $Directory.LoadAttributes($dn) }
        if (-not $parsed.Test($entry.Attributes)) { continue }
        $copy = [GPOToolsDirectoryEntry]::new()
        $copy.DistinguishedName = $entry.DistinguishedName
        foreach ($name in $entry.Attributes.Keys) {
            if ($all -or $wanted.Contains($name)) { $copy.Attributes[$name] = [object[]]@($entry.Attributes[$name]) }
        }
        # As a domain controller gives it: its class only when objectClass was asked for.
        $copy.UpdateIdentity()
        $copy
    }
}

# A naming context of a directory in memory, made once, when it is first searched: the schema
# (its head, dMD, and an entry by class and by attribute HMAD knows: classSchema, attributeSchema,
# named by their LDAP name), the head of an application partition (DomainDnsZones, ForestDnsZones)
# and its MicrosoftDNS container.
function Initialize-PSGPOMemoryPartitionEntry {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$NamingContext)

    if ($null -ne $Directory.MemoryEntries -and $Directory.MemoryEntries.ContainsKey($NamingContext)) { return }
    $schema = (Get-PSGPOMemoryNamingContext -Directory $Directory).Schema
    if (-not [string]::Equals($NamingContext, $schema, [System.StringComparison]::OrdinalIgnoreCase)) {
        $null = Add-PSGPOMemoryEntry -Directory $Directory -DistinguishedName $NamingContext -Attributes ([ordered]@{ objectClass = @('top', 'domain', 'domainDNS'); instanceType = '5' })
        $null = Add-PSGPOMemoryEntry -Directory $Directory -DistinguishedName "CN=MicrosoftDNS,$NamingContext" -Attributes ([ordered]@{ objectClass = @('top', 'container'); showInAdvancedViewOnly = 'TRUE' })
        return
    }
    $null = Add-PSGPOMemoryEntry -Directory $Directory -DistinguishedName $schema -Attributes ([ordered]@{ objectClass = @('top', 'dMD'); instanceType = '13' })
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($line in $script:PSGPOSchemaGuidTable) {
        $guid, $kind, $name = "$line" -split '\|', 3
        if ($kind -notin 'Class', 'Attribute' -or -not $seen.Add($name)) { continue }
        $class = if ($kind -eq 'Class') { 'classSchema' } else { 'attributeSchema' }
        $null = Add-PSGPOMemoryEntry -Directory $Directory -DistinguishedName "CN=$([GPOToolsDirectory]::EscapeRdnValue($name)),$schema" -Attributes ([ordered]@{
                objectClass = @('top', $class); lDAPDisplayName = $name; schemaIDGUID = ([guid]$guid).ToByteArray()
            })
    }
}

# The entries of a search of the domain controller of a directory; those in $BinaryAttribute read
# as bytes. Nothing when the search base is not there and -AllowMissing.
function Search-PSGPOLdapEntry {
    [CmdletBinding()]
    [OutputType([GPOToolsDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$SearchBase,
        [ValidateSet('Base', 'OneLevel', 'Subtree')] [string]$Scope = 'Subtree',
        [string]$Filter = '(objectClass=*)',
        [AllowEmptyCollection()] [string[]]$Attribute = @(),
        [AllowEmptyCollection()] [string[]]$BinaryAttribute = @(),
        [switch]$AllowMissing
    )

    $names = @($Attribute | Where-Object { $_ })
    if (-not $names.Count) { $names = @('*') }
    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        foreach ($entry in @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $SearchBase -Scope $Scope -Filter $(if ($Filter) { $Filter } else { '(objectClass=*)' }) `
                    -Attribute $names -BinaryAttribute @($BinaryAttribute | Where-Object { $_ }) -AllowMissing:$AllowMissing)) {
            if ($entry) { ConvertTo-PSGPODirectoryEntry -Entry $entry }
        }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The search of $SearchBase ($Scope, $Filter) failed on $($Directory.Server)." -ErrorRecord $_
        throw
    } finally {
        $connection.Dispose()
    }
}

# An entry added to a directory in memory, as it is described (the JSON description); its
# whenCreated and objectGUID made when it has none (its GUID from its DN: the same at each import).
function Add-PSGPOMemoryEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A directory in memory, made.')]
    [OutputType([GPOToolsDirectoryEntry])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [Parameter(Mandatory)] [System.Collections.IDictionary]$Attributes
    )

    if ($null -eq $Directory.MemoryEntries) { $Directory.MemoryEntries = [System.Collections.Generic.Dictionary[string, GPOToolsDirectoryEntry]]::new([System.StringComparer]::OrdinalIgnoreCase) }
    if ($Directory.MemoryEntries.ContainsKey($DistinguishedName)) { throw "$DistinguishedName is in the directory already." }
    $entry = New-PSGPODirectoryEntry -DistinguishedName $DistinguishedName -Attributes $Attributes
    if (-not $entry.Attributes.ContainsKey('name')) { $entry.Attributes['name'] = [object[]]@([GPOToolsDirectory]::GetRdnValue($DistinguishedName)) }
    if (-not $entry.Attributes.ContainsKey('distinguishedName')) { $entry.Attributes['distinguishedName'] = [object[]]@($DistinguishedName) }
    if (-not $entry.Attributes.ContainsKey('whenCreated')) { $entry.Attributes['whenCreated'] = [object[]]@($script:PSGPOMemoryEntryTime) }
    if (-not $entry.Attributes.ContainsKey('objectGUID')) {
        $entry.Attributes['objectGUID'] = [object[]]@([guid]::new([System.Security.Cryptography.MD5]::HashData([System.Text.Encoding]::UTF8.GetBytes($DistinguishedName.ToLowerInvariant()))).ToString())
    }
    $entry.UpdateIdentity()
    $Directory.MemoryEntries[$DistinguishedName] = $entry
    $entry
}

# The naming contexts of a directory in memory: its domain is the root of its forest.
function Get-PSGPOMemoryNamingContext {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $domain = $Directory.Domain.DistinguishedName
    $configuration = "CN=Configuration,$domain"
    @{
        Default = $domain; Configuration = $configuration; Schema = "CN=Schema,$configuration"; RootDomain = $domain
        All = [string[]]@($domain, $configuration, "CN=Schema,$configuration", "DC=DomainDnsZones,$domain", "DC=ForestDnsZones,$domain")
    }
}

# The naming contexts the domain controller of a directory gives in its rootDSE: Default (its
# domain), Configuration, Schema, RootDomain (the root domain of the forest), All (namingContexts:
# the application partitions too).
function Read-PSGPOLdapNamingContext {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory)

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    try {
        $root = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase '' -Scope Base -Attribute 'defaultNamingContext', 'configurationNamingContext', 'schemaNamingContext', 'rootDomainNamingContext', 'namingContexts'
    } finally {
        $connection.Dispose()
    }
    $configuration = "$(Get-PSGPOLdapValue -Entry $root -Name 'configurationNamingContext')"
    if (-not $configuration) { throw "$($Directory.Server) does not give the configuration of its forest (configurationNamingContext)." }
    @{
        Default = $(if (Get-PSGPOLdapValue -Entry $root -Name 'defaultNamingContext') { "$(Get-PSGPOLdapValue -Entry $root -Name 'defaultNamingContext')" } else { $Directory.Domain.DistinguishedName })
        Configuration = $configuration
        Schema = "$(Get-PSGPOLdapValue -Entry $root -Name 'schemaNamingContext')"
        RootDomain = $(if (Get-PSGPOLdapValue -Entry $root -Name 'rootDomainNamingContext') { "$(Get-PSGPOLdapValue -Entry $root -Name 'rootDomainNamingContext')" } else { $Directory.Domain.DistinguishedName })
        All = [string[]]@($root.Attributes['namingContexts'] | Where-Object { $_ })
    }
}

# A change of entries, as LDAP makes it: Kind Add (DistinguishedName, Attributes), Modify (Replace,
# Add, Remove: the values of each attribute; Replace without a value clears it), Delete (Recursive:
# with what is below it), Move (NewDistinguishedName: a rename, a move, or both). The values are
# texts or byte arrays.
function New-PSGPOEntryChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The description of a change, made.')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [ValidateSet('Add', 'Modify', 'Delete', 'Move')] [string]$Kind,
        [Parameter(Mandatory)] [string]$DistinguishedName,
        [System.Collections.IDictionary]$Attributes = @{},
        [System.Collections.IDictionary]$Replace = @{},
        [System.Collections.IDictionary]$Add = @{},
        [System.Collections.IDictionary]$Remove = @{},
        [bool]$Recursive,
        [string]$NewDistinguishedName,
        # What undoes it when a later change of the same action fails
        [hashtable]$Undo
    )

    @{ Kind = $Kind; DistinguishedName = $DistinguishedName; Attributes = $Attributes; Replace = $Replace; Add = $Add; Remove = $Remove; Recursive = $Recursive; NewDistinguishedName = $NewDistinguishedName; Undo = $Undo }
}

# The values of an attribute of a change: texts, or byte arrays kept whole.
function Get-PSGPOEntryChangeValue {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowNull()] [object]$Value)

    if ($null -eq $Value) { return , [object[]]@() }
    if ($Value -is [byte[]]) { return , [object[]]@(, $Value) }
    , [object[]]@(foreach ($each in @($Value)) { if ($null -ne $each -and "$each" -ne '') { if ($each -is [byte[]]) { , $each } else { "$each" } } })
}

# A value equals another: texts without case, byte arrays byte for byte.
function Test-PSGPOEntryValueEqual {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [object]$Left, [AllowNull()] [object]$Right)

    if ($Left -is [byte[]] -or $Right -is [byte[]]) { return ($Left -is [byte[]] -and $Right -is [byte[]] -and [System.Linq.Enumerable]::SequenceEqual([byte[]]$Left, [byte[]]$Right)) }
    [string]::Equals("$Left", "$Right", [System.StringComparison]::OrdinalIgnoreCase)
}

# Changes made to the entries of a directory in memory, as a domain controller would make them:
# an entry added below one that is there, never twice; an entry deleted with what is below it only
# when asked; an entry moved below one that is there; the values of the other entries that name an
# entry deleted removed, those that name an entry moved changed (the linked attributes).
function Set-PSGPOMemoryEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [hashtable]$Change)

    $entries = $Directory.MemoryEntries
    if ($null -eq $entries) { throw "$($Change.DistinguishedName) is not in the directory." }
    $dn = $Change.DistinguishedName
    $below = { param([string]$Base) @($entries.Keys | Where-Object { $_.EndsWith(",$Base", [System.StringComparison]::OrdinalIgnoreCase) }) }
    switch ($Change.Kind) {
        'Add' {
            if ($entries.ContainsKey($dn)) { throw "An object named '$([GPOToolsDirectory]::GetRdnValue($dn))' already exists in $([GPOToolsDirectory]::GetParentDistinguishedName($dn))." }
            $parent = [GPOToolsDirectory]::GetParentDistinguishedName($dn)
            if (-not $entries.ContainsKey($parent)) { throw "$parent is not in the directory: $dn cannot be made below it." }
            $values = [ordered]@{}
            foreach ($name in $Change.Attributes.Keys) { $values[$name] = Get-PSGPOEntryChangeValue -Value $Change.Attributes[$name] }
            $values['whenCreated'] = [datetime]::UtcNow.ToString('yyyyMMddHHmmss.0Z', [cultureinfo]::InvariantCulture)
            $null = Add-PSGPOMemoryEntry -Directory $Directory -DistinguishedName $dn -Attributes $values
        }
        'Modify' {
            $entry = $null
            if (-not $entries.TryGetValue($dn, [ref]$entry)) { throw "$dn is not in the directory." }
            foreach ($name in $Change.Replace.Keys) {
                $values = Get-PSGPOEntryChangeValue -Value $Change.Replace[$name]
                if ($values.Count) { $entry.Attributes[$name] = $values } else { $null = $entry.Attributes.Remove($name) }
            }
            foreach ($name in $Change.Add.Keys) {
                $list = [System.Collections.Generic.List[object]]::new([object[]]$entry.GetValues($name))
                foreach ($value in (Get-PSGPOEntryChangeValue -Value $Change.Add[$name])) {
                    if (@($list | Where-Object { Test-PSGPOEntryValueEqual $_ $value }).Count) { throw "$name of $dn has the value '$value' already." }
                    $list.Add($value)
                }
                $entry.Attributes[$name] = $list.ToArray()
            }
            foreach ($name in $Change.Remove.Keys) {
                $gone = Get-PSGPOEntryChangeValue -Value $Change.Remove[$name]
                $kept = @($entry.GetValues($name) | Where-Object { $value = $_; -not @($gone | Where-Object { Test-PSGPOEntryValueEqual $_ $value }).Count })
                if ($kept.Count) { $entry.Attributes[$name] = [object[]]$kept } else { $null = $entry.Attributes.Remove($name) }
            }
            $entry.UpdateIdentity()
        }
        'Delete' {
            if (-not $entries.ContainsKey($dn)) { throw "$dn is not in the directory." }
            $children = & $below $dn
            if ($children.Count -and -not $Change.Recursive) { throw "$([GPOToolsDirectory]::GetRdnValue($dn)) contains other objects: delete them first, or delete it with all of the objects it contains." }
            $gone = @($dn) + $children
            foreach ($each in $gone) { $null = $entries.Remove($each) }
            # The other entries no longer name them.
            foreach ($entry in $entries.Values) {
                foreach ($name in @($entry.Attributes.Keys)) {
                    if ($name -in 'distinguishedName') { continue }
                    $values = @($entry.Attributes[$name])
                    $kept = @($values | Where-Object { $value = $_; $value -is [byte[]] -or -not @($gone | Where-Object { [string]::Equals($_, "$value", [System.StringComparison]::OrdinalIgnoreCase) }).Count })
                    if ($kept.Count -ne $values.Count) { if ($kept.Count) { $entry.Attributes[$name] = [object[]]$kept } else { $null = $entry.Attributes.Remove($name) } }
                }
            }
        }
        'Move' {
            $entry = $null
            if (-not $entries.TryGetValue($dn, [ref]$entry)) { throw "$dn is not in the directory." }
            $new = $Change.NewDistinguishedName
            $parent = [GPOToolsDirectory]::GetParentDistinguishedName($new)
            if (-not $entries.ContainsKey($parent)) { throw "$parent is not in the directory: $([GPOToolsDirectory]::GetRdnValue($dn)) cannot be moved there." }
            if ($entries.ContainsKey($new) -and -not [string]::Equals($new, $dn, [System.StringComparison]::OrdinalIgnoreCase)) { throw "An object named '$([GPOToolsDirectory]::GetRdnValue($new))' already exists in $parent." }
            if ($parent.EndsWith(",$dn", [System.StringComparison]::OrdinalIgnoreCase) -or [string]::Equals($parent, $dn, [System.StringComparison]::OrdinalIgnoreCase)) { throw "$([GPOToolsDirectory]::GetRdnValue($dn)) cannot be moved below itself." }
            $moved = @($dn) + (& $below $dn)
            $rename = { param([string]$Value) if ([string]::Equals($Value, $dn, [System.StringComparison]::OrdinalIgnoreCase)) { $new } elseif ($Value.EndsWith(",$dn", [System.StringComparison]::OrdinalIgnoreCase)) { $Value.Substring(0, $Value.Length - $dn.Length) + $new } else { $Value } }
            foreach ($old in $moved) {
                $each = $entries[$old]
                $null = $entries.Remove($old)
                $each.DistinguishedName = & $rename $old
                $each.Attributes['distinguishedName'] = [object[]]@($each.DistinguishedName)
                $entries[$each.DistinguishedName] = $each
            }
            $entry.Attributes['name'] = [object[]]@([GPOToolsDirectory]::GetRdnValue($new))
            $entry.UpdateIdentity()
            foreach ($other in $entries.Values) {
                foreach ($name in @($other.Attributes.Keys)) {
                    if ($name -eq 'distinguishedName') { continue }
                    $values = @($other.Attributes[$name])
                    $changed = $false
                    $after = foreach ($value in $values) { if ($value -is [byte[]]) { , $value; continue }; $renamed = & $rename "$value"; if ($renamed -ne "$value") { $changed = $true }; $renamed }
                    if ($changed) { $other.Attributes[$name] = [object[]]@($after) }
                }
            }
        }
    }
}

# A value of an attribute of an LDAP request: a text, or bytes.
function Add-PSGPOLdapAttributeValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)] [AllowEmptyCollection()] [System.DirectoryServices.Protocols.DirectoryAttribute]$Attribute, [AllowNull()] [object]$Value)

    foreach ($each in (Get-PSGPOEntryChangeValue -Value $Value)) {
        if ($each -is [byte[]]) { [void]$Attribute.Add([byte[]]$each) } else { [void]$Attribute.Add([string]$each) }
    }
}

# The request of LDAP of a change: an AddRequest, a ModifyRequest, a DeleteRequest (the tree delete
# control when Recursive), a ModifyDNRequest; $null for a change of nothing.
function New-PSGPOLdapEntryRequest {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A request made, not sent.')]
    [OutputType([System.DirectoryServices.Protocols.DirectoryRequest])]
    param([Parameter(Mandatory)] [hashtable]$Change)

    switch ($Change.Kind) {
        'Add' {
            # Attributes added one by one: a DirectoryAttribute is a collection, which @() would unroll.
            $add = [System.DirectoryServices.Protocols.AddRequest]::new()
            $add.DistinguishedName = $Change.DistinguishedName
            foreach ($name in $Change.Attributes.Keys) {
                $attribute = [System.DirectoryServices.Protocols.DirectoryAttribute]::new()
                $attribute.Name = $name
                Add-PSGPOLdapAttributeValue -Attribute $attribute -Value $Change.Attributes[$name]
                if ($attribute.Count) { [void]$add.Attributes.Add($attribute) }
            }
            return $add
        }
        'Modify' {
            $modify = [System.DirectoryServices.Protocols.ModifyRequest]::new()
            $modify.DistinguishedName = $Change.DistinguishedName
            foreach ($operation in @(
                    @{ Values = $Change.Replace; Operation = [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace }
                    @{ Values = $Change.Add; Operation = [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Add }
                    @{ Values = $Change.Remove; Operation = [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Delete })) {
                if (-not $operation.Values) { continue }
                foreach ($name in $operation.Values.Keys) {
                    $modification = [System.DirectoryServices.Protocols.DirectoryAttributeModification]::new()
                    $modification.Name = $name
                    $modification.Operation = $operation.Operation
                    Add-PSGPOLdapAttributeValue -Attribute $modification -Value $operation.Values[$name]
                    # A Replace without a value clears the attribute; an Add or a Delete without one is nothing.
                    if ($operation.Operation -ne [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Replace -and -not $modification.Count) { continue }
                    [void]$modify.Modifications.Add($modification)
                }
            }
            if ($modify.Modifications.Count) { return $modify }
            return $null
        }
        'Delete' {
            $delete = [System.DirectoryServices.Protocols.DeleteRequest]::new($Change.DistinguishedName)
            if ($Change.Recursive) { [void]$delete.Controls.Add([System.DirectoryServices.Protocols.TreeDeleteControl]::new()) }
            return $delete
        }
        'Move' {
            $new = $Change.NewDistinguishedName
            return [System.DirectoryServices.Protocols.ModifyDNRequest]::new($Change.DistinguishedName, [GPOToolsDirectory]::GetParentDistinguishedName($new), (Get-PSGPORelativeDistinguishedName -DistinguishedName $new))
        }
    }
    $null
}

# Changes made to the entries of the domain controller of a directory, in order, on one connection;
# when one is refused, those done undone (their Undo), last first, and why it was refused said in
# words ($Action: what was being done).
function Set-PSGPOLdapEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsLdapDirectory]$Directory,
        [Parameter(Mandatory)] [hashtable[]]$Change,
        [string]$Action = 'The change'
    )

    $connection = New-PSGPODirectoryConnection -Directory $Directory
    $done = [System.Collections.Generic.List[hashtable]]::new()
    try {
        foreach ($each in $Change) {
            $request = New-PSGPOLdapEntryRequest -Change $each
            if (-not $request) { continue }
            try {
                Send-PSGPOLdapChange -Connection $connection -Request $request
                $done.Add($each)
            } catch {
                Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$($each.Kind) of $($each.DistinguishedName) failed on $($Directory.Server)." -ErrorRecord $_
                $failure = $_
                for ($index = $done.Count - 1; $index -ge 0; $index--) {
                    $undo = $done[$index].Undo
                    if (-not $undo) { continue }
                    try {
                        $back = New-PSGPOLdapEntryRequest -Change $undo
                        if ($back) { Send-PSGPOLdapChange -Connection $connection -Request $back }
                    } catch {
                        Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "$($undo.Kind) of $($undo.DistinguishedName) could not undo a change on $($Directory.Server)." -ErrorRecord $_
                    }
                }
                $base = $failure.Exception.GetBaseException()
                if ($base.PSObject.Properties['Response'] -and $base.Response) { throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $failure -Change $Action -Directory $Directory) }
                throw $failure
            }
        }
    } finally {
        $connection.Dispose()
    }
}

# Changes made to the entries of a directory in memory, all or none: the entries as they were when
# one is refused.
function Set-PSGPOMemoryEntryChange {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [hashtable[]]$Change)

    $before = $null
    if ($null -ne $Directory.MemoryEntries) {
        $before = [System.Collections.Generic.Dictionary[string, GPOToolsDirectoryEntry]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($entry in $Directory.MemoryEntries.Values) {
            $copy = [GPOToolsDirectoryEntry]@{ Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; ObjectClass = $entry.ObjectClass }
            foreach ($name in $entry.Attributes.Keys) { $copy.Attributes[$name] = [object[]]@($entry.Attributes[$name]) }
            $before[$copy.DistinguishedName] = $copy
        }
    }
    try {
        foreach ($each in $Change) { Set-PSGPOMemoryEntry -Directory $Directory -Change $each }
    } catch {
        $Directory.MemoryEntries = $before
        throw
    }
}

# An object for an entry of a directory in memory (its permissions, its properties): made once by
# DN; the configuration partition is the head of its own permissions, as on a domain controller.
function Get-PSGPOMemoryEntryItem {
    [CmdletBinding()]
    [OutputType([GPOToolsObject])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [Parameter(Mandatory)] [string]$DistinguishedName)

    $entry = $null
    if ($null -eq $Directory.MemoryEntries -or -not $Directory.MemoryEntries.TryGetValue($DistinguishedName, [ref]$entry)) { return $null }
    if ($null -eq $Directory.DnsSecurityItems) { $Directory.DnsSecurityItems = @{} }
    $key = "entry:$($entry.DistinguishedName.ToLowerInvariant())"
    if ($Directory.DnsSecurityItems.ContainsKey($key)) { return $Directory.DnsSecurityItems[$key] }
    $item = [GPOToolsObject]@{ Name = $entry.Name; DistinguishedName = $entry.DistinguishedName; ObjectClass = $entry.ObjectClass; ObjectGuid = "$($entry.GetValue('objectGUID'))" }
    $contexts = Get-PSGPOMemoryNamingContext -Directory $Directory
    if ([string]::Equals($entry.DistinguishedName, $contexts.Configuration, [System.StringComparison]::OrdinalIgnoreCase)) {
        $item.MemorySecurity = @{ Owner = 'Enterprise Admins'; Permissions = @(); Aces = $null; InheritanceDisabled = $true }
    }
    $Directory.DnsSecurityItems[$key] = $item
    $item
}
