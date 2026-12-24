<#
    The DHCP servers of a network, as the DHCP console of Windows (dhcpmgmt.msc) shows them: their
    scopes (the IPv4 networks they give addresses in), the addresses of a scope they give and those
    excluded, its reservations, its leases, and the options given to the clients (of the server, of
    a scope, of a reservation). Three servers: the DHCP server of Windows Server (over its own RPC,
    [MS-DHCPM]), Kea (its REST API, the control agent) and ISC dhcpd (OMAPI and its files).

    GPOToolsDhcpServer holds a server in memory (a sample, the tests); GPOToolsWindowsDhcpServer,
    GPOToolsKeaDhcpServer and GPOToolsIscDhcpServer read the real ones and write their changes there. A
    change goes through AssertWritable: refused for a server read only, and asked first to the
    add-ons of the domain (BeforeChange) before anything is written; then written to the audit log
    of the domain.
#>

# A range of addresses: the addresses a scope gives, or excludes.
class GPOToolsDhcpRange {
    [string]$StartAddress
    [string]$EndAddress

    GPOToolsDhcpRange() {}
    GPOToolsDhcpRange([string]$StartAddress, [string]$EndAddress) {
        $this.StartAddress = $StartAddress
        $this.EndAddress = $EndAddress
    }

    [string] ToString() { return "$($this.StartAddress) - $($this.EndAddress)" }
}

class GPOToolsDhcpScope {
    # The server, by its name
    [string]$Server
    # The network of the scope: 192.168.250.0
    [string]$ScopeId
    [string]$SubnetMask
    [int]$PrefixLength
    [string]$Name
    [string]$Description
    # Active, Inactive: an inactive scope gives no address (Windows); those of Kea and ISC dhcpd are
    # always active
    [string]$State = 'Active'
    # The addresses it gives: from the first of its ranges to the last
    [string]$StartRange
    [string]$EndRange
    # The addresses between them it does not give: the exclusions of Windows, the gaps between the
    # pools of Kea and between the ranges of ISC dhcpd
    [GPOToolsDhcpRange[]]$Exclusions = @()
    # How long a client keeps its address: option 51 (Windows), valid-lifetime (Kea),
    # default-lease-time (ISC dhcpd)
    [timespan]$LeaseDuration
    # Kea: the id of its subnet
    [int]$SubnetId
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return "[$($this.ScopeId)] $($this.Name)".TrimEnd() }
}

class GPOToolsDhcpReservation {
    [string]$Server
    [string]$ScopeId
    [string]$IPAddress
    # The MAC address of the client: 00-15-5d-00-fa-10
    [string]$ClientId
    [string]$Name
    [string]$Description
    # The clients it answers (Windows): Dhcp, Bootp, Both
    [string]$Type = 'Dhcp'
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return "[$($this.IPAddress)] $($this.Name)".TrimEnd() }
}

class GPOToolsDhcpLease {
    [string]$Server
    [string]$ScopeId
    [string]$IPAddress
    # The MAC address of the client: 00-15-5d-00-fa-20
    [string]$ClientId
    [string]$HostName
    # Active, Expired, Declined, Reserved (a reservation no client has taken yet)
    [string]$State = 'Active'
    # When it ends; $null: never (a reservation, an infinite lease)
    [Nullable[datetime]]$Expires
    [string]$Description
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return "$($this.IPAddress) $($this.ClientId) $($this.HostName)".TrimEnd() }
}

class GPOToolsDhcpOption {
    [string]$Server
    # Server (every scope), Scope, Reservation
    [string]$Level = 'Server'
    [string]$ScopeId
    [string]$ReservationAddress
    [int]$OptionId
    # Its name, as the DHCP console of Windows gives it: Router, DNS Servers, DNS Domain Name
    [string]$Name
    [string[]]$Value = @()
    # IPv4Address, String, UInt8, UInt16, UInt32, UInt64, Int32, Boolean, Fqdn, Binary,
    # Encapsulated, IPv6Address, Record
    [string]$Type = 'String'
    # The policy it is given by (Windows, the client classes of Kea); empty: to every client
    [string]$PolicyName
    # The vendor class it belongs to (Windows: Microsoft Windows 2000 Options...); empty: a
    # standard option
    [string]$VendorClass
    # The user class it is given to (Windows, before the policies); empty: to every client
    [string]$UserClass
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return "$($this.OptionId) $($this.Name): $(@($this.Value) -join ', ')" }
}

# The definition of an option: its code, its name, the type of its values, whether it takes a list
# of them. A standard option is known by the server (the RFCs); the others are defined by its
# administrator ("Set Predefined Options" of the DHCP console of Windows, option-def of Kea,
# "option ... code ..." of dhcpd.conf).
class GPOToolsDhcpOptionDefinition {
    [string]$Server
    [int]$OptionId
    [string]$Name
    # IPv4Address, String, UInt8, UInt16, UInt32, UInt64, Int32, Boolean, Fqdn, Binary,
    # Encapsulated, IPv6Address, Record
    [string]$Type = 'String'
    # It takes a list of values
    [bool]$Multiple
    [string]$Description
    # The vendor class it belongs to (Windows); empty: a standard option
    [string]$VendorClass
    # Kea: the types of the fields of a Record (uint8, ipv4-address, string...)
    [string[]]$RecordTypes = @()
    # Its value when it is given without one (Windows)
    [string[]]$DefaultValue = @()
    # Its names in Kea and in ISC dhcpd
    [string]$KeaName
    [string]$IscName
    # Known by the server: it is not deleted, its type does not change
    [bool]$IsStandard
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return "$($this.OptionId) $($this.Name)" }
}

# A class of clients of the DHCP server of Windows: what a client sends as its user class (option
# 77) or its vendor class (option 60), named. The policies and the options of a vendor class name
# them.
class GPOToolsDhcpClass {
    [string]$Server
    [string]$Name
    # User, Vendor
    [string]$Type = 'User'
    [string]$Description
    # What the client sends: as text when it is text, and as hexadecimal (4d-53-46-54)
    [string]$Data
    [string]$DataHex
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return "$($this.Name) ($($this.Type))" }
}

# A condition of a policy: what the client sends, compared with values.
class GPOToolsDhcpPolicyCondition {
    # VendorClass, UserClass, MacAddress, ClientId, Fqdn, RelayAgent, CircuitId, RemoteId,
    # SubscriberId
    [string]$Type
    # EQ: one of the values; NE: none of them
    [string]$Operator = 'EQ'
    # The values: a class by its name (VendorClass, UserClass), an address or an identifier in
    # hexadecimal, a name; ending with *: what starts so; for Fqdn, starting with *: what ends so
    [string[]]$Value = @()

    [string] ToString() { return "$($this.Type) $($this.Operator) $(@($this.Value) -join ', ')" }
}

# A policy: the clients its conditions choose get its options, and in a scope the addresses of its
# ranges. Those of the server apply in every scope, after those of the scope. The client classes of
# Kea are shown as policies.
class GPOToolsDhcpPolicy {
    [string]$Server
    [string]$Name
    # The scope it applies in; empty: a policy of the server
    [string]$ScopeId
    [string]$Description
    [bool]$Enabled = $true
    # Its rank: the first policy whose conditions hold gives its options first
    [int]$ProcessingOrder
    # How its conditions combine: AND, OR
    [string]$Condition = 'AND'
    [GPOToolsDhcpPolicyCondition[]]$Conditions = @()
    # The addresses it gives, in its scope
    [GPOToolsDhcpRange[]]$Ranges = @()
    # How long its clients keep their address; $null: that of the scope
    [Nullable[timespan]]$LeaseDuration
    # Kea: the test of its client class, as Kea writes it
    [string]$Expression
    hidden [GPOToolsDhcpServer]$DhcpServer

    [string] ToString() { return $this.Name }
}

# A DHCP server authorized in the domain: an entry of dhcpServers of CN=DhcpRoot, and its object
# (dHCPClass) in CN=NetServices,CN=Services of the configuration of the forest.
class GPOToolsDhcpAuthorizedServer {
    [string]$DnsName
    [string]$IPAddress
    [string]$DistinguishedName

    [string] ToString() { return "$($this.DnsName) ($($this.IPAddress))" }
}

class GPOToolsDhcpServer {
    # Its DNS name (Windows, ISC dhcpd), or the address of its REST API (Kea)
    [string]$Name
    # Memory, Windows, Kea, Isc
    [string]$Kind = 'Memory'
    # Its version, read with its scopes
    [string]$Version
    # Where it is read from, shown by the console
    [string]$Source = 'in memory'
    # The changes are refused
    [bool]$IsReadOnly
    # What it cannot change: Scopes (ISC dhcpd: dhcpd.conf), Leases, Options...; empty: all
    [string[]]$ReadOnlyParts = @()
    # The domain its changes are asked to the add-ons of and written to the audit log of; none
    # outside a domain
    hidden [GPOToolsDirectory]$Directory
    # In memory: its scopes, their reservations, leases and options, from the JSON description
    hidden [System.Collections.Generic.List[hashtable]]$MemoryScopes
    hidden [System.Collections.Generic.List[GPOToolsDhcpOption]]$MemoryOptions
    # In memory: the definitions of options of its administrator, its classes and its policies
    hidden [System.Collections.Generic.List[GPOToolsDhcpOptionDefinition]]$MemoryDefinitions
    hidden [System.Collections.Generic.List[GPOToolsDhcpClass]]$MemoryClasses
    hidden [System.Collections.Generic.List[GPOToolsDhcpPolicy]]$MemoryPolicies
    # In memory: the kind of server it stands for (Windows, Kea, Isc), from the JSON description
    hidden [string]$MemoryKind

    GPOToolsDhcpServer() {}
    GPOToolsDhcpServer([string]$Name) {
        if ([string]::IsNullOrWhiteSpace($Name)) { throw 'The name of the DHCP server is required.' }
        $this.Name = $Name
    }

    # Its scopes, read each time, by their network.
    [GPOToolsDhcpScope[]] GetScopes() {
        $scopes = [System.Collections.Generic.List[GPOToolsDhcpScope]]::new()
        foreach ($scope in @($this.LoadScopes())) {
            $scope.Server = $this.Name
            $scope.DhcpServer = $this
            $scopes.Add($scope)
        }
        $scopes.Sort([System.Comparison[GPOToolsDhcpScope]] { param($a, $b) [GPOToolsDhcpServer]::CompareAddress($a.ScopeId, $b.ScopeId) })
        return $scopes.ToArray()
    }

    # A scope by its network; $null when the server does not have it.
    [GPOToolsDhcpScope] FindScope([string]$ScopeId) {
        foreach ($scope in $this.GetScopes()) { if ($scope.ScopeId -eq $ScopeId) { return $scope } }
        return $null
    }

    [GPOToolsDhcpReservation[]] ReadReservations([GPOToolsDhcpScope]$Scope) {
        if ($null -eq $Scope) { throw 'The scope is required.' }
        $found = [System.Collections.Generic.List[GPOToolsDhcpReservation]]::new()
        foreach ($each in @($this.LoadReservations($Scope))) {
            $each.Server = $this.Name
            $each.ScopeId = $Scope.ScopeId
            $each.DhcpServer = $this
            $found.Add($each)
        }
        $found.Sort([System.Comparison[GPOToolsDhcpReservation]] { param($a, $b) [GPOToolsDhcpServer]::CompareAddress($a.IPAddress, $b.IPAddress) })
        return $found.ToArray()
    }

    [GPOToolsDhcpLease[]] ReadLeases([GPOToolsDhcpScope]$Scope) {
        if ($null -eq $Scope) { throw 'The scope is required.' }
        $found = [System.Collections.Generic.List[GPOToolsDhcpLease]]::new()
        foreach ($each in @($this.LoadLeases($Scope))) {
            $each.Server = $this.Name
            $each.ScopeId = $Scope.ScopeId
            $each.DhcpServer = $this
            $found.Add($each)
        }
        $found.Sort([System.Comparison[GPOToolsDhcpLease]] { param($a, $b) [GPOToolsDhcpServer]::CompareAddress($a.IPAddress, $b.IPAddress) })
        return $found.ToArray()
    }

    # The options of the server ($Scope $null), of a scope, or of a reservation of a scope.
    [GPOToolsDhcpOption[]] ReadOptions([GPOToolsDhcpScope]$Scope, [string]$ReservationAddress) {
        if ($ReservationAddress -and $null -eq $Scope) { throw 'The scope of the reservation is required.' }
        $found = [System.Collections.Generic.List[GPOToolsDhcpOption]]::new()
        foreach ($each in @($this.LoadOptions($Scope, $ReservationAddress))) {
            $each.Server = $this.Name
            $each.Level = if ($ReservationAddress) { 'Reservation' } elseif ($Scope) { 'Scope' } else { 'Server' }
            $each.ScopeId = if ($Scope) { $Scope.ScopeId }
            $each.ReservationAddress = $ReservationAddress
            $each.DhcpServer = $this
            $found.Add($each)
        }
        $found.Sort([System.Comparison[GPOToolsDhcpOption]] { param($a, $b) $a.OptionId.CompareTo($b.OptionId) })
        return $found.ToArray()
    }

    # Creates a scope (its network, mask, range, name, description, state, lease duration and
    # exclusions). The scope written.
    [GPOToolsDhcpScope] NewScope([GPOToolsDhcpScope]$Scope) {
        if ($null -eq $Scope) { throw 'The scope is required.' }
        $this.AssertWritable('Scopes')
        $this.SaveScope($null, $Scope)
        $this.Audit('NewDhcpScope', $Scope.ScopeId, 'dhcpScope', $Scope.Name, @{ Range = "$($Scope.StartRange) - $($Scope.EndRange)"; SubnetMask = $Scope.SubnetMask })
        return $this.FindScope($Scope.ScopeId)
    }

    # Changes a scope: its name, description, state, range, exclusions and lease duration.
    [GPOToolsDhcpScope] SetScope([GPOToolsDhcpScope]$Old, [GPOToolsDhcpScope]$New) {
        if ($null -eq $Old -or $null -eq $New) { throw 'The scope and its change are required.' }
        $this.AssertWritable('Scopes')
        $this.SaveScope($Old, $New)
        $this.Audit('SetDhcpScope', $Old.ScopeId, 'dhcpScope', $New.Name, [GPOToolsDhcpServer]::ScopeChange($Old, $New))
        return $this.FindScope($Old.ScopeId)
    }

    # Deletes a scope with its reservations, leases and options.
    [void] RemoveScope([GPOToolsDhcpScope]$Scope) {
        if ($null -eq $Scope) { throw 'The scope is required.' }
        $this.AssertWritable('Scopes')
        $this.SaveScope($Scope, $null)
        $this.Audit('RemoveDhcpScope', $Scope.ScopeId, 'dhcpScope', $Scope.Name, @{})
    }

    # Adds a reservation ($Old $null), changes one, or deletes one ($New $null).
    [GPOToolsDhcpReservation] SetReservation([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpReservation]$Old, [GPOToolsDhcpReservation]$New) {
        if ($null -eq $Scope -or ($null -eq $Old -and $null -eq $New)) { throw 'The scope and the reservation are required.' }
        $this.AssertWritable('Reservations')
        $this.SaveReservation($Scope, $Old, $New)
        $shown = if ($New) { $New } else { $Old }
        $action = if ($Old -and $New) { 'SetDhcpReservation' } elseif ($New) { 'AddDhcpReservation' } else { 'RemoveDhcpReservation' }
        $details = [ordered]@{ ScopeId = $Scope.ScopeId; IPAddress = $shown.IPAddress; ClientId = $shown.ClientId }
        if ($Old -and $New) { $details['Old'] = "$($Old.IPAddress) $($Old.ClientId) $($Old.Name)".TrimEnd() }
        $this.Audit($action, $shown.IPAddress, 'dhcpReservation', $shown.Name, $details)
        if (-not $New) { return $null }
        foreach ($each in $this.ReadReservations($Scope)) { if ($each.IPAddress -eq $New.IPAddress) { return $each } }
        return $null
    }

    # Deletes a lease: the address is free again (a reservation stays).
    [void] RemoveLease([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpLease]$Lease) {
        if ($null -eq $Scope -or $null -eq $Lease) { throw 'The scope and the lease are required.' }
        $this.AssertWritable('Leases')
        $this.DeleteLease($Scope, $Lease)
        $this.Audit('RemoveDhcpLease', $Lease.IPAddress, 'dhcpLease', $Lease.HostName, [ordered]@{ ScopeId = $Scope.ScopeId; ClientId = $Lease.ClientId })
    }

    # Sets the value of an option ($Option.Value), or deletes it ($Option.Value empty, $Remove), at
    # its level (Server, Scope, Reservation).
    [void] SetOption([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpOption]$Option, [bool]$Remove) {
        if ($null -eq $Option) { throw 'The option is required.' }
        if ($Option.Level -ne 'Server' -and $null -eq $Scope) { throw 'The scope of the option is required.' }
        $this.AssertWritable('Options')
        $problem = Test-PSGPODhcpOptionTarget -DhcpServer $this -Scope $Scope -Option $Option
        if ($problem) { throw $problem }
        $this.SaveOption($Scope, $Option, $Remove)
        $target = switch ($Option.Level) { 'Server' { $this.Name } 'Scope' { $Scope.ScopeId } default { $Option.ReservationAddress } }
        $details = [ordered]@{ Level = $Option.Level; OptionId = $Option.OptionId }
        foreach ($name in 'PolicyName', 'VendorClass', 'UserClass') { if ($Option.$name) { $details[$name] = $Option.$name } }
        if (-not $Remove) { $details['Value'] = @($Option.Value) -join ', ' }
        $this.Audit($(if ($Remove) { 'RemoveDhcpOption' } else { 'SetDhcpOption' }), $target, 'dhcpOption', $Option.Name, $details)
    }

    # The definitions of the options the server knows: the standard ones and those of its
    # administrator, by their code; those of the vendor classes after them (Windows).
    [GPOToolsDhcpOptionDefinition[]] ReadOptionDefinitions() {
        $found = [System.Collections.Generic.List[GPOToolsDhcpOptionDefinition]]::new()
        foreach ($each in @($this.LoadOptionDefinitions())) {
            $each.Server = $this.Name
            $each.DhcpServer = $this
            $found.Add($each)
        }
        $found.Sort([System.Comparison[GPOToolsDhcpOptionDefinition]] {
                param($a, $b)
                $byClass = [string]::Compare("$($a.VendorClass)", "$($b.VendorClass)", [System.StringComparison]::OrdinalIgnoreCase)
                if ($byClass) { $byClass } else { $a.OptionId.CompareTo($b.OptionId) }
            })
        return $found.ToArray()
    }

    # The definition of an option by its code (of a vendor class, or a standard one); $null when
    # the server does not define it.
    [GPOToolsDhcpOptionDefinition] FindOptionDefinition([int]$OptionId, [string]$VendorClass) {
        foreach ($each in $this.ReadOptionDefinitions()) {
            if ($each.OptionId -eq $OptionId -and [string]::Equals("$($each.VendorClass)", "$VendorClass", [System.StringComparison]::OrdinalIgnoreCase)) { return $each }
        }
        return $null
    }

    # Defines an option ($Old $null), changes its definition (its name, description and default
    # value; its type and code stay), or deletes it ($New $null): a standard option is not
    # deleted, the values given to it go with it.
    [GPOToolsDhcpOptionDefinition] SetOptionDefinition([GPOToolsDhcpOptionDefinition]$Old, [GPOToolsDhcpOptionDefinition]$New) {
        if ($null -eq $Old -and $null -eq $New) { throw 'The definition of the option is required.' }
        $this.AssertWritable('OptionDefinitions')
        if ($New) {
            $problem = Test-PSGPODhcpOptionDefinition -DhcpServer $this -Old $Old -New $New
            if ($problem) { throw $problem }
        } elseif ($Old.IsStandard) {
            throw "The option $($Old.OptionId) ($($Old.Name)) is a standard option of $($this.Name): it is not deleted."
        }
        $this.SaveOptionDefinition($Old, $New)
        $shown = if ($New) { $New } else { $Old }
        $action = if ($Old -and $New) { 'SetDhcpOptionDefinition' } elseif ($New) { 'AddDhcpOptionDefinition' } else { 'RemoveDhcpOptionDefinition' }
        $details = [ordered]@{ OptionId = $shown.OptionId; Type = $shown.Type; Multiple = $shown.Multiple }
        if ($shown.VendorClass) { $details['VendorClass'] = $shown.VendorClass }
        if ($Old -and $New -and $Old.Name -cne $New.Name) { $details['OldName'] = $Old.Name }
        $this.Audit($action, "$($shown.OptionId)", 'dhcpOptionDefinition', $shown.Name, $details)
        if (-not $New) { return $null }
        return $this.FindOptionDefinition($New.OptionId, $New.VendorClass)
    }

    # The user and vendor classes of the server (Windows), by their kind and name.
    [GPOToolsDhcpClass[]] ReadClasses() {
        $found = [System.Collections.Generic.List[GPOToolsDhcpClass]]::new()
        foreach ($each in @($this.LoadClasses())) {
            $each.Server = $this.Name
            $each.DhcpServer = $this
            $found.Add($each)
        }
        $found.Sort([System.Comparison[GPOToolsDhcpClass]] {
                param($a, $b)
                $byType = [string]::Compare($a.Type, $b.Type, [System.StringComparison]::OrdinalIgnoreCase)
                if ($byType) { $byType } else { [string]::Compare($a.Name, $b.Name, [System.StringComparison]::OrdinalIgnoreCase) }
            })
        return $found.ToArray()
    }

    # Adds a class ($Old $null), changes its description and data, or deletes it ($New $null).
    [GPOToolsDhcpClass] SetClass([GPOToolsDhcpClass]$Old, [GPOToolsDhcpClass]$New) {
        if ($null -eq $Old -and $null -eq $New) { throw 'The class is required.' }
        $this.AssertWritable('Classes')
        if ($New) {
            $problem = Test-PSGPODhcpClass -DhcpServer $this -Old $Old -New $New
            if ($problem) { throw $problem }
        }
        $this.SaveClass($Old, $New)
        $shown = if ($New) { $New } else { $Old }
        $action = if ($Old -and $New) { 'SetDhcpClass' } elseif ($New) { 'AddDhcpClass' } else { 'RemoveDhcpClass' }
        $this.Audit($action, $shown.Name, 'dhcpClass', $shown.Name, [ordered]@{ Type = $shown.Type; Data = $shown.DataHex })
        if (-not $New) { return $null }
        foreach ($each in $this.ReadClasses()) { if ($each.Name -eq $New.Name) { return $each } }
        return $null
    }

    # The policies of a scope, or those of the server ($Scope $null), by their rank.
    [GPOToolsDhcpPolicy[]] ReadPolicies([GPOToolsDhcpScope]$Scope) {
        $found = [System.Collections.Generic.List[GPOToolsDhcpPolicy]]::new()
        foreach ($each in @($this.LoadPolicies($Scope))) {
            $each.Server = $this.Name
            $each.ScopeId = if ($Scope) { $Scope.ScopeId }
            $each.DhcpServer = $this
            $found.Add($each)
        }
        $found.Sort([System.Comparison[GPOToolsDhcpPolicy]] {
                param($a, $b)
                $byOrder = $a.ProcessingOrder.CompareTo($b.ProcessingOrder)
                if ($byOrder) { $byOrder } else { [string]::Compare($a.Name, $b.Name, [System.StringComparison]::OrdinalIgnoreCase) }
            })
        return $found.ToArray()
    }

    # Creates a policy ($Old $null) in a scope or for the server ($Scope $null), changes it, or
    # deletes it ($New $null) with its options.
    [GPOToolsDhcpPolicy] SetPolicy([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpPolicy]$Old, [GPOToolsDhcpPolicy]$New) {
        if ($null -eq $Old -and $null -eq $New) { throw 'The policy is required.' }
        $this.AssertWritable('Policies')
        if ($New) {
            $problem = Test-PSGPODhcpPolicy -DhcpServer $this -Scope $Scope -Old $Old -New $New
            if ($problem) { throw $problem }
        }
        $this.SavePolicy($Scope, $Old, $New)
        $shown = if ($New) { $New } else { $Old }
        $action = if ($Old -and $New) { 'SetDhcpPolicy' } elseif ($New) { 'NewDhcpPolicy' } else { 'RemoveDhcpPolicy' }
        $details = [ordered]@{ ScopeId = $(if ($Scope) { $Scope.ScopeId } else { '' }) }
        if ($New) {
            $details['Condition'] = (@($New.Conditions | ForEach-Object { "$_" }) -join " $($New.Condition) ")
            $details['Enabled'] = $New.Enabled
            if (@($New.Ranges).Count) { $details['Ranges'] = (@($New.Ranges | ForEach-Object { "$_" }) -join ', ') }
        }
        if ($Old -and $New -and $Old.Name -cne $New.Name) { $details['OldName'] = $Old.Name }
        $this.Audit($action, $shown.Name, 'dhcpPolicy', $shown.Name, $details)
        if (-not $New) { return $null }
        foreach ($each in $this.ReadPolicies($Scope)) { if ($each.Name -eq $New.Name) { return $each } }
        return $null
    }

    # A change: refused when the server is read only or cannot change this part, then asked to the
    # add-ons of the domain.
    hidden [void] AssertWritable([string]$Part) {
        if ($this.IsReadOnly) { throw "The DHCP server $($this.Name) is read-only ($($this.Source)): nothing is changed." }
        if ($Part -and $this.ReadOnlyParts -contains $Part) { throw "The DHCP server $($this.Name) cannot change its $(($Part -creplace '(?<=[a-z])(?=[A-Z])', ' ').ToLowerInvariant()) ($($this.Source))." }
        if ($this.Directory -is [GPOToolsLdapDirectory]) { Invoke-PSGPOAddOnBeforeChange -Directory $this.Directory }
    }

    # A change written to the audit log of the domain; outside a domain, to the log of HGPM.
    hidden [void] Audit([string]$Action, [string]$Target, [string]$ObjectClass, [string]$ObjectName, [System.Collections.IDictionary]$Details) {
        $all = [ordered]@{ DhcpServer = $this.Name; DhcpKind = $this.Kind }
        foreach ($key in $Details.Keys) { $all[$key] = $Details[$key] }
        if ($this.Directory) {
            Write-PSGPOAuditEntry -Directory $this.Directory -Action $Action -Target $Target -ObjectClass $ObjectClass -ObjectName $ObjectName -Details $all
        } else {
            Write-PSGPOLogEntry -Level Information -Source 'DHCP' -Message "$Action of $Target on $($this.Name) ($($this.Kind)), outside a domain: not written to an audit log."
        }
    }

    # What changed in a scope, for the audit log.
    static [System.Collections.Specialized.OrderedDictionary] ScopeChange([GPOToolsDhcpScope]$Old, [GPOToolsDhcpScope]$New) {
        $changed = [ordered]@{}
        foreach ($name in 'Name', 'Description', 'State', 'StartRange', 'EndRange', 'LeaseDuration') {
            if ("$($Old.$name)" -cne "$($New.$name)") { $changed[$name] = "$($New.$name)" }
        }
        $oldExclusions = @($Old.Exclusions | ForEach-Object { "$_" }) -join ', '
        $newExclusions = @($New.Exclusions | ForEach-Object { "$_" }) -join ', '
        if ($oldExclusions -ne $newExclusions) { $changed['Exclusions'] = $newExclusions }
        return $changed
    }

    # Two IPv4 addresses in their order (by number, not by text).
    static [int] CompareAddress([string]$A, [string]$B) {
        return [GPOToolsDhcpServer]::AddressNumber($A).CompareTo([GPOToolsDhcpServer]::AddressNumber($B))
    }

    static [uint32] AddressNumber([string]$Address) {
        $parsed = $null
        if (-not [System.Net.IPAddress]::TryParse("$Address", [ref]$parsed) -or $parsed.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { return 0 }
        $bytes = $parsed.GetAddressBytes()
        return ([uint32]$bytes[0] -shl 24) -bor ([uint32]$bytes[1] -shl 16) -bor ([uint32]$bytes[2] -shl 8) -bor [uint32]$bytes[3]
    }

    # In memory: the scopes, reservations, leases and options of the description.
    hidden [GPOToolsDhcpScope[]] LoadScopes() { return [GPOToolsDhcpScope[]]@(Get-PSGPOMemoryDhcpScope -DhcpServer $this) }
    hidden [GPOToolsDhcpReservation[]] LoadReservations([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpReservation[]]@(Get-PSGPOMemoryDhcpItem -DhcpServer $this -Scope $Scope -Kind Reservations) }
    hidden [GPOToolsDhcpLease[]] LoadLeases([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpLease[]]@(Get-PSGPOMemoryDhcpItem -DhcpServer $this -Scope $Scope -Kind Leases) }
    hidden [GPOToolsDhcpOption[]] LoadOptions([GPOToolsDhcpScope]$Scope, [string]$ReservationAddress) { return [GPOToolsDhcpOption[]]@(Get-PSGPOMemoryDhcpOption -DhcpServer $this -Scope $Scope -ReservationAddress $ReservationAddress) }
    hidden [void] SaveScope([GPOToolsDhcpScope]$Old, [GPOToolsDhcpScope]$New) { Set-PSGPOMemoryDhcpScope -DhcpServer $this -Old $Old -New $New }
    hidden [void] SaveReservation([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpReservation]$Old, [GPOToolsDhcpReservation]$New) { Set-PSGPOMemoryDhcpReservation -DhcpServer $this -Scope $Scope -Old $Old -New $New }
    hidden [void] DeleteLease([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpLease]$Lease) { Remove-PSGPOMemoryDhcpLease -DhcpServer $this -Scope $Scope -Lease $Lease }
    hidden [void] SaveOption([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpOption]$Option, [bool]$Remove) { Set-PSGPOMemoryDhcpOption -DhcpServer $this -Scope $Scope -Option $Option -Remove $Remove }
    hidden [GPOToolsDhcpOptionDefinition[]] LoadOptionDefinitions() { return [GPOToolsDhcpOptionDefinition[]]@(Get-PSGPOMemoryDhcpOptionDefinition -DhcpServer $this) }
    hidden [void] SaveOptionDefinition([GPOToolsDhcpOptionDefinition]$Old, [GPOToolsDhcpOptionDefinition]$New) { Set-PSGPOMemoryDhcpOptionDefinition -DhcpServer $this -Old $Old -New $New }
    hidden [GPOToolsDhcpClass[]] LoadClasses() { return [GPOToolsDhcpClass[]]@(Get-PSGPOMemoryDhcpClass -DhcpServer $this) }
    hidden [void] SaveClass([GPOToolsDhcpClass]$Old, [GPOToolsDhcpClass]$New) { Set-PSGPOMemoryDhcpClass -DhcpServer $this -Old $Old -New $New }
    hidden [GPOToolsDhcpPolicy[]] LoadPolicies([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpPolicy[]]@(Get-PSGPOMemoryDhcpPolicy -DhcpServer $this -Scope $Scope) }
    hidden [void] SavePolicy([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpPolicy]$Old, [GPOToolsDhcpPolicy]$New) { Set-PSGPOMemoryDhcpPolicy -DhcpServer $this -Scope $Scope -Old $Old -New $New }

    [string] ToString() { return $this.Name }
}

# The DHCP server of Windows Server, over its RPC ([MS-DHCPM]): dhcpsapi.dll on Windows, the RPC
# client of Samba on Linux; the identity of the user (Kerberos).
class GPOToolsWindowsDhcpServer : GPOToolsDhcpServer {
    # Linux: the binding of the RPC client of Samba, instead of ncacn_ip_tcp:<Name>[seal]
    hidden [string]$RpcBinding

    GPOToolsWindowsDhcpServer([string]$Name) : base($Name) {
        $this.Kind = 'Windows'
        $this.Source = "DHCP server of Windows $Name (RPC)"
    }

    hidden [GPOToolsDhcpScope[]] LoadScopes() { return [GPOToolsDhcpScope[]]@(Get-PSGPOWindowsDhcpScope -DhcpServer $this) }
    hidden [GPOToolsDhcpReservation[]] LoadReservations([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpReservation[]]@(Get-PSGPOWindowsDhcpReservation -DhcpServer $this -Scope $Scope) }
    hidden [GPOToolsDhcpLease[]] LoadLeases([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpLease[]]@(Get-PSGPOWindowsDhcpLease -DhcpServer $this -Scope $Scope) }
    hidden [GPOToolsDhcpOption[]] LoadOptions([GPOToolsDhcpScope]$Scope, [string]$ReservationAddress) { return [GPOToolsDhcpOption[]]@(Get-PSGPOWindowsDhcpOption -DhcpServer $this -Scope $Scope -ReservationAddress $ReservationAddress) }
    hidden [void] SaveScope([GPOToolsDhcpScope]$Old, [GPOToolsDhcpScope]$New) { Set-PSGPOWindowsDhcpScope -DhcpServer $this -Old $Old -New $New }
    hidden [void] SaveReservation([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpReservation]$Old, [GPOToolsDhcpReservation]$New) { Set-PSGPOWindowsDhcpReservation -DhcpServer $this -Scope $Scope -Old $Old -New $New }
    hidden [void] DeleteLease([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpLease]$Lease) { Remove-PSGPOWindowsDhcpLease -DhcpServer $this -Scope $Scope -Lease $Lease }
    hidden [void] SaveOption([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpOption]$Option, [bool]$Remove) { Set-PSGPOWindowsDhcpOption -DhcpServer $this -Scope $Scope -Option $Option -Remove $Remove }
    hidden [GPOToolsDhcpOptionDefinition[]] LoadOptionDefinitions() { return [GPOToolsDhcpOptionDefinition[]]@(Get-PSGPOWindowsDhcpOptionDefinition -DhcpServer $this) }
    hidden [void] SaveOptionDefinition([GPOToolsDhcpOptionDefinition]$Old, [GPOToolsDhcpOptionDefinition]$New) { Set-PSGPOWindowsDhcpOptionDefinition -DhcpServer $this -Old $Old -New $New }
    hidden [GPOToolsDhcpClass[]] LoadClasses() { return [GPOToolsDhcpClass[]]@(Get-PSGPOWindowsDhcpClass -DhcpServer $this) }
    hidden [void] SaveClass([GPOToolsDhcpClass]$Old, [GPOToolsDhcpClass]$New) { Set-PSGPOWindowsDhcpClass -DhcpServer $this -Old $Old -New $New }
    hidden [GPOToolsDhcpPolicy[]] LoadPolicies([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpPolicy[]]@(Get-PSGPOWindowsDhcpPolicy -DhcpServer $this -Scope $Scope) }
    hidden [void] SavePolicy([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpPolicy]$Old, [GPOToolsDhcpPolicy]$New) { Set-PSGPOWindowsDhcpPolicy -DhcpServer $this -Scope $Scope -Old $Old -New $New }
}

# Kea, over the REST API of its control agent (or of the server itself, Kea 3): its configuration
# read (config-get), changed and written back (config-test, config-set, config-write), its leases
# with the hook lease_cmds.
class GPOToolsKeaDhcpServer : GPOToolsDhcpServer {
    # The address of the API: http://10.0.0.51:8000/
    [string]$Uri
    # The user and password of the API (basic authentication); none when it has none
    hidden [pscredential]$Credential
    # The configuration read last and its hash: a change made meanwhile by another is refused
    hidden [object]$Configuration
    hidden [string]$ConfigurationHash

    GPOToolsKeaDhcpServer([string]$Uri, [pscredential]$Credential) : base($Uri) {
        $this.Kind = 'Kea'
        $this.Uri = $Uri
        $this.Credential = $Credential
        $this.Source = "Kea $Uri (REST API)"
        # The user and vendor classes are those of Windows: Kea tests what the clients send.
        $this.ReadOnlyParts = [string[]]@('Classes')
    }

    hidden [GPOToolsDhcpScope[]] LoadScopes() { return [GPOToolsDhcpScope[]]@(Get-PSGPOKeaDhcpScope -DhcpServer $this) }
    hidden [GPOToolsDhcpReservation[]] LoadReservations([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpReservation[]]@(Get-PSGPOKeaDhcpReservation -DhcpServer $this -Scope $Scope) }
    hidden [GPOToolsDhcpLease[]] LoadLeases([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpLease[]]@(Get-PSGPOKeaDhcpLease -DhcpServer $this -Scope $Scope) }
    hidden [GPOToolsDhcpOption[]] LoadOptions([GPOToolsDhcpScope]$Scope, [string]$ReservationAddress) { return [GPOToolsDhcpOption[]]@(Get-PSGPOKeaDhcpOption -DhcpServer $this -Scope $Scope -ReservationAddress $ReservationAddress) }
    hidden [void] SaveScope([GPOToolsDhcpScope]$Old, [GPOToolsDhcpScope]$New) { Set-PSGPOKeaDhcpScope -DhcpServer $this -Old $Old -New $New }
    hidden [void] SaveReservation([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpReservation]$Old, [GPOToolsDhcpReservation]$New) { Set-PSGPOKeaDhcpReservation -DhcpServer $this -Scope $Scope -Old $Old -New $New }
    hidden [void] DeleteLease([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpLease]$Lease) { Remove-PSGPOKeaDhcpLease -DhcpServer $this -Scope $Scope -Lease $Lease }
    hidden [void] SaveOption([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpOption]$Option, [bool]$Remove) { Set-PSGPOKeaDhcpOption -DhcpServer $this -Scope $Scope -Option $Option -Remove $Remove }
    hidden [GPOToolsDhcpOptionDefinition[]] LoadOptionDefinitions() { return [GPOToolsDhcpOptionDefinition[]]@(Get-PSGPOKeaDhcpOptionDefinition -DhcpServer $this) }
    hidden [void] SaveOptionDefinition([GPOToolsDhcpOptionDefinition]$Old, [GPOToolsDhcpOptionDefinition]$New) { Set-PSGPOKeaDhcpOptionDefinition -DhcpServer $this -Old $Old -New $New }
    hidden [GPOToolsDhcpClass[]] LoadClasses() { return [GPOToolsDhcpClass[]]@() }
    hidden [GPOToolsDhcpPolicy[]] LoadPolicies([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpPolicy[]]@(Get-PSGPOKeaDhcpPolicy -DhcpServer $this -Scope $Scope) }
    hidden [void] SavePolicy([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpPolicy]$Old, [GPOToolsDhcpPolicy]$New) { Set-PSGPOKeaDhcpPolicy -DhcpServer $this -Scope $Scope -Old $Old -New $New }
}

# ISC dhcpd: its scopes and options read in dhcpd.conf, its leases in dhcpd.leases, its
# reservations (host objects) and leases changed over OMAPI with its key.
class GPOToolsIscDhcpServer : GPOToolsDhcpServer {
    # OMAPI: the host and port of the server (7911 by default)
    [string]$OmapiHost
    [int]$OmapiPort = 7911
    # The files read: dhcpd.conf and dhcpd.leases (a path of this computer or of a share)
    [string]$ConfigurationPath
    [string]$LeasesPath
    # The key of OMAPI: its name (UserName) and its secret in Base64 (Password)
    hidden [pscredential]$OmapiKey

    GPOToolsIscDhcpServer([string]$OmapiHost, [int]$OmapiPort, [pscredential]$OmapiKey, [string]$ConfigurationPath, [string]$LeasesPath) : base($OmapiHost) {
        $this.Kind = 'Isc'
        $this.OmapiHost = $OmapiHost
        if ($OmapiPort) { $this.OmapiPort = $OmapiPort }
        $this.OmapiKey = $OmapiKey
        $this.ConfigurationPath = $ConfigurationPath
        $this.LeasesPath = $LeasesPath
        $this.Source = "ISC dhcpd $OmapiHost (OMAPI, dhcpd.conf)"
        # dhcpd.conf is read, never written: its scopes and options change in the file.
        $this.ReadOnlyParts = [string[]]@('Scopes', 'Options', 'OptionDefinitions', 'Classes', 'Policies')
    }

    hidden [GPOToolsDhcpScope[]] LoadScopes() { return [GPOToolsDhcpScope[]]@(Get-PSGPOIscDhcpScope -DhcpServer $this) }
    hidden [GPOToolsDhcpReservation[]] LoadReservations([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpReservation[]]@(Get-PSGPOIscDhcpReservation -DhcpServer $this -Scope $Scope) }
    hidden [GPOToolsDhcpLease[]] LoadLeases([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpLease[]]@(Get-PSGPOIscDhcpLease -DhcpServer $this -Scope $Scope) }
    hidden [GPOToolsDhcpOption[]] LoadOptions([GPOToolsDhcpScope]$Scope, [string]$ReservationAddress) { return [GPOToolsDhcpOption[]]@(Get-PSGPOIscDhcpOption -DhcpServer $this -Scope $Scope -ReservationAddress $ReservationAddress) }
    hidden [void] SaveReservation([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpReservation]$Old, [GPOToolsDhcpReservation]$New) { Set-PSGPOIscDhcpReservation -DhcpServer $this -Scope $Scope -Old $Old -New $New }
    hidden [void] DeleteLease([GPOToolsDhcpScope]$Scope, [GPOToolsDhcpLease]$Lease) { Remove-PSGPOIscDhcpLease -DhcpServer $this -Scope $Scope -Lease $Lease }
    hidden [GPOToolsDhcpOptionDefinition[]] LoadOptionDefinitions() { return [GPOToolsDhcpOptionDefinition[]]@(Get-PSGPOIscDhcpOptionDefinition -DhcpServer $this) }
    hidden [GPOToolsDhcpClass[]] LoadClasses() { return [GPOToolsDhcpClass[]]@() }
    hidden [GPOToolsDhcpPolicy[]] LoadPolicies([GPOToolsDhcpScope]$Scope) { return [GPOToolsDhcpPolicy[]]@(Get-PSGPOIscDhcpPolicy -DhcpServer $this -Scope $Scope) }
}
