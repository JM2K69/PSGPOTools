<#
    The definitions of the options, the user and vendor classes and the policies of the DHCP server
    of Windows, over its RPC as the DHCP console of Windows reads and writes them (Invoke-PSGPODhcpApi:
    dhcpsapi.dll on Windows, the RPC client of Samba on Linux).

    A policy of Windows is a tree: its root expression (AND or OR, the Condition of the policy), an
    expression for each of its conditions (OR of the values of an EQ condition, AND of those of a NE
    one), and under it a condition for each value, what the client sends compared with it: equal,
    starting with it (a value ending with *), ending with it (a name starting with *).
#>

# What each kind of condition compares (DHCP_POL_ATTR_TYPE, the option and its sub-option): 0 the
# MAC address, 1 an option, 2 a sub-option of the relay agent information (82), 3 the name of the
# client (option 81).
$script:PSGPOWindowsDhcpPolicyAttribute = [ordered]@{
    VendorClass = @{ Type = 1; OptionId = 60; SubOptionId = 0 }
    UserClass = @{ Type = 1; OptionId = 77; SubOptionId = 0 }
    MacAddress = @{ Type = 0; OptionId = 0; SubOptionId = 0 }
    ClientId = @{ Type = 1; OptionId = 61; SubOptionId = 0 }
    Fqdn = @{ Type = 3; OptionId = 0; SubOptionId = 0 }
    RelayAgent = @{ Type = 1; OptionId = 82; SubOptionId = 0 }
    CircuitId = @{ Type = 2; OptionId = 82; SubOptionId = 1 }
    RemoteId = @{ Type = 2; OptionId = 82; SubOptionId = 2 }
    SubscriberId = @{ Type = 2; OptionId = 82; SubOptionId = 6 }
}

# The kind of a condition of a policy of Windows (PSGPODhcpApiCondition); $null for one HGPM does
# not show (the single label names).
function Get-PSGPOWindowsDhcpPolicyAttribute {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [PSGPODhcpApiCondition]$Condition)

    switch ([int]$Condition.Type) {
        0 { return 'MacAddress' }
        1 { return @{ 60 = 'VendorClass'; 77 = 'UserClass'; 61 = 'ClientId'; 82 = 'RelayAgent' }[[int]$Condition.OptionId] }
        2 {
            if ($Condition.OptionId -ne 82) { return $null }
            # The circuit id is the sub-option 1 (RFC 3046); [MS-DHCPM] also writes it 12.
            return @{ 1 = 'CircuitId'; 12 = 'CircuitId'; 2 = 'RemoteId'; 6 = 'SubscriberId' }[[int]$Condition.SubOptionId]
        }
        3 { return 'Fqdn' }
    }
    $null
}

# Bytes as HGPM writes them: in lower case, joined by dashes.
function ConvertTo-PSGPODhcpHexText {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyCollection()] [byte[]]$Bytes)

    (@($Bytes | ForEach-Object { $_.ToString('x2') }) -join '-')
}

# The values of an option as the API gives them, as HGPM keeps them: bytes in lower case.
function ConvertFrom-PSGPODhcpApiValue {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)] [string]$Type, [AllowEmptyCollection()] [AllowNull()] [string[]]$Value)

    , [string[]]@(foreach ($each in @($Value)) { if ($Type -in 'Binary', 'Encapsulated') { "$each".ToLowerInvariant() } else { "$each" } })
}

# A policy of HGPM as the tree of Windows: its classes by their data, its addresses and identifiers
# by their bytes, its names in UTF-16.
function ConvertTo-PSGPOWindowsDhcpPolicyTree {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [GPOToolsDhcpPolicy]$Policy, [AllowEmptyCollection()] [GPOToolsDhcpClass[]]$Classes = @())

    $expressions = [System.Collections.Generic.List[PSGPODhcpApiExpression]]::new()
    $conditions = [System.Collections.Generic.List[PSGPODhcpApiCondition]]::new()
    # DHCP_POL_LOGIC_OPER: 0 OR, 1 AND.
    $expressions.Add([PSGPODhcpApiExpression]@{ Parent = 0; Operator = $(if ($Policy.Condition -eq 'OR') { 0 } else { 1 }) })
    # The conditions as one array (not wrapped in another by @()).
    $list = ConvertTo-PSGPODhcpPolicyCondition -Condition $Policy.Conditions
    foreach ($condition in $list) {
        $attribute = $script:PSGPOWindowsDhcpPolicyAttribute[$condition.Type]
        $negative = $condition.Operator -eq 'NE'
        if ($condition.Type -eq 'RelayAgent' -and @($condition.Value).Count -gt 1) { throw 'Windows compares the relay agent information with one value: give each value in a policy of its own, or compare its sub-options (CircuitId, RemoteId, SubscriberId).' }
        $expressions.Add([PSGPODhcpApiExpression]@{ Parent = 0; Operator = $(if ($negative) { 1 } else { 0 }) })
        $parent = [uint32]($expressions.Count - 1)
        foreach ($value in @($condition.Value)) {
            $starts = $value.EndsWith('*')
            $ends = $value.StartsWith('*') -and $value.Length -gt 1
            $text = $value.Trim('*')
            # DHCP_POL_COMPARATOR: 0 equal, 2 begins with, 4 ends with; the next one its negation.
            $operator = if ($starts) { 2 } elseif ($ends) { 4 } else { 0 }
            if ($negative) { $operator++ }
            $bytes = switch ($script:PSGPODhcpPolicyConditionType[$condition.Type]) {
                'Text' {
                    $kind = $condition.Type -replace 'Class$', ''
                    $class = @($Classes | Where-Object { $_.Type -eq $kind -and $_.Name -eq $text })
                    if (-not $class.Count) { throw "The DHCP server has no $($kind.ToLowerInvariant()) class $text." }
                    , [byte[]](ConvertTo-PSGPODhcpClassData -Data $class[0].Data -DataHex $class[0].DataHex).Bytes
                }
                'Name' { , [System.Text.Encoding]::Unicode.GetBytes($text) }
                default { , [byte[]]@(($text -split '-') | ForEach-Object { [System.Convert]::ToByte($_, 16) }) }
            }
            $conditions.Add([PSGPODhcpApiCondition]@{ Parent = $parent; Type = $attribute.Type; OptionId = $attribute.OptionId; SubOptionId = $attribute.SubOptionId; Operator = $operator; Value = [byte[]]$bytes })
        }
    }
    @{ Conditions = $conditions.ToArray(); Expressions = $expressions.ToArray() }
}

# The tree of a policy of Windows as the conditions of HGPM: the values of the conditions under one
# expression make one condition; a condition under the root is one of its own.
function ConvertFrom-PSGPOWindowsDhcpPolicyTree {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [AllowEmptyCollection()] [PSGPODhcpApiCondition[]]$Conditions = @(),
        [AllowEmptyCollection()] [PSGPODhcpApiExpression[]]$Expressions = @(),
        [AllowEmptyCollection()] [GPOToolsDhcpClass[]]$Classes = @()
    )

    $root = if (@($Expressions).Count -and $Expressions[0].Operator -eq 0) { 'OR' } else { 'AND' }
    $groups = [ordered]@{}
    $index = 0
    foreach ($condition in @($Conditions)) {
        $index++
        $type = Get-PSGPOWindowsDhcpPolicyAttribute -Condition $condition
        if (-not $type) {
            Write-Verbose "A condition of a policy HGPM does not show: type $($condition.Type), option $($condition.OptionId), sub-option $($condition.SubOptionId)."
            continue
        }
        $negative = ([int]$condition.Operator % 2) -eq 1
        $bytes = [byte[]]@($condition.Value)
        $text = switch ($script:PSGPODhcpPolicyConditionType[$type]) {
            'Text' {
                $kind = $type -replace 'Class$', ''
                $hex = ConvertTo-PSGPODhcpHexText -Bytes $bytes
                $class = @($Classes | Where-Object { $_.Type -eq $kind -and $_.DataHex -eq $hex })
                if ($class.Count) { $class[0].Name }
                elseif (-not @($bytes | Where-Object { $_ -lt 0x20 -or $_ -gt 0x7e }).Count) { [System.Text.Encoding]::ASCII.GetString($bytes) }
                else { $hex }
            }
            'Name' {
                # UTF-16 as HGPM writes it, else ASCII.
                $wide = $bytes.Count -and -not ($bytes.Count % 2) -and -not @(for ($i = 1; $i -lt $bytes.Count; $i += 2) { if ($bytes[$i]) { $i } }).Count
                $(if ($wide) { [System.Text.Encoding]::Unicode.GetString($bytes) } else { [System.Text.Encoding]::ASCII.GetString($bytes) }).ToLowerInvariant()
            }
            default { ConvertTo-PSGPODhcpHexText -Bytes $bytes }
        }
        $value = switch ([int]$condition.Operator) { { $_ -in 2, 3 } { "$text*" } { $_ -in 4, 5 } { "*$text" } default { $text } }
        $key = if ($condition.Parent -gt 0) { "$($condition.Parent)|$type|$negative" } else { "root$index" }
        if (-not $groups.Contains($key)) { $groups[$key] = [GPOToolsDhcpPolicyCondition]@{ Type = $type; Operator = $(if ($negative) { 'NE' } else { 'EQ' }) } }
        $groups[$key].Value = [string[]]@(@($groups[$key].Value) + $value)
    }
    @{ Condition = $root; Conditions = [GPOToolsDhcpPolicyCondition[]]@($groups.Values) }
}

# The definitions of the options of the server: the standard ones (those HGPM knows are not
# deleted), those of its administrator, those of its vendor classes.
function Get-PSGPOWindowsDhcpOptionDefinition {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOptionDefinition])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer)

    $standard = @{}
    foreach ($each in @(Get-PSGPODhcpStandardOptionDefinition -Kind Windows)) { $standard["$($each.VendorClass)|$($each.OptionId)"] = $each }
    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation GetAllOptions)) {
        # Those of a user class (netsh): a definition is that of every user class.
        if ($each.ClassName) { continue }
        $known = $standard["$($each.VendorName)|$($each.Id)"]
        $type = Get-PSGPODhcpOptionTypeName -WindowsType ([int]$each.Type)
        [GPOToolsDhcpOptionDefinition]@{
            OptionId = [int]$each.Id
            Name = $each.Name
            Type = $type
            Multiple = [bool]$each.IsArray
            Description = $each.Comment
            VendorClass = $each.VendorName
            DefaultValue = (ConvertFrom-PSGPODhcpApiValue -Type $type -Value $each.Default)
            KeaName = $(if ($known) { $known.KeaName })
            IscName = $(if ($known) { $known.IscName })
            IsStandard = [bool]$known
        }
    }
}

# The value an option is defined with when none is given: Windows defines an option with one.
function Get-PSGPOWindowsDhcpEmptyValue {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$Type)

    switch ($Type) {
        'IPv4Address' { '0.0.0.0' }
        'IPv6Address' { '::' }
        { $_ -in 'String', 'Binary', 'Encapsulated' } { '' }
        default { '0' }
    }
}

# An option defined, its definition changed (its name, description and default value), or deleted
# with its values.
function Set-PSGPOWindowsDhcpOptionDefinition {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpOptionDefinition]$Old, [AllowNull()] [GPOToolsDhcpOptionDefinition]$New)

    $shown = if ($New) { $New } else { $Old }
    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($shown.OptionId)", 'Change the definition of an option')) { return }
    $vendor = if ($shown.VendorClass) { $shown.VendorClass } else { $null }
    if (-not $New) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation RemoveOption -ArgumentList @([uint32]$Old.OptionId, $vendor)
        return
    }
    $type = $script:PSGPODhcpOptionType[$New.Type].Windows
    if ($null -eq $type) { throw "The DHCP server of Windows has no type $($New.Type): $((Get-PSGPODhcpOptionTypeList -Kind Windows) -join ', ')." }
    $given = @($New.DefaultValue | Where-Object { "$_".Trim() })
    $values = if ($given.Count) { ConvertTo-PSGPODhcpOptionValue -Definition (ConvertTo-PSGPODhcpOptionCheck -Definition $New) -Value $given } else { @(Get-PSGPOWindowsDhcpEmptyValue -Type $New.Type) }
    $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetOptionInfo -ArgumentList @([uint32]$New.OptionId, $vendor, $New.Name, "$($New.Description)", [int]$type, [bool]$New.Multiple, [string[]]@($values), (-not $Old))
}

function Get-PSGPOWindowsDhcpClass {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpClass])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer)

    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumClasses)) {
        $data = @{ Data = ''; DataHex = '' }
        if ($each.Data -and $each.Data.Length) {
            try { $data = ConvertTo-PSGPODhcpClassData -DataHex (ConvertTo-PSGPODhcpHexText -Bytes $each.Data) } catch { $data.DataHex = ConvertTo-PSGPODhcpHexText -Bytes $each.Data }
        }
        [GPOToolsDhcpClass]@{ Name = $each.Name; Type = $(if ($each.IsVendor) { 'Vendor' } else { 'User' }); Description = $each.Comment; Data = $data.Data; DataHex = $data.DataHex }
    }
}

# The policy whose conditions name a class; $null when none does.
function Get-PSGPODhcpClassPolicy {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpClass]$Class)

    $policies = @($DhcpServer.ReadPolicies($null)) + @(foreach ($scope in $DhcpServer.GetScopes()) { $DhcpServer.ReadPolicies($scope) })
    foreach ($policy in $policies) {
        foreach ($condition in @($policy.Conditions)) {
            if ($condition.Type -eq "$($Class.Type)Class" -and @($condition.Value | Where-Object { "$_".TrimEnd('*') -eq $Class.Name }).Count) { return $policy.Name }
        }
    }
    $null
}

# A class added, changed (its description and data) or deleted; not one a policy names (Windows
# would delete the policy with it).
function Set-PSGPOWindowsDhcpClass {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpClass]$Old, [AllowNull()] [GPOToolsDhcpClass]$New)

    $shown = if ($New) { $New } else { $Old }
    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($shown.Name)", 'Change a class')) { return }
    if (-not $New) {
        $used = Get-PSGPODhcpClassPolicy -DhcpServer $DhcpServer -Class $Old
        if ($used) { throw "The class $($Old.Name) is in the conditions of the policy $($used): change the policy first." }
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation DeleteClass -ArgumentList @($Old.Name)
        return
    }
    $sent = ConvertTo-PSGPODhcpClassData -Data $New.Data -DataHex $New.DataHex
    $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetClass -ArgumentList @($New.Name, "$($New.Description)", ($New.Type -eq 'Vendor'), [byte[]]$sent.Bytes, (-not $Old))
}

# The policies of the server ($Scope $null) or of a scope; their lease duration their option 51.
function Get-PSGPOWindowsDhcpPolicy {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpPolicy])]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope)

    $subnet = if ($Scope) { [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId) } else { [uint32]0 }
    $policies = @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation EnumPolicies -ArgumentList @([bool](-not $Scope), $subnet))
    if (-not $policies.Count) { return }
    $classes = @(Get-PSGPOWindowsDhcpClass -DhcpServer $DhcpServer)
    $lease = @{}
    $level = if ($Scope) { 2 } else { 1 }
    foreach ($each in @(Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation GetAllOptionValues -ArgumentList @($level, $subnet, [uint32]0, $true))) {
        if ($each.PolicyName -and $each.Id -eq 51 -and -not $each.VendorName -and @($each.Values).Count) { $lease[$each.PolicyName] = [timespan]::FromSeconds([double]$each.Values[0]) }
    }
    foreach ($each in $policies) {
        $tree = ConvertFrom-PSGPOWindowsDhcpPolicyTree -Conditions $each.Conditions -Expressions $each.Expressions -Classes $classes
        $policy = [GPOToolsDhcpPolicy]::new()
        $policy.Name = $each.Name
        $policy.Description = $each.Description
        $policy.Enabled = $each.Enabled
        $policy.ProcessingOrder = [int]$each.Order
        $policy.Condition = $tree.Condition
        $policy.Conditions = $tree.Conditions
        $policy.Ranges = [GPOToolsDhcpRange[]]@(foreach ($range in @($each.Ranges)) { [GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number $range.Start), (ConvertFrom-PSGPODhcpAddressNumber -Number $range.End)) })
        if ($lease.ContainsKey($each.Name)) { $policy.LeaseDuration = $lease[$each.Name] }
        $policy
    }
}

# A policy created, changed or deleted (with its options): the fields that changed
# (DHCP_POLICY_FIELDS_TO_UPDATE), its ranges added and removed, its lease duration its option 51.
function Set-PSGPOWindowsDhcpPolicy {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsWindowsDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [AllowNull()] [GPOToolsDhcpPolicy]$Old, [AllowNull()] [GPOToolsDhcpPolicy]$New)

    $shown = if ($New) { $New } else { $Old }
    if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($shown.Name)", 'Change a policy')) { return }
    $global = [bool](-not $Scope)
    $subnet = if ($Scope) { [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.ScopeId) } else { [uint32]0 }
    if (-not $New) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation DeletePolicy -ArgumentList @($global, $subnet, $Old.Name)
        return
    }
    $level = @($(if ($Scope) { 2 } else { 1 }), $subnet, [uint32]0)
    $tree = ConvertTo-PSGPOWindowsDhcpPolicyTree -Policy $New -Classes @(Get-PSGPOWindowsDhcpClass -DhcpServer $DhcpServer)
    # Its rank: from 1 to the count of the policies of its level (and one more for a new one).
    $count = @($DhcpServer.ReadPolicies($Scope)).Count
    $last = if ($Old) { [Math]::Max(1, $count) } else { $count + 1 }
    $order = if ($New.ProcessingOrder -ge 1) { [Math]::Min($New.ProcessingOrder, $last) } elseif ($Old) { $Old.ProcessingOrder } else { $last }
    $number = { param($Address) [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Address) }
    $sent = [PSGPODhcpApiPolicy]::new()
    $sent.Name = $New.Name
    $sent.IsGlobal = $global
    $sent.Subnet = $subnet
    $sent.Order = [uint32]$order
    $sent.Description = "$($New.Description)"
    $sent.Enabled = $New.Enabled
    $sent.Conditions = $tree.Conditions
    $sent.Expressions = $tree.Expressions
    $sent.Ranges = [PSGPODhcpApiRange[]]@(foreach ($range in @($New.Ranges | Where-Object { $_ })) { [PSGPODhcpApiRange]@{ Start = & $number $range.StartAddress; End = & $number $range.EndAddress } })
    $lease = { param($Name) $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetOptionValueOf -ArgumentList (@([uint32]51) + $level + @($Name, $null, $null, 2, [string[]]@("$([uint32]([timespan]$New.LeaseDuration).TotalSeconds)"))) }
    if (-not $Old) {
        $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation CreatePolicy -ArgumentList @(, $sent)
        if ($null -ne $New.LeaseDuration) {
            try { & $lease $New.Name } catch {
                # A policy half made is not left behind.
                try { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation DeletePolicy -ArgumentList @($global, $subnet, $New.Name) } catch { Write-Verbose "The policy $($New.Name) half made: $($_.Exception.Message)" }
                throw
            }
        }
        return
    }
    $fields = 0
    if ($New.Name -cne $Old.Name) { $fields = $fields -bor 0x01 }
    if ($order -ne $Old.ProcessingOrder) { $fields = $fields -bor 0x02 }
    $conditionsOf = {
        param($Policy)
        $list = ConvertTo-PSGPODhcpPolicyCondition -Condition $Policy.Conditions
        "$($Policy.Condition)|$(@(foreach ($each in $list) { "$each" }) -join ';')"
    }
    if ((& $conditionsOf $New) -cne (& $conditionsOf $Old)) { $fields = $fields -bor 0x04 }
    if ("$($New.Description)" -cne "$($Old.Description)") { $fields = $fields -bor 0x10 }
    if ($New.Enabled -ne $Old.Enabled) { $fields = $fields -bor 0x20 }
    if ($fields) { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation SetPolicy -ArgumentList @([uint32]$fields, $global, $subnet, $Old.Name, $sent) }
    if ($Scope) {
        $oldRanges = @($Old.Ranges | Where-Object { $_ } | ForEach-Object { "$_" })
        $newRanges = @($New.Ranges | Where-Object { $_ } | ForEach-Object { "$_" })
        foreach ($range in @($Old.Ranges | Where-Object { $_ })) {
            if ($newRanges -notcontains "$range") { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangePolicyRange -ArgumentList @($subnet, $New.Name, (& $number $range.StartAddress), (& $number $range.EndAddress), $false) }
        }
        foreach ($range in @($New.Ranges | Where-Object { $_ })) {
            if ($oldRanges -notcontains "$range") { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation ChangePolicyRange -ArgumentList @($subnet, $New.Name, (& $number $range.StartAddress), (& $number $range.EndAddress), $true) }
        }
    }
    if ("$($New.LeaseDuration)" -ne "$($Old.LeaseDuration)") {
        if ($null -ne $New.LeaseDuration) { & $lease $New.Name }
        else { $null = Invoke-PSGPODhcpApi -DhcpServer $DhcpServer -Operation RemoveOptionValueOf -ArgumentList (@([uint32]51) + $level + @($New.Name, $null, $null)) }
    }
}
