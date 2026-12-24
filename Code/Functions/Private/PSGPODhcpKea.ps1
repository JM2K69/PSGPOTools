<#
    Kea over its REST API: the commands of its control agent (Kea 2), or of the server itself (Kea
    3), in JSON. Its scopes, reservations and options are those of its configuration (config-get):
    a subnet4 of Dhcp4 or of one of its shared networks, its pools, its reservations, its
    option-data. A change is made in the configuration read, which is checked (config-test), applied
    (config-set) and written to its file (config-write); a change made meanwhile by another (the
    hash of the configuration, Kea 2.4 and later) refuses it. Its leases with the hook lease_cmds
    (lease4-get-all, lease4-del).
#>

# A command sent to Kea; its answer (Result, Text, Arguments). Throws what Kea answers when it
# refuses the command (result 1, error; 2, unsupported); result 3 (nothing found) with -AllowEmpty.
function Invoke-PSGPOKeaCommand {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer,
        [Parameter(Mandatory)] [string]$Command,
        [System.Collections.IDictionary]$Arguments,
        [switch]$AllowEmpty
    )

    $body = [ordered]@{ command = $Command; service = @('dhcp4') }
    if ($Arguments) { $body['arguments'] = $Arguments }
    $request = @{
        Uri = $DhcpServer.Uri
        Method = 'Post'
        ContentType = 'application/json'
        Body = ConvertTo-Json -InputObject $body -Depth 100 -Compress
        TimeoutSec = 30
        SkipHttpErrorCheck = $true
        ErrorAction = 'Stop'
    }
    if ($DhcpServer.Credential) {
        $request.Authentication = 'Basic'
        $request.Credential = $DhcpServer.Credential
        if ($DhcpServer.Uri -match '^http:') { $request.AllowUnencryptedAuthentication = $true }
    }
    try { $response = Invoke-WebRequest @request }
    catch { throw "The REST API of Kea $($DhcpServer.Uri) does not answer: $($_.Exception.GetBaseException().Message)" }
    if ([int]$response.StatusCode -eq 401) { throw "The REST API of Kea $($DhcpServer.Uri) refuses the user$(if ($DhcpServer.Credential) { " $($DhcpServer.Credential.UserName)" }): its user and password are required (-Credential)." }
    if ([int]$response.StatusCode -ge 400) { throw "The REST API of Kea $($DhcpServer.Uri) answers $([int]$response.StatusCode) to ${Command}: $($response.Content)" }
    $content = if ($response.Content -is [byte[]]) { [System.Text.Encoding]::UTF8.GetString($response.Content) } else { "$($response.Content)" }
    $answer = ConvertFrom-Json -InputObject $content -AsHashtable -Depth 200 -ErrorAction Stop
    # The control agent answers a list, one answer by service; the server itself one answer.
    if ($answer -is [System.Collections.IList]) { $answer = $answer[0] }
    $result = [int]$answer['result']
    if ($result -eq 3 -and $AllowEmpty) { return @{ Result = 3; Text = "$($answer['text'])"; Arguments = $answer['arguments'] } }
    if ($result -eq 2) { throw "Kea $($DhcpServer.Uri) does not know the command $Command$(if ($Command -like 'lease4-*') { ' (the hook lease_cmds is not loaded)' }): $($answer['text'])" }
    if ($result -ne 0) { throw "Kea $($DhcpServer.Uri) refuses ${Command}: $($answer['text'])" }
    @{ Result = 0; Text = "$($answer['text'])"; Arguments = $answer['arguments'] }
}

# The configuration of Kea read again (config-get), and its hash; its version read once.
function Read-PSGPOKeaConfiguration {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer)

    if (-not $DhcpServer.Version) {
        $version = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'version-get'
        $DhcpServer.Version = "Kea $("$($version.Text)" -replace '^\s*', '')"
    }
    $answer = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'config-get'
    $configuration = $answer.Arguments['Dhcp4']
    if ($null -eq $configuration) { throw "Kea $($DhcpServer.Uri) gives no configuration of a DHCPv4 server (Dhcp4)." }
    $DhcpServer.Configuration = $configuration
    $DhcpServer.ConfigurationHash = "$($answer.Arguments['hash'])"
    $configuration
}

# The subnets of the configuration (those of Dhcp4 and of its shared networks), each with the
# lease duration it has (its own, of its shared network, or of the server: 7200 s by default).
function Get-PSGPOKeaSubnet {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration)

    $default = if ($null -ne $Configuration['valid-lifetime']) { [int]$Configuration['valid-lifetime'] } else { 7200 }
    foreach ($subnet in @($Configuration['subnet4'])) { if ($subnet) { @{ Subnet = $subnet; Lifetime = $(if ($null -ne $subnet['valid-lifetime']) { [int]$subnet['valid-lifetime'] } else { $default }); SharedNetwork = $null } } }
    foreach ($network in @($Configuration['shared-networks'])) {
        if (-not $network) { continue }
        $shared = if ($null -ne $network['valid-lifetime']) { [int]$network['valid-lifetime'] } else { $default }
        foreach ($subnet in @($network['subnet4'])) { if ($subnet) { @{ Subnet = $subnet; Lifetime = $(if ($null -ne $subnet['valid-lifetime']) { [int]$subnet['valid-lifetime'] } else { $shared }); SharedNetwork = $network } } }
    }
}

# The subnet of a scope in the configuration; throws when Kea has it no more.
function Find-PSGPOKeaSubnet {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    foreach ($each in @(Get-PSGPOKeaSubnet -Configuration $Configuration)) {
        if ("$($each.Subnet['subnet'])".Split('/')[0] -eq $Scope.ScopeId) { return $each }
    }
    throw "Kea has no subnet $($Scope.ScopeId) (any more)."
}

# A pool of Kea ("192.168.250.100 - 192.168.250.149" or "192.168.250.0/26") as a range.
function ConvertFrom-PSGPOKeaPool {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpRange])]
    param([Parameter(Mandatory)] [string]$Pool)

    if ($Pool -match '^\s*([\d.]+)\s*-\s*([\d.]+)\s*$') { return [GPOToolsDhcpRange]::new($Matches[1], $Matches[2]) }
    if ($Pool -match '^\s*([\d.]+)/(\d+)\s*$') {
        $start = ConvertTo-PSGPODhcpAddressNumber -Address $Matches[1]
        $length = [int]$Matches[2]
        $size = [uint32]([Math]::Pow(2, 32 - $length) - 1)
        return [GPOToolsDhcpRange]::new((ConvertFrom-PSGPODhcpAddressNumber -Number $start), (ConvertFrom-PSGPODhcpAddressNumber -Number ([uint32]($start + $size))))
    }
    $null
}

# A subnet of Kea as a scope: its name and description in its user-context (name, comment or
# description), its pools as its range and exclusions.
function ConvertFrom-PSGPOKeaSubnet {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpScope])]
    param([Parameter(Mandatory)] [hashtable]$Entry)

    $subnet = $Entry.Subnet
    $parts = "$($subnet['subnet'])".Split('/')
    $scope = [GPOToolsDhcpScope]::new()
    $scope.ScopeId = $parts[0]
    $scope.PrefixLength = [int]$parts[1]
    $scope.SubnetMask = Get-PSGPODhcpSubnetMask -PrefixLength $scope.PrefixLength
    $scope.SubnetId = [int]$subnet['id']
    $context = $subnet['user-context']
    if ($context) {
        $scope.Name = "$($context['name'])"
        $scope.Description = if ($context['description']) { "$($context['description'])" } else { "$($context['comment'])" }
    }
    $pools = [GPOToolsDhcpRange[]]@(foreach ($pool in @($subnet['pools'])) { if ($pool -and $pool['pool']) { ConvertFrom-PSGPOKeaPool -Pool "$($pool['pool'])" } })
    $range = ConvertFrom-PSGPODhcpPool -Pool $pools
    $scope.StartRange = $range.StartRange
    $scope.EndRange = $range.EndRange
    $scope.Exclusions = $range.Exclusions
    $scope.LeaseDuration = [timespan]::FromSeconds($Entry.Lifetime)
    $scope
}

function Get-PSGPOKeaDhcpScope {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpScope])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer)

    $configuration = Read-PSGPOKeaConfiguration -DhcpServer $DhcpServer
    foreach ($entry in @(Get-PSGPOKeaSubnet -Configuration $configuration)) { ConvertFrom-PSGPOKeaSubnet -Entry $entry }
}

# The configuration read last, or read now.
function Get-PSGPOKeaCurrentConfiguration {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer)

    if ($null -ne $DhcpServer.Configuration) { return $DhcpServer.Configuration }
    Read-PSGPOKeaConfiguration -DhcpServer $DhcpServer
}

function Get-PSGPOKeaDhcpReservation {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpReservation])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    $found = Find-PSGPOKeaSubnet -Configuration (Get-PSGPOKeaCurrentConfiguration -DhcpServer $DhcpServer) -Scope $Scope
    foreach ($each in @($found.Subnet['reservations'])) {
        # A reservation of an address, by the MAC address of its client.
        if (-not $each -or -not $each['ip-address']) { continue }
        $reservation = [GPOToolsDhcpReservation]::new()
        $reservation.IPAddress = "$($each['ip-address'])"
        $reservation.ClientId = if ($each['hw-address']) { ConvertTo-PSGPODhcpClientId -ClientId "$($each['hw-address'])" } else { "$($each['client-id'])" }
        $reservation.Name = "$($each['hostname'])"
        $context = $each['user-context']
        if ($context) { $reservation.Description = if ($context['description']) { "$($context['description'])" } else { "$($context['comment'])" } }
        $reservation
    }
}

# The leases of a subnet (lease4-get-all), and its reservations no client holds (Reserved).
function Get-PSGPOKeaDhcpLease {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpLease])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope)

    $subnetId = $Scope.SubnetId
    if (-not $subnetId) { $subnetId = [int](Find-PSGPOKeaSubnet -Configuration (Get-PSGPOKeaCurrentConfiguration -DhcpServer $DhcpServer) -Scope $Scope).Subnet['id'] }
    $answer = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'lease4-get-all' -Arguments ([ordered]@{ subnets = @($subnetId) }) -AllowEmpty
    $held = @{}
    $now = [datetime]::Now
    foreach ($each in @(if ($answer.Arguments) { $answer.Arguments['leases'] })) {
        if (-not $each) { continue }
        $lease = [GPOToolsDhcpLease]::new()
        $lease.IPAddress = "$($each['ip-address'])"
        $lease.ClientId = ConvertTo-PSGPODhcpClientId -ClientId "$($each['hw-address'])"
        $lease.HostName = "$($each['hostname'])"
        $lifetime = [long]$each['valid-lft']
        if ($lifetime -ne [uint32]::MaxValue) { $lease.Expires = [DateTimeOffset]::FromUnixTimeSeconds([long]$each['cltt'] + $lifetime).LocalDateTime }
        $lease.State = switch ([int]$each['state']) {
            1 { 'Declined' }
            2 { 'Expired' }
            default { if ($null -ne $lease.Expires -and $lease.Expires -lt $now) { 'Expired' } else { 'Active' } }
        }
        $held[$lease.IPAddress] = $true
        $lease
    }
    foreach ($reservation in @(Get-PSGPOKeaDhcpReservation -DhcpServer $DhcpServer -Scope $Scope)) {
        if ($held.ContainsKey($reservation.IPAddress)) { continue }
        $lease = [GPOToolsDhcpLease]::new()
        $lease.IPAddress = $reservation.IPAddress
        $lease.ClientId = $reservation.ClientId
        $lease.HostName = $reservation.Name
        $lease.Description = $reservation.Description
        $lease.State = 'Reserved'
        $lease
    }
}

# The option-data of a level: of Dhcp4, of a subnet, of a reservation of a subnet.
function Get-PSGPOKeaOptionData {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration, [AllowNull()] [GPOToolsDhcpScope]$Scope, [string]$ReservationAddress, [switch]$Create)

    $holder = if (-not $Scope) { $Configuration } else {
        $subnet = (Find-PSGPOKeaSubnet -Configuration $Configuration -Scope $Scope).Subnet
        if ($ReservationAddress) {
            $reservation = @($subnet['reservations'] | Where-Object { $_ -and "$($_['ip-address'])" -eq $ReservationAddress })
            if (-not $reservation.Count) { throw "Kea has no reservation $ReservationAddress in $($Scope.ScopeId)." }
            $reservation[0]
        } else { $subnet }
    }
    if ($Create -and $null -eq $holder['option-data']) { $holder['option-data'] = [System.Collections.Generic.List[object]]::new() }
    $holder
}

function Get-PSGPOKeaDhcpOption {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpOption])]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [string]$ReservationAddress)

    $configuration = if ($Scope) { Get-PSGPOKeaCurrentConfiguration -DhcpServer $DhcpServer } else { Read-PSGPOKeaConfiguration -DhcpServer $DhcpServer }
    $definitions = [GPOToolsDhcpOptionDefinition[]]@(Get-PSGPOKeaDhcpOptionDefinition -DhcpServer $DhcpServer -Configuration $configuration)
    $holder = Get-PSGPOKeaOptionData -Configuration $configuration -Scope $Scope -ReservationAddress $ReservationAddress
    foreach ($each in @($holder['option-data'])) {
        if (-not $each -or ($each['space'] -and "$($each['space'])" -ne 'dhcp4')) { continue }
        ConvertFrom-PSGPOKeaOptionData -Entry $each -Definitions $definitions
    }
    if ($ReservationAddress) { return }
    # The options of the policies of the level: of their class, or of their pools.
    $scopeId = if ($Scope) { $Scope.ScopeId } else { '' }
    $subnet = if ($Scope) { $holder }
    foreach ($entry in @(Get-PSGPOKeaPolicyEntry -Configuration $configuration)) {
        if ($entry.ScopeId -ne $scopeId) { continue }
        $data = @($entry.Class['option-data'])
        if ($subnet) {
            $pools = @($subnet['pools'] | Where-Object { Test-PSGPOKeaPoolClass -Pool $_ -Name $entry.Name })
            if ($pools.Count) { $data += @($pools[0]['option-data']) }
        }
        foreach ($each in $data) {
            if (-not $each -or ($each['space'] -and "$($each['space'])" -ne 'dhcp4')) { continue }
            ConvertFrom-PSGPOKeaOptionData -Entry $each -Definitions $definitions -PolicyName $entry.Name
        }
    }
}

# The configuration changed by $Change applied: refused when another changed it since it was read
# (its hash), checked by Kea (config-test), applied (config-set) and written to its file
# (config-write). Read again after, whatever happened.
function Save-PSGPOKeaConfiguration {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [Parameter(Mandatory)] [scriptblock]$Change, [Parameter(Mandatory)] [string]$What)

    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Uri, $What)) { return }
    $configuration = Read-PSGPOKeaConfiguration -DhcpServer $DhcpServer
    $hash = $DhcpServer.ConfigurationHash
    & $Change $configuration
    try {
        if ($hash) {
            $now = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'config-hash-get'
            if ("$($now.Arguments['hash'])" -ne $hash) { throw "The configuration of Kea $($DhcpServer.Uri) changed meanwhile: read it again." }
        }
        $arguments = [ordered]@{ Dhcp4 = $configuration }
        $null = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'config-test' -Arguments $arguments
        $null = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'config-set' -Arguments $arguments
        try { $null = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'config-write' }
        catch { throw "$What is applied by Kea $($DhcpServer.Uri) but not written to its file (it is lost when Kea restarts): $($_.Exception.Message)" }
    } catch {
        Write-PSGPOLogEntry -Level Error -Source 'Kea' -Message "$What on $($DhcpServer.Uri) failed." -ErrorRecord $_
        throw
    } finally {
        $DhcpServer.Configuration = $null
    }
}

# The pools of a scope for Kea: its range without its exclusions. A pool with more than its
# addresses (options, classes) is kept as it is: its range and exclusions are then refused.
# A value of the configuration that sets nothing: none, an empty text, list or table.
function Test-PSGPOKeaEmptyValue {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()] [object]$Value)

    if ($null -eq $Value) { return $true }
    if ($Value -is [string]) { return $Value -eq '' }
    if ($Value -is [System.Collections.IDictionary]) { return $Value.Count -eq 0 }
    if ($Value -is [System.Collections.IList]) { return $Value.Count -eq 0 }
    $false
}

# The lease duration of a subnet (valid-lifetime): its bounds (min-valid-lifetime,
# max-valid-lifetime of the subnet, else of the server) widened when they do not hold it, or Kea
# refuses the configuration.
function Set-PSGPOKeaLifetime {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'A configuration in memory, written by Save-PSGPOKeaConfiguration.')]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Subnet, [Parameter(Mandatory)] [System.Collections.IDictionary]$Configuration, [Parameter(Mandatory)] [int]$Seconds)

    $previous = $Subnet['valid-lifetime']
    $Subnet['valid-lifetime'] = $Seconds
    # config-get gives a subnet without bounds of its own its lease duration as min and max: they
    # follow it, or a lease duration set and set back would leave the subnet wider than it was.
    if ($null -ne $previous -and $null -ne $Subnet['min-valid-lifetime'] -and $null -ne $Subnet['max-valid-lifetime'] -and [long]$Subnet['min-valid-lifetime'] -eq [long]$previous -and [long]$Subnet['max-valid-lifetime'] -eq [long]$previous) {
        $Subnet['min-valid-lifetime'] = $Seconds
        $Subnet['max-valid-lifetime'] = $Seconds
        return
    }
    $minimum = if ($null -ne $Subnet['min-valid-lifetime']) { [long]$Subnet['min-valid-lifetime'] } elseif ($null -ne $Configuration['min-valid-lifetime']) { [long]$Configuration['min-valid-lifetime'] } else { $null }
    $maximum = if ($null -ne $Subnet['max-valid-lifetime']) { [long]$Subnet['max-valid-lifetime'] } elseif ($null -ne $Configuration['max-valid-lifetime']) { [long]$Configuration['max-valid-lifetime'] } else { $null }
    if ($null -ne $minimum -and $minimum -gt $Seconds) { $Subnet['min-valid-lifetime'] = $Seconds }
    if ($null -ne $maximum -and $maximum -lt $Seconds) { $Subnet['max-valid-lifetime'] = $Seconds }
}

function ConvertTo-PSGPOKeaPool {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [AllowNull()] [object]$Current)

    # The settings a pool has of its own: config-get gives the empty ones too (option-data: []).
    foreach ($pool in @($Current)) {
        if (-not $pool) { continue }
        $own = @($pool.Keys | Where-Object { $_ -ne 'pool' -and -not (Test-PSGPOKeaEmptyValue -Value $pool[$_]) })
        if ($own.Count) { throw "A pool of the subnet $($Scope.ScopeId) has its own settings ($($own -join ', ')): its addresses are changed in the configuration of Kea." }
    }
    # ConvertTo-PSGPODhcpPool gives its array as one object: @() around it would hold one item.
    $ranges = [GPOToolsDhcpRange[]](ConvertTo-PSGPODhcpPool -Scope $Scope)
    , [object[]]@(foreach ($range in $ranges) { [ordered]@{ pool = "$($range.StartAddress) - $($range.EndAddress)" } })
}

function Set-PSGPOKeaDhcpScope {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Old, [AllowNull()] [GPOToolsDhcpScope]$New)

    if ($New) {
        $problem = Test-PSGPODhcpScope -Scope $New
        if ($problem) { throw $problem }
        if ($New.State -ne 'Active') { throw 'A subnet of Kea is always active: delete it to stop it.' }
        if ($Old -and ($New.ScopeId -ne $Old.ScopeId -or $New.SubnetMask -ne $Old.SubnetMask)) { throw 'The network and the mask of a scope do not change: create another scope.' }
    }
    $what = if (-not $Old) { "Create the subnet $($New.ScopeId)" } elseif (-not $New) { "Delete the subnet $($Old.ScopeId)" } else { "Change the subnet $($Old.ScopeId)" }
    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Uri, $what)) { return }
    Save-PSGPOKeaConfiguration -DhcpServer $DhcpServer -What $what -Confirm:$false -Change {
        param($Configuration)
        if (-not $Old) {
            foreach ($each in @(Get-PSGPOKeaSubnet -Configuration $Configuration)) {
                if ("$($each.Subnet['subnet'])".Split('/')[0] -eq $New.ScopeId) { throw "Kea has the subnet $($New.ScopeId) already." }
            }
            $ids = @(Get-PSGPOKeaSubnet -Configuration $Configuration | ForEach-Object { [int]$_.Subnet['id'] })
            $subnet = [ordered]@{
                # Measure-Object gives a double, which ConvertTo-Json writes 2.0: Kea wants an integer.
                id = [int]$(if ($ids.Count) { ($ids | Measure-Object -Maximum).Maximum + 1 } else { 1 })
                subnet = "$($New.ScopeId)/$(Get-PSGPODhcpPrefixLength -SubnetMask $New.SubnetMask)"
                pools = ConvertTo-PSGPOKeaPool -Scope $New -Current $null
            }
            Set-PSGPOKeaLifetime -Subnet $subnet -Configuration $Configuration -Seconds ([int]$New.LeaseDuration.TotalSeconds)
            $context = [ordered]@{}
            if ($New.Name) { $context['name'] = $New.Name }
            if ($New.Description) { $context['comment'] = $New.Description }
            if ($context.Count) { $subnet['user-context'] = $context }
            $list = [System.Collections.Generic.List[object]]::new()
            foreach ($each in @($Configuration['subnet4'])) { if ($each) { $list.Add($each) } }
            $list.Add($subnet)
            $Configuration['subnet4'] = $list
            return
        }
        $found = Find-PSGPOKeaSubnet -Configuration $Configuration -Scope $Old
        if (-not $New) {
            $holder = if ($found.SharedNetwork) { $found.SharedNetwork } else { $Configuration }
            $holder['subnet4'] = [object[]]@($holder['subnet4'] | Where-Object { -not [object]::ReferenceEquals($_, $found.Subnet) })
            # The classes of its policies go with it.
            $names = @(Get-PSGPOKeaPolicyEntry -Configuration $Configuration | Where-Object { $_.Policy -and $_.ScopeId -eq $Old.ScopeId } | ForEach-Object { $_.Name })
            if ($names.Count) { $Configuration['client-classes'] = [object[]]@($Configuration['client-classes'] | Where-Object { $_ -and "$($_['name'])" -notin $names }) }
            return
        }
        $subnet = $found.Subnet
        if ($New.StartRange -ne $Old.StartRange -or $New.EndRange -ne $Old.EndRange -or (@($New.Exclusions | ForEach-Object { "$_" }) -join ',') -ne (@($Old.Exclusions | ForEach-Object { "$_" }) -join ',')) {
            # The ranges of its policies stay pools kept for them.
            $policies = @(Get-PSGPOKeaSubnetPolicy -Configuration $Configuration -Subnet $subnet -ScopeId $Old.ScopeId)
            Set-PSGPOKeaSubnetPool -Subnet $subnet -Scope $New -Policies $policies -PolicyNames @($policies | ForEach-Object { $_.Name }) -Syntax3 (Test-PSGPOKeaClassSyntax3 -DhcpServer $DhcpServer)
        }
        if ($New.LeaseDuration -ne $Old.LeaseDuration) { Set-PSGPOKeaLifetime -Subnet $subnet -Configuration $Configuration -Seconds ([int]$New.LeaseDuration.TotalSeconds) }
        $context = if ($subnet['user-context']) { $subnet['user-context'] } else { [ordered]@{} }
        if ($New.Name) { $context['name'] = $New.Name } else { $context.Remove('name') }
        $context.Remove('description')
        if ($New.Description) { $context['comment'] = $New.Description } else { $context.Remove('comment') }
        if ($context.Count) { $subnet['user-context'] = $context } else { $subnet.Remove('user-context') }
    }
}

function Set-PSGPOKeaDhcpReservation {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [AllowNull()] [GPOToolsDhcpReservation]$Old, [AllowNull()] [GPOToolsDhcpReservation]$New)

    if ($New) {
        $problem = Test-PSGPODhcpReservation -Scope $Scope -Reservation $New
        if ($problem) { throw $problem }
        if ($New.Type -ne 'Dhcp') { throw 'A reservation of Kea answers DHCP clients only.' }
    }
    $what = if (-not $Old) { "Add the reservation $($New.IPAddress)" } elseif (-not $New) { "Delete the reservation $($Old.IPAddress)" } else { "Change the reservation $($Old.IPAddress)" }
    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Uri, $what)) { return }
    Save-PSGPOKeaConfiguration -DhcpServer $DhcpServer -What $what -Confirm:$false -Change {
        param($Configuration)
        $subnet = (Find-PSGPOKeaSubnet -Configuration $Configuration -Scope $Scope).Subnet
        $list = [System.Collections.Generic.List[object]]::new()
        $kept = $null
        foreach ($each in @($subnet['reservations'])) {
            if (-not $each) { continue }
            if ($Old -and "$($each['ip-address'])" -eq $Old.IPAddress) { $kept = $each; continue }
            if ($New -and "$($each['ip-address'])" -eq $New.IPAddress) { throw "The address $($New.IPAddress) is reserved already ($($each['hostname']))." }
            if ($New -and $each['hw-address'] -and (ConvertTo-PSGPODhcpClientId -ClientId "$($each['hw-address'])") -eq (ConvertTo-PSGPODhcpClientId -ClientId $New.ClientId)) { throw "The client $($New.ClientId) has a reservation already ($($each['ip-address']))." }
            $list.Add($each)
        }
        if ($Old -and -not $kept) { throw "Kea has no reservation $($Old.IPAddress) in $($Scope.ScopeId)." }
        if ($New) {
            # Its options and other settings kept when it changes.
            $entry = if ($kept) { $kept } else { [ordered]@{} }
            $entry['hw-address'] = (ConvertTo-PSGPODhcpClientId -ClientId $New.ClientId).Replace('-', ':')
            $entry['ip-address'] = $New.IPAddress
            if ($New.Name) { $entry['hostname'] = $New.Name } else { $entry.Remove('hostname') }
            $context = if ($entry['user-context']) { $entry['user-context'] } else { [ordered]@{} }
            $context.Remove('description')
            if ($New.Description) { $context['comment'] = $New.Description } else { $context.Remove('comment') }
            if ($context.Count) { $entry['user-context'] = $context } else { $entry.Remove('user-context') }
            $list.Add($entry)
        }
        $subnet['reservations'] = $list
    }
}

function Remove-PSGPOKeaDhcpLease {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [Parameter(Mandatory)] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpLease]$Lease)

    if ($Lease.State -eq 'Reserved') { throw "$($Lease.IPAddress) is a reservation no client holds: delete the reservation." }
    if (-not $PSCmdlet.ShouldProcess($Lease.IPAddress, 'Delete the lease')) { return }
    $null = Invoke-PSGPOKeaCommand -DhcpServer $DhcpServer -Command 'lease4-del' -Arguments ([ordered]@{ 'ip-address' = $Lease.IPAddress })
}

function Set-PSGPOKeaDhcpOption {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)] [GPOToolsKeaDhcpServer]$DhcpServer, [AllowNull()] [GPOToolsDhcpScope]$Scope, [Parameter(Mandatory)] [GPOToolsDhcpOption]$Option, [bool]$Remove)

    if ($Option.OptionId -eq 51 -and -not $Option.PolicyName) { throw 'Kea gives the lease duration of the scope (valid-lifetime), not an option 51: change the lease duration of the scope.' }
    $known = $DhcpServer.FindOptionDefinition($Option.OptionId, '')
    if (-not $known) { throw "Kea does not define the option $($Option.OptionId): define it first (Add-PSGPODhcpOptionDefinition)." }
    $name = if ($known.KeaName) { $known.KeaName } else { $known.Name }
    $definition = ConvertTo-PSGPODhcpOptionCheck -Definition $known
    $values = if ($Remove) { @() } else { ConvertTo-PSGPODhcpOptionValue -Definition $definition -Value $Option.Value }
    $what = "$(if ($Remove) { 'Delete' } else { 'Set' }) the option $($Option.OptionId) ($name)$(if ($Option.PolicyName) { " of the policy $($Option.PolicyName)" })"
    if (-not $PSCmdlet.ShouldProcess($DhcpServer.Uri, $what)) { return }
    Save-PSGPOKeaConfiguration -DhcpServer $DhcpServer -What $what -Confirm:$false -Change {
        param($Configuration)
        $holders = if ($Option.PolicyName) {
            # A policy: its class, or its pools when it has ranges.
            $class = @($Configuration['client-classes'] | Where-Object { $_ -and "$($_['name'])" -eq $Option.PolicyName })
            if (-not $class.Count) { throw "Kea has no client class $($Option.PolicyName)." }
            $pools = if ($Option.Level -eq 'Scope') { @((Find-PSGPOKeaSubnet -Configuration $Configuration -Scope $Scope).Subnet['pools'] | Where-Object { Test-PSGPOKeaPoolClass -Pool $_ -Name $Option.PolicyName }) } else { @() }
            if ($pools.Count) { $pools } else { $class[0] }
        } else {
            Get-PSGPOKeaOptionData -Configuration $Configuration -Scope $(if ($Option.Level -ne 'Server') { $Scope }) -ReservationAddress $(if ($Option.Level -eq 'Reservation') { $Option.ReservationAddress })
        }
        foreach ($holder in @($holders)) {
            $list = [System.Collections.Generic.List[object]]::new()
            $found = $false
            foreach ($each in @($holder['option-data'])) {
                if (-not $each) { continue }
                if (Test-PSGPOKeaOptionEntry -Entry $each -OptionId $Option.OptionId -Name $name) { $found = $true; continue }
                $list.Add($each)
            }
            if ($Remove -and -not $found) { throw "The option $($Option.OptionId) is not set there." }
            if (-not $Remove) { $list.Add([ordered]@{ name = $name; data = (ConvertTo-PSGPOKeaOptionText -Definition $definition -Value $values) }) }
            $holder['option-data'] = $list
        }
    }
}
