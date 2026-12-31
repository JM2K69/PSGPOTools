<#
    The DHCP servers of a domain: those of Windows authorized in it (Active Directory lists them in
    CN=NetServices,CN=Services of the configuration of the forest: an object dHCPClass by server,
    its dhcpServers "i<address>$rcn=<name>$f0x00000000$s<name>$"; the older Windows listed them in
    dhcpServers of CN=DhcpRoot too), and those of Kea and ISC dhcpd the configuration of the domain
    names (Dhcp.Servers), with those OADUC left in the domain (PSGPOOaduc.ps1). Their secrets (the
    password of the API of Kea, the key of OMAPI) are never written: given to the commands, or asked
    by the console, they are kept for the session only.
#>

# The secrets of the DHCP servers given in this session, by the name of the server.
$script:PSGPODhcpCredential = @{}

# The keys of an entry of Dhcp.Servers.
$script:PSGPODhcpServerKeys = @('Name', 'Kind', 'Uri', 'UserName', 'Host', 'Port', 'KeyName', 'ConfigurationPath', 'LeasesPath')

# A value of dhcpServers: its address and DNS name; $null when it is not one.
function ConvertFrom-PSGPODhcpServerValue {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([AllowEmptyString()] [string]$Value)

    $found = @{ IPAddress = ''; DnsName = '' }
    foreach ($field in ($Value -split '\$')) {
        if (-not $field) { continue }
        switch ($field[0]) {
            'i' { $found.IPAddress = $field.Substring(1) }
            's' { $found.DnsName = $field.Substring(1) }
            'r' { if (-not $found.DnsName -and $field -match '^rcn=(.+)$') { $found.DnsName = $Matches[1] } }
        }
    }
    if (-not $found.IPAddress) { return $null }
    $found
}

function ConvertTo-PSGPODhcpServerValue {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string]$DnsName, [Parameter(Mandatory)] [string]$IPAddress)

    "i$IPAddress`$rcn=$DnsName`$f0x00000000`$s$DnsName`$"
}

# The container of the DHCP servers of the forest: CN=NetServices,CN=Services of its configuration.
function Get-PSGPODhcpNetServicesName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] $Connection)

    $root = Invoke-PSGPOLdapSearch -Connection $Connection -SearchBase '' -Scope Base -Attribute 'configurationNamingContext'
    $configuration = Get-PSGPOLdapValue -Entry $root -Name 'configurationNamingContext'
    if (-not $configuration) { throw 'The domain controller does not give the configuration of its forest (configurationNamingContext).' }
    "CN=NetServices,CN=Services,$configuration"
}

# The DHCP servers authorized in the domain of $Directory, by their DNS name.
function Get-PSGPODhcpAuthorizedServerList {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpAuthorizedServer])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory)

    $found = [System.Collections.Generic.List[GPOToolsDhcpAuthorizedServer]]::new()
    if ($Directory -is [GPOToolsLdapDirectory]) {
        $connection = New-PSGPODirectoryConnection -Directory $Directory
        try {
            $container = Get-PSGPODhcpNetServicesName -Connection $connection
            $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
            foreach ($entry in @(Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $container -Scope OneLevel -Filter '(objectClass=dHCPClass)' -Attribute 'dhcpServers' -AllowMissing)) {
                foreach ($value in @($entry.Attributes['dhcpServers'])) {
                    $parsed = ConvertFrom-PSGPODhcpServerValue -Value $value
                    if (-not $parsed -or -not $seen.Add("$($parsed.IPAddress) $($parsed.DnsName)")) { continue }
                    $found.Add([GPOToolsDhcpAuthorizedServer]@{ DnsName = $parsed.DnsName; IPAddress = $parsed.IPAddress; DistinguishedName = $entry.DistinguishedName })
                }
            }
        } catch {
            Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The DHCP servers authorized in $($Directory.DomainName) cannot be read from $($Directory.Server)." -ErrorRecord $_
            throw
        } finally {
            $connection.Dispose()
        }
    } elseif ($Directory.DhcpAuthorized) {
        foreach ($each in $Directory.DhcpAuthorized) { $found.Add($each) }
    }
    $found.Sort([System.Comparison[GPOToolsDhcpAuthorizedServer]] { param($a, $b) [string]::Compare($a.DnsName, $b.DnsName, [System.StringComparison]::OrdinalIgnoreCase) })
    $found.ToArray()
}

# A DHCP server authorized in the domain ($Remove $false) or no longer ($true), as Windows does:
# the object CN=<its name> of CN=NetServices (created with CN=DhcpRoot when the forest has none),
# its address added to it or removed (the object deleted with its last address); the old list of
# CN=DhcpRoot loses it too. Then the audit log.
function Set-PSGPODhcpAuthorization {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it ask -WhatIf and -Confirm.')]
    [OutputType([GPOToolsDhcpAuthorizedServer])]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [string]$DnsName,
        [Parameter(Mandatory)] [string]$IPAddress,
        [switch]$Remove
    )

    $DnsName = $DnsName.Trim().TrimEnd('.').ToLowerInvariant()
    $parsed = $null
    if (-not [System.Net.IPAddress]::TryParse($IPAddress, [ref]$parsed) -or $parsed.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { throw "'$IPAddress' is not an IPv4 address." }
    $IPAddress = "$parsed"
    if ($DnsName -notmatch '^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*$') { throw "'$DnsName' is not a DNS name." }
    $current = @(Get-PSGPODhcpAuthorizedServerList -Directory $Directory | Where-Object { $_.IPAddress -eq $IPAddress -and $_.DnsName -eq $DnsName })
    if ($Remove -and -not $current.Count) { throw "The DHCP server $DnsName ($IPAddress) is not authorized in $($Directory.DomainName)." }
    if (-not $Remove -and $current.Count) { throw "The DHCP server $DnsName ($IPAddress) is authorized in $($Directory.DomainName) already." }
    $verb = if ($Remove) { 'Unauthorize' } else { 'Authorize' }
    $Directory.AssertWritable()
    $value = ConvertTo-PSGPODhcpServerValue -DnsName $DnsName -IPAddress $IPAddress
    $distinguishedName = ''
    if ($Directory -is [GPOToolsLdapDirectory]) {
        $connection = New-PSGPODirectoryConnection -Directory $Directory
        try {
            $container = Get-PSGPODhcpNetServicesName -Connection $connection
            $distinguishedName = "CN=$([GPOToolsDirectory]::EscapeRdnValue($DnsName)),$container"
            $object = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $distinguishedName -Scope Base -Attribute 'dhcpServers' -AllowMissing
            $root = "CN=DhcpRoot,$container"
            $rootEntry = Invoke-PSGPOLdapSearch -Connection $connection -SearchBase $root -Scope Base -Attribute 'dhcpServers' -AllowMissing
            if ($Remove) {
                foreach ($holder in @(@($object, $distinguishedName), @($rootEntry, $root))) {
                    if (-not $holder[0]) { continue }
                    $values = @($holder[0].Attributes['dhcpServers'])
                    $kept = @($values | Where-Object { $parsedValue = ConvertFrom-PSGPODhcpServerValue -Value $_; -not ($parsedValue -and $parsedValue.IPAddress -eq $IPAddress -and $parsedValue.DnsName -eq $DnsName) })
                    if ($kept.Count -eq $values.Count) { continue }
                    if ($holder[1] -eq $distinguishedName -and -not $kept.Count) {
                        Send-PSGPOLdapChange -Connection $connection -Request ([System.DirectoryServices.Protocols.DeleteRequest]::new($distinguishedName))
                        continue
                    }
                    $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($holder[1])
                    $modification = [System.DirectoryServices.Protocols.DirectoryAttributeModification]@{ Name = 'dhcpServers'; Operation = 'Delete' }
                    foreach ($each in @($values | Where-Object { $_ -notin $kept })) { [void]$modification.Add([string]$each) }
                    [void]$request.Modifications.Add($modification)
                    Send-PSGPOLdapChange -Connection $connection -Request $request
                }
            } else {
                # The root of the DHCP servers, as the first authorization of a forest makes it.
                if (-not $rootEntry) {
                    $request = [System.DirectoryServices.Protocols.AddRequest]::new($root, 'dHCPClass')
                    foreach ($pair in @(@('dhcpUniqueKey', '0'), @('dhcpType', '0'), @('dhcpFlags', '0'), @('dhcpIdentification', 'This is a server'))) { [void]$request.Attributes.Add([System.DirectoryServices.Protocols.DirectoryAttribute]::new($pair[0], [string]$pair[1])) }
                    Send-PSGPOLdapChange -Connection $connection -Request $request
                }
                if ($object) {
                    $request = [System.DirectoryServices.Protocols.ModifyRequest]::new($distinguishedName, [System.DirectoryServices.Protocols.DirectoryAttributeOperation]::Add, 'dhcpServers', [string]$value)
                } else {
                    $request = [System.DirectoryServices.Protocols.AddRequest]::new($distinguishedName, 'dHCPClass')
                    foreach ($pair in @(@('dhcpUniqueKey', '0'), @('dhcpType', '1'), @('dhcpFlags', '0'), @('dhcpIdentification', 'DHCP Server object'), @('dhcpServers', $value))) { [void]$request.Attributes.Add([System.DirectoryServices.Protocols.DirectoryAttribute]::new($pair[0], [string]$pair[1])) }
                }
                Send-PSGPOLdapChange -Connection $connection -Request $request
            }
        } catch {
            Write-PSGPOLogEntry -Level Error -Source 'LDAP' -Message "The DHCP server $DnsName ($IPAddress) cannot be $(if ($Remove) { 'unauthorized' } else { 'authorized' }) on $($Directory.Server)." -ErrorRecord $_
            $base = $_.Exception.GetBaseException()
            if ($base.PSObject.Properties['Response'] -and $base.Response) { throw (Get-PSGPOLdapChangeErrorMessage -ErrorRecord $_ -Change "The authorization of the DHCP server $DnsName" -Directory $Directory) }
            throw
        } finally {
            $connection.Dispose()
        }
    } else {
        if ($null -eq $Directory.DhcpAuthorized) { $Directory.DhcpAuthorized = [System.Collections.Generic.List[GPOToolsDhcpAuthorizedServer]]::new() }
        $distinguishedName = "CN=$DnsName,CN=NetServices,CN=Services,CN=Configuration,$($Directory.Domain.DistinguishedName)"
        if ($Remove) { [void]$Directory.DhcpAuthorized.RemoveAll([Predicate[GPOToolsDhcpAuthorizedServer]] { param($each) $each.IPAddress -eq $IPAddress -and $each.DnsName -eq $DnsName }) }
        else { $Directory.DhcpAuthorized.Add([GPOToolsDhcpAuthorizedServer]@{ DnsName = $DnsName; IPAddress = $IPAddress; DistinguishedName = $distinguishedName }) }
    }
    Write-PSGPOAuditEntry -Directory $Directory -Action "$($verb)DhcpServer" -Target $distinguishedName -ObjectClass 'dHCPClass' -ObjectName $DnsName -Details ([ordered]@{ IPAddress = $IPAddress })
    if (-not $Remove) { [GPOToolsDhcpAuthorizedServer]@{ DnsName = $DnsName; IPAddress = $IPAddress; DistinguishedName = $distinguishedName } }
}

# The wrong entries of Dhcp.Servers: their messages.
function Test-PSGPODhcpServerData {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()] [object[]]$Server)

    $names = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($each in @($Server)) {
        if ($null -eq $each) { continue }
        if ($each -isnot [System.Collections.IDictionary]) { 'Dhcp.Servers holds a table for each server (@{ Kind = ...; Name = ... }).'; continue }
        $name = "$($each['Name'])".Trim()
        $label = if ($name) { "The DHCP server '$name' of Dhcp.Servers" } else { 'A DHCP server of Dhcp.Servers' }
        if (-not $name) { "$label has no Name." }
        elseif (-not $names.Add($name)) { "$label is there twice." }
        foreach ($key in $each.Keys) {
            if ("$key" -notin $script:PSGPODhcpServerKeys) { "$label has the setting $key, which HGPM does not know: $($script:PSGPODhcpServerKeys -join ', ') (never a secret)." }
        }
        switch ("$($each['Kind'])") {
            'Kea' {
                $uri = $null
                if (-not [uri]::TryCreate("$($each['Uri'])", [System.UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -notin 'http', 'https') { "$label needs the Uri of the API of Kea (http://dhcp1.contoso.com:8000/)." }
            }
            'Isc' {
                if (-not "$($each['Host'])".Trim()) { "$label needs the Host of OMAPI." }
                if ($null -ne $each['Port']) {
                    $port = 0
                    if (-not [int]::TryParse("$($each['Port'])", [ref]$port) -or $port -lt 1 -or $port -gt 65535) { "$label has a Port from 1 to 65535." }
                }
                if (-not "$($each['ConfigurationPath'])".Trim()) { "$label needs the ConfigurationPath of its dhcpd.conf." }
            }
            default { "$label has a Kind Kea or Isc (the DHCP servers of Windows are those authorized in the domain)." }
        }
    }
}

# The entries of Dhcp.Servers of the configuration in use, then those of OADUC whose name none of
# them has.
function Get-PSGPODhcpServerEntry {
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param()

    $own = @((Get-PSGPOConfigurationData).Dhcp.Servers | Where-Object { $_ -is [System.Collections.IDictionary] -and "$($_['Name'])".Trim() -and "$($_['Kind'])" -in 'Kea', 'Isc' })
    $own
    Select-PSGPOOaducEntry -Entry (Get-PSGPOOaducConfiguration).Servers -Name @($own | ForEach-Object { "$($_['Name'])".Trim() }) -Kind 'DHCP server'
}

# An entry of Dhcp.Servers as the configuration keeps it: a table, without its empty values.
function ConvertTo-PSGPODhcpServerData {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Entry)

    $kept = @{}
    foreach ($key in $Entry.Keys) { if ($null -ne $Entry[$key] -and "$($Entry[$key])" -ne '') { $kept["$key"] = $Entry[$key] } }
    $kept
}

# The entries of Dhcp.Servers written to the configuration of the domain, its other settings kept;
# checked first. $Entry is the list as the domain has it now, changed: read again
# (Use-PSGPODomainConfiguration -Force) before it is made. Those of OADUC are then in it, and its
# roles are written with them (Add-PSGPOOaducTakeOver).
function Save-PSGPODhcpServerEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Private: the commands that call it support -WhatIf.')]
    param(
        [Parameter(Mandatory)] [GPOToolsDirectory]$Directory,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [object[]]$Entry
    )

    Use-PSGPODomainConfiguration -Directory $Directory
    $state = $script:PSGPOConfigurationState
    if ($state.Problem) { throw "The configuration of the domain cannot be read, its DHCP servers are not saved: $($state.Problem)" }
    $override = @{}
    foreach ($key in $state.Override.Keys) { if ($key -ne 'AddOns') { $override[$key] = $state.Override[$key] } }
    $values = ConvertTo-PSGPOFlatConfiguration -Data $override
    $values['Dhcp.Servers'] = [object[]]@(foreach ($each in $Entry) { ConvertTo-PSGPODhcpServerData -Entry $each })
    Add-PSGPOOaducTakeOver -Value $values -Key 'Dhcp.Servers'
    Save-PSGPODomainConfiguration -Directory $Directory -Values $values -Confirm:$false
}

# The DHCP server of an entry of Dhcp.Servers, with its secret when given (or given before in the
# session).
function New-PSGPODhcpServerFromEntry {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'An object made, nothing changed.')]
    [OutputType([GPOToolsDhcpServer])]
    param([Parameter(Mandatory)] [System.Collections.IDictionary]$Entry, [AllowNull()] [GPOToolsDirectory]$Directory, [AllowNull()] [pscredential]$Credential)

    $name = "$($Entry['Name'])".Trim()
    if ($Credential) { $script:PSGPODhcpCredential[$name] = $Credential }
    elseif ($script:PSGPODhcpCredential.ContainsKey($name)) { $Credential = $script:PSGPODhcpCredential[$name] }
    $server = if ("$($Entry['Kind'])" -eq 'Kea') {
        [GPOToolsKeaDhcpServer]::new("$($Entry['Uri'])", $Credential)
    } else {
        $port = if ($Entry['Port']) { [int]$Entry['Port'] } else { 7911 }
        [GPOToolsIscDhcpServer]::new("$($Entry['Host'])", $port, $Credential, "$($Entry['ConfigurationPath'])", "$($Entry['LeasesPath'])")
    }
    $server.Name = $name
    $server.Directory = $Directory
    $server
}

# The secret a DHCP server needs and does not have: the user of the API of Kea (UserName of its
# entry), the key of OMAPI (KeyName); empty when it needs none or has it.
function Get-PSGPODhcpMissingCredential {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer)

    $entry = @(Get-PSGPODhcpServerEntry | Where-Object { "$($_['Name'])".Trim() -eq $DhcpServer.Name }) | Select-Object -First 1
    if ($DhcpServer -is [GPOToolsKeaDhcpServer] -and -not $DhcpServer.Credential -and $entry -and "$($entry['UserName'])") { return "$($entry['UserName'])" }
    if ($DhcpServer -is [GPOToolsIscDhcpServer] -and -not $DhcpServer.OmapiKey) { return $(if ($entry -and "$($entry['KeyName'])") { "$($entry['KeyName'])" } else { 'omapi_key' }) }
    ''
}

# The secret of a DHCP server given for the session: kept by its name, set on the server.
function Set-PSGPODhcpServerCredential {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The session only.')]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [pscredential]$Credential)

    $script:PSGPODhcpCredential[$DhcpServer.Name] = $Credential
    if ($DhcpServer -is [GPOToolsKeaDhcpServer]) { $DhcpServer.Credential = $Credential; $DhcpServer.Configuration = $null }
    elseif ($DhcpServer -is [GPOToolsIscDhcpServer]) { $DhcpServer.OmapiKey = $Credential }
}

# The DHCP servers of a domain: in memory those of its description; else the servers of Windows
# authorized in it, then those of Dhcp.Servers of its configuration.
function Get-PSGPODhcpServerList {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpServer])]
    param([Parameter(Mandatory)] [GPOToolsDirectory]$Directory, [hashtable]$Secret = @{})

    if ($Directory -isnot [GPOToolsLdapDirectory]) {
        foreach ($each in @($Directory.DhcpServers)) { if ($each) { $each } }
        return
    }
    Use-PSGPODomainConfiguration -Directory $Directory
    $names = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($authorized in @(Get-PSGPODhcpAuthorizedServerList -Directory $Directory)) {
        if (-not $names.Add($authorized.DnsName)) { continue }
        $server = [GPOToolsWindowsDhcpServer]::new($authorized.DnsName)
        $server.Directory = $Directory
        $server
    }
    foreach ($entry in @(Get-PSGPODhcpServerEntry)) {
        $name = "$($entry['Name'])".Trim()
        if (-not $names.Add($name)) { continue }
        New-PSGPODhcpServerFromEntry -Entry $entry -Directory $Directory -Credential $(if ($Secret.ContainsKey("$($entry['Kind'])")) { $Secret["$($entry['Kind'])"] })
    }
}

# A scope of an object of a DHCP server (a reservation, a lease, an option): read again from its
# server.
function Resolve-PSGPODhcpScope {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpScope])]
    param([Parameter(Mandatory)] [GPOToolsDhcpServer]$DhcpServer, [Parameter(Mandatory)] [string]$ScopeId)

    $scope = $DhcpServer.FindScope($ScopeId)
    if (-not $scope) { throw "The DHCP server $($DhcpServer.Name) has no scope $ScopeId." }
    $scope
}

# The server an object of a DHCP server was read from; an error for an object made by hand.
function Get-PSGPODhcpObjectServer {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpServer])]
    param([Parameter(Mandatory)] [object]$InputObject)

    $server = $InputObject.DhcpServer
    if (-not $server) { throw "$($InputObject.GetType().Name) $InputObject was not read from a DHCP server (Get-PSGPODhcpServer, Get-PSGPODhcpScope)." }
    $server
}

# Ranges given as text: "192.168.250.150-192.168.250.159", or one address; an error for what is
# not one.
function ConvertTo-PSGPODhcpRangeList {
    [CmdletBinding()]
    [OutputType([GPOToolsDhcpRange[]])]
    param([AllowEmptyCollection()] [AllowNull()] [object[]]$Value)

    $ranges = foreach ($each in @($Value)) {
        if ($null -eq $each -or "$each".Trim() -eq '') { continue }
        if ($each -is [GPOToolsDhcpRange]) { [GPOToolsDhcpRange]::new($each.StartAddress, $each.EndAddress); continue }
        $parts = @("$each" -split '\s*-\s*' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if ($parts.Count -eq 1) { $parts += $parts[0] }
        if ($parts.Count -ne 2 -or $null -eq (ConvertTo-PSGPODhcpAddressNumber -Address $parts[0]) -or $null -eq (ConvertTo-PSGPODhcpAddressNumber -Address $parts[1])) { throw "'$each' is not a range of IPv4 addresses (192.168.250.150-192.168.250.159)." }
        [GPOToolsDhcpRange]::new($parts[0], $parts[1])
    }
    , [GPOToolsDhcpRange[]]@($ranges)
}
