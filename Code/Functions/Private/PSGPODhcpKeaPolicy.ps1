<#
    Kea: the definitions of its options (option-def) and its client classes as policies. A policy
    HGPM writes is a client class: its conditions as its test, its options as its option-data,
    its lease duration as its valid-lifetime, the policy itself (its scope, description, state and
    conditions) in its user-context, under the key oaduc-policy: that of OADUC, the module this console
    comes from, kept so that the policies it wrote stay policies. A policy of a scope is tested for the clients
    of its subnet only (only-if-required, listed in require-client-classes of the subnet); with
    ranges, Kea chooses the pool before those classes: the class is then tested for every client,
    its ranges are pools of the subnet kept for it (client-class) and its options are those of its
    pools. The classes of the configuration HGPM did not write are shown as policies of the
    server, their test as it is: they are changed in the configuration of Kea. Kea 3 names these
    settings only-in-additional-list, evaluate-additional-classes and client-classes.
#>

# The types of Kea as HGPM names them; those HGPM does not define (tuple, psid...) as String.
function ConvertFrom-PSGPOKeaOptionType {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()] [string]$Type)

    foreach ($name in $script:PSGPODhcpOptionType.Keys) { if ($script:PSGPODhcpOptionType[$name].Kea -eq $Type) { return $name } }
    if ($Type -eq 'empty') { return 'Binary' }
    'String'
}

# Kea 3 (and its development versions 2.7) names the settings of the classes differently.
function Test-PSGPOKeaClassSyntax3 {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer)

    if ("$($DhcpServer.Version)" -match '(\d+)\.(\d+)') { return [int]$Matches[1] -ge 3 }
    $false
}

# The definitions of the options of Kea: its standard ones, then those of its option-def (space
# dhcp4).
function Get-PSGPOKeaDhcpOptionDefinition {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOptionDefinition])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [System.Collections.IDictionary]$Configuration)

    if (-not $Configuration) { $Configuration = Get-PSGPOKeaCurrentConfiguration -DhcpServer $DhcpServer }
    $own = @(foreach ($each in @($Configuration['option-def'])) {
            if (-not $each -or ($each['space'] -and "$($each['space'])" -ne 'dhcp4')) { continue }
            $context = $each['user-context']
            [GPOToolsDhcpOptionDefinition]@{
                OptionId = [int]$each['code']
                Name = "$($each['name'])"
                Type = ConvertFrom-PSGPOKeaOptionType -Type "$($each['type'])"
                Multiple = [bool]$each['array']
                RecordTypes = [string[]]@("$($each['record-types'])".Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
                KeaName = "$($each['name'])"
                Description = $(if ($context) { if ($context['description']) { "$($context['description'])" } else { "$($context['comment'])" } } else { '' })
            }
        })
    foreach ($each in @(Get-PSGPODhcpStandardOptionDefinition -Kind Kea)) {
        if (@($own | Where-Object OptionId -EQ $each.OptionId).Count) { continue }
        $each
    }
    $own
}

# The places of the configuration that hold option-data: Dhcp4, its classes, shared networks,
# subnets, pools and reservations.
function Get-PSGPOKeaOptionHolder {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration)

    $Configuration
    foreach ($each in @($Configuration['client-classes'])) { if ($each) { $each } }
    foreach ($each in @($Configuration['reservations'])) { if ($each) { $each } }
    foreach ($network in @($Configuration['shared-networks'])) { if ($network) { $network } }
    foreach ($entry in @(Get-PSGPOKeaSubnet -Configuration $Configuration)) {
        $entry.Subnet
        foreach ($each in @($entry.Subnet['pools'])) { if ($each) { $each } }
        foreach ($each in @($entry.Subnet['reservations'])) { if ($each) { $each } }
    }
}

# The option-data of an option, wherever it is given: of its code, or of its name (space dhcp4).
function Test-PSGPOKeaOptionEntry {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [object]$Entry, [Parameter(Mandatory)] [int]$OptionId, [string]$Name)

    if (-not $Entry -or ($Entry['space'] -and "$($Entry['space'])" -ne 'dhcp4')) { return $false }
    ($null -ne $Entry['code'] -and [int]$Entry['code'] -eq $OptionId) -or ($Name -and "$($Entry['name'])" -eq $Name)
}

function Set-PSGPOKeaDhcpOptionDefinition {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpOptionDefinition]$Old, [AllowNull()] [GPOToolsDhcpOptionDefinition]$New)

    $shown = if ($New) { $New } else { $Old }
    if ($New -and @($New.DefaultValue | Where-Object { "$_".Trim() }).Count) { throw 'Kea has no default value for an option: give its value with Set-PSGPODhcpOption.' }
    $what = "$(if (-not $Old) { 'Define' } elseif (-not $New) { 'Delete the definition of' } else { 'Change the definition of' }) the option $($shown.OptionId) ($($shown.Name))"
    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Uri, $what)) { return }
    Save-PSGPOKeaConfiguration -DhcpServer $DhcpServer -What $what -Confirm:$false -Change {
        param($Configuration)
        $list = [System.Collections.Generic.List[object]]::new()
        $kept = $null
        foreach ($each in @($Configuration['option-def'])) {
            if (-not $each) { continue }
            if ($Old -and [int]$each['code'] -eq $Old.OptionId -and (-not $each['space'] -or "$($each['space'])" -eq 'dhcp4')) { $kept = $each; continue }
            $list.Add($each)
        }
        if ($Old -and -not $kept) { throw "Kea defines no option $($Old.OptionId) in its option-def." }
        if ($New) {
            $entry = if ($kept) { $kept } else { [ordered]@{} }
            $entry['name'] = $New.Name
            $entry['code'] = $New.OptionId
            $entry['type'] = $script:PSGPODhcpOptionType[$New.Type].Kea
            $entry['array'] = [bool]$New.Multiple
            $entry['record-types'] = @($New.RecordTypes) -join ', '
            $entry['space'] = 'dhcp4'
            if (-not $entry.Contains('encapsulate')) { $entry['encapsulate'] = '' }
            $context = if ($entry['user-context']) { $entry['user-context'] } else { [ordered]@{} }
            $context.Remove('comment')
            if ($New.Description) { $context['description'] = $New.Description } else { $context.Remove('description') }
            if ($context.Count) { $entry['user-context'] = $context } else { $entry.Remove('user-context') }
            $list.Add($entry)
        }
        $Configuration['option-def'] = $list
        if (-not $Old) { return }
        # Its values: renamed with it, or deleted with it (Kea refuses a value of an option it does
        # not define).
        foreach ($holder in @(Get-PSGPOKeaOptionHolder -Configuration $Configuration)) {
            if ($null -eq $holder['option-data']) { continue }
            $values = [System.Collections.Generic.List[object]]::new()
            foreach ($each in @($holder['option-data'])) {
                if (-not $each) { continue }
                if (Test-PSGPOKeaOptionEntry -Entry $each -OptionId $Old.OptionId -Name $Old.Name) {
                    if (-not $New) { continue }
                    if ($each.Contains('name')) { $each['name'] = $New.Name }
                }
                $values.Add($each)
            }
            $holder['option-data'] = $values
        }
    }
}

# The values of an option-data of Kea as HGPM gives them: one value for a record, the text of a
# string, bytes in hexadecimal; a list split on its commas.
function ConvertFrom-PSGPOKeaOptionData {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOption])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Entry, [AllowEmptyCollection()] [GPOToolsDhcpOptionDefinition[]]$Definitions, [string]$PolicyName)

    $definition = $null
    foreach ($each in @($Definitions)) {
        if (($null -ne $Entry['code'] -and $each.OptionId -eq [int]$Entry['code']) -or ($null -eq $Entry['code'] -and $Entry['name'] -and $each.KeaName -eq "$($Entry['name'])")) { $definition = $each; break }
    }
    $option = [GPOToolsDhcpOption]::new()
    $option.OptionId = if ($definition) { $definition.OptionId } elseif ($null -ne $Entry['code']) { [int]$Entry['code'] } else { 0 }
    $option.Name = if ($definition) { $definition.Name } else { "$($Entry['name'])" }
    $option.Type = if ($definition) { $definition.Type } else { 'String' }
    $option.PolicyName = $PolicyName
    $data = "$($Entry['data'])"
    $parts = @([regex]::Split($data, '(?<!\\),') | ForEach-Object { $_.Trim().Replace('\,', ',') } | Where-Object { $_ })
    $option.Value = [string[]]@(
        if ($Entry['csv-format'] -eq $false -or $option.Type -eq 'Binary') {
            try { ConvertTo-PSGPODhcpFieldValue -Type Binary -Value $data } catch { $data }
        } elseif ($option.Type -eq 'Record') { $data }
        elseif (-not ($definition -and $definition.Multiple) -and $option.Type -in 'String', 'Fqdn') { $data.Replace('\,', ',') }
        else { $parts }
    )
    $option
}

# The values of an option as the data of an option-data of Kea: a list joined by commas (those of
# a text escaped), bytes as 0a:0b.
function ConvertTo-PSGPOKeaOptionText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [hashtable]$Definition, [AllowEmptyCollection()] [string[]]$Value)

    $parts = foreach ($each in @($Value)) {
        switch ($Definition.Type) {
            'Binary' { $each.Replace('-', ':') }
            { $_ -in 'String', 'Fqdn' } { $each.Replace(',', '\,') }
            default { $each }
        }
    }
    @($parts) -join ', '
}

# The client classes of the configuration as policies: HGPM keeps a policy in the user-context of
# its class; the others are policies of the server, their test as it is.
function Get-PSGPOKeaPolicyEntry {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration)

    foreach ($class in @($Configuration['client-classes'])) {
        if (-not $class -or -not $class['name']) { continue }
        $context = $class['user-context']
        $kept = if ($context) { $context['oaduc-policy'] }
        @{ Class = $class; Name = "$($class['name'])"; Policy = $kept; ScopeId = $(if ($kept) { "$($kept['scope'])" } else { '' }) }
    }
}

# The pools of a subnet kept for a class (client-class of Kea 2, client-classes of Kea 3).
function Test-PSGPOKeaPoolClass {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [object]$Pool, [Parameter(Mandatory)] [string]$Name)

    if (-not $Pool) { return $false }
    if ("$($Pool['client-class'])" -eq $Name) { return $true }
    @($Pool['client-classes'] | Where-Object { "$_" -eq $Name }).Count -gt 0
}

function Get-PSGPOKeaDhcpPolicy {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpPolicy])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope)

    $configuration = if ($Scope) { Get-PSGPOKeaCurrentConfiguration -DhcpServer $DhcpServer } else { Read-PSGPOKeaConfiguration -DhcpServer $DhcpServer }
    $scopeId = if ($Scope) { $Scope.ScopeId } else { '' }
    $subnet = if ($Scope) { (Find-PSGPOKeaSubnet -Configuration $configuration -Scope $Scope).Subnet }
    $order = 0
    foreach ($entry in @(Get-PSGPOKeaPolicyEntry -Configuration $configuration)) {
        if ($entry.ScopeId -ne $scopeId) { continue }
        $order++
        $class = $entry.Class
        $policy = [GPOToolsDhcpPolicy]::new()
        $policy.Name = $entry.Name
        $policy.ProcessingOrder = $order
        $policy.Expression = "$($class['test'])"
        if ($null -ne $class['valid-lifetime']) { $policy.LeaseDuration = [timespan]::FromSeconds([double]$class['valid-lifetime']) }
        $kept = $entry.Policy
        if ($kept) {
            $policy.Description = "$($kept['description'])"
            $policy.Enabled = $null -eq $kept['enabled'] -or [bool]$kept['enabled']
            $policy.Condition = if ($kept['condition']) { "$($kept['condition'])" } else { 'AND' }
            $policy.Conditions = [GPOToolsDhcpPolicyCondition[]]@(foreach ($each in @($kept['conditions'])) {
                    if ($each) { [GPOToolsDhcpPolicyCondition]@{ Type = "$($each['type'])"; Operator = "$($each['operator'])"; Value = [string[]]@($each['values'] | ForEach-Object { "$_" }) } }
                })
        } else {
            $context = $class['user-context']
            if ($context) { $policy.Description = if ($context['description']) { "$($context['description'])" } else { "$($context['comment'])" } }
        }
        if ($subnet) {
            $policy.Ranges = [GPOToolsDhcpRange[]]@(foreach ($pool in @($subnet['pools'])) { if (Test-PSGPOKeaPoolClass -Pool $pool -Name $entry.Name) { ConvertFrom-PSGPOKeaPool -Pool "$($pool['pool'])" } })
        }
        $policy
    }
}

# The test of the class of a policy: its conditions as an expression of Kea. A value ending with *
# compares the first bytes; EQ takes one of the values, NE none of them.
function ConvertTo-PSGPOKeaPolicyTest {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpPolicy]$Policy)

    $sources = @{
        VendorClass = 'option[60].hex'; UserClass = 'option[77].hex'; MacAddress = 'pkt4.mac'; ClientId = 'option[61].hex'
        RelayAgent = 'option[82].hex'; CircuitId = 'relay4[1].hex'; RemoteId = 'relay4[2].hex'; SubscriberId = 'relay4[6].hex'
    }
    $parts = foreach ($condition in @($Policy.Conditions)) {
        if ($condition.Type -eq 'Fqdn') { throw 'Kea gives its classes no access to the name of the client (option 81): a policy of Kea has no condition Fqdn.' }
        $source = $sources[$condition.Type]
        $tests = foreach ($value in @($condition.Value)) {
            $starts = "$value".EndsWith('*')
            $text = "$value".TrimEnd('*')
            if ($script:PSGPODhcpPolicyConditionType[$condition.Type] -eq 'Hex') {
                $bytes = $text.Replace('-', '')
                $literal = "0x$bytes"
                $length = $bytes.Length / 2
            } else {
                $length = [System.Text.Encoding]::UTF8.GetByteCount($text)
                $literal = if ($text -match "['\\]") { '0x' + (@([System.Text.Encoding]::UTF8.GetBytes($text) | ForEach-Object { $_.ToString('x2') }) -join '') } else { "'$text'" }
            }
            if ($starts) { "substring($source,0,$length) == $literal" } else { "$source == $literal" }
        }
        $tests = @($tests)
        if ($condition.Operator -eq 'NE') { '(' + (@($tests | ForEach-Object { "not ($_)" }) -join ' and ') + ')' }
        elseif ($tests.Count -gt 1) { '(' + ($tests -join ' or ') + ')' }
        else { $tests[0] }
    }
    @($parts) -join " $($Policy.Condition.ToLowerInvariant()) "
}

# The pools of a subnet rebuilt: its range and exclusions as pools for every client, without the
# ranges of its policies, which are pools kept for their class with their options. $Policies: Name,
# Ranges, OptionData. A pool with other settings of its own is left to the configuration of Kea.
function Set-PSGPOKeaSubnetPool {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A configuration in memory, written by Save-PSGPOKeaConfiguration.')]
    param(
        [Parameter(Mandatory)] [System.Collections.IDictionary]$Subnet,
        [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope,
        [AllowEmptyCollection()] [hashtable[]]$Policies,
        [string[]]$PolicyNames,
        [bool]$Syntax3
    )

    foreach ($pool in @($Subnet['pools'])) {
        if (-not $pool) { continue }
        $own = @($pool.Keys | Where-Object { $_ -notin 'pool', 'client-class', 'client-classes', 'option-data' -and -not (Test-PSGPOKeaEmptyValue -Value $pool[$_]) })
        $classes = @(@($pool['client-class']) + @($pool['client-classes']) | Where-Object { $_ })
        $ours = $classes.Count -eq 1 -and "$($classes[0])" -in $PolicyNames
        if (-not $ours -and ($classes.Count -or @($pool['option-data']).Where({ $_ }).Count)) { $own += 'client-class' }
        if ($own.Count) { throw "A pool of the subnet $($Scope.ScopeId) has its own settings ($(@($own | Sort-Object -Unique) -join ', ')): its addresses are changed in the configuration of Kea." }
    }
    $taken = [System.Collections.Generic.List[long[]]]::new()
    foreach ($policy in @($Policies)) { foreach ($range in @($policy.Ranges)) { if ($range) { $taken.Add([long[]]@([long](ConvertTo-PSGPODhcpAddressNumber -Address $range.StartAddress), [long](ConvertTo-PSGPODhcpAddressNumber -Address $range.EndAddress))) } } }
    $exclusions = [System.Collections.Generic.List[long[]]]::new()
    foreach ($each in @($Scope.Exclusions)) { $exclusions.Add([long[]]@([long](ConvertTo-PSGPODhcpAddressNumber -Address $each.StartAddress), [long](ConvertTo-PSGPODhcpAddressNumber -Address $each.EndAddress))) }
    $first = [long](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.StartRange)
    $last = [long](ConvertTo-PSGPODhcpAddressNumber -Address $Scope.EndRange)
    foreach ($range in $taken) {
        if ($range[0] -lt $first -or $range[1] -gt $last) { throw "A range of a policy ($(ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$range[0])) - $(ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$range[1]))) is out of the range of the scope $($Scope.ScopeId): change the policy first." }
        foreach ($each in $exclusions) { if ($range[0] -le $each[1] -and $range[1] -ge $each[0]) { throw "A range of a policy of Kea holds excluded addresses of the scope $($Scope.ScopeId) ($(ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$each[0])) - $(ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$each[1])))." } }
    }
    # The addresses for every client: the scope without its exclusions and the ranges of its policies.
    $holes = [GPOToolsDhcpScope]@{ ScopeId = $Scope.ScopeId; StartRange = $Scope.StartRange; EndRange = $Scope.EndRange; Exclusions = [GPOToolsDhcpRange[]]@(@($Scope.Exclusions) + @(foreach ($each in $taken) { [GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$each[0])), (ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]$each[1]))) }) | Where-Object { $_ }) }
    $pools = [System.Collections.Generic.List[object]]::new()
    foreach ($range in [GPOToolsDhcpRange[]](ConvertTo-PSGPODhcpPool -Scope $holes)) { $pools.Add([ordered]@{ pool = "$($range.StartAddress) - $($range.EndAddress)" }) }
    foreach ($policy in @($Policies)) {
        foreach ($range in @($policy.Ranges)) {
            if (-not $range) { continue }
            $pool = [ordered]@{ pool = "$($range.StartAddress) - $($range.EndAddress)" }
            if ($Syntax3) { $pool['client-classes'] = @($policy.Name) } else { $pool['client-class'] = $policy.Name }
            if (@($policy.OptionData).Count) { $pool['option-data'] = [object[]]@($policy.OptionData | ForEach-Object { ConvertFrom-Json -InputObject (ConvertTo-Json -InputObject $_ -Depth 20) -AsHashtable }) }
            $pools.Add($pool)
        }
    }
    $sorted = @($pools | Sort-Object { [long](ConvertTo-PSGPODhcpAddressNumber -Address ("$($_['pool'])" -split '\s*-\s*')[0]) })
    $Subnet['pools'] = [object[]]$sorted
}

# The policies of the scopes of a subnet as Set-PSGPOKeaSubnetPool takes them: their ranges, the
# options of their pools.
function Get-PSGPOKeaSubnetPolicy {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration, [Parameter(Mandatory)] [System.Collections.IDictionary]$Subnet, [Parameter(Mandatory)] [string]$ScopeId)

    foreach ($entry in @(Get-PSGPOKeaPolicyEntry -Configuration $Configuration)) {
        if (-not $entry.Policy -or $entry.ScopeId -ne $ScopeId) { continue }
        $pools = @($Subnet['pools'] | Where-Object { Test-PSGPOKeaPoolClass -Pool $_ -Name $entry.Name })
        @{
            Name = $entry.Name
            Ranges = [GPOToolsDhcpRange[]]@(foreach ($pool in $pools) { ConvertFrom-PSGPOKeaPool -Pool "$($pool['pool'])" })
            OptionData = @(if ($pools.Count) { @($pools[0]['option-data'] | Where-Object { $_ }) })
        }
    }
}

# A policy created, changed or deleted: its class, its place among the classes (its rank), its
# pools or its place in require-client-classes of its subnet, its options moved with it.
function Set-PSGPOKeaDhcpPolicy {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [AllowNull()] [GPOToolsDhcpPolicy]$Old, [AllowNull()] [GPOToolsDhcpPolicy]$New)

    $test = if ($New) { ConvertTo-PSGPOKeaPolicyTest -Policy $New }
    $shown = if ($New) { $New } else { $Old }
    $what = "$(if (-not $Old) { 'Create' } elseif (-not $New) { 'Delete' } else { 'Change' }) the policy (client class) $($shown.Name)"
    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Uri, $what)) { return }
    $syntax3 = Test-PSGPOKeaClassSyntax3 -DhcpServer $DhcpServer
    $scopeId = if ($Scope) { $Scope.ScopeId } else { '' }
    Save-PSGPOKeaConfiguration -DhcpServer $DhcpServer -What $what -Confirm:$false -Change {
        param($Configuration)
        $classes = [System.Collections.Generic.List[object]]::new()
        foreach ($each in @($Configuration['client-classes'])) { if ($each) { $classes.Add($each) } }
        $subnet = if ($Scope) { (Find-PSGPOKeaSubnet -Configuration $Configuration -Scope $Scope).Subnet }
        $options = [System.Collections.Generic.List[object]]::new()
        $context = [ordered]@{}
        if ($Old) {
            $found = @($classes | Where-Object { "$($_['name'])" -eq $Old.Name })
            if (-not $found.Count) { throw "Kea has no client class $($Old.Name)." }
            $class = $found[0]
            $kept = if ($class['user-context']) { $class['user-context']['oaduc-policy'] }
            if (-not $kept) { throw "The client class $($Old.Name) was not written by HGPM: its test is changed in the configuration of Kea." }
            foreach ($each in @($class['user-context'].Keys)) { if ($each -ne 'oaduc-policy') { $context[$each] = $class['user-context'][$each] } }
            foreach ($each in @($class['option-data'])) { if ($each) { $options.Add($each) } }
            if ($subnet) {
                $pools = @($subnet['pools'] | Where-Object { Test-PSGPOKeaPoolClass -Pool $_ -Name $Old.Name })
                if ($pools.Count) { foreach ($each in @($pools[0]['option-data'])) { if ($each) { $options.Add($each) } } }
                foreach ($key in 'require-client-classes', 'evaluate-additional-classes') {
                    if ($null -ne $subnet[$key]) { $subnet[$key] = [object[]]@($subnet[$key] | Where-Object { "$_" -ne $Old.Name }) }
                }
            }
            [void]$classes.Remove($class)
        } elseif (@($classes | Where-Object { "$($_['name'])" -eq $New.Name }).Count) {
            throw "Kea has a client class $($New.Name) already."
        }
        $ranges = @($New.Ranges | Where-Object { $_ })
        if ($New) {
            # The settings of its class HGPM does not write are kept (next-server, boot-file-name...).
            if (-not $Old) { $class = [ordered]@{} }
            foreach ($key in 'only-if-required', 'only-in-additional-list', 'valid-lifetime', 'option-data', 'user-context') { $class.Remove($key) }
            $class['name'] = $New.Name
            $class['test'] = if ($New.Enabled) { $test } else { "not member('ALL')" }
            if ($Scope -and -not $ranges.Count) {
                if ($syntax3) { $class['only-in-additional-list'] = $true } else { $class['only-if-required'] = $true }
                $key = if ($syntax3) { 'evaluate-additional-classes' } else { 'require-client-classes' }
                $subnet[$key] = [object[]]@(@($subnet[$key] | Where-Object { $_ }) + $New.Name)
            }
            if ($null -ne $New.LeaseDuration) { $class['valid-lifetime'] = [int]$New.LeaseDuration.TotalSeconds }
            if (-not $ranges.Count -and $options.Count) { $class['option-data'] = [object[]]$options.ToArray() }
            $context['oaduc-policy'] = [ordered]@{
                scope = $scopeId
                description = "$($New.Description)"
                enabled = [bool]$New.Enabled
                condition = $New.Condition
                conditions = @(foreach ($each in @($New.Conditions)) { [ordered]@{ type = $each.Type; operator = $each.Operator; values = @($each.Value) } })
            }
            $class['user-context'] = $context
            # Its rank among the classes of its level: Kea gives an option of the first class.
            $level = @($classes | Where-Object { $_['user-context'] -and $_['user-context']['oaduc-policy'] -and "$($_['user-context']['oaduc-policy']['scope'])" -eq $scopeId })
            if (-not $Scope) { $level = @($classes | Where-Object { -not ($_['user-context'] -and $_['user-context']['oaduc-policy'] -and "$($_['user-context']['oaduc-policy']['scope'])") }) }
            $rank = if ($New.ProcessingOrder -ge 1) { [Math]::Min($New.ProcessingOrder, $level.Count + 1) } else { $level.Count + 1 }
            if ($rank -le $level.Count) { $classes.Insert($classes.IndexOf($level[$rank - 1]), $class) }
            elseif ($level.Count) { $classes.Insert($classes.IndexOf($level[-1]) + 1, $class) }
            else { $classes.Add($class) }
        }
        $Configuration['client-classes'] = $classes
        if ($subnet) {
            # The pools of the subnet: those of its policies, this one changed.
            $policies = @(Get-PSGPOKeaSubnetPolicy -Configuration $Configuration -Subnet $subnet -ScopeId $scopeId | Where-Object { -not $New -or $_.Name -ne $New.Name })
            $names = @($policies.Name) + @(if ($Old) { $Old.Name }) + @(if ($New) { $New.Name })
            if ($New -and $ranges.Count) { $policies += @{ Name = $New.Name; Ranges = [GPOToolsDhcpRange[]]$ranges; OptionData = @($options) } }
            $current = ConvertFrom-PSGPOKeaSubnet -Entry @{ Subnet = $subnet; Lifetime = 0 }
            Set-PSGPOKeaSubnetPool -Subnet $subnet -Scope $current -Policies $policies -PolicyNames $names -Syntax3 $syntax3
        }
    }
}
