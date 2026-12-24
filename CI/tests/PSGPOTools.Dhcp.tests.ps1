#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.5.0' }

# The DHCP servers (PSGPODhcp*.ps1, the *-PSGPODhcp* commands): the addresses, masks, ranges and
# options checked; the servers in memory of the sample; Kea over its REST API answered by a Kea
# simulated here (its configuration and leases, config-test refusing what the real one refuses);
# ISC dhcpd from a dhcpd.conf and a dhcpd.leases, its changes over OMAPI to an OMAPI server
# simulated on the loopback (signatures checked, dhcpd.leases written as dhcpd writes it); the
# DHCP servers authorized in a domain and those of its configuration.
#
# Against the labs, each when its variable names it:
#   PSGPOTOOLS_TEST_KEA_URI=http://10.0.0.51:8000/ PSGPOTOOLS_TEST_KEA_PASSWORD_FILE=~/.config/oaduc/kea-lab-password
#       (the user of the API: PSGPOTOOLS_TEST_KEA_USER, kea-api by default)
#   PSGPOTOOLS_TEST_DHCP_WINDOWS=172.19.0.1 (Windows, with an identity of the domain: runas /netonly)
#       Linux, through a tunnel to the lab (its ticket by kinit, its KDC through the tunnel too):
#       PSGPOTOOLS_TEST_DHCP_WINDOWS=adds.powershell.labo
#       PSGPOTOOLS_TEST_DHCP_RPC_BINDING='ncacn_ip_tcp:127.0.0.1[13500,seal,target_hostname=adds.powershell.labo]'
#   PSGPOTOOLS_TEST_ISC_HOST=127.0.0.1 PSGPOTOOLS_TEST_ISC_KEY_FILE=... PSGPOTOOLS_TEST_ISC_CONFIGURATION=... PSGPOTOOLS_TEST_ISC_LEASES=...
#   PSGPOTOOLS_TEST_LDAP_SERVER=dc.hardenbox.labo (the authorization of a DHCP server in the domain)
# Each works in the scope 192.168.250.0/24 of its lab (no machine is on it) and puts back what it
# changed.
BeforeDiscovery {
    $ModuleManifest = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'HGPM.psd1'
    Get-Module HGPM | Remove-Module -Force
    Import-Module $ModuleManifest -Force
}

InModuleScope -ModuleName HGPM {
    # Evaluated during discovery, in the module scope.
    $KeaUri = $env:PSGPOTOOLS_TEST_KEA_URI
    $WindowsDhcp = $env:PSGPOTOOLS_TEST_DHCP_WINDOWS
    $IscHost = $env:PSGPOTOOLS_TEST_ISC_HOST
    $LdapServer = $env:PSGPOTOOLS_TEST_LDAP_SERVER
    # The RPC client of Samba: python3 and its bindings of Samba (python3-samba).
    $SambaPython = -not $IsWindows -and $null -ne (Get-Command -Name python3 -CommandType Application -ErrorAction SilentlyContinue) -and $(
        $null = & python3 -c 'import samba.dcerpc.base' 2>&1
        $LASTEXITCODE -eq 0)

    BeforeAll {
        $SamplePath = Join-Path $PSScriptRoot '..' '..' 'HGPM' 'Samples' 'UsersAndComputers.sample.json'

        # A Kea simulated: its configuration (as config-get gives it), its hash, its leases; the
        # commands it was sent. config-test and config-set refuse what Kea 2.6 refuses.
        function New-TestKea {
            $configuration = [ordered]@{
                'valid-lifetime' = 7200
                'option-data' = @(
                    [ordered]@{ name = 'domain-name-servers'; code = 6; data = '192.168.250.1, 192.168.250.2'; 'csv-format' = $true; space = 'dhcp4'; 'always-send' = $false }
                )
                'subnet4' = @(
                    [ordered]@{
                        id = 1
                        subnet = '192.168.250.0/24'
                        'valid-lifetime' = 28800
                        'min-valid-lifetime' = 28800
                        'max-valid-lifetime' = 28800
                        pools = @(
                            [ordered]@{ pool = '192.168.250.100-192.168.250.149'; 'option-data' = @() }
                            [ordered]@{ pool = '192.168.250.160-192.168.250.200'; 'option-data' = @() }
                        )
                        'option-data' = @(
                            [ordered]@{ name = 'routers'; code = 3; data = '192.168.250.1'; 'csv-format' = $true; space = 'dhcp4' }
                        )
                        reservations = @(
                            [ordered]@{ 'hw-address' = '00:15:5d:00:fa:10'; 'ip-address' = '192.168.250.110'; hostname = 'oaduc-test-reservation'; 'option-data' = @(); 'client-classes' = @() }
                        )
                        'user-context' = [ordered]@{ name = 'OADUC Tests'; comment = 'The test subnet' }
                    }
                )
                'shared-networks' = @(
                    [ordered]@{
                        name = 'campus'
                        'valid-lifetime' = 3600
                        'subnet4' = @(
                            [ordered]@{ id = 5; subnet = '10.20.0.0/16'; pools = @([ordered]@{ pool = '10.20.1.0/24' }); 'user-context' = [ordered]@{ name = 'Campus' } }
                        )
                    }
                )
            }
            $script:TestKea = @{
                Configuration = ConvertTo-Json -InputObject $configuration -Depth 100
                Hash = 'hash-1'
                Version = 0
                Commands = [System.Collections.Generic.List[string]]::new()
                Written = [System.Collections.Generic.List[string]]::new()
                ChangeMeanwhile = $false
                Leases = [System.Collections.Generic.List[hashtable]]@(
                    @{ 'ip-address' = '192.168.250.120'; 'hw-address' = '00:15:5d:00:fa:20'; hostname = 'oaduc-test-lease'; 'subnet-id' = 1; 'valid-lft' = 3600; cltt = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); state = 0 }
                    @{ 'ip-address' = '192.168.250.121'; 'hw-address' = '00:15:5d:00:fa:21'; hostname = 'oaduc-test-declined'; 'subnet-id' = 1; 'valid-lft' = 3600; cltt = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); state = 1 }
                    @{ 'ip-address' = '192.168.250.122'; 'hw-address' = '00:15:5d:00:fa:22'; hostname = ''; 'subnet-id' = 1; 'valid-lft' = 3600; cltt = [DateTimeOffset]::UtcNow.AddDays(-1).ToUnixTimeSeconds(); state = 0 }
                )
            }
            [GPOToolsKeaDhcpServer]::new('http://kea.test:8000/', $null)
        }

        # What config-test of Kea 2.6 refuses, of a configuration as HGPM sends it (JSON).
        function Test-TestKeaConfiguration {
            param([string]$Json)
            if ($Json -match '"id":\s*\d+\.\d+') { throw "'id' parameter is not an integer" }
            $data = ConvertFrom-Json -InputObject $Json -AsHashtable -Depth 100
            $subnets = @($data['Dhcp4']['subnet4']) + @(foreach ($network in @($data['Dhcp4']['shared-networks'])) { if ($network) { @($network['subnet4']) } })
            foreach ($subnet in $subnets) {
                if (-not $subnet) { continue }
                foreach ($pool in @($subnet['pools'])) {
                    if ($pool -and "$($pool['pool'])" -notmatch '^\s*\d+\.\d+\.\d+\.\d+\s*(-\s*\d+\.\d+\.\d+\.\d+|/\d+)\s*$') { throw "Failed to parse pool definition: $($pool['pool'])" }
                }
                $valid = $subnet['valid-lifetime']
                if ($null -ne $valid) {
                    if ($null -ne $subnet['min-valid-lifetime'] -and [long]$valid -lt [long]$subnet['min-valid-lifetime']) { throw "the value of min-valid-lifetime ($($subnet['min-valid-lifetime'])) is greater than the (default) valid-lifetime ($valid)" }
                    if ($null -ne $subnet['max-valid-lifetime'] -and [long]$valid -gt [long]$subnet['max-valid-lifetime']) { throw "the value of (default) valid-lifetime ($valid) is greater than max-valid-lifetime ($($subnet['max-valid-lifetime']))" }
                }
            }
        }

        # The configuration Kea has now, and its subnet 1.
        function Get-TestKeaConfiguration { ConvertFrom-Json -InputObject $script:TestKea.Configuration -AsHashtable -Depth 100 }
        function Get-TestKeaSubnet { param([int]$Id = 1) @((Get-TestKeaConfiguration)['subnet4']) | Where-Object { $_['id'] -eq $Id } }

        # A DHCP server of Windows simulated behind Invoke-PSGPODhcpApi (the calls of dhcpsapi.dll and
        # of MS-DHCPM): its scope 192.168.250.0, the definitions of its options, its classes, its
        # policies, the values of its options by level and set (a user class or a policy, a vendor
        # class); the operations it was asked.
        function New-TestWindowsDhcp {
            $number = { param($Address) [uint32](ConvertTo-PSGPODhcpAddressNumber -Address $Address) }
            $definition = { param($Id, $Name, $Type, $IsArray, $Vendor) [PSGPODhcpApiOptionInfo]@{ Id = $Id; Name = $Name; Comment = ''; Type = $Type; IsArray = $IsArray; Default = [string[]]@(); VendorName = "$Vendor" } }
            $value = { param($Level, $Subnet, $Id, $Type, [string[]]$Values) @{ Level = $Level; Subnet = [uint32]$Subnet; Set = ''; Policy = $false; Vendor = ''; Id = $Id; Type = $Type; Values = $Values } }
            $script:TestWindows = @{
                Subnet = & $number 192.168.250.0
                Definitions = [System.Collections.Generic.List[PSGPODhcpApiOptionInfo]]@(
                    & $definition 3 'Router' 4 $true
                    & $definition 6 'DNS Servers' 4 $true
                    & $definition 15 'DNS Domain Name' 5 $false
                    & $definition 51 'Lease' 2 $false
                    & $definition 66 'Boot Server Host Name' 5 $false
                    & $definition 67 'Bootfile Name' 5 $false
                    & $definition 1 'Microsoft Disable Netbios Option' 2 $false 'Microsoft Windows 2000 Options'
                    & $definition 2 'Microsoft Release DHCP Lease On Shutdown Option' 2 $false 'Microsoft Windows 2000 Options'
                )
                Classes = [System.Collections.Generic.List[PSGPODhcpApiClass]]@(
                    [PSGPODhcpApiClass]@{ Name = 'Microsoft Windows 2000 Options'; Comment = 'Microsoft vendor-specific options'; IsVendor = $true; Data = [System.Text.Encoding]::ASCII.GetBytes('MSFT 5.0') }
                    [PSGPODhcpApiClass]@{ Name = 'Phones'; Comment = 'IP phones'; IsVendor = $false; Data = [System.Text.Encoding]::ASCII.GetBytes('PHONE') }
                )
                Policies = [System.Collections.Generic.List[PSGPODhcpApiPolicy]]::new()
                Values = [System.Collections.Generic.List[hashtable]]@(
                    & $value 1 0 6 4 '10.0.0.10'
                    & $value 2 (& $number 192.168.250.0) 3 4 '192.168.250.1'
                    & $value 2 (& $number 192.168.250.0) 51 2 '28800'
                )
                Calls = [System.Collections.Generic.List[string]]::new()
            }
            [GPOToolsWindowsDhcpServer]::new('dhcp1.contoso.com')
        }

        # The policies of a level (the server, a scope) by their rank, renumbered from 1 with $Moved
        # at its rank.
        function Set-TestWindowsPolicyOrder {
            param([bool]$Global, [uint32]$Subnet, [PSGPODhcpApiPolicy]$Moved)
            $level = [System.Collections.Generic.List[PSGPODhcpApiPolicy]]@($script:TestWindows.Policies | Where-Object { $_.IsGlobal -eq $Global -and ($Global -or $_.Subnet -eq $Subnet) -and $_ -ne $Moved } | Sort-Object Order)
            if ($Moved) { $level.Insert([Math]::Min([Math]::Max([int]$Moved.Order, 1), $level.Count + 1) - 1, $Moved) }
            for ($i = 0; $i -lt $level.Count; $i++) { $level[$i].Order = [uint32]($i + 1) }
        }

        function Invoke-TestWindowsDhcpApi {
            param([string]$Operation, [object[]]$ArgumentList)
            $state = $script:TestWindows
            $a = @($ArgumentList)
            $state.Calls.Add(("$Operation " + (@($a | ForEach-Object { if ($_ -is [PSGPODhcpApiPolicy]) { $_.Name } elseif ($_ -is [array]) { @($_) -join ',' } else { "$_" } }) -join ' ')).TrimEnd())
            $findPolicy = {
                param($Global, $Subnet, $Name)
                $found = @($state.Policies | Where-Object { $_.IsGlobal -eq [bool]$Global -and ([bool]$Global -or $_.Subnet -eq [uint32]$Subnet) -and $_.Name -eq $Name })
                if (-not $found.Count) { throw "The DHCP server dhcp1.contoso.com: the policy $Name does not exist (20097)" }
                $found[0]
            }
            switch ($Operation) {
                'GetVersion' { return '10.0' }
                'EnumSubnets' { return $state.Subnet }
                'GetSubnetInfo' { return [pscustomobject]@{ Address = $state.Subnet; Mask = [uint32]4294967040; Name = 'OADUC Tests'; Comment = ''; State = 0 } }
                'EnumRanges' {
                    if ($a[1]) { return }
                    return [pscustomobject]@{ Start = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address 192.168.250.100); End = [uint32](ConvertTo-PSGPODhcpAddressNumber -Address 192.168.250.200) }
                }
                'EnumOptionValues' {
                    return @($state.Values | Where-Object { $_.Level -eq $a[0] -and $_.Subnet -eq [uint32]$a[1] -and -not $_.Set -and -not $_.Vendor } | ForEach-Object { [PSGPODhcpApiOption]@{ Id = $_.Id; Type = $_.Type; Values = $_.Values } })
                }
                'GetAllOptions' { return $state.Definitions.ToArray() }
                'SetOptionInfo' {
                    $found = @($state.Definitions | Where-Object { $_.Id -eq [uint32]$a[0] -and $_.VendorName -eq "$($a[1])" })
                    if ($a[7]) {
                        if ($found.Count) { throw "Defining the option $($a[0]) on dhcp1.contoso.com: The specified option already exists (20010)" }
                        $state.Definitions.Add([PSGPODhcpApiOptionInfo]@{ Id = $a[0]; VendorName = "$($a[1])"; Name = $a[2]; Comment = $a[3]; Type = $a[4]; IsArray = $a[5]; Default = [string[]]@($a[6]) })
                        return
                    }
                    if (-not $found.Count) { throw "Changing the definition of the option $($a[0]) on dhcp1.contoso.com: The specified option does not exist (20012)" }
                    $found[0].Name = $a[2]; $found[0].Comment = $a[3]; $found[0].Default = [string[]]@($a[6])
                }
                'RemoveOption' {
                    $found = @($state.Definitions | Where-Object { $_.Id -eq [uint32]$a[0] -and $_.VendorName -eq "$($a[1])" })
                    if (-not $found.Count) { throw "Deleting the definition of the option $($a[0]) on dhcp1.contoso.com: The specified option does not exist (20012)" }
                    $null = $state.Definitions.Remove($found[0])
                    foreach ($each in @($state.Values | Where-Object { $_.Id -eq [int]$a[0] -and $_.Vendor -eq "$($a[1])" })) { $null = $state.Values.Remove($each) }
                }
                'GetAllOptionValues' {
                    # The sets of the policies (V4) or, without them, those of the classes: the
                    # policies among them too, by their names, and the options of a vendor class
                    # numbered after 256.
                    return @($state.Values | Where-Object { $_.Level -eq $a[0] -and $_.Subnet -eq [uint32]$a[1] -and (-not $a[3] -or $_.Policy) } | ForEach-Object {
                            if ($a[3]) { [PSGPODhcpApiOption]@{ Id = $_.Id; Type = $_.Type; Values = $_.Values; PolicyName = $_.Set; VendorName = $_.Vendor } }
                            else { [PSGPODhcpApiOption]@{ Id = $(if ($_.Vendor) { $_.Id + 256 } else { $_.Id }); Type = $_.Type; Values = $_.Values; ClassName = $_.Set; VendorName = $_.Vendor } }
                        })
                }
                { $_ -in 'SetOptionValueOf', 'RemoveOptionValueOf' } {
                    $set = if ($a[4]) { "$($a[4])" } else { "$($a[5])" }
                    $vendor = "$($a[6])"
                    if ($a[4]) { $null = & $findPolicy ($a[1] -eq 1) $a[2] $a[4] }
                    $same = @($state.Values | Where-Object { $_.Id -eq [int]$a[0] -and $_.Level -eq [int]$a[1] -and $_.Subnet -eq [uint32]$a[2] -and $_.Set -eq $set -and $_.Policy -eq [bool]$a[4] -and $_.Vendor -eq $vendor })
                    if ($Operation -eq 'RemoveOptionValueOf') {
                        if (-not $same.Count) { throw "Deleting the option $($a[0]) on dhcp1.contoso.com: The specified option does not exist (20012)" }
                        $null = $state.Values.Remove($same[0])
                        return
                    }
                    if (-not @($state.Definitions | Where-Object { $_.Id -eq [uint32]$a[0] -and $_.VendorName -eq $vendor }).Count) { throw "Setting the option $($a[0]) on dhcp1.contoso.com: The specified option does not exist (20012)" }
                    foreach ($each in $same) { $null = $state.Values.Remove($each) }
                    $state.Values.Add(@{ Level = [int]$a[1]; Subnet = [uint32]$a[2]; Set = $set; Policy = [bool]$a[4]; Vendor = $vendor; Id = [int]$a[0]; Type = [int]$a[7]; Values = [string[]]@($a[8]) })
                }
                'EnumClasses' { return $state.Classes.ToArray() }
                'SetClass' {
                    $found = @($state.Classes | Where-Object Name -EQ $a[0])
                    if ($a[4]) {
                        if ($found.Count) { throw "Adding the class $($a[0]) on dhcp1.contoso.com: The class name is already in use (20045)" }
                        $state.Classes.Add([PSGPODhcpApiClass]@{ Name = $a[0]; Comment = $a[1]; IsVendor = $a[2]; Data = [byte[]]$a[3] })
                        return
                    }
                    $found[0].Comment = $a[1]; $found[0].Data = [byte[]]$a[3]
                }
                'DeleteClass' { $null = $state.Classes.Remove(@($state.Classes | Where-Object Name -EQ $a[0])[0]) }
                'EnumPolicies' { return @($state.Policies | Where-Object { $_.IsGlobal -eq [bool]$a[0] -and ([bool]$a[0] -or $_.Subnet -eq [uint32]$a[1]) } | Sort-Object Order) }
                'CreatePolicy' {
                    $sent = $a[0]
                    if (@($state.Policies | Where-Object { $_.IsGlobal -eq $sent.IsGlobal -and $_.Subnet -eq $sent.Subnet -and $_.Name -eq $sent.Name }).Count) { throw "Creating the policy $($sent.Name) on dhcp1.contoso.com: The policy already exists (20096)" }
                    $policy = [PSGPODhcpApiPolicy]@{ Name = $sent.Name; IsGlobal = $sent.IsGlobal; Subnet = $sent.Subnet; Order = $sent.Order; Description = $sent.Description; Enabled = $sent.Enabled; Conditions = $sent.Conditions; Expressions = $sent.Expressions; Ranges = $sent.Ranges }
                    $state.Policies.Add($policy)
                    Set-TestWindowsPolicyOrder -Global $policy.IsGlobal -Subnet $policy.Subnet -Moved $policy
                }
                'SetPolicy' {
                    $fields = [uint32]$a[0]
                    $policy = & $findPolicy $a[1] $a[2] $a[3]
                    $sent = $a[4]
                    if ($fields -band 0x04) { $policy.Conditions = $sent.Conditions; $policy.Expressions = $sent.Expressions }
                    if ($fields -band 0x10) { $policy.Description = $sent.Description }
                    if ($fields -band 0x20) { $policy.Enabled = $sent.Enabled }
                    if ($fields -band 0x01) {
                        foreach ($each in @($state.Values | Where-Object { $_.Policy -and $_.Set -eq $policy.Name })) { $each.Set = $sent.Name }
                        $policy.Name = $sent.Name
                    }
                    if ($fields -band 0x02) {
                        $policy.Order = $sent.Order
                        Set-TestWindowsPolicyOrder -Global $policy.IsGlobal -Subnet $policy.Subnet -Moved $policy
                    }
                }
                'DeletePolicy' {
                    $policy = & $findPolicy $a[0] $a[1] $a[2]
                    $null = $state.Policies.Remove($policy)
                    foreach ($each in @($state.Values | Where-Object { $_.Policy -and $_.Set -eq $policy.Name })) { $null = $state.Values.Remove($each) }
                    Set-TestWindowsPolicyOrder -Global $policy.IsGlobal -Subnet $policy.Subnet
                }
                'ChangePolicyRange' {
                    $policy = & $findPolicy $false $a[0] $a[1]
                    $ranges = @($policy.Ranges | Where-Object { $_ -and -not ($_.Start -eq [uint32]$a[2] -and $_.End -eq [uint32]$a[3]) })
                    if ($a[4]) { $ranges += [PSGPODhcpApiRange]@{ Start = $a[2]; End = $a[3] } }
                    $policy.Ranges = [PSGPODhcpApiRange[]]$ranges
                }
                default { throw "The DHCP server simulated does not know $Operation." }
            }
        }

        # dhcpd.conf and dhcpd.leases of an ISC dhcpd.
        $IscConfiguration = @'
# HGPM tests
authoritative;
default-lease-time 3600;
max-lease-time 86400;
option domain-name "oaduc-tests.lab";
option domain-name-servers 192.168.252.1, 192.168.252.2;
omapi-port 7911;
key omapi_key { algorithm hmac-md5; secret "c2VjcmV0LW9mLW9hZHVjLXRlc3Rz"; }
omapi-key omapi_key;

# Workstations
subnet 192.168.252.0 netmask 255.255.255.0 {
    range 192.168.252.100 192.168.252.149;
    range 192.168.252.160 192.168.252.200;
    option routers 192.168.252.1;
    default-lease-time 7200;
    host printer1 {
        hardware ethernet 00:15:5D:00:FC:10;
        fixed-address 192.168.252.110;
        option host-name "printer1";
    }
}

shared-network campus {
    # Guests
    subnet 192.168.253.0 netmask 255.255.255.0 {
        pool {
            range 192.168.253.50 192.168.253.99;
        }
    }
}

host laptop1 { hardware ethernet 00:15:5d:00:fc:11; fixed-address 192.168.252.111; }
'@
        $IscLeases = @'
# The format of this file is documented in the dhcpd.leases(5) manual page.
# This lease file was written by isc-dhcp-4.4.3-P1

lease 192.168.252.120 {
  starts 3 2026/12/02 10:00:00;
  ends 5 2099/12/04 10:00:00;
  binding state active;
  next binding state free;
  hardware ethernet 00:15:5d:00:fc:20;
  uid "\001\000\025]\000\374 ";
  client-hostname "pc-120";
}
lease 192.168.252.121 {
  starts 1 2020/01/06 08:00:00;
  ends 1 2020/01/06 10:00:00;
  binding state expired;
  hardware ethernet 00:15:5d:00:fc:21;
}
lease 192.168.252.122 {
  ends never;
  binding state abandoned;
  hardware ethernet 00:15:5d:00:fc:22;
}
lease 192.168.252.123 {
  ends epoch 4102444800; # Fri Jan 01 00:00:00 2100
  binding state active;
  hardware ethernet 00:15:5d:00:fc:23;
}
lease 192.168.252.123 {
  binding state free;
}
lease 192.168.252.124 {
  ends 5 2099/12/04 10:00:00;
  binding state active;
  hardware ethernet 00:15:5d:00:fc:24;
}
lease 192.168.252.124 {
  ends 3 2026/12/02 11:00:00;
  binding state released;
  hardware ethernet 00:15:5d:00:fc:24;
}
lease 192.168.253.60 {
  ends 5 2099/12/04 10:00:00;
  binding state active;
  hardware ethernet 00:15:5d:00:fd:60;
}
host omapi1 {
  dynamic;
  hardware ethernet 00:15:5d:00:fc:30;
  fixed-address 192.168.252.130;
}
host laptop1 {
  dynamic;
  deleted;
}
'@
        # An OMAPI server simulated on the loopback, as ISC dhcpd answers: its key opened, the
        # messages after it signed (HMAC-MD5) or refused, hosts created and deleted, leases freed,
        # each change written to dhcpd.leases as dhcpd writes it.
        if (-not ('PSGPOTestOmapiServer' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

public class PSGPOTestOmapiServer : IDisposable {
    const uint KeyHandle = 7;
    readonly TcpListener listener;
    readonly string keyName;
    readonly byte[] secret;
    readonly string leasesPath;
    readonly List<string> log = new List<string>();
    readonly Dictionary<string, uint> hosts = new Dictionary<string, uint>();
    readonly Dictionary<string, uint> leases = new Dictionary<string, uint>();
    readonly Dictionary<uint, string> handles = new Dictionary<uint, string>();
    uint nextHandle = 100;
    uint nextId = 5000;
    public int Port { get; private set; }

    public PSGPOTestOmapiServer(string keyName, byte[] secret, string leasesPath, string[] hostNames, string[] leaseAddresses) {
        this.keyName = keyName;
        this.secret = secret;
        this.leasesPath = leasesPath;
        foreach (var name in hostNames) Add("host", name, hosts);
        foreach (var address in leaseAddresses) Add("lease", address, leases);
        listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start();
        Port = ((IPEndPoint)listener.LocalEndpoint).Port;
        var thread = new Thread(Run);
        thread.IsBackground = true;
        thread.Start();
    }

    public string[] Log() { lock (log) return log.ToArray(); }
    public void Dispose() { listener.Stop(); }

    uint Add(string kind, string key, Dictionary<string, uint> map) { uint handle = nextHandle++; map[key] = handle; handles[handle] = kind + ":" + key; return handle; }
    void Note(string text) { lock (log) log.Add(text); }

    void Run() {
        while (true) {
            TcpClient client;
            try { client = listener.AcceptTcpClient(); } catch { return; }
            try { using (client) Serve(client.GetStream()); } catch (Exception e) { Note("error " + e.Message); }
        }
    }

    static byte[] Read(Stream stream, int count) {
        var buffer = new byte[count];
        int read = 0;
        while (read < count) { int n = stream.Read(buffer, read, count - read); if (n <= 0) throw new EndOfStreamException(); read += n; }
        return buffer;
    }
    static uint Number(byte[] bytes, int offset) { return (uint)(bytes[offset] << 24 | bytes[offset + 1] << 16 | bytes[offset + 2] << 8 | bytes[offset + 3]); }
    static byte[] Bytes(uint value, int size) { var bytes = new byte[size]; for (int i = size - 1; i >= 0; i--) { bytes[i] = (byte)(value & 0xFF); value >>= 8; } return bytes; }
    static string Text(Dictionary<string, byte[]> values, string name) { return values.ContainsKey(name) ? Encoding.UTF8.GetString(values[name]) : ""; }

    static Dictionary<string, byte[]> Values(Stream stream, MemoryStream signed) {
        var values = new Dictionary<string, byte[]>();
        while (true) {
            var length = Read(stream, 2); signed.Write(length, 0, 2);
            int n = length[0] << 8 | length[1];
            if (n == 0) return values;
            var name = Read(stream, n); signed.Write(name, 0, n);
            var size = Read(stream, 4); signed.Write(size, 0, 4);
            var value = Read(stream, (int)Number(size, 0)); signed.Write(value, 0, value.Length);
            values[Encoding.ASCII.GetString(name)] = value;
        }
    }
    static void Put(MemoryStream stream, Dictionary<string, byte[]> values) {
        if (values != null) foreach (var pair in values) {
            var name = Encoding.ASCII.GetBytes(pair.Key);
            stream.Write(Bytes((uint)name.Length, 2), 0, 2); stream.Write(name, 0, name.Length);
            stream.Write(Bytes((uint)pair.Value.Length, 4), 0, 4); stream.Write(pair.Value, 0, pair.Value.Length);
        }
        stream.Write(new byte[2], 0, 2);
    }

    void Send(Stream stream, uint operation, uint handle, uint rid, Dictionary<string, byte[]> message, bool sign) {
        var body = new MemoryStream();
        body.Write(Bytes(sign ? 16u : 0u, 4), 0, 4);
        body.Write(Bytes(operation, 4), 0, 4);
        body.Write(Bytes(handle, 4), 0, 4);
        body.Write(Bytes(nextId++, 4), 0, 4);
        body.Write(Bytes(rid, 4), 0, 4);
        Put(body, message);
        Put(body, null);
        var bytes = body.ToArray();
        var packet = new MemoryStream();
        packet.Write(Bytes(sign ? KeyHandle : 0u, 4), 0, 4);
        packet.Write(bytes, 0, bytes.Length);
        if (sign) { using (var hmac = new HMACMD5(secret)) { var signature = hmac.ComputeHash(bytes); packet.Write(signature, 0, signature.Length); } }
        var all = packet.ToArray();
        stream.Write(all, 0, all.Length);
    }
    void Status(Stream stream, uint rid, uint result, string text, bool sign) {
        var message = new Dictionary<string, byte[]> { { "result", Bytes(result, 4) } };
        if (text != null) message["message"] = Encoding.UTF8.GetBytes(text);
        Send(stream, 5, 0, rid, message, sign);
    }
    void Write(string text) { if (!string.IsNullOrEmpty(leasesPath)) File.AppendAllText(leasesPath, text); }

    void Serve(Stream stream) {
        var hello = Read(stream, 8);
        Note("hello " + Number(hello, 0) + " " + Number(hello, 4));
        stream.Write(Bytes(100, 4), 0, 4);
        stream.Write(Bytes(24, 4), 0, 4);
        bool keyOpen = false;
        while (true) {
            byte[] header;
            try { header = Read(stream, 24); } catch (EndOfStreamException) { return; }
            var signed = new MemoryStream();
            signed.Write(header, 4, 20);
            uint authId = Number(header, 0), authLength = Number(header, 4), operation = Number(header, 8), handle = Number(header, 12), id = Number(header, 16);
            var message = Values(stream, signed);
            var obj = Values(stream, signed);
            bool valid = false;
            if (authLength > 0) {
                var signature = Read(stream, (int)authLength);
                using (var hmac = new HMACMD5(secret)) valid = authId == KeyHandle && hmac.ComputeHash(signed.ToArray()).SequenceEqual(signature);
                if (!valid) { Note("invalid signature"); Status(stream, id, 1, "invalid signature", false); continue; }
            }
            string type = Text(message, "type");
            Note("operation " + operation + " " + type + " signed " + valid);
            if (operation == 1 && type == "authenticator") {
                if (Text(obj, "name") != keyName || Text(obj, "algorithm") != "hmac-md5.SIG-ALG.REG.INT.") { Status(stream, id, 1, "key not found", false); continue; }
                keyOpen = true;
                Send(stream, 3, KeyHandle, id, null, false);
                continue;
            }
            if (!keyOpen || !valid) { Status(stream, id, 1, "not authorized", false); continue; }
            if (operation == 1 && type == "host") {
                string name = Text(obj, "name");
                if (message.ContainsKey("create") && Number(message["create"], 0) == 1) {
                    if (hosts.ContainsKey(name)) { Status(stream, id, 1, "already exists", true); continue; }
                    string mac = string.Join(":", obj["hardware-address"].Select(b => b.ToString("x2")));
                    string address = new IPAddress(obj["ip-address"]).ToString();
                    uint created = Add("host", name, hosts);
                    Write("\nhost " + name + " {\n  dynamic;\n  hardware ethernet " + mac + ";\n  fixed-address " + address + ";\n}\n");
                    Note("created " + name + " " + mac + " " + address + " type " + Number(obj["hardware-type"], 0));
                    Send(stream, 3, created, id, null, true);
                    continue;
                }
                if (!hosts.ContainsKey(name)) { Status(stream, id, 1, "not found", true); continue; }
                Send(stream, 3, hosts[name], id, null, true);
                continue;
            }
            if (operation == 6) {
                if (!handles.ContainsKey(handle) || !handles[handle].StartsWith("host:")) { Status(stream, id, 1, "invalid handle", true); continue; }
                string name = handles[handle].Substring(5);
                hosts.Remove(name);
                handles.Remove(handle);
                Write("\nhost " + name + " {\n  dynamic;\n  deleted;\n}\n");
                Note("deleted " + name);
                Status(stream, id, 0, null, true);
                continue;
            }
            if (operation == 1 && type == "lease") {
                string address = new IPAddress(obj["ip-address"]).ToString();
                if (!leases.ContainsKey(address)) { Status(stream, id, 1, "not found", true); continue; }
                Send(stream, 3, leases[address], id, null, true);
                continue;
            }
            if (operation == 3) {
                if (!handles.ContainsKey(handle) || !handles[handle].StartsWith("lease:")) { Status(stream, id, 1, "invalid handle", true); continue; }
                string address = handles[handle].Substring(6);
                uint state = Number(obj["state"], 0);
                Write("\nlease " + address + " {\n  binding state " + (state == 1 ? "free" : "active") + ";\n}\n");
                Note("lease " + address + " state " + state);
                Send(stream, 3, handle, id, null, true);
                continue;
            }
            Status(stream, id, 1, "not supported", true);
        }
    }
}
'@
        }
    }

    Describe 'Addresses, masks, ranges and options' {
        It 'Converts IPv4 addresses and their numbers, and refuses what is not one' {
            ConvertTo-PSGPODhcpAddressNumber -Address '192.168.250.0' | Should -Be ([uint32]3232299520)
            ConvertFrom-PSGPODhcpAddressNumber -Number 3232299520 | Should -Be '192.168.250.0'
            ConvertTo-PSGPODhcpAddressNumber -Address '255.255.255.255' | Should -Be ([uint32]::MaxValue)
            foreach ($wrong in '10.0.0', '10.0.0.256', 'dc.contoso.com', '', '::1') { ConvertTo-PSGPODhcpAddressNumber -Address $wrong | Should -BeNullOrEmpty }
        }

        It 'Converts subnet masks and prefix lengths, and refuses a mask with holes' {
            Get-PSGPODhcpPrefixLength -SubnetMask '255.255.255.0' | Should -Be 24
            Get-PSGPODhcpPrefixLength -SubnetMask '255.255.252.0' | Should -Be 22
            Get-PSGPODhcpPrefixLength -SubnetMask '255.255.255.255' | Should -Be 32
            Get-PSGPODhcpPrefixLength -SubnetMask '255.0.255.0' | Should -Be -1
            Get-PSGPODhcpSubnetMask -PrefixLength 26 | Should -Be '255.255.255.192'
            Get-PSGPODhcpSubnetMask -PrefixLength 0 | Should -Be '0.0.0.0'
        }

        It 'Writes a MAC address as Windows does, whatever its form' {
            foreach ($form in '00:15:5D:00:FA:10', '00-15-5d-00-fa-10', '00155d00fa10', '0015.5d00.fa10') { ConvertTo-PSGPODhcpClientId -ClientId $form | Should -Be '00-15-5d-00-fa-10' }
            ConvertTo-PSGPODhcpClientId -ClientId '00:15:5d:00:fa' | Should -BeNullOrEmpty
        }

        It 'Gives the addresses of a scope as pools, its exclusions left out, and back' {
            $Scope = [GPOToolsDhcpScope]@{ ScopeId = '192.168.250.0'; SubnetMask = '255.255.255.0'; StartRange = '192.168.250.100'; EndRange = '192.168.250.200' }
            $Scope.Exclusions = [GPOToolsDhcpRange[]]@([GPOToolsDhcpRange]::new('192.168.250.180', '192.168.250.181'), [GPOToolsDhcpRange]::new('192.168.250.150', '192.168.250.159'), [GPOToolsDhcpRange]::new('192.168.250.195', '192.168.250.200'))
            $Pools = ConvertTo-PSGPODhcpPool -Scope $Scope
            $Pools.Count | Should -Be 3
            @($Pools | ForEach-Object { "$_" }) | Should -Be @('192.168.250.100 - 192.168.250.149', '192.168.250.160 - 192.168.250.179', '192.168.250.182 - 192.168.250.194')
            $Back = ConvertFrom-PSGPODhcpPool -Pool $Pools
            $Back.StartRange | Should -Be '192.168.250.100'
            $Back.EndRange | Should -Be '192.168.250.194'
            @($Back.Exclusions | ForEach-Object { "$_" }) | Should -Be @('192.168.250.150 - 192.168.250.159', '192.168.250.180 - 192.168.250.181')
            (ConvertFrom-PSGPODhcpPool -Pool @()).StartRange | Should -BeNullOrEmpty
        }

        It 'Reads ranges given as text, one address as a range of one' {
            $Ranges = ConvertTo-PSGPODhcpRangeList -Value @('192.168.250.150-192.168.250.159', ' 192.168.250.180 - 192.168.250.181 ', '192.168.250.190', '')
            @($Ranges | ForEach-Object { "$_" }) | Should -Be @('192.168.250.150 - 192.168.250.159', '192.168.250.180 - 192.168.250.181', '192.168.250.190 - 192.168.250.190')
            (ConvertTo-PSGPODhcpRangeList -Value @()).Count | Should -Be 0
            { ConvertTo-PSGPODhcpRangeList -Value @('192.168.250.150-') } | Should -Not -Throw
            { ConvertTo-PSGPODhcpRangeList -Value @('192.168.250.150-nope') } | Should -Throw '*is not a range of IPv4 addresses*'
        }

        It 'Checks a scope before it is written' {
            $Good = [GPOToolsDhcpScope]@{ ScopeId = '192.168.250.0'; SubnetMask = '255.255.255.0'; StartRange = '192.168.250.100'; EndRange = '192.168.250.200'; LeaseDuration = [timespan]::FromHours(8) }
            Test-PSGPODhcpScope -Scope $Good | Should -BeNullOrEmpty
            $Wrong = Copy-PSGPODhcpItem -Item $Good
            $Wrong.ScopeId = '192.168.250.1'
            Test-PSGPODhcpScope -Scope $Wrong | Should -BeLike '*is not the address of a network*'
            $Wrong = Copy-PSGPODhcpItem -Item $Good
            $Wrong.EndRange = '192.168.250.255'
            Test-PSGPODhcpScope -Scope $Wrong | Should -BeLike '*not within the network*'
            $Wrong = Copy-PSGPODhcpItem -Item $Good
            $Wrong.Exclusions = [GPOToolsDhcpRange[]]@([GPOToolsDhcpRange]::new('192.168.250.90', '192.168.250.110'))
            Test-PSGPODhcpScope -Scope $Wrong | Should -BeLike '*is not within the range*'
            $Wrong = Copy-PSGPODhcpItem -Item $Good
            $Wrong.SubnetMask = '255.255.255.254'
            Test-PSGPODhcpScope -Scope $Wrong | Should -BeLike '*/8 to /30*'
            $Wrong = Copy-PSGPODhcpItem -Item $Good
            $Wrong.LeaseDuration = [timespan]::Zero
            Test-PSGPODhcpScope -Scope $Wrong | Should -BeLike '*lease duration*'
        }

        It 'Checks a reservation: its address in the scope, its MAC address' {
            $Scope = [GPOToolsDhcpScope]@{ ScopeId = '192.168.250.0'; SubnetMask = '255.255.255.0' }
            Test-PSGPODhcpReservation -Scope $Scope -Reservation ([GPOToolsDhcpReservation]@{ IPAddress = '192.168.250.110'; ClientId = '00:15:5d:00:fa:10' }) | Should -BeNullOrEmpty
            Test-PSGPODhcpReservation -Scope $Scope -Reservation ([GPOToolsDhcpReservation]@{ IPAddress = '192.168.251.110'; ClientId = '00:15:5d:00:fa:10' }) | Should -BeLike '*is not an address of the scope*'
            Test-PSGPODhcpReservation -Scope $Scope -Reservation ([GPOToolsDhcpReservation]@{ IPAddress = '192.168.250.255'; ClientId = '00:15:5d:00:fa:10' }) | Should -BeLike '*is not an address of the scope*'
            Test-PSGPODhcpReservation -Scope $Scope -Reservation ([GPOToolsDhcpReservation]@{ IPAddress = '192.168.250.110'; ClientId = 'nope' }) | Should -BeLike '*is not a MAC address*'
        }

        It 'Checks the values of an option as its type wants them' {
            $Dns = Get-PSGPODhcpOptionCatalogEntry -Id 6
            $Dns.Kea | Should -Be 'domain-name-servers'
            (Get-PSGPODhcpOptionCatalogEntry -KeaName 'routers').Id | Should -Be 3
            (Get-PSGPODhcpOptionCatalogEntry -IscName 'bootfile-name').Id | Should -Be 67
            (Get-PSGPODhcpOptionCatalogEntry -Id 252).Name | Should -Be 'Option 252'
            # Its values come as one array: the parentheses give them one by one to Should.
            (ConvertTo-PSGPODhcpOptionValue -Definition $Dns -Value @(' 10.0.0.10', '10.0.0.11 ')) | Should -Be @('10.0.0.10', '10.0.0.11')
            { ConvertTo-PSGPODhcpOptionValue -Definition $Dns -Value @('dns1') } | Should -Throw '*is not an IPv4 address*'
            { ConvertTo-PSGPODhcpOptionValue -Definition (Get-PSGPODhcpOptionCatalogEntry -Id 15) -Value @('a', 'b') } | Should -Throw '*takes one value*'
            { ConvertTo-PSGPODhcpOptionValue -Definition (Get-PSGPODhcpOptionCatalogEntry -Id 26) -Value @('70000') } | Should -Throw '*from 0 to 65535*'
            { ConvertTo-PSGPODhcpOptionValue -Definition $Dns -Value @() } | Should -Throw '*needs a value*'
            (ConvertTo-PSGPODhcpOptionValue -Definition (Get-PSGPODhcpOptionCatalogEntry -Id 46) -Value @('8')) | Should -Be @('8')
        }
    }

    Describe 'DHCP servers in memory (the sample)' {
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            $Windows = Get-PSGPODhcpServer -Directory $Directory | Where-Object Name -EQ 'dhcp01.corp.contoso.com'
            $Scope = $Windows | Get-PSGPODhcpScope 10.0.1.0
        }

        It 'Reads the servers, their scopes, reservations, leases and options' {
            @(Get-PSGPODhcpServer -Directory $Directory).Name | Should -Be @('dhcp01.corp.contoso.com', 'http://kea01.corp.contoso.com:8000/')
            $Windows.Version | Should -Be 'Windows Server 2025 (10.0)'
            $Scopes = @($Windows | Get-PSGPODhcpScope)
            $Scopes.ScopeId | Should -Be @('10.0.1.0', '10.0.2.0')
            $Scopes[1].State | Should -Be 'Inactive'
            $Scopes[1].LeaseDuration | Should -Be ([timespan]::FromHours(4))
            $Scope.Name | Should -Be 'Paris - Workstations'
            "$($Scope.Exclusions)" | Should -Be '10.0.1.200 - 10.0.1.219'
            @($Scope | Get-PSGPODhcpReservation).IPAddress | Should -Be @('10.0.1.60', '10.0.1.61')
            ($Scope | Get-PSGPODhcpReservation 10.0.1.60).Name | Should -Be 'par-prn-001'
            $Leases = @($Scope | Get-PSGPODhcpLease)
            ($Leases | Where-Object IPAddress -EQ 10.0.1.103).State | Should -Be 'Expired'
            @($Scope | Get-PSGPODhcpLease -State Declined).IPAddress | Should -Be @('10.0.1.104')
            @($Windows | Get-PSGPODhcpOption).OptionId | Should -Be @(6, 15)
            ($Windows | Get-PSGPODhcpOption -OptionId 6).Value | Should -Be @('10.0.0.10', '10.0.0.11')
            ($Scope | Get-PSGPODhcpReservation 10.0.1.60 | Get-PSGPODhcpOption).Value | Should -Be @('print.corp.contoso.com')
            { $Windows | Get-PSGPODhcpScope 10.0.9.0 -ErrorAction Stop } | Should -Throw '*no scope 10.0.9.0*'
        }

        It 'Creates, changes and deletes a scope' {
            $New = $Windows | New-PSGPODhcpScope -ScopeId 10.0.9.0 -PrefixLength 24 -StartRange 10.0.9.10 -EndRange 10.0.9.100 -Name 'Test' -Exclusion 10.0.9.50-10.0.9.59
            $New.SubnetMask | Should -Be '255.255.255.0'
            $New.LeaseDuration | Should -Be ([timespan]::FromDays(8))
            "$($New.Exclusions)" | Should -Be '10.0.9.50 - 10.0.9.59'
            $Changed = $New | Set-PSGPODhcpScope -Exclusion @() -LeaseDuration 1.00:00:00 -Description 'Floor 4' -PassThru
            $Changed.Exclusions.Count | Should -Be 0
            $Changed.LeaseDuration | Should -Be ([timespan]::FromDays(1))
            $Changed.Description | Should -Be 'Floor 4'
            $Changed.Name | Should -Be 'Test'
            { $Windows | New-PSGPODhcpScope -ScopeId 10.0.9.0 -PrefixLength 24 -StartRange 10.0.9.10 -EndRange 10.0.9.100 -ErrorAction Stop } | Should -Throw
            { $Windows | New-PSGPODhcpScope -ScopeId 10.0.8.0 -PrefixLength 24 -StartRange 10.0.7.10 -EndRange 10.0.8.100 -ErrorAction Stop } | Should -Throw '*not within the network*'
            $Changed | Remove-PSGPODhcpScope -Confirm:$false
            @($Windows | Get-PSGPODhcpScope).ScopeId | Should -Be @('10.0.1.0', '10.0.2.0')
        }

        It 'Supports -WhatIf: nothing changes' {
            $Windows | New-PSGPODhcpScope -ScopeId 10.0.9.0 -PrefixLength 24 -StartRange 10.0.9.10 -EndRange 10.0.9.100 -WhatIf
            $Scope | Remove-PSGPODhcpScope -WhatIf
            @($Windows | Get-PSGPODhcpScope).Count | Should -Be 2
        }

        It 'Adds, changes and deletes a reservation, and refuses one twice' {
            $Reservation = $Scope | Add-PSGPODhcpReservation -IPAddress 10.0.1.70 -ClientId 00:15:5D:01:02:70 -Name par-prn-003 -Description 'Printer, 4th floor'
            $Reservation.ClientId | Should -Be '00-15-5d-01-02-70'
            $Moved = $Reservation | Set-PSGPODhcpReservation -IPAddress 10.0.1.71 -PassThru
            $Moved.IPAddress | Should -Be '10.0.1.71'
            $Moved.Name | Should -Be 'par-prn-003'
            { $Scope | Add-PSGPODhcpReservation -IPAddress 10.0.1.60 -ClientId 00:15:5d:01:02:99 -ErrorAction Stop } | Should -Throw '*reserved already*'
            { $Scope | Add-PSGPODhcpReservation -IPAddress 10.0.1.72 -ClientId 00-15-5d-01-02-60 -ErrorAction Stop } | Should -Throw '*has a reservation already*'
            { $Scope | Add-PSGPODhcpReservation -IPAddress 10.0.2.72 -ClientId 00-15-5d-01-02-72 -ErrorAction Stop } | Should -Throw '*is not an address of the scope*'
            $Moved | Remove-PSGPODhcpReservation -Confirm:$false
            @($Scope | Get-PSGPODhcpReservation).IPAddress | Should -Be @('10.0.1.60', '10.0.1.61')
        }

        It 'Makes a lease a reservation, and deletes a lease' {
            $Reservation = $Scope | Get-PSGPODhcpLease | Where-Object IPAddress -EQ 10.0.1.101 | Add-PSGPODhcpReservation
            $Reservation.ClientId | Should -Be '00-15-5d-01-01-01'
            $Reservation.Name | Should -Be 'par-ws-001'
            $Scope | Get-PSGPODhcpLease -State Declined | Remove-PSGPODhcpLease -Confirm:$false
            @($Scope | Get-PSGPODhcpLease -State Declined).Count | Should -Be 0
        }

        It 'Sets and deletes options of the server, of a scope and of a reservation, their values checked' {
            $Set = $Scope | Set-PSGPODhcpOption -OptionId 6 -Value 10.0.1.10, 10.0.1.11 -PassThru
            $Set.Level | Should -Be 'Scope'
            $Set.Value | Should -Be @('10.0.1.10', '10.0.1.11')
            { $Scope | Set-PSGPODhcpOption -OptionId 6 -Value nope -ErrorAction Stop } | Should -Throw '*is not an IPv4 address*'
            { $Scope | Set-PSGPODhcpOption -OptionId 51 -Value 3600 -ErrorAction Stop } | Should -Throw '*Set-PSGPODhcpScope -LeaseDuration*'
            $Scope | Get-PSGPODhcpOption -OptionId 6 | Remove-PSGPODhcpOption -Confirm:$false
            @($Scope | Get-PSGPODhcpOption).OptionId | Should -Be @(3)
            $Scope | Get-PSGPODhcpReservation 10.0.1.61 | Set-PSGPODhcpOption -OptionId 12 -Value par-prn-002
            ($Scope | Get-PSGPODhcpReservation 10.0.1.61 | Get-PSGPODhcpOption -OptionId 12).Value | Should -Be @('par-prn-002')
            $Windows | Set-PSGPODhcpOption -OptionId 42 -Value 10.0.0.1
            @($Windows | Get-PSGPODhcpOption).OptionId | Should -Be @(6, 15, 42)
        }

        It 'Refuses a change on a server read only, an object made by hand' {
            $Windows.IsReadOnly = $true
            { $Scope | Set-PSGPODhcpScope -Name 'Other' -ErrorAction Stop } | Should -Throw '*read-only*'
            $Windows.IsReadOnly = $false
            { [GPOToolsDhcpScope]@{ ScopeId = '10.0.1.0' } | Get-PSGPODhcpReservation -ErrorAction Stop } | Should -Throw '*was not read from a DHCP server*'
        }

        It 'Reads, authorizes and unauthorizes the DHCP servers of the domain' {
            @(Get-PSGPODhcpAuthorizedServer -Directory $Directory).DnsName | Should -Be @('dhcp01.corp.contoso.com')
            $Added = Add-PSGPODhcpAuthorizedServer -Directory $Directory -DnsName dhcp02.corp.contoso.com -IPAddress 10.0.0.13 -PassThru
            $Added.IPAddress | Should -Be '10.0.0.13'
            @(Get-PSGPODhcpAuthorizedServer -Directory $Directory).DnsName | Should -Be @('dhcp01.corp.contoso.com', 'dhcp02.corp.contoso.com')
            { Add-PSGPODhcpAuthorizedServer -Directory $Directory -DnsName dhcp03 -IPAddress nope -ErrorAction Stop } | Should -Throw
            Get-PSGPODhcpAuthorizedServer -Directory $Directory dhcp02* | Remove-PSGPODhcpAuthorizedServer -Directory $Directory -Confirm:$false
            @(Get-PSGPODhcpAuthorizedServer -Directory $Directory).DnsName | Should -Be @('dhcp01.corp.contoso.com')
        }

        It 'Reads and writes the value dhcpServers of an authorization as Windows Server 2025 writes it' {
            $Value = ConvertTo-PSGPODhcpServerValue -DnsName 'adds.powershell.labo' -IPAddress '172.19.0.1'
            $Value | Should -Be 'i172.19.0.1$rcn=adds.powershell.labo$f0x00000000$sadds.powershell.labo$'
            $Read = ConvertFrom-PSGPODhcpServerValue -Value $Value
            $Read.IPAddress | Should -Be '172.19.0.1'
            $Read.DnsName | Should -Be 'adds.powershell.labo'
        }

        It 'Defines an option of its own, gives it a value, and keeps the standard ones' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            @($Windows | Get-PSGPODhcpOptionDefinition -OptionId 6).Type | Should -Be 'IPv4Address'
            $Definition = $Windows | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name WPAD -Type String -Description Proxy -PassThru
            $Definition.IsStandard | Should -BeFalse
            ($Definition | Set-PSGPODhcpOptionDefinition -Description 'Proxy autodiscovery' -PassThru).Description | Should -Be 'Proxy autodiscovery'
            ($Windows | Set-PSGPODhcpOption -OptionId 252 -Value 'http://wpad/wpad.dat' -PassThru).Name | Should -Be 'WPAD'
            { $Windows | Add-PSGPODhcpOptionDefinition -OptionId 253 -Name 'DNS Servers' -Type String -ErrorAction Stop } | Should -Throw '*is named DNS Servers already*'
            { $Windows | Get-PSGPODhcpOptionDefinition -OptionId 6 | Remove-PSGPODhcpOptionDefinition -Confirm:$false -ErrorAction Stop } | Should -Throw '*standard option*'
            $Windows | Get-PSGPODhcpOptionDefinition -OptionId 252 | Remove-PSGPODhcpOptionDefinition -Confirm:$false
            @($Windows | Get-PSGPODhcpOption).OptionId | Should -Not -Contain 252
            ($Windows | Set-PSGPODhcpOption -OptionId 1 -Value 1 -VendorClass 'Microsoft Windows 2000 Options' -PassThru).Name | Should -Be 'Microsoft Disable Netbios Option'
            { $Windows | Set-PSGPODhcpOption -OptionId 9 -Value 1 -VendorClass 'Microsoft Windows 2000 Options' -ErrorAction Stop } | Should -Throw '*defines no option 9*'
        }

        It 'Adds a class, a policy of a scope naming it and one of the server, their options; renames and deletes them' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            @($Windows | Get-PSGPODhcpClass -Type Vendor).Name | Should -Contain 'Microsoft Windows 2000 Options'
            $Class = $Windows | Add-PSGPODhcpClass -Name 'IP Phones' -Type Vendor -Data Polycom -PassThru
            $Class.DataHex | Should -Be '50-6f-6c-79-63-6f-6d'
            $Policy = $Scope | New-PSGPODhcpPolicy -Name Phones -VendorClass EQ, 'IP Phones' -Range 10.0.1.120-10.0.1.129 -PassThru
            $Policy.ProcessingOrder | Should -Be 1
            $Policy.ScopeId | Should -Be '10.0.1.0'
            $Option = $Policy | Set-PSGPODhcpOption -OptionId 66 -Value tftp.corp.contoso.com -PassThru
            $Option.PolicyName | Should -Be 'Phones'
            $Option.Level | Should -Be 'Scope'
            $Server = $Windows | New-PSGPODhcpPolicy -Name 'Hyper-V' -MacAddress EQ, 00-15-5D* -PassThru
            $Server.ScopeId | Should -BeNullOrEmpty
            "$($Server.Conditions)" | Should -Be 'MacAddress EQ 00-15-5d*'
            @($Scope | Get-PSGPODhcpOption).OptionId | Should -Be @(3, 66)
            $Renamed = $Policy | Set-PSGPODhcpPolicy -NewName VoIP -Enabled $false -PassThru
            $Renamed.Enabled | Should -BeFalse
            ($Renamed | Get-PSGPODhcpOption).PolicyName | Should -Be 'VoIP'
            { $Class | Remove-PSGPODhcpClass -Confirm:$false -ErrorAction Stop } | Should -Throw '*policy VoIP*'
            { $Scope | New-PSGPODhcpPolicy -Name Other -VendorClass EQ, Nobody -ErrorAction Stop } | Should -Throw '*no vendor class Nobody*'
            { $Scope | New-PSGPODhcpPolicy -Name Other -MacAddress EQ, 00-15-5d* -Range 10.0.1.125-10.0.1.130 -ErrorAction Stop } | Should -Throw '*overlaps a range of the policy VoIP*'
            $Renamed | Remove-PSGPODhcpPolicy -Confirm:$false
            @($Scope | Get-PSGPODhcpOption).OptionId | Should -Be @(3)
            @($Scope | Get-PSGPODhcpPolicy).Count | Should -Be 0
            $Class | Remove-PSGPODhcpClass -Confirm:$false
            @($Windows | Get-PSGPODhcpClass).Name | Should -Not -Contain 'IP Phones'
        }

        It 'Defines options as Kea does (a record, no default value), its classes as policies' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $KeaMemory = Get-PSGPODhcpServer -Directory $Directory | Where-Object Name -Like '*kea*'
            ($KeaMemory | Get-PSGPODhcpOptionDefinition -OptionId 78).Type | Should -Be 'Record'
            ($KeaMemory | Set-PSGPODhcpOption -OptionId 19 -Value true -PassThru).Value | Should -Be @('true')
            ($KeaMemory | Set-PSGPODhcpOption -OptionId 78 -Value 'true, 10.0.0.1, 10.0.0.2' -PassThru).Value | Should -Be @('true, 10.0.0.1, 10.0.0.2')
            { $KeaMemory | Add-PSGPODhcpOptionDefinition -OptionId 230 -Name 'my-option' -Type String -DefaultValue x -ErrorAction Stop } | Should -Throw '*no default value*'
            $Record = $KeaMemory | Add-PSGPODhcpOptionDefinition -OptionId 230 -Name 'my-record' -Type Record -RecordType uint8, ipv4-address -Multiple -PassThru
            $Record.RecordTypes | Should -Be @('uint8', 'ipv4-address')
            ($KeaMemory | Set-PSGPODhcpOption -OptionId 230 -Value '3, 10.0.0.1, 10.0.0.2' -PassThru).Value | Should -Be @('3, 10.0.0.1, 10.0.0.2')
            $Record | Remove-PSGPODhcpOptionDefinition -Confirm:$false
            @($KeaMemory | Get-PSGPODhcpOption).OptionId | Should -Not -Contain 230
            { $KeaMemory | Add-PSGPODhcpClass -Name Phones -Type User -Data PHONE -ErrorAction Stop } | Should -Throw '*classes are those of Windows*'
            $Policy = $KeaMemory | New-PSGPODhcpPolicy -Name pxe -VendorClass EQ, PXEClient* -PassThru
            "$($Policy.Conditions)" | Should -Be 'VendorClass EQ PXEClient*'
        }
    }

    Describe 'Kea over its REST API (simulated)' {
        BeforeEach {
            $Kea = New-TestKea
            Mock Invoke-PSGPOKeaCommand {
                $script:TestKea.Commands.Add($Command)
                $ok = { param($Arguments) @{ Result = 0; Text = ''; Arguments = $Arguments } }
                switch ($Command) {
                    'version-get' { return & $ok @{ extended = '2.6.3' } | ForEach-Object { $_.Text = '2.6.3'; $_ } }
                    'config-get' { return & $ok @{ Dhcp4 = (ConvertFrom-Json -InputObject $script:TestKea.Configuration -AsHashtable -Depth 100); hash = $script:TestKea.Hash } }
                    'config-hash-get' {
                        if ($script:TestKea.ChangeMeanwhile) { $script:TestKea.Hash = 'hash-other' }
                        return & $ok @{ hash = $script:TestKea.Hash }
                    }
                    'config-test' {
                        try { Test-TestKeaConfiguration -Json (ConvertTo-Json -InputObject $Arguments -Depth 100 -Compress) } catch { throw "Kea $($DhcpServer.Uri) refuses config-test: $($_.Exception.Message)" }
                        return & $ok $null
                    }
                    'config-set' {
                        $json = ConvertTo-Json -InputObject $Arguments -Depth 100 -Compress
                        Test-TestKeaConfiguration -Json $json
                        $script:TestKea.Configuration = ConvertTo-Json -InputObject (ConvertFrom-Json -InputObject $json -AsHashtable -Depth 100)['Dhcp4'] -Depth 100
                        $script:TestKea.Version++
                        $script:TestKea.Hash = "hash-$($script:TestKea.Version + 1)"
                        $script:TestKea.Written.Add($json)
                        return & $ok $null
                    }
                    'config-write' { return & $ok $null }
                    'lease4-get-all' {
                        $found = @($script:TestKea.Leases | Where-Object { $_['subnet-id'] -in @($Arguments['subnets']) })
                        if (-not $found.Count) {
                            if ($AllowEmpty) { return @{ Result = 3; Text = '0 IPv4 lease(s) found.'; Arguments = @{ leases = @() } } }
                            throw "Kea $($DhcpServer.Uri) refuses lease4-get-all: none"
                        }
                        return & $ok @{ leases = $found }
                    }
                    'lease4-del' {
                        $found = @($script:TestKea.Leases | Where-Object { $_['ip-address'] -eq $Arguments['ip-address'] })
                        if (-not $found.Count) { throw "Kea $($DhcpServer.Uri) refuses lease4-del: IPv4 lease not found." }
                        $null = $script:TestKea.Leases.Remove($found[0])
                        return & $ok $null
                    }
                    default { throw "Kea $($DhcpServer.Uri) does not know the command ${Command}" }
                }
            }
            $Scope = $Kea | Get-PSGPODhcpScope 192.168.250.0
        }

        It 'Reads its subnets as scopes: their pools as a range and exclusions, those of its shared networks' {
            $Kea.Version | Should -Be 'Kea 2.6.3'
            $Scopes = @($Kea | Get-PSGPODhcpScope)
            $Scopes.ScopeId | Should -Be @('10.20.0.0', '192.168.250.0')
            $Scope.Name | Should -Be 'OADUC Tests'
            $Scope.Description | Should -Be 'The test subnet'
            $Scope.SubnetId | Should -Be 1
            $Scope.StartRange | Should -Be '192.168.250.100'
            $Scope.EndRange | Should -Be '192.168.250.200'
            "$($Scope.Exclusions)" | Should -Be '192.168.250.150 - 192.168.250.159'
            $Scope.LeaseDuration | Should -Be ([timespan]::FromHours(8))
            $Scopes[0].SubnetMask | Should -Be '255.255.0.0'
            $Scopes[0].StartRange | Should -Be '10.20.1.0'
            $Scopes[0].EndRange | Should -Be '10.20.1.255'
            $Scopes[0].LeaseDuration | Should -Be ([timespan]::FromHours(1))
        }

        It 'Reads its reservations, leases and options' {
            $Reservation = $Scope | Get-PSGPODhcpReservation
            $Reservation.IPAddress | Should -Be '192.168.250.110'
            $Reservation.ClientId | Should -Be '00-15-5d-00-fa-10'
            $Reservation.Name | Should -Be 'oaduc-test-reservation'
            $Leases = @($Scope | Get-PSGPODhcpLease)
            $Leases.IPAddress | Should -Be @('192.168.250.110', '192.168.250.120', '192.168.250.121', '192.168.250.122')
            $Leases.State | Should -Be @('Reserved', 'Active', 'Declined', 'Expired')
            ($Kea | Get-PSGPODhcpOption).Value | Should -Be @('192.168.250.1', '192.168.250.2')
            ($Scope | Get-PSGPODhcpOption).OptionId | Should -Be 3
            @(Get-PSGPODhcpScope -DhcpServer $Kea 10.20.0.0 | Get-PSGPODhcpLease).Count | Should -Be 0
        }

        It 'Changes the exclusions of a scope as pools Kea reads, one pool by part of its range' {
            $Changed = $Scope | Set-PSGPODhcpScope -Exclusion 192.168.250.150-192.168.250.159, 192.168.250.180-192.168.250.181 -Description 'HGPM test' -PassThru
            "$($Changed.Exclusions)" | Should -Be '192.168.250.150 - 192.168.250.159 192.168.250.180 - 192.168.250.181'
            $Subnet = Get-TestKeaSubnet
            @($Subnet['pools'] | ForEach-Object { $_['pool'] }) | Should -Be @('192.168.250.100 - 192.168.250.149', '192.168.250.160 - 192.168.250.179', '192.168.250.182 - 192.168.250.200')
            $Subnet['user-context']['comment'] | Should -Be 'HGPM test'
            $Subnet['user-context']['name'] | Should -Be 'OADUC Tests'
            $Subnet['reservations'].Count | Should -Be 1
            $script:TestKea.Commands | Should -Contain 'config-test'
            $script:TestKea.Commands | Should -Contain 'config-write'
        }

        It 'Changes the lease duration of a scope, its bounds following it when it has none of its own' {
            $null = $Scope | Set-PSGPODhcpScope -LeaseDuration 2.00:00:00
            $Subnet = Get-TestKeaSubnet
            @($Subnet['valid-lifetime'], $Subnet['min-valid-lifetime'], $Subnet['max-valid-lifetime']) | Should -Be @(172800, 172800, 172800)
            $null = $Kea | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -LeaseDuration 08:00:00
            $Subnet = Get-TestKeaSubnet
            @($Subnet['valid-lifetime'], $Subnet['min-valid-lifetime'], $Subnet['max-valid-lifetime']) | Should -Be @(28800, 28800, 28800)
        }

        It 'Widens the bounds of its own a lease duration is out of' {
            $Configuration = Get-TestKeaConfiguration
            $Configuration['subnet4'][0]['min-valid-lifetime'] = 3600
            $Configuration['subnet4'][0]['max-valid-lifetime'] = 86400
            $script:TestKea.Configuration = ConvertTo-Json -InputObject $Configuration -Depth 100
            $null = $Kea | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -LeaseDuration 2.00:00:00
            $Subnet = Get-TestKeaSubnet
            @($Subnet['valid-lifetime'], $Subnet['min-valid-lifetime'], $Subnet['max-valid-lifetime']) | Should -Be @(172800, 3600, 172800)
            $null = $Kea | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -LeaseDuration 00:30:00
            $Subnet = Get-TestKeaSubnet
            @($Subnet['valid-lifetime'], $Subnet['min-valid-lifetime'], $Subnet['max-valid-lifetime']) | Should -Be @(1800, 1800, 172800)
        }

        It 'Creates a subnet with the next id, an integer, and deletes it' {
            $New = $Kea | New-PSGPODhcpScope -ScopeId 192.168.251.0 -PrefixLength 24 -StartRange 192.168.251.10 -EndRange 192.168.251.20 -Exclusion 192.168.251.15 -Name 'OADUC Tests 2' -Description 'Second' -LeaseDuration 04:00:00
            $New.SubnetId | Should -Be 6
            $New.Name | Should -Be 'OADUC Tests 2'
            $New.Description | Should -Be 'Second'
            "$($New.Exclusions)" | Should -Be '192.168.251.15 - 192.168.251.15'
            $New.LeaseDuration | Should -Be ([timespan]::FromHours(4))
            $script:TestKea.Written[-1] | Should -Match '"id":6[,}]'
            $New | Remove-PSGPODhcpScope -Confirm:$false
            @($Kea | Get-PSGPODhcpScope).ScopeId | Should -Be @('10.20.0.0', '192.168.250.0')
            { $Kea | New-PSGPODhcpScope -ScopeId 192.168.250.0 -PrefixLength 24 -StartRange 192.168.250.10 -EndRange 192.168.250.20 -ErrorAction Stop } | Should -Throw '*has the scope 192.168.250.0 already*'
        }

        It 'Refuses what Kea does not do: an inactive subnet, a pool of its own settings' {
            { $Scope | Set-PSGPODhcpScope -State Inactive -ErrorAction Stop } | Should -Throw '*always active*'
            $Configuration = Get-TestKeaConfiguration
            $Configuration['subnet4'][0]['pools'][0]['client-class'] = 'printers'
            $script:TestKea.Configuration = ConvertTo-Json -InputObject $Configuration -Depth 100
            { $Kea | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -Exclusion @() -ErrorAction Stop } | Should -Throw '*has its own settings (client-class)*'
            $script:TestKea.Written.Count | Should -Be 0
        }

        It 'Refuses a change when another changed the configuration meanwhile' {
            $script:TestKea.ChangeMeanwhile = $true
            { $Scope | Set-PSGPODhcpScope -Name 'Other' -ErrorAction Stop } | Should -Throw '*changed meanwhile*'
            $script:TestKea.Written.Count | Should -Be 0
        }

        It 'Adds, changes and deletes a reservation, its options kept' {
            $Added = $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.111 -ClientId 00-15-5d-00-fa-11 -Name oaduc-r2 -Description 'Second'
            $Added.Description | Should -Be 'Second'
            (Get-TestKeaSubnet)['reservations'][-1]['hw-address'] | Should -Be '00:15:5d:00:fa:11'
            $Added | Set-PSGPODhcpOption -OptionId 15 -Value r2.oaduc-tests.lab
            $Moved = $Added | Set-PSGPODhcpReservation -IPAddress 192.168.250.112 -Name oaduc-r3 -PassThru
            $Moved.IPAddress | Should -Be '192.168.250.112'
            ($Moved | Get-PSGPODhcpOption).Value | Should -Be @('r2.oaduc-tests.lab')
            { $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.113 -ClientId 00-15-5d-00-fa-11 -ErrorAction Stop } | Should -Throw '*has a reservation already*'
            { $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.113 -ClientId 00-15-5d-00-fa-13 -Type Both -ErrorAction Stop } | Should -Throw '*DHCP clients only*'
            $Moved | Remove-PSGPODhcpReservation -Confirm:$false
            @($Scope | Get-PSGPODhcpReservation).IPAddress | Should -Be @('192.168.250.110')
        }

        It 'Sets and deletes options, refuses the option 51 and an option it does not name' {
            $null = $Scope | Set-PSGPODhcpOption -OptionId 6 -Value 192.168.250.1, 192.168.250.2
            ((Get-TestKeaSubnet)['option-data'] | Where-Object { $_['name'] -eq 'domain-name-servers' })['data'] | Should -Be '192.168.250.1, 192.168.250.2'
            $Scope | Get-PSGPODhcpOption -OptionId 6 | Remove-PSGPODhcpOption -Confirm:$false
            @((Get-TestKeaSubnet)['option-data']).Count | Should -Be 1
            { $Scope | Set-PSGPODhcpOption -OptionId 252 -Value 'http://wpad/wpad.dat' -ErrorAction Stop } | Should -Throw '*does not define the option 252*'
            { $Kea | Get-PSGPODhcpOption -OptionId 6 | Remove-PSGPODhcpOption -WhatIf } | Should -Not -Throw
            @((Get-TestKeaConfiguration)['option-data']).Count | Should -Be 1
        }

        It 'Deletes a lease (lease4-del), not a reservation no client holds' {
            $Scope | Get-PSGPODhcpLease | Where-Object IPAddress -EQ 192.168.250.120 | Remove-PSGPODhcpLease -Confirm:$false
            $script:TestKea.Leases.Count | Should -Be 2
            { $Scope | Get-PSGPODhcpLease -State Reserved | Remove-PSGPODhcpLease -Confirm:$false -ErrorAction Stop } | Should -Throw '*delete the reservation*'
        }

        It 'Defines an option in its option-def, renames it with its values, and deletes it with them' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $Definition = $Kea | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name wpad -Type String -Description 'Proxy' -PassThru
            $Definition.KeaName | Should -Be 'wpad'
            $Written = @((Get-TestKeaConfiguration)['option-def'])
            $Written[0]['code'] | Should -Be 252
            $Written[0]['type'] | Should -Be 'string'
            $Written[0]['space'] | Should -Be 'dhcp4'
            $Written[0]['user-context']['description'] | Should -Be 'Proxy'
            $Scope | Set-PSGPODhcpOption -OptionId 252 -Value 'http://wpad/wpad.dat'
            ((Get-TestKeaSubnet)['option-data'] | Where-Object { $_['name'] -eq 'wpad' })['data'] | Should -Be 'http://wpad/wpad.dat'
            $null = $Definition | Set-PSGPODhcpOptionDefinition -Name proxy -PassThru
            ((Get-TestKeaSubnet)['option-data'] | Where-Object { $_['name'] -eq 'proxy' })['data'] | Should -Be 'http://wpad/wpad.dat'
            ($Scope | Get-PSGPODhcpOption -OptionId 252).Name | Should -Be 'proxy'
            $Kea | Get-PSGPODhcpOptionDefinition -OptionId 252 | Remove-PSGPODhcpOptionDefinition -Confirm:$false
            @((Get-TestKeaConfiguration)['option-def'] | Where-Object { $_ }).Count | Should -Be 0
            @((Get-TestKeaSubnet)['option-data'] | Where-Object { $_['name'] -in 'wpad', 'proxy' }).Count | Should -Be 0
            { $Kea | Get-PSGPODhcpOptionDefinition -OptionId 6 | Remove-PSGPODhcpOptionDefinition -Confirm:$false -ErrorAction Stop } | Should -Throw '*standard option*'
        }

        It 'Writes a policy of a scope as a client class tested for its subnet, its options and lease duration in it' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $Policy = $Scope | New-PSGPODhcpPolicy -Name phones -VendorClass EQ, Polycom*, Yealink -LeaseDuration 01:00:00 -Description 'IP phones' -PassThru
            $Class = @((Get-TestKeaConfiguration)['client-classes'])[0]
            $Class['name'] | Should -Be 'phones'
            $Class['test'] | Should -Be "(substring(option[60].hex,0,7) == 'Polycom' or option[60].hex == 'Yealink')"
            $Class['only-if-required'] | Should -BeTrue
            $Class['valid-lifetime'] | Should -Be 3600
            $Class['user-context']['oaduc-policy']['scope'] | Should -Be '192.168.250.0'
            (Get-TestKeaSubnet)['require-client-classes'] | Should -Be @('phones')
            $Policy | Set-PSGPODhcpOption -OptionId 66 -Value tftp.phones.lab
            (@((Get-TestKeaConfiguration)['client-classes'])[0]['option-data'] | Where-Object { $_['name'] -eq 'tftp-server-name' })['data'] | Should -Be 'tftp.phones.lab'
            $Read = $Scope | Get-PSGPODhcpPolicy -Name phones
            @($Read.Conditions | ForEach-Object { "$_" }) | Should -Be @('VendorClass EQ Polycom*, Yealink')
            $Read.LeaseDuration | Should -Be ([timespan]::FromHours(1))
            $Read.Description | Should -Be 'IP phones'
            ($Read | Get-PSGPODhcpOption).Value | Should -Be @('tftp.phones.lab')
            $Disabled = $Read | Set-PSGPODhcpPolicy -Enabled $false -PassThru
            $Disabled.Enabled | Should -BeFalse
            @((Get-TestKeaConfiguration)['client-classes'])[0]['test'] | Should -Be "not member('ALL')"
            ($Disabled | Get-PSGPODhcpOption).Value | Should -Be @('tftp.phones.lab')
            { $Scope | New-PSGPODhcpPolicy -Name names -Fqdn EQ, a.lab -ErrorAction Stop } | Should -Throw '*no condition Fqdn*'
            $Disabled | Remove-PSGPODhcpPolicy -Confirm:$false
            @((Get-TestKeaConfiguration)['client-classes'] | Where-Object { $_ }).Count | Should -Be 0
            @((Get-TestKeaSubnet)['require-client-classes'] | Where-Object { $_ }).Count | Should -Be 0
        }

        It 'Writes the ranges of a policy as pools kept for its class, its options in them, and gives them back' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $Policy = $Scope | New-PSGPODhcpPolicy -Name printers -MacAddress EQ, 00-15-5d* -Range 192.168.250.180-192.168.250.189 -PassThru
            @((Get-TestKeaConfiguration)['client-classes'])[0]['test'] | Should -Be 'substring(pkt4.mac,0,3) == 0x00155d'
            @((Get-TestKeaConfiguration)['client-classes'])[0].Contains('only-if-required') | Should -BeFalse
            $Pools = @((Get-TestKeaSubnet)['pools'])
            @($Pools | ForEach-Object { $_['pool'] }) | Should -Be @('192.168.250.100 - 192.168.250.149', '192.168.250.160 - 192.168.250.179', '192.168.250.180 - 192.168.250.189', '192.168.250.190 - 192.168.250.200')
            $Pools[2]['client-class'] | Should -Be 'printers'
            "$($Policy.Ranges)" | Should -Be '192.168.250.180 - 192.168.250.189'
            $Policy | Set-PSGPODhcpOption -OptionId 3 -Value 192.168.250.254
            (@((Get-TestKeaSubnet)['pools'])[2]['option-data'])[0]['data'] | Should -Be '192.168.250.254'
            # The exclusions of the scope changed: the pool of the policy kept.
            $null = $Scope | Set-PSGPODhcpScope -Exclusion 192.168.250.150-192.168.250.159, 192.168.250.195-192.168.250.200
            @((Get-TestKeaSubnet)['pools'] | ForEach-Object { $_['pool'] }) | Should -Be @('192.168.250.100 - 192.168.250.149', '192.168.250.160 - 192.168.250.179', '192.168.250.180 - 192.168.250.189', '192.168.250.190 - 192.168.250.194')
            $Scope | Get-PSGPODhcpPolicy -Name printers | Remove-PSGPODhcpPolicy -Confirm:$false
            @((Get-TestKeaSubnet)['pools'] | ForEach-Object { $_['pool'] }) | Should -Be @('192.168.250.100 - 192.168.250.149', '192.168.250.160 - 192.168.250.194')
        }

        It 'Shows a client class it did not write as a policy of the server, its test as it is, not changed' {
            $Configuration = Get-TestKeaConfiguration
            $Configuration['client-classes'] = @([ordered]@{ name = 'voip'; test = "substring(option[60].hex,0,6) == 'Aastra'"; 'user-context' = [ordered]@{ comment = 'Phones' } })
            $script:TestKea.Configuration = ConvertTo-Json -InputObject $Configuration -Depth 100
            $Policy = $Kea | Get-PSGPODhcpPolicy
            $Policy.Name | Should -Be 'voip'
            $Policy.Expression | Should -Be "substring(option[60].hex,0,6) == 'Aastra'"
            $Policy.Description | Should -Be 'Phones'
            { $Policy | Set-PSGPODhcpPolicy -Description 'Other' -ErrorAction Stop } | Should -Throw '*was not written by HGPM*'
            { $Kea | New-PSGPODhcpPolicy -Name voip -MacAddress EQ, 00-15-5d* -ErrorAction Stop } | Should -Throw '*has a policy voip already*'
        }
    }

    Describe 'ISC dhcpd: dhcpd.conf, dhcpd.leases and OMAPI' {
        BeforeEach {
            $ConfigurationPath = Join-Path $TestDrive 'dhcpd.conf'
            $LeasesPath = Join-Path $TestDrive 'dhcpd.leases'
            [System.IO.File]::WriteAllText($ConfigurationPath, $IscConfiguration)
            [System.IO.File]::WriteAllText($LeasesPath, $IscLeases)
            $Secret = 'c2VjcmV0LW9mLW9hZHVjLXRlc3Rz'
            $Omapi = [PSGPOTestOmapiServer]::new('omapi_key', [System.Convert]::FromBase64String($Secret), $LeasesPath, [string[]]@('printer1', 'omapi1'), [string[]]@('192.168.252.120', '192.168.253.60'))
            $Key = [pscredential]::new('omapi_key', (ConvertTo-SecureString -String $Secret -AsPlainText -Force))
            $Isc = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -OmapiPort $Omapi.Port -OmapiKey $Key -ConfigurationPath $ConfigurationPath -LeasesPath $LeasesPath
            $Scope = $Isc | Get-PSGPODhcpScope 192.168.252.0
        }
        AfterEach { $Omapi.Dispose() }

        It 'Reads the words, strings and blocks of its files, comments left out' {
            $Statements = ConvertFrom-PSGPOIscText -Text "# a comment`nhost a { option domain-name `"a b`"; } # after`nrange 10.0.0.1 10.0.0.9;"
            $Statements.Count | Should -Be 2
            $Statements[0].Words | Should -Be @('host', 'a')
            $Statements[0].Comment | Should -Be 'a comment'
            $Statements[0].Block[0].Words | Should -Be @('option', 'domain-name', 'a b')
            $Statements[1].Words | Should -Be @('range', '10.0.0.1', '10.0.0.9')
        }

        It 'Reads its subnets as scopes: their ranges, the comment before them as their name, their lease time' {
            $Scopes = @($Isc | Get-PSGPODhcpScope)
            $Scopes.ScopeId | Should -Be @('192.168.252.0', '192.168.253.0')
            $Isc.Version | Should -Be 'ISC dhcpd'
            $Scope.Name | Should -Be 'Workstations'
            $Scope.PrefixLength | Should -Be 24
            $Scope.StartRange | Should -Be '192.168.252.100'
            $Scope.EndRange | Should -Be '192.168.252.200'
            "$($Scope.Exclusions)" | Should -Be '192.168.252.150 - 192.168.252.159'
            $Scope.LeaseDuration | Should -Be ([timespan]::FromHours(2))
            $Scopes[1].Name | Should -Be 'Guests'
            $Scopes[1].StartRange | Should -Be '192.168.253.50'
            $Scopes[1].LeaseDuration | Should -Be ([timespan]::FromHours(1))
        }

        It 'Reads its reservations: the hosts of dhcpd.conf, those OMAPI made or deleted in dhcpd.leases' {
            $Reservations = @($Scope | Get-PSGPODhcpReservation)
            $Reservations.IPAddress | Should -Be @('192.168.252.110', '192.168.252.130')
            $Reservations.Name | Should -Be @('printer1', 'omapi1')
            $Reservations.ClientId | Should -Be @('00-15-5d-00-fc-10', '00-15-5d-00-fc-30')
            $Reservations.Description | Should -Be @('dhcpd.conf', 'OMAPI')
        }

        It 'Reads its leases: the last record of an address wins, free ones left out, its reservations no client holds' {
            $Leases = @($Scope | Get-PSGPODhcpLease)
            $Leases.IPAddress | Should -Be @('192.168.252.110', '192.168.252.120', '192.168.252.121', '192.168.252.122', '192.168.252.124', '192.168.252.130')
            $Leases.State | Should -Be @('Reserved', 'Active', 'Expired', 'Declined', 'Expired', 'Reserved')
            $Active = $Leases[1]
            $Active.HostName | Should -Be 'pc-120'
            $Active.ClientId | Should -Be '00-15-5d-00-fc-20'
            $Active.Expires | Should -Be ([datetime]::new(2099, 12, 4, 10, 0, 0, [System.DateTimeKind]::Utc).ToLocalTime())
            $Leases[3].Expires | Should -BeNullOrEmpty
            ConvertFrom-PSGPOIscTime -Words @('epoch', '4102444800') | Should -Be ([datetime]::new(2100, 1, 1, 0, 0, 0, [System.DateTimeKind]::Utc).ToLocalTime())
        }

        It 'Reads its options: of the server, of a subnet, of a host' {
            $Server = @($Isc | Get-PSGPODhcpOption)
            $Server.OptionId | Should -Be @(6, 15)
            ($Server | Where-Object OptionId -EQ 6).Value | Should -Be @('192.168.252.1', '192.168.252.2')
            ($Server | Where-Object OptionId -EQ 15).Value | Should -Be @('oaduc-tests.lab')
            ($Scope | Get-PSGPODhcpOption).OptionId | Should -Be @(3)
            $Host12 = $Scope | Get-PSGPODhcpReservation 192.168.252.110 | Get-PSGPODhcpOption
            $Host12.OptionId | Should -Be 12
            $Host12.Value | Should -Be @('printer1')
        }

        It 'Encodes the numbers and values of OMAPI in the order of the network' {
            (ConvertTo-PSGPOOmapiNumber -Value 100) | Should -Be @(0, 0, 0, 100)
            (ConvertTo-PSGPOOmapiNumber -Value 3232299520) | Should -Be @(192, 168, 250, 0)
            (ConvertTo-PSGPOOmapiNumber -Value 0xC0A8FA00) | Should -Be @(192, 168, 250, 0)
            (ConvertTo-PSGPOOmapiNumber -Value -1 -Size 2) | Should -Be @(255, 255)
            (ConvertTo-PSGPOOmapiNumber -Value 24 -Size 2) | Should -Be @(0, 24)
            ConvertFrom-PSGPOOmapiNumber -Bytes ([byte[]]@(9, 192, 168, 250, 0)) -Offset 1 | Should -Be 3232299520
            ConvertFrom-PSGPOOmapiNumber -Bytes ([byte[]]@(1)) | Should -Be 0
            $Values = ConvertTo-PSGPOOmapiValueList -Values ([ordered]@{ type = 'host'; create = [int]1; 'ip-address' = [byte[]]@(192, 168, 252, 131) })
            $Values | Should -Be @(0, 4, 116, 121, 112, 101, 0, 0, 0, 4, 104, 111, 115, 116, 0, 6, 99, 114, 101, 97, 116, 101, 0, 0, 0, 4, 0, 0, 0, 1, 0, 10, 105, 112, 45, 97, 100, 100, 114, 101, 115, 115, 0, 0, 0, 4, 192, 168, 252, 131, 0, 0)
        }

        It 'Adds, changes and deletes a reservation over OMAPI, its messages signed with the key' {
            $Added = $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.252.131 -ClientId 00:15:5D:00:FC:31 -Name omapi2
            $Added.Description | Should -Be 'OMAPI'
            $Added.ClientId | Should -Be '00-15-5d-00-fc-31'
            $Omapi.Log() | Should -Contain 'hello 100 24'
            $Omapi.Log() | Should -Contain 'created omapi2 00:15:5d:00:fc:31 192.168.252.131 type 1'
            @($Omapi.Log() | Where-Object { $_ -like 'operation * signed False' -and $_ -notlike '* authenticator *' }).Count | Should -Be 0
            $Moved = $Added | Set-PSGPODhcpReservation -IPAddress 192.168.252.132 -PassThru
            $Moved.IPAddress | Should -Be '192.168.252.132'
            $Omapi.Log() | Should -Contain 'deleted omapi2'
            $Moved | Remove-PSGPODhcpReservation -Confirm:$false
            @($Scope | Get-PSGPODhcpReservation).Name | Should -Be @('printer1', 'omapi1')
            { $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.252.133 -ClientId 00:15:5D:00:FC:33 -Name 'two words' -ErrorAction Stop } | Should -Throw '*is a word*'
            { $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.252.133 -ClientId 00:15:5D:00:FC:33 -Name printer1 -ErrorAction Stop } | Should -Throw '*already exists*'
        }

        It 'Frees a lease over OMAPI' {
            $Scope | Get-PSGPODhcpLease | Where-Object IPAddress -EQ 192.168.252.120 | Remove-PSGPODhcpLease -Confirm:$false
            $Omapi.Log() | Should -Contain 'lease 192.168.252.120 state 1'
            @($Scope | Get-PSGPODhcpLease).IPAddress | Should -Not -Contain '192.168.252.120'
            { $Scope | Get-PSGPODhcpLease | Where-Object IPAddress -EQ 192.168.252.121 | Remove-PSGPODhcpLease -Confirm:$false -ErrorAction Stop } | Should -Throw '*not found*'
        }

        It 'Is refused with a key it does not know, or a wrong secret' {
            $Other = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -OmapiPort $Omapi.Port -OmapiKey ([pscredential]::new('other_key', (ConvertTo-SecureString -String $Secret -AsPlainText -Force))) -ConfigurationPath $ConfigurationPath -LeasesPath $LeasesPath
            { $Other | Get-PSGPODhcpScope 192.168.252.0 | Add-PSGPODhcpReservation -IPAddress 192.168.252.133 -ClientId 00:15:5D:00:FC:33 -Name omapi3 -ErrorAction Stop } | Should -Throw '*key other_key is refused: key not found*'
            $Wrong = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -OmapiPort $Omapi.Port -OmapiKey ([pscredential]::new('omapi_key', (ConvertTo-SecureString -String 'd3Jvbmc=' -AsPlainText -Force))) -ConfigurationPath $ConfigurationPath -LeasesPath $LeasesPath
            { $Wrong | Get-PSGPODhcpScope 192.168.252.0 | Add-PSGPODhcpReservation -IPAddress 192.168.252.133 -ClientId 00:15:5D:00:FC:33 -Name omapi3 -ErrorAction Stop } | Should -Throw '*invalid signature*'
            @($Scope | Get-PSGPODhcpReservation).Count | Should -Be 2
        }

        It 'Refuses to change dhcpd.conf: its scopes and options' {
            { $Isc | New-PSGPODhcpScope -ScopeId 192.168.254.0 -PrefixLength 24 -StartRange 192.168.254.10 -EndRange 192.168.254.20 -ErrorAction Stop } | Should -Throw '*cannot change its scopes*'
            { $Scope | Set-PSGPODhcpScope -Name 'Other' -ErrorAction Stop } | Should -Throw '*cannot change its scopes*'
            { $Scope | Set-PSGPODhcpOption -OptionId 6 -Value 192.168.252.1 -ErrorAction Stop } | Should -Throw '*cannot change its options*'
        }

        It 'Reads the definitions of dhcpd.conf and its classes as policies of the server, read only' {
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $OwnPath = Join-Path $TestDrive 'own.conf'
            [System.IO.File]::WriteAllText($OwnPath, @'
# Proxy autodiscovery
option wpad code 252 = text;
option voip-servers code 224 = array of ip-address;
option agent.unknown code 99 = text;
option domain-name-servers 192.168.252.1;

# The IP phones
class "phones" {
    match if substring(option vendor-class-identifier, 0, 7) = "Polycom";
    option tftp-server-name "tftp.phones.lab";
    option voip-servers 192.168.252.5, 192.168.252.6;
}

subnet 192.168.252.0 netmask 255.255.255.0 {
    range 192.168.252.100 192.168.252.200;
}
'@)
            $Own = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -OmapiPort $Omapi.Port -OmapiKey $Key -ConfigurationPath $OwnPath -LeasesPath $LeasesPath
            $Custom = @($Own | Get-PSGPODhcpOptionDefinition -Custom)
            $Custom.OptionId | Should -Be @(224, 252)
            ($Custom | Where-Object OptionId -EQ 224).Multiple | Should -BeTrue
            ($Custom | Where-Object OptionId -EQ 224).Type | Should -Be 'IPv4Address'
            ($Custom | Where-Object OptionId -EQ 252).Description | Should -Be 'Proxy autodiscovery'
            ($Own | Get-PSGPODhcpOptionDefinition -OptionId 6).IscName | Should -Be 'domain-name-servers'
            $Policy = $Own | Get-PSGPODhcpPolicy
            $Policy.Name | Should -Be 'phones'
            $Policy.Description | Should -Be 'The IP phones'
            $Policy.Expression | Should -Be 'match if substring(option vendor-class-identifier, 0, 7) = "Polycom";'
            $Options = @($Policy | Get-PSGPODhcpOption)
            $Options.OptionId | Should -Be @(66, 224)
            ($Options | Where-Object OptionId -EQ 224).Value | Should -Be @('192.168.252.5', '192.168.252.6')
            @($Own | Get-PSGPODhcpOption | Where-Object { -not $_.PolicyName }).OptionId | Should -Be @(6)
            @($Own | Get-PSGPODhcpScope 192.168.252.0 | Get-PSGPODhcpPolicy).Count | Should -Be 0
            { $Own | New-PSGPODhcpPolicy -Name other -MacAddress EQ, 00-15-5d* -ErrorAction Stop } | Should -Throw '*cannot change its policies*'
            { $Own | Add-PSGPODhcpOptionDefinition -OptionId 253 -Name other -Type String -ErrorAction Stop } | Should -Throw '*cannot change its option definitions*'
            { $Policy | Remove-PSGPODhcpPolicy -Confirm:$false -ErrorAction Stop } | Should -Throw '*cannot change its policies*'
        }

        It 'Says what is missing: dhcpd.conf, the key' {
            $NoFile = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -OmapiPort $Omapi.Port -OmapiKey $Key -ConfigurationPath (Join-Path $TestDrive 'none.conf')
            { $NoFile | Get-PSGPODhcpScope -ErrorAction Stop } | Should -Throw '*cannot be read*'
            $NoKey = Get-PSGPODhcpServer -OmapiHost 127.0.0.1 -OmapiPort $Omapi.Port -ConfigurationPath $ConfigurationPath -LeasesPath $LeasesPath
            { $NoKey | Get-PSGPODhcpScope 192.168.252.0 | Get-PSGPODhcpLease -State Active | Select-Object -First 1 | Remove-PSGPODhcpLease -Confirm:$false -ErrorAction Stop } | Should -Throw '*needs its key*'
        }
    }

    Describe 'DHCP servers of the configuration of a domain' {
        BeforeEach {
            $Directory = Import-PSGPODirectory -Path $SamplePath
            Use-PSGPODomainConfiguration -Directory $Directory -Force
        }
        AfterAll { Use-PSGPODomainConfiguration -Directory $null }

        It 'Checks the entries of Dhcp.Servers' {
            @(Test-PSGPODhcpServerData -Server @(@{ Name = 'kea1'; Kind = 'Kea'; Uri = 'http://kea1:8000/' }, @{ Name = 'isc1'; Kind = 'Isc'; Host = 'isc1'; Port = 7911; ConfigurationPath = '\\isc1\dhcp\dhcpd.conf' })).Count | Should -Be 0
            $Problems = @(Test-PSGPODhcpServerData -Server @(
                    @{ Name = 'kea1'; Kind = 'Kea'; Uri = 'kea1:8000' }
                    @{ Name = 'KEA1'; Kind = 'Kea'; Uri = 'http://kea1:8000/'; Password = 'x' }
                    @{ Name = 'isc1'; Kind = 'Isc'; Port = 70000 }
                    @{ Name = 'win1'; Kind = 'Windows' }
                    'text'
                ))
            $Problems | Should -Contain "The DHCP server 'kea1' of Dhcp.Servers needs the Uri of the API of Kea (http://dhcp1.contoso.com:8000/)."
            $Problems | Should -Contain "The DHCP server 'KEA1' of Dhcp.Servers is there twice."
            ($Problems -join ' ') | Should -BeLike '*has the setting Password, which HGPM does not know*never a secret*'
            ($Problems -join ' ') | Should -BeLike '*needs the Host of OMAPI*'
            ($Problems -join ' ') | Should -BeLike '*a Port from 1 to 65535*'
            ($Problems -join ' ') | Should -BeLike '*needs the ConfigurationPath*'
            ($Problems -join ' ') | Should -BeLike "*'win1'*has a Kind Kea or Isc*"
            ($Problems -join ' ') | Should -BeLike '*holds a table for each server*'
        }

        It 'Registers and unregisters a Kea and an ISC dhcpd server, without their secrets' {
            Register-PSGPODhcpServer -Directory $Directory -Name 'Kea lab' -KeaUri http://10.0.0.51:8000/ -UserName kea-api
            Register-PSGPODhcpServer -Directory $Directory -Name 'ISC lab' -OmapiHost 10.0.0.52 -ConfigurationPath '\\isc\dhcp\dhcpd.conf' -LeasesPath '\\isc\dhcp\dhcpd.leases'
            $Entries = @((Get-PSGPOConfigurationData).Dhcp.Servers)
            $Entries.Name | Should -Be @('Kea lab', 'ISC lab')
            $Entries[0]['Uri'] | Should -Be 'http://10.0.0.51:8000/'
            $Entries[0]['UserName'] | Should -Be 'kea-api'
            $Entries[1]['Port'] | Should -Be 7911
            $Entries[1]['KeyName'] | Should -Be 'omapi_key'
            $Text = [System.Text.Encoding]::UTF8.GetString($Directory.ReadConfigurationFile())
            $Text | Should -Not -BeLike '*Password*'
            Register-PSGPODhcpServer -Directory $Directory -Name 'Kea lab' -KeaUri http://10.0.0.51:8001/
            @((Get-PSGPOConfigurationData).Dhcp.Servers).Count | Should -Be 2
            (@((Get-PSGPOConfigurationData).Dhcp.Servers) | Where-Object { $_['Name'] -eq 'Kea lab' })['Uri'] | Should -Be 'http://10.0.0.51:8001/'
            { Register-PSGPODhcpServer -Directory $Directory -Name 'Bad' -KeaUri 'ftp://kea/' -ErrorAction Stop } | Should -Throw '*needs the Uri*'
            Unregister-PSGPODhcpServer -Directory $Directory -Name 'Kea lab' -Confirm:$false
            @((Get-PSGPOConfigurationData).Dhcp.Servers).Name | Should -Be @('ISC lab')
            { Unregister-PSGPODhcpServer -Directory $Directory -Name 'None' -Confirm:$false -ErrorAction Stop } | Should -Throw
        }

        It 'Makes a server of an entry, its secret kept for the session' {
            $Credential = [pscredential]::new('kea-api', (ConvertTo-SecureString -String 'x' -AsPlainText -Force))
            $Kea = New-PSGPODhcpServerFromEntry -Entry @{ Name = 'Kea test'; Kind = 'Kea'; Uri = 'http://kea.test:8000/'; UserName = 'kea-api' } -Directory $Directory -Credential $Credential
            $Kea.Name | Should -Be 'Kea test'
            $Kea.Uri | Should -Be 'http://kea.test:8000/'
            (New-PSGPODhcpServerFromEntry -Entry @{ Name = 'Kea test'; Kind = 'Kea'; Uri = 'http://kea.test:8000/' } -Directory $Directory).Credential.UserName | Should -Be 'kea-api'
            $Isc = New-PSGPODhcpServerFromEntry -Entry @{ Name = 'ISC test'; Kind = 'Isc'; Host = 'isc.test'; ConfigurationPath = 'dhcpd.conf' } -Directory $Directory
            $Isc.OmapiPort | Should -Be 7911
            $Isc.ReadOnlyParts | Should -Be @('Scopes', 'Options', 'OptionDefinitions', 'Classes', 'Policies')
        }
    }

    Describe 'The DHCP server of Windows over its API (simulated): definitions, classes, policies' {
        BeforeAll {
            Initialize-PSGPODhcpApi
            # An error stops the test: its message is the one shown.
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
        }
        BeforeEach {
            $Windows = New-TestWindowsDhcp
            Mock Invoke-PSGPODhcpApi { Invoke-TestWindowsDhcpApi -Operation $Operation -ArgumentList $ArgumentList }
            $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
        }

        It 'Reads the definitions of its options: its own, those of its vendor classes, the standard ones known' {
            $Definitions = @($Windows | Get-PSGPODhcpOptionDefinition)
            $Definitions.OptionId | Should -Be @(3, 6, 15, 51, 66, 67, 1, 2)
            $Dns = $Definitions | Where-Object OptionId -EQ 6
            $Dns.Type | Should -Be 'IPv4Address'
            $Dns.Multiple | Should -BeTrue
            $Dns.IsStandard | Should -BeTrue
            $Dns.KeaName | Should -Be 'domain-name-servers'
            @($Definitions | Where-Object VendorClass).Name | Should -Be @('Microsoft Disable Netbios Option', 'Microsoft Release DHCP Lease On Shutdown Option')
            ($Windows | Get-PSGPODhcpOptionDefinition -OptionId 1 -VendorClass 'Microsoft Windows 2000 Options').Type | Should -Be 'UInt32'
        }

        It 'Defines an option, changes its definition, gives it a value, and deletes it with its values' {
            $Definition = $Windows | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name WPAD -Type String -Description Proxy -PassThru
            $Definition.IsStandard | Should -BeFalse
            $Sent = $script:TestWindows.Definitions | Where-Object Id -EQ 252
            $Sent.Type | Should -Be 5
            $Sent.Default | Should -Be @('')
            @($Windows | Get-PSGPODhcpOptionDefinition -Custom).OptionId | Should -Be @(252)
            $Changed = $Definition | Set-PSGPODhcpOptionDefinition -Description 'Proxy autodiscovery' -DefaultValue 'http://wpad/wpad.dat' -PassThru
            $Changed.Description | Should -Be 'Proxy autodiscovery'
            $Changed.DefaultValue | Should -Be @('http://wpad/wpad.dat')
            $Windows | Set-PSGPODhcpOption -OptionId 252 -Value 'http://wpad/wpad.dat'
            $Option = $Windows | Get-PSGPODhcpOption -OptionId 252
            $Option.Name | Should -Be 'WPAD'
            $Option.Value | Should -Be @('http://wpad/wpad.dat')
            { $Windows | Set-PSGPODhcpOption -OptionId 253 -Value x -ErrorAction Stop } | Should -Throw '*does not define the option 253*'
            { $Windows | Add-PSGPODhcpOptionDefinition -OptionId 252 -Name Other -Type String -ErrorAction Stop } | Should -Throw '*252*'
            $Changed | Remove-PSGPODhcpOptionDefinition -Confirm:$false
            @($script:TestWindows.Definitions | Where-Object Id -EQ 252).Count | Should -Be 0
            @($script:TestWindows.Values | Where-Object Id -EQ 252).Count | Should -Be 0
            { $Windows | Get-PSGPODhcpOptionDefinition -OptionId 6 | Remove-PSGPODhcpOptionDefinition -Confirm:$false -ErrorAction Stop } | Should -Throw '*standard option*'
        }

        It 'Gives options to a vendor class and to a user class, read with their class' {
            $Windows | Set-PSGPODhcpOption -OptionId 1 -Value 1 -VendorClass 'Microsoft Windows 2000 Options'
            $Scope | Set-PSGPODhcpOption -OptionId 66 -Value tftp.phones.lab -UserClass Phones
            $Vendor = $Windows | Get-PSGPODhcpOption -VendorClass 'Microsoft Windows 2000 Options'
            $Vendor.OptionId | Should -Be 1
            $Vendor.Name | Should -Be 'Microsoft Disable Netbios Option'
            $Vendor.Value | Should -Be @('1')
            $User = @($Scope | Get-PSGPODhcpOption | Where-Object UserClass)
            $User.OptionId | Should -Be 66
            $User.UserClass | Should -Be 'Phones'
            @($Scope | Get-PSGPODhcpOption | Where-Object { -not $_.UserClass }).OptionId | Should -Be @(3)
            { $Windows | Set-PSGPODhcpOption -OptionId 3 -Value 1 -VendorClass 'Microsoft Windows 2000 Options' -ErrorAction Stop } | Should -Throw '*defines no option 3*'
            { $Windows | Set-PSGPODhcpOption -OptionId 66 -Value x -UserClass Nobody -ErrorAction Stop } | Should -Throw '*no user class Nobody*'
            $Vendor | Remove-PSGPODhcpOption -Confirm:$false
            @($script:TestWindows.Values | Where-Object Vendor).Count | Should -Be 0
        }

        It 'Adds, changes and deletes a class, not one a policy names' {
            $Class = $Windows | Add-PSGPODhcpClass -Name Printers -Type User -Data PRINTER -Description 'The printers' -PassThru
            $Class.DataHex | Should -Be '50-52-49-4e-54-45-52'
            ($script:TestWindows.Classes | Where-Object Name -EQ Printers).IsVendor | Should -BeFalse
            $Changed = $Class | Set-PSGPODhcpClass -Description 'Network printers' -PassThru
            $Changed.Description | Should -Be 'Network printers'
            { $Windows | Add-PSGPODhcpClass -Name printers -Type Vendor -Data X -ErrorAction Stop } | Should -Throw '*has a class printers already*'
            $Policy = $Scope | New-PSGPODhcpPolicy -Name Printers -UserClass EQ, Printers -PassThru
            { $Changed | Remove-PSGPODhcpClass -Confirm:$false -ErrorAction Stop } | Should -Throw '*in the conditions of the policy Printers*'
            $Policy | Remove-PSGPODhcpPolicy -Confirm:$false
            $Changed | Remove-PSGPODhcpClass -Confirm:$false
            @($Windows | Get-PSGPODhcpClass).Name | Should -Be @('Phones', 'Microsoft Windows 2000 Options')
        }

        It 'Creates a policy of a scope as the tree of Windows, its range and lease duration, and reads it back' {
            $Policy = $Scope | New-PSGPODhcpPolicy -Name Phones -Condition OR -UserClass EQ, Phones -MacAddress EQ, 00-15-5d*, 00-15-5e* -Range 192.168.250.180-192.168.250.189 -LeaseDuration 02:00:00 -Description 'IP phones' -PassThru
            $Sent = $script:TestWindows.Policies[0]
            $Sent.Order | Should -Be 1
            $Sent.IsGlobal | Should -BeFalse
            @($Sent.Expressions | ForEach-Object { "$($_.Parent)/$($_.Operator)" }) | Should -Be @('0/0', '0/0', '0/0')
            @($Sent.Conditions | ForEach-Object { "$($_.Parent)/$($_.Type)/$($_.OptionId)/$($_.Operator)/$([System.BitConverter]::ToString($_.Value))" }) | Should -Be @('1/1/77/0/50-48-4F-4E-45', '2/0/0/2/00-15-5D', '2/0/0/2/00-15-5E')
            ($script:TestWindows.Values | Where-Object { $_.Policy -and $_.Set -eq 'Phones' -and $_.Id -eq 51 }).Values | Should -Be @('7200')
            $Policy.ScopeId | Should -Be '192.168.250.0'
            $Policy.Condition | Should -Be 'OR'
            @($Policy.Conditions | ForEach-Object { "$_" }) | Should -Be @('UserClass EQ Phones', 'MacAddress EQ 00-15-5d*, 00-15-5e*')
            "$($Policy.Ranges)" | Should -Be '192.168.250.180 - 192.168.250.189'
            $Policy.LeaseDuration | Should -Be ([timespan]::FromHours(2))
            $Policy.Description | Should -Be 'IP phones'
            $Policy.Enabled | Should -BeTrue
            { $Scope | New-PSGPODhcpPolicy -Name Other -VendorClass EQ, Nobody -ErrorAction Stop } | Should -Throw '*no vendor class Nobody*'
            { $Scope | New-PSGPODhcpPolicy -Name Other -MacAddress EQ, 00-15-5d* -Range 192.168.250.185-192.168.250.190 -ErrorAction Stop } | Should -Throw '*overlaps a range of the policy Phones*'
            { $Scope | New-PSGPODhcpPolicy -Name Other -RelayAgent EQ, 01-02, 03-04 -ErrorAction Stop } | Should -Throw '*relay agent information with one value*'
        }

        It 'Gives options to a policy, not its lease duration, and reads them with it' {
            $Policy = $Scope | New-PSGPODhcpPolicy -Name Phones -UserClass EQ, Phones -LeaseDuration 02:00:00 -PassThru
            $Policy | Set-PSGPODhcpOption -OptionId 66 -Value tftp.phones.lab
            $Options = @($Policy | Get-PSGPODhcpOption)
            $Options.OptionId | Should -Be @(66)
            $Options[0].PolicyName | Should -Be 'Phones'
            @($Scope | Get-PSGPODhcpOption).OptionId | Should -Be @(3, 66)
            @($Scope | Get-PSGPODhcpOption -PolicyName Phones).Value | Should -Be @('tftp.phones.lab')
            { $Policy | Set-PSGPODhcpOption -OptionId 51 -Value 60 -ErrorAction Stop } | Should -Throw '*property of the policy*'
            $script:TestWindows.Calls | Should -Contain "SetOptionValueOf 66 2 $($script:TestWindows.Subnet) 0 Phones   5 tftp.phones.lab"
            $Options[0] | Remove-PSGPODhcpOption -Confirm:$false
            @($Policy | Get-PSGPODhcpOption).Count | Should -Be 0
        }

        It 'Changes a policy: only what changed, its ranges one by one, its rank, its lease duration' {
            $null = $Scope | New-PSGPODhcpPolicy -Name First -MacAddress EQ, 00-15-5d* -Range 192.168.250.180-192.168.250.184
            $Second = $Scope | New-PSGPODhcpPolicy -Name Second -UserClass EQ, Phones -Range 192.168.250.185-192.168.250.189 -PassThru
            $Second.ProcessingOrder | Should -Be 2
            $Second | Get-PSGPODhcpOption | Should -BeNullOrEmpty
            $script:TestWindows.Calls.Clear()
            $Changed = $Second | Set-PSGPODhcpPolicy -NewName Phones -Enabled $false -Description 'IP phones' -PassThru
            @($script:TestWindows.Calls | Where-Object { $_ -like 'SetPolicy *' }) | Should -Be @("SetPolicy 49 False $($script:TestWindows.Subnet) Second Phones")
            $Changed.Name | Should -Be 'Phones'
            $Changed.Enabled | Should -BeFalse
            $script:TestWindows.Calls.Clear()
            $Moved = $Changed | Set-PSGPODhcpPolicy -ProcessingOrder 1 -Range 192.168.250.185-192.168.250.186, 192.168.250.195-192.168.250.196 -LeaseDuration 01:00:00 -PassThru
            @($script:TestWindows.Calls | Where-Object { $_ -like 'SetPolicy *' -or $_ -like 'ChangePolicyRange *' } | ForEach-Object { ($_ -split ' ')[0..1] -join ' ' }) | Should -Be @('SetPolicy 2', 'ChangePolicyRange 3232299520', 'ChangePolicyRange 3232299520', 'ChangePolicyRange 3232299520')
            $Moved.ProcessingOrder | Should -Be 1
            "$($Moved.Ranges)" | Should -Be '192.168.250.185 - 192.168.250.186 192.168.250.195 - 192.168.250.196'
            $Moved.LeaseDuration | Should -Be ([timespan]::FromHours(1))
            @($Scope | Get-PSGPODhcpPolicy).Name | Should -Be @('Phones', 'First')
            $Condition = $Moved | Set-PSGPODhcpPolicy -Condition AND -UserClass NE, Phones -MacAddress EQ, 00-15-5d-00-fa-10 -PassThru
            @($Condition.Conditions | ForEach-Object { "$_" }) | Should -Be @('UserClass NE Phones', 'MacAddress EQ 00-15-5d-00-fa-10')
            $Sent = $script:TestWindows.Policies | Where-Object Name -EQ Phones
            @($Sent.Expressions | ForEach-Object { "$($_.Parent)/$($_.Operator)" }) | Should -Be @('0/1', '0/1', '0/0')
            @($Sent.Conditions.Operator) | Should -Be @(1, 0)
        }

        It 'Creates, reads and deletes a policy of the server, its options deleted with it' {
            $Policy = $Windows | New-PSGPODhcpPolicy -Name 'Hyper-V' -MacAddress EQ, 00-15-5d* -Fqdn EQ, *.lab -PassThru
            $Policy.ScopeId | Should -BeNullOrEmpty
            $script:TestWindows.Policies[0].IsGlobal | Should -BeTrue
            $Fqdn = @($script:TestWindows.Policies[0].Conditions)[-1]
            "$($Fqdn.Type)/$($Fqdn.Operator)/$([System.Text.Encoding]::Unicode.GetString($Fqdn.Value))" | Should -Be '3/4/.lab'
            @($Policy.Conditions | ForEach-Object { "$_" }) | Should -Be @('MacAddress EQ 00-15-5d*', 'Fqdn EQ *.lab')
            $Policy | Set-PSGPODhcpOption -OptionId 6 -Value 10.0.0.53
            ($Windows | Get-PSGPODhcpOption -PolicyName 'Hyper-V').Value | Should -Be @('10.0.0.53')
            { $Windows | New-PSGPODhcpPolicy -Name Other -MacAddress EQ, 00-15-5d* -Range 192.168.250.180-192.168.250.189 -ErrorAction Stop } | Should -Throw '*gives no addresses*'
            @($Scope | Get-PSGPODhcpPolicy).Count | Should -Be 0
            $Policy | Remove-PSGPODhcpPolicy -Confirm:$false
            @($Windows | Get-PSGPODhcpPolicy).Count | Should -Be 0
            @($script:TestWindows.Values | Where-Object Policy).Count | Should -Be 0
        }

        It 'Reads the options of a server without policies (before Windows Server 2012)' {
            Mock Invoke-PSGPODhcpApi -ParameterFilter { $Operation -eq 'GetAllOptionValues' -and $ArgumentList[3] } { throw 'The DHCP server of dhcp1.contoso.com does not know this call.' }
            @($Windows | Get-PSGPODhcpOption).OptionId | Should -Be @(6)
        }
    }

    Describe 'MS-DHCPM over RPC, the requests and answers of HGPM (Linux)' {
        BeforeAll {
            Initialize-PSGPODhcpApi
            $Subnet = ConvertTo-PSGPODhcpAddressNumber -Address '192.168.250.0'
            $Mask = ConvertTo-PSGPODhcpAddressNumber -Address '255.255.255.0'
            function ConvertTo-TestNumber { param($Address) ConvertTo-PSGPODhcpAddressNumber -Address $Address }

            # The client of RPC of HGPM with a transport that writes down the requests (interface/opnum
            # and the stub in hexadecimal) and gives the answers (the stubs a writer of NDR made) by
            # interface/opnum.
            function New-TestRpc {
                param([hashtable]$Answers, [System.Collections.Generic.List[string]]$Requests)
                $transport = {
                    param($Interface, $Opnum, $Stub)
                    $Requests.Add("$Interface/$Opnum $([System.BitConverter]::ToString($Stub))")
                    $answer = $Answers["$Interface/$Opnum"]
                    # A call the server does not know: the fault the client of Samba gives.
                    if ($answer -is [scriptblock]) { $answer = & $answer }
                    if ($answer -is [PSGPONdrWriter]) { $answer = $answer.ToArray() }
                    , [byte[]]$answer
                }.GetNewClosure()
                [PSGPODhcpRpc]::new('dhcp1', [Func[int, int, byte[], byte[]]]$transport)
            }

            # The answer of a call that gives only its status.
            function New-TestStatus { param([uint32]$Code = 0) $w = [PSGPONdrWriter]::new(); $w.U32($Code); , $w }
        }

        AfterAll {
            foreach ($helper in @($script:PSGPODhcpRpcHelpers.Values)) { $helper.Dispose() }
            $script:PSGPODhcpRpcHelpers.Clear()
        }

        It 'Encodes the requests as MIDL marshals them: scopes, ranges, reservations, leases, options' {
            $requests = [System.Collections.Generic.List[string]]::new()
            $answers = @{}
            foreach ($key in '1/7', '1/12', '1/15', '1/19', '2/37', '2/39') { $answers[$key] = New-TestStatus }
            $answers['1/28'] = [PSGPONdrWriter]::new()
            $answers['1/28'].U32(10); $answers['1/28'].U32(0); $answers['1/28'].U32(0)
            $rpc = New-TestRpc -Answers $answers -Requests $requests

            $rpc.GetVersion() | Should -Be '10.0'
            $rpc.DeleteSubnet($Subnet, $true)
            $rpc.ChangeRange($Subnet, (ConvertTo-TestNumber 192.168.250.150), (ConvertTo-TestNumber 192.168.250.159), $true, $true)
            $rpc.ChangeRange($Subnet, (ConvertTo-TestNumber 192.168.250.100), (ConvertTo-TestNumber 192.168.250.200), $false, $false)
            $rpc.ChangeReservation($Subnet, (ConvertTo-TestNumber 192.168.250.110), [byte[]](0x00, 0x15, 0x5d, 0x00, 0xfa, 0x10), [byte]1, $true)
            $rpc.SetOptionValue(15, 3, $Subnet, (ConvertTo-TestNumber 192.168.250.110), 5, [string[]]@('a.lab'))
            $rpc.SetOptionValue(46, 1, 0, 0, 0, [string[]]@('8', '2'))
            $rpc.RemoveOptionValue(3, 2, $Subnet, 0)
            $rpc.DeleteClient((ConvertTo-TestNumber 192.168.250.120))

            $requests | Should -Be @(
                '1/28 00-00-00-00'
                '1/7 00-00-00-00-00-FA-A8-C0-00-00'
                '2/37 00-00-00-00-00-FA-A8-C0-03-00-03-00-04-00-02-00-96-FA-A8-C0-9F-FA-A8-C0'
                '2/39 00-00-00-00-00-FA-A8-C0-00-00-00-00-04-00-02-00-64-FA-A8-C0-C8-FA-A8-C0-00-00-00-00-00-00-00-00-01-00'
                '2/37 00-00-00-00-00-FA-A8-C0-02-00-02-00-04-00-02-00-6E-FA-A8-C0-08-00-02-00-01-00-00-00-06-00-00-00-0C-00-02-00-06-00-00-00-00-15-5D-00-FA-10'
                '1/12 00-00-00-00-0F-00-00-00-03-00-03-00-6E-FA-A8-C0-00-FA-A8-C0-01-00-00-00-04-00-02-00-01-00-00-00-05-00-05-00-08-00-02-00-06-00-00-00-00-00-00-00-06-00-00-00-61-00-2E-00-6C-00-61-00-62-00-00-00'
                '1/12 00-00-00-00-2E-00-00-00-01-00-01-00-02-00-00-00-04-00-02-00-02-00-00-00-00-00-00-00-08-00-00-00-00-00-00-00-02'
                '1/15 00-00-00-00-03-00-00-00-02-00-02-00-00-FA-A8-C0'
                '1/19 00-00-00-00-00-00-00-00-78-FA-A8-C0'
            )
        }

        It 'Decodes the answers: a scope, its range, reservations, leases and options' {
            $requests = [System.Collections.Generic.List[string]]::new()
            $answers = @{}

            $w = [PSGPONdrWriter]::new()
            $w.Pointer($true); $w.U32($Subnet); $w.U32($Mask); $w.Pointer($true); $w.Pointer($true)
            $w.U32(0); $w.Pointer($false); $w.Pointer($false); $w.U16(0)
            $w.WideString('OADUC Tests'); $w.WideString('A test scope'); $w.U32(0)
            $answers['1/2'] = $w

            # The reservations (DHCP_SUBNET_ELEMENT_DATA_V5, each its DHCP_IP_RESERVATION_V4 and
            # its DHCP_CLIENT_UID after the array).
            $w = [PSGPONdrWriter]::new()
            $w.U32(0); $w.Pointer($true); $w.U32(2); $w.Pointer($true); $w.U32(2)
            $w.U16(2); $w.U16(2); $w.Pointer($true)
            $w.U16(2); $w.U16(2); $w.Pointer($true)
            $w.U32((ConvertTo-TestNumber 192.168.250.110)); $w.Pointer($true); $w.U8(1)
            $w.U32(6); $w.Pointer($true); $w.Bytes([byte[]](0x00, 0x15, 0x5d, 0x00, 0xfa, 0x10))
            $w.U32((ConvertTo-TestNumber 192.168.250.111)); $w.Pointer($true); $w.U8(3)
            $w.U32(7); $w.Pointer($true); $w.Bytes([byte[]](0x01, 0x00, 0x15, 0x5d, 0x00, 0xfa, 0x11))
            $w.U32(2); $w.U32(2); $w.U32(0)
            $answers['2/38'] = $w

            $expires = [datetime]::new(2026, 12, 10, 8, 0, 0, [System.DateTimeKind]::Utc).ToFileTimeUtc()
            $w = [PSGPONdrWriter]::new()
            $w.U32(0); $w.Pointer($true); $w.U32(1); $w.Pointer($true); $w.U32(1); $w.Pointer($true)
            $w.U32((ConvertTo-TestNumber 192.168.250.120)); $w.U32($Mask); $w.U32(6); $w.Pointer($true); $w.Pointer($true); $w.Pointer($true)
            $w.U32([uint32]($expires % 4294967296)); $w.U32([uint32][math]::Floor($expires / 4294967296))
            $w.U32(0); $w.Pointer($false); $w.Pointer($false); $w.U8(1); $w.U8(1)
            $w.Bytes([byte[]](0x00, 0x15, 0x5d, 0x00, 0xfa, 0x20)); $w.WideString('pc-120'); $w.WideString('')
            $w.U32(1); $w.U32(1); $w.U32(0)
            $answers['2/0'] = $w

            # The options: 3 (two addresses), 15 (a string after the array), 46 (two bytes, each
            # element aligned on 4).
            $w = [PSGPONdrWriter]::new()
            $w.U32(0); $w.Pointer($true); $w.U32(3); $w.Pointer($true); $w.U32(3)
            $w.U32(3); $w.U32(2); $w.Pointer($true)
            $w.U32(15); $w.U32(1); $w.Pointer($true)
            $w.U32(46); $w.U32(2); $w.Pointer($true)
            $w.U32(2); $w.U16(4); $w.U16(4); $w.U32((ConvertTo-TestNumber 192.168.250.1)); $w.U16(4); $w.U16(4); $w.U32((ConvertTo-TestNumber 192.168.250.2))
            $w.U32(1); $w.U16(5); $w.U16(5); $w.Pointer($true); $w.WideString('oaduc-tests.lab')
            $w.U32(2); $w.U16(0); $w.U16(0); $w.U8(8); $w.Align(4); $w.U16(0); $w.U16(0); $w.U8(2)
            $w.U32(3); $w.U32(3); $w.U32(0)
            $answers['1/14'] = $w
            $rpc = New-TestRpc -Answers $answers -Requests $requests

            $info = $rpc.GetSubnetInfo($Subnet)
            $info.Name | Should -Be 'OADUC Tests'
            $info.Comment | Should -Be 'A test scope'
            ConvertFrom-PSGPODhcpAddressNumber -Number $info.Mask | Should -Be '255.255.255.0'

            $reservations = $rpc.EnumReservations($Subnet)
            @($reservations | ForEach-Object { ConvertFrom-PSGPODhcpAddressNumber -Number $_.Address }) | Should -Be @('192.168.250.110', '192.168.250.111')
            @($reservations | ForEach-Object { ConvertFrom-PSGPODhcpApiClientId -Bytes $_.ClientUid }) | Should -Be @('00-15-5d-00-fa-10', '00-15-5d-00-fa-11')
            @($reservations.Types) | Should -Be @(1, 3)
            $requests[-1] | Should -Be '2/38 00-00-00-00-00-FA-A8-C0-02-00-00-00-00-00-00-00-FF-FF-FF-FF'

            $clients = $rpc.EnumClients($Subnet)
            $clients.Count | Should -Be 1
            $clients[0].Name | Should -Be 'pc-120'
            $clients[0].Comment | Should -Be ''
            $clients[0].Expires | Should -Be $expires
            ConvertFrom-PSGPODhcpApiClientId -Bytes $clients[0].HardwareAddress | Should -Be '00-15-5d-00-fa-20'

            $options = $rpc.EnumOptionValues(2, $Subnet, 0)
            @($options.Id) | Should -Be @(3, 15, 46)
            $options[0].Values | Should -Be @('192.168.250.1', '192.168.250.2')
            $options[1].Values | Should -Be @('oaduc-tests.lab')
            $options[1].Type | Should -Be 5
            $options[2].Values | Should -Be @('8', '2')
        }

        It 'Encodes the requests of the definitions, the classes, the policies and the options of a class or a policy' {
            $requests = [System.Collections.Generic.List[string]]::new()
            $answers = @{}
            foreach ($key in '2/14', '2/15', '2/18', '2/19', '2/23', '2/24', '2/26', '2/101', '2/108', '2/110', '2/111', '2/113') { $answers[$key] = New-TestStatus }
            $rpc = New-TestRpc -Answers $answers -Requests $requests

            $rpc.DeleteClass('Phones')
            $rpc.ChangePolicyRange($Subnet, 'P', (ConvertTo-TestNumber 192.168.250.180), (ConvertTo-TestNumber 192.168.250.189), $true)
            $rpc.DeletePolicy($false, $Subnet, 'P')
            $rpc.SetOptionValueOf(66, 2, $Subnet, 0, 'P', '', '', 5, [string[]]@('tftp'))
            $rpc.RemoveOptionValueOf(1, 1, 0, 0, '', '', 'MSFT')
            $rpc.SetClass('Phones', 'IP phones', $false, [byte[]][System.Text.Encoding]::ASCII.GetBytes('PHONE'), $true)
            # A policy: its root AND, under it an OR, its condition a MAC address starting with 00-15-5d.
            $policy = [PSGPODhcpApiPolicy]::new()
            $policy.Name = 'P'; $policy.Subnet = $Subnet; $policy.Order = 1; $policy.Description = ''; $policy.Enabled = $true
            $policy.Conditions = [PSGPODhcpApiCondition[]]@([PSGPODhcpApiCondition]@{ Parent = 1; Type = 0; Operator = 2; Value = [byte[]](0, 0x15, 0x5d) })
            $policy.Expressions = [PSGPODhcpApiExpression[]]@([PSGPODhcpApiExpression]@{ Parent = 0; Operator = 1 }, [PSGPODhcpApiExpression]@{ Parent = 0; Operator = 0 })
            $policy.Ranges = [PSGPODhcpApiRange[]]@([PSGPODhcpApiRange]@{ Start = ConvertTo-TestNumber 192.168.250.180; End = ConvertTo-TestNumber 192.168.250.189 })
            $rpc.CreatePolicy($policy)
            $rpc.SetOptionInfo(252, '', 'WPAD', 'Proxy', 5, $false, [string[]]@('http://wpad/wpad.dat'), $true)
            $rpc.SetOptionValueOf(43, 1, 0, 0, '', '', '', 6, [string[]]@('01-04-0a'))
            $rpc.SetOptionValueOf(43, 1, 0, 0, '', 'Phones', '', 3, [string[]]@('4294967298'))
            $rpc.RemoveOption(252, '')
            $rpc.RemoveOption(1, 'MSFT')
            $rpc.SetOptionInfo(252, '', 'WPAD', '', 5, $false, [string[]]@(''), $false)
            # Its name, description and state changed (0x31), no condition left.
            $changed = [PSGPODhcpApiPolicy]::new()
            $changed.Name = 'Q'; $changed.Subnet = $Subnet; $changed.Order = 2; $changed.Description = 'd'; $changed.Enabled = $false
            $changed.Conditions = [PSGPODhcpApiCondition[]]@()
            $changed.Expressions = [PSGPODhcpApiExpression[]]@([PSGPODhcpApiExpression]@{ Parent = 0; Operator = 1 })
            $changed.Ranges = [PSGPODhcpApiRange[]]@()
            $rpc.SetPolicy(0x31, $false, $Subnet, 'P', $changed)

            $requests | Should -Be @(
                '2/26 00-00-00-00-00-00-00-00-04-00-02-00-07-00-00-00-00-00-00-00-07-00-00-00-50-00-68-00-6F-00-6E-00-65-00-73-00-00-00'
                '2/113 00-00-00-00-00-FA-A8-C0-04-00-02-00-02-00-00-00-00-00-00-00-02-00-00-00-50-00-00-00-B4-FA-A8-C0-BD-FA-A8-C0'
                '2/111 00-00-00-00-00-00-00-00-00-FA-A8-C0-04-00-02-00-02-00-00-00-00-00-00-00-02-00-00-00-50-00-00-00'
                '2/101 00-00-00-00-00-00-00-00-42-00-00-00-04-00-02-00-02-00-00-00-00-00-00-00-02-00-00-00-50-00-00-00-00-00-00-00-02-00-02-00-00-FA-A8-C0-01-00-00-00-08-00-02-00-01-00-00-00-05-00-05-00-0C-00-02-00-05-00-00-00-00-00-00-00-05-00-00-00-74-00-66-00-74-00-70-00-00-00'
                '2/23 00-00-00-00-03-00-00-00-01-00-00-00-00-00-00-00-04-00-02-00-05-00-00-00-00-00-00-00-05-00-00-00-4D-00-53-00-46-00-54-00-00-00-00-00-01-00-01-00'
                '2/24 00-00-00-00-00-00-00-00-04-00-02-00-08-00-02-00-05-00-00-00-00-00-00-00-00-00-00-00-0C-00-02-00-07-00-00-00-00-00-00-00-07-00-00-00-50-00-68-00-6F-00-6E-00-65-00-73-00-00-00-00-00-0A-00-00-00-00-00-00-00-0A-00-00-00-49-00-50-00-20-00-70-00-68-00-6F-00-6E-00-65-00-73-00-00-00-05-00-00-00-50-48-4F-4E-45'
                '2/108 00-00-00-00-04-00-02-00-00-00-00-00-00-FA-A8-C0-01-00-00-00-08-00-02-00-0C-00-02-00-10-00-02-00-14-00-02-00-01-00-00-00-02-00-00-00-00-00-00-00-02-00-00-00-50-00-00-00-01-00-00-00-18-00-02-00-01-00-00-00-01-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-02-00-00-00-1C-00-02-00-03-00-00-00-03-00-00-00-00-15-5D-00-02-00-00-00-20-00-02-00-02-00-00-00-00-00-00-00-01-00-00-00-00-00-00-00-00-00-00-00-01-00-00-00-24-00-02-00-01-00-00-00-B4-FA-A8-C0-BD-FA-A8-C0-01-00-00-00-00-00-00-00-01-00-00-00-00-00'
                '2/14 00-00-00-00-00-00-00-00-FC-00-00-00-00-00-00-00-00-00-00-00-FC-00-00-00-04-00-02-00-08-00-02-00-01-00-00-00-0C-00-02-00-00-00-00-00-05-00-00-00-00-00-00-00-05-00-00-00-57-00-50-00-41-00-44-00-00-00-00-00-06-00-00-00-00-00-00-00-06-00-00-00-50-00-72-00-6F-00-78-00-79-00-00-00-01-00-00-00-05-00-05-00-10-00-02-00-15-00-00-00-00-00-00-00-15-00-00-00-68-00-74-00-74-00-70-00-3A-00-2F-00-2F-00-77-00-70-00-61-00-64-00-2F-00-77-00-70-00-61-00-64-00-2E-00-64-00-61-00-74-00-00-00'
                '2/19 00-00-00-00-00-00-00-00-2B-00-00-00-00-00-00-00-00-00-00-00-01-00-01-00-01-00-00-00-04-00-02-00-01-00-00-00-06-00-06-00-03-00-00-00-08-00-02-00-03-00-00-00-01-04-0A'
                '2/19 00-00-00-00-00-00-00-00-2B-00-00-00-04-00-02-00-07-00-00-00-00-00-00-00-07-00-00-00-50-00-68-00-6F-00-6E-00-65-00-73-00-00-00-00-00-00-00-00-00-01-00-01-00-01-00-00-00-08-00-02-00-01-00-00-00-03-00-03-00-01-00-00-00-02-00-00-00'
                '2/18 00-00-00-00-00-00-00-00-FC-00-00-00-00-00-00-00-00-00-00-00'
                '2/18 00-00-00-00-03-00-00-00-01-00-00-00-00-00-00-00-04-00-02-00-05-00-00-00-00-00-00-00-05-00-00-00-4D-00-53-00-46-00-54-00-00-00'
                '2/15 00-00-00-00-00-00-00-00-FC-00-00-00-00-00-00-00-00-00-00-00-FC-00-00-00-04-00-02-00-08-00-02-00-01-00-00-00-0C-00-02-00-00-00-00-00-05-00-00-00-00-00-00-00-05-00-00-00-57-00-50-00-41-00-44-00-00-00-00-00-01-00-00-00-00-00-00-00-01-00-00-00-00-00-00-00-01-00-00-00-05-00-05-00-10-00-02-00-01-00-00-00-00-00-00-00-01-00-00-00-00-00'
                '2/110 00-00-00-00-31-00-00-00-00-00-00-00-00-FA-A8-C0-04-00-02-00-02-00-00-00-00-00-00-00-02-00-00-00-50-00-00-00-08-00-02-00-00-00-00-00-00-FA-A8-C0-02-00-00-00-0C-00-02-00-10-00-02-00-14-00-02-00-18-00-02-00-00-00-00-00-02-00-00-00-00-00-00-00-02-00-00-00-51-00-00-00-00-00-00-00-00-00-00-00-01-00-00-00-1C-00-02-00-01-00-00-00-00-00-00-00-01-00-00-00-00-00-00-00-00-00-00-00-02-00-00-00-00-00-00-00-02-00-00-00-64-00-00-00'
            )
        }

        It 'Decodes the definitions, the values of the options by class and by policy, the classes and the policies' {
            $requests = [System.Collections.Generic.List[string]]::new()
            $answers = @{}
            $ascii = { param([string]$Text) , [byte[]][System.Text.Encoding]::ASCII.GetBytes($Text) }

            # R_DhcpGetAllOptions: 6 (addresses) and 252 (a string) of the server, 1 of a vendor class.
            $w = [PSGPONdrWriter]::new()
            $w.Pointer($true); $w.U32(0); $w.Pointer($true); $w.U32(1); $w.Pointer($true)
            $w.U32(2); $w.Pointer($true); $w.U32(2)
            $w.U32(6); $w.Pointer($true); $w.Pointer($true); $w.U32(1); $w.Pointer($true); $w.U16(1)
            $w.U32(252); $w.Pointer($true); $w.Pointer($false); $w.U32(1); $w.Pointer($true); $w.U16(0)
            $w.WideString('DNS Servers'); $w.WideString('Array of DNS servers'); $w.U32(1); $w.U16(4); $w.U16(4); $w.U32(0)
            $w.WideString('WPAD'); $w.U32(1); $w.U16(5); $w.U16(5); $w.Pointer($true); $w.WideString('http://wpad/wpad.dat')
            $w.U32(1)
            $w.U32(1); $w.Pointer($true); $w.Pointer($false); $w.U32(1); $w.Pointer($true); $w.U16(0); $w.Pointer($true); $w.Pointer($false)
            $w.WideString('Microsoft Disable Netbios Option'); $w.U32(1); $w.U16(2); $w.U16(2); $w.U32(1); $w.WideString('Microsoft Windows 2000 Options')
            $w.U32(0)
            $answers['2/29'] = $w

            # R_DhcpGetAllOptionValues: the values of every client, of the user class Phones, of a
            # vendor class.
            $w = [PSGPONdrWriter]::new()
            $w.Pointer($true); $w.U32(0); $w.U32(3); $w.Pointer($true); $w.U32(3)
            $w.Pointer($false); $w.Pointer($false); $w.U32(0); $w.Pointer($true)
            $w.Pointer($true); $w.Pointer($false); $w.U32(0); $w.Pointer($true)
            $w.Pointer($false); $w.Pointer($true); $w.U32(1); $w.Pointer($true)
            $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U32(3); $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U16(4); $w.U16(4); $w.U32((ConvertTo-TestNumber 192.168.250.1))
            $w.WideString('Phones'); $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U32(43); $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U16(3); $w.U16(3); $w.U32(1); $w.U32(2)
            $w.WideString('Microsoft Windows 2000 Options'); $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U32(257); $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U16(6); $w.U16(6); $w.U32(2); $w.Pointer($true); $w.Bytes([byte[]](1, 0x0a))
            $w.U32(0)
            $answers['2/30'] = $w

            # R_DhcpV4GetAllOptionValues: the options of the policy Printers.
            $w = [PSGPONdrWriter]::new()
            $w.Pointer($true); $w.U32(0); $w.U32(1); $w.Pointer($true); $w.U32(1)
            $w.Pointer($true); $w.Pointer($false); $w.U32(0); $w.Pointer($true)
            $w.WideString('Printers'); $w.U32(2); $w.Pointer($true); $w.U32(2)
            $w.U32(51); $w.U32(1); $w.Pointer($true); $w.U32(66); $w.U32(1); $w.Pointer($true)
            $w.U32(1); $w.U16(2); $w.U16(2); $w.U32(3600)
            $w.U32(1); $w.U16(5); $w.U16(5); $w.Pointer($true); $w.WideString('tftp.lab')
            $w.U32(0)
            $answers['2/105'] = $w

            # R_DhcpEnumClasses: a user class, a vendor class.
            $w = [PSGPONdrWriter]::new()
            $w.U32(0); $w.Pointer($true); $w.U32(2); $w.Pointer($true); $w.U32(2)
            $w.Pointer($true); $w.Pointer($true); $w.U32(5); $w.U32(0); $w.U32(0); $w.Pointer($true)
            $w.Pointer($true); $w.Pointer($false); $w.U32(8); $w.U32(1); $w.U32(0); $w.Pointer($true)
            $w.WideString('Phones'); $w.WideString('IP phones'); $w.Bytes((& $ascii 'PHONE'))
            $w.WideString('Microsoft Windows 2000 Options'); $w.Bytes((& $ascii 'MSFT 5.0'))
            $w.U32(2); $w.U32(2); $w.U32(0)
            $answers['2/28'] = $w

            # R_DhcpV4EnumPoliciesEx: the policy Printers (its EnumInfo a pointer), a MAC address
            # starting with 00-15-5d or a user class Phones, a range, a property (its DNS suffix).
            $policies = {
                param([bool]$Ex, [bool]$Pointer)
                $w = [PSGPONdrWriter]::new()
                $w.U32(0)
                if ($Pointer) { $w.Pointer($true) }
                $w.U32(1); $w.Pointer($true); $w.U32(1)
                $w.Pointer($true); $w.U32(0); $w.U32($Subnet); $w.U32(1); $w.Pointer($true); $w.Pointer($true); $w.Pointer($true); $w.Pointer($true); $w.U32(1)
                if ($Ex) { $w.Pointer($true) }
                $w.WideString('Printers')
                $w.U32(2); $w.Pointer($true); $w.U32(2)
                $w.U32(1); $w.U16(0); $w.U32(0); $w.U32(0); $w.Pointer($false); $w.U16(2); $w.Pointer($true); $w.U32(3)
                $w.U32(2); $w.U16(1); $w.U32(77); $w.U32(0); $w.Pointer($false); $w.U16(0); $w.Pointer($true); $w.U32(5)
                $w.Bytes([byte[]](0, 0x15, 0x5d)); $w.Bytes((& $ascii 'PHONE'))
                $w.U32(3); $w.Pointer($true); $w.U32(3)
                $w.U32(0); $w.U16(0); $w.U32(0); $w.U16(0); $w.U32(0); $w.U16(0)
                $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U32((ConvertTo-TestNumber 192.168.250.180)); $w.U32((ConvertTo-TestNumber 192.168.250.189))
                $w.WideString('The printers')
                if ($Ex) { $w.U32(1); $w.Pointer($true); $w.U32(1); $w.U16(0); $w.U16(3); $w.U16(3); $w.Pointer($true); $w.WideString('printers.lab') }
                $w.U32(1); $w.U32(1); $w.U32(0)
                , $w
            }
            $answers['2/129'] = & $policies $true $true
            $rpc = New-TestRpc -Answers $answers -Requests $requests

            $definitions = $rpc.GetAllOptions()
            @($definitions.Id) | Should -Be @(6, 252, 1)
            $definitions[0].Name | Should -Be 'DNS Servers'
            $definitions[0].Comment | Should -Be 'Array of DNS servers'
            $definitions[0].IsArray | Should -BeTrue
            $definitions[0].Type | Should -Be 4
            $definitions[0].Default | Should -Be @('0.0.0.0')
            $definitions[1].Comment | Should -Be ''
            $definitions[1].Default | Should -Be @('http://wpad/wpad.dat')
            $definitions[2].VendorName | Should -Be 'Microsoft Windows 2000 Options'
            $definitions[2].Type | Should -Be 2
            $requests[-1] | Should -Be '2/29 00-00-00-00-00-00-00-00'

            $values = $rpc.GetAllOptionValues(2, $Subnet, 0, $false)
            @($values.Id) | Should -Be @(3, 43, 257)
            @($values.ClassName) | Should -Be @('', 'Phones', '')
            @($values.VendorName) | Should -Be @('', '', 'Microsoft Windows 2000 Options')
            $values[0].Values | Should -Be @('192.168.250.1')
            $values[1].Values | Should -Be @('4294967298')
            $values[2].Values | Should -Be @('01-0A')
            $requests[-1] | Should -Be '2/30 00-00-00-00-00-00-00-00-02-00-02-00-00-FA-A8-C0'

            $values = $rpc.GetAllOptionValues(2, $Subnet, 0, $true)
            @($values.Id) | Should -Be @(51, 66)
            @($values.PolicyName) | Should -Be @('Printers', 'Printers')
            $values[0].Values | Should -Be @('3600')
            $values[1].Values | Should -Be @('tftp.lab')

            $classes = $rpc.EnumClasses()
            @($classes.Name) | Should -Be @('Phones', 'Microsoft Windows 2000 Options')
            @($classes.IsVendor) | Should -Be @($false, $true)
            $classes[0].Comment | Should -Be 'IP phones'
            [System.Text.Encoding]::ASCII.GetString($classes[1].Data) | Should -Be 'MSFT 5.0'

            $read = $rpc.EnumPolicies($false, $Subnet)
            $read.Count | Should -Be 1
            $read[0].Name | Should -Be 'Printers'
            $read[0].Description | Should -Be 'The printers'
            $read[0].Enabled | Should -BeTrue
            @($read[0].Conditions.Parent) | Should -Be @(1, 2)
            @($read[0].Conditions.Operator) | Should -Be @(2, 0)
            [System.BitConverter]::ToString($read[0].Conditions[0].Value) | Should -Be '00-15-5D'
            @($read[0].Expressions.Operator) | Should -Be @(0, 0, 0)
            ConvertFrom-PSGPODhcpAddressNumber -Number $read[0].Ranges[0].End | Should -Be '192.168.250.189'
            $requests[-1] | Should -Be '2/129 00-00-00-00-00-00-00-00-FF-FF-FF-FF-00-00-00-00-00-FA-A8-C0'

            # A server before Windows Server 2012 R2: R_DhcpV4EnumPolicies, its EnumInfo the array itself.
            $answers['2/129'] = { throw [PSGPODhcpApiException]::new(0, 'The DHCP server of dhcp1 does not know this call.') }
            $answers['2/112'] = & $policies $false $false
            $read = $rpc.EnumPolicies($false, $Subnet)
            $read[0].Name | Should -Be 'Printers'
            @($read[0].Conditions.OptionId) | Should -Be @(0, 77)
            $requests[-1] | Should -BeLike '2/112 *'

            # The tree of the policy as the conditions of HGPM: a MAC address OR a user class.
            $classList = [GPOToolsDhcpClass[]]@([GPOToolsDhcpClass]@{ Name = 'Phones'; Type = 'User'; Data = 'PHONE'; DataHex = '50-48-4f-4e-45' })
            $tree = ConvertFrom-PSGPOWindowsDhcpPolicyTree -Conditions $read[0].Conditions -Expressions $read[0].Expressions -Classes $classList
            $tree.Condition | Should -Be 'OR'
            @($tree.Conditions | ForEach-Object { "$_" }) | Should -Be @('MacAddress EQ 00-15-5d*', 'UserClass EQ Phones')
        }

        It 'Gives the errors of the server, and refuses an answer it does not read' {
            $requests = [System.Collections.Generic.List[string]]::new()
            $answers = @{}
            $w = [PSGPONdrWriter]::new()
            $w.Pointer($false); $w.U32(20005)
            $answers['1/2'] = $w
            $w = [PSGPONdrWriter]::new()
            $w.U32(0); $w.Pointer($false); $w.U32(0); $w.U32(0); $w.U32(259)
            $answers['1/3'] = $w
            $rpc = New-TestRpc -Answers $answers -Requests $requests
            { $rpc.GetSubnetInfo($Subnet) } | Should -Throw '*The scope 192.168.250.0 of dhcp1: The scope does not exist*(20005)*'
            @($rpc.EnumSubnets()).Count | Should -Be 0

            $w.U32(1); $w.U32(2); $w.U32(3)
            { $rpc.EnumSubnets() } | Should -Throw '*not as HGPM reads it*'
            $answers['1/3'] = [byte[]](0, 0, 0, 0)
            { $rpc.EnumSubnets() } | Should -Throw '*ends at 4 bytes*'
        }

        It 'Names the binding of the RPC client of Samba: the port of the server, sealed, or the one given' {
            $server = [GPOToolsWindowsDhcpServer]::new('dhcp1.contoso.com')
            $script:PSGPODhcpRpcPorts['dhcp1.contoso.com'] = 49836
            try { Get-PSGPODhcpRpcBinding -DhcpServer $server | Should -Be 'ncacn_ip_tcp:dhcp1.contoso.com[49836,seal]' }
            finally { $script:PSGPODhcpRpcPorts.Remove('dhcp1.contoso.com') }
            $server.RpcBinding = 'ncacn_ip_tcp:127.0.0.1[13500,seal,target_hostname=dhcp1.contoso.com]'
            Get-PSGPODhcpRpcBinding -DhcpServer $server | Should -Be $server.RpcBinding
        }

        It 'Asks the endpoint mapper the TCP port of dhcpsrv, and says when the server is not registered' {
            # The tower of dhcpsrv 1.0 over NDR 2.0, connection-oriented RPC, TCP, IP.
            $tower = '05-00-13-00-0D-98-D0-FF-6B-12-A1-10-36-98-33-46-C3-F8-74-53-2D-01-00-02-00-00-00-13-00-0D-04-5D-88-8A-EB-1C-C9-11-9F-E8-08-00-2B-10-48-60-02-00-02-00-00-00-01-00-0B-02-00-00-00-01-00-07-02-00-00-00-01-00-09-04-00-00-00-00-00'
            $towerBytes = { param([string]$Hex) , [byte[]]@($Hex -split '-' | ForEach-Object { [Convert]::ToByte($_, 16) }) }
            $holder = @{ Answer = $null; Requests = [System.Collections.Generic.List[string]]::new() }
            $transport = [Func[int, int, byte[], byte[]]]{
                param($Interface, $Opnum, $Stub)
                $holder.Requests.Add("$Interface/$Opnum $([System.BitConverter]::ToString($Stub))")
                , [byte[]]$holder.Answer.ToArray()
            }.GetNewClosure()

            # The answer: no handle, one tower, its port 49836 (C2-AC) on 172.19.0.1.
            $w = [PSGPONdrWriter]::new()
            foreach ($i in 1..5) { $w.U32(0) }
            $w.U32(1); $w.U32(4); $w.U32(0); $w.U32(1); $w.Pointer($true)
            $answered = & $towerBytes ($tower -replace '07-02-00-00-00-01-00-09-04-00-00-00-00-00$', '07-02-00-C2-AC-01-00-09-04-00-AC-13-00-01')
            $w.U32($answered.Length); $w.U32($answered.Length); $w.Raw($answered); $w.U32(0)
            $holder.Answer = $w
            [PSGPODhcpRpc]::MapTcpPort('dhcp1', $transport) | Should -Be 49836
            $holder.Requests | Should -Be @("0/3 00-00-00-00-04-00-02-00-4B-00-00-00-4B-00-00-00-$tower-00-$((@('00') * 20) -join '-')-04-00-00-00")

            # Not registered: no tower, EPT_S_NOT_REGISTERED.
            $w = [PSGPONdrWriter]::new()
            foreach ($i in 1..5) { $w.U32(0) }
            $w.U32(0); $w.U32(4); $w.U32(0); $w.U32(0); $w.U32([uint32]0x16C9A0D6)
            $holder.Answer = $w
            { [PSGPODhcpRpc]::MapTcpPort('dhcp1', $transport) } | Should -Throw '*dhcp1 is not registered with its endpoint mapper*'
        }

        It 'Sends the requests to the RPC client of Samba, which gives back what it could not do' -Skip:(-not $SambaPython) {
            $server = [GPOToolsWindowsDhcpServer]::new('dhcp1.contoso.com')
            $server.RpcBinding = 'ncacn_ip_tcp:127.0.0.1[1,seal]'
            { Invoke-PSGPODhcpRpc -DhcpServer $server -Operation GetVersion } | Should -Throw '*ncacn_ip_tcp:127.0.0.1`[1,seal`]*'
            # The same client of Samba, kept: it answers the next request too.
            $script:PSGPODhcpRpcHelpers['ncacn_ip_tcp:127.0.0.1[1,seal]'].HasExited | Should -BeFalse
            { Invoke-PSGPODhcpRpc -DhcpServer $server -Operation EnumSubnets } | Should -Throw '*ncacn_ip_tcp:127.0.0.1`[1,seal`]*'
            # The port given by the endpoint mapper is forgotten once the server is not reached.
            $local = [GPOToolsWindowsDhcpServer]::new('127.0.0.1')
            $script:PSGPODhcpRpcPorts['127.0.0.1'] = 1
            { Invoke-PSGPODhcpRpc -DhcpServer $local -Operation GetVersion } | Should -Throw '*ncacn_ip_tcp:127.0.0.1`[1,seal`]*'
            $script:PSGPODhcpRpcPorts.ContainsKey('127.0.0.1') | Should -BeFalse
        }
    }

    Describe 'Kea of the lab' -Skip:(-not $KeaUri) {
        BeforeAll {
            # Against a lab an error stops the test: its message is the one shown.
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $User = if ($env:PSGPOTOOLS_TEST_KEA_USER) { $env:PSGPOTOOLS_TEST_KEA_USER } else { 'kea-api' }
            $Password = [System.IO.File]::ReadAllText(($env:PSGPOTOOLS_TEST_KEA_PASSWORD_FILE -replace '^~', $HOME)).Trim()
            $Kea = Get-PSGPODhcpServer -KeaUri $env:PSGPOTOOLS_TEST_KEA_URI -KeaCredential ([pscredential]::new($User, (ConvertTo-SecureString -String $Password -AsPlainText -Force)))
            $Password = $null
        }

        It 'Reads the scope 192.168.250.0, its reservations, leases and options' {
            $Scope = $Kea | Get-PSGPODhcpScope 192.168.250.0
            $Kea.Version | Should -BeLike 'Kea *'
            $Scope.Name | Should -Be 'OADUC Tests'
            @($Scope | Get-PSGPODhcpReservation).IPAddress | Should -Contain '192.168.250.110'
            @($Scope | Get-PSGPODhcpLease).Count | Should -BeGreaterThan 0
            @($Scope | Get-PSGPODhcpOption).OptionId | Should -Contain 3
        }

        It 'Adds and deletes a reservation and an option, and puts its scope back' {
            $Scope = $Kea | Get-PSGPODhcpScope 192.168.250.0
            $Before = @($Scope.Exclusions | ForEach-Object { "$($_.StartAddress)-$($_.EndAddress)" })
            try {
                $Reservation = $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.190 -ClientId 00-15-5d-00-fa-90 -Name oaduc-test-190
                $Reservation | Set-PSGPODhcpOption -OptionId 15 -Value test190.oaduc-tests.lab
                ($Scope | Get-PSGPODhcpReservation 192.168.250.190 | Get-PSGPODhcpOption).Value | Should -Be @('test190.oaduc-tests.lab')
                $Changed = $Kea | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -Exclusion ($Before + '192.168.250.185-192.168.250.186') -PassThru
                @($Changed.Exclusions).Count | Should -Be ($Before.Count + 1)
            } finally {
                $Kea | Get-PSGPODhcpScope 192.168.250.0 | Get-PSGPODhcpReservation | Where-Object IPAddress -EQ 192.168.250.190 | Remove-PSGPODhcpReservation -Confirm:$false
                $null = $Kea | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -Exclusion $Before
            }
            @($Kea | Get-PSGPODhcpScope 192.168.250.0 | Get-PSGPODhcpReservation).IPAddress | Should -Not -Contain '192.168.250.190'
        }

        It 'Creates and deletes the scope 192.168.251.0' {
            try {
                $New = $Kea | New-PSGPODhcpScope -ScopeId 192.168.251.0 -PrefixLength 24 -StartRange 192.168.251.10 -EndRange 192.168.251.20 -Name 'OADUC Tests 2'
                $New.SubnetId | Should -BeGreaterThan 1
            } finally {
                $Kea | Get-PSGPODhcpScope | Where-Object ScopeId -EQ 192.168.251.0 | Remove-PSGPODhcpScope -Confirm:$false
            }
            @($Kea | Get-PSGPODhcpScope).ScopeId | Should -Not -Contain '192.168.251.0'
        }

        It 'Defines an option, writes a policy of the scope with its range, lease duration and options, changes it and takes it back' {
            $Scope = $Kea | Get-PSGPODhcpScope 192.168.250.0
            try {
                $null = $Kea | Add-PSGPODhcpOptionDefinition -OptionId 250 -Name oaduc-test-option -Type String -Description 'HGPM test'
                ($Kea | Get-PSGPODhcpOptionDefinition -OptionId 250).Name | Should -Be 'oaduc-test-option'
                $Policy = $Scope | New-PSGPODhcpPolicy -Name oaduc-test-phones -Condition OR -VendorClass EQ, HGPM-PHONE*, HGPM-TEST -MacAddress EQ, 00-15-5d* -Range 192.168.250.170-192.168.250.174 -LeaseDuration 1.00:00:00 -Description 'HGPM test' -PassThru
                $Policy | Set-PSGPODhcpOption -OptionId 15 -Value phones.oaduc-tests.lab
                $Policy | Set-PSGPODhcpOption -OptionId 250 -Value oaduc
                $Read = $Scope | Get-PSGPODhcpPolicy -Name oaduc-test-phones
                $Read.Condition | Should -Be 'OR'
                @($Read.Conditions | ForEach-Object { "$_" }) | Should -Be @('VendorClass EQ HGPM-PHONE*, HGPM-TEST', 'MacAddress EQ 00-15-5d*')
                "$($Read.Ranges)" | Should -Be '192.168.250.170 - 192.168.250.174'
                $Read.LeaseDuration | Should -Be ([timespan]::FromDays(1))
                $Read.Description | Should -Be 'HGPM test'
                @($Read | Get-PSGPODhcpOption | Sort-Object OptionId | ForEach-Object { "$($_.OptionId)=$($_.Value)" }) | Should -Be @('15=phones.oaduc-tests.lab', '250=oaduc')
                $Changed = $Read | Set-PSGPODhcpPolicy -NewName oaduc-test-voip -LeaseDuration 0 -Enabled $false -PassThru
                $Changed.Name | Should -Be 'oaduc-test-voip'
                $Changed.LeaseDuration | Should -BeNullOrEmpty
                $Changed.Enabled | Should -BeFalse
                @($Changed | Get-PSGPODhcpOption).OptionId | Sort-Object | Should -Be @(15, 250)
            } finally {
                $Kea | Get-PSGPODhcpScope 192.168.250.0 | Get-PSGPODhcpPolicy | Where-Object Name -Like 'oaduc-test-*' | Remove-PSGPODhcpPolicy -Confirm:$false
                $Kea | Get-PSGPODhcpOptionDefinition -Custom | Where-Object OptionId -EQ 250 | Remove-PSGPODhcpOptionDefinition -Confirm:$false
            }
            @($Kea | Get-PSGPODhcpScope 192.168.250.0 | Get-PSGPODhcpPolicy).Name | Should -Not -Contain 'oaduc-test-voip'
            @($Kea | Get-PSGPODhcpOptionDefinition -Custom).OptionId | Should -Not -Contain 250
        }
    }

    Describe 'DHCP server of Windows of the lab' -Skip:(-not $WindowsDhcp) {
        BeforeAll {
            # Against a lab an error stops the test: its message is the one shown.
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $Windows = Get-PSGPODhcpServer -ComputerName $env:PSGPOTOOLS_TEST_DHCP_WINDOWS
            # Linux: the binding of the RPC client of Samba, through a tunnel to the lab.
            if ($env:PSGPOTOOLS_TEST_DHCP_RPC_BINDING) { $Windows.RpcBinding = $env:PSGPOTOOLS_TEST_DHCP_RPC_BINDING }
            # The conditions of a policy as one text, in no order: Windows keeps their values in an
            # order of its own.
            function Get-TestPolicyText {
                param([object]$Policy, [string[]]$Text)
                if ($Policy) { $Text = @($Policy.Conditions | ForEach-Object { "$_" }) }
                (@($Text | ForEach-Object {
                            $Part = $_ -split ' ', 3
                            "$($Part[0]) $($Part[1]) $(@($Part[2] -split ', ' | Sort-Object) -join ', ')"
                        }) | Sort-Object) -join '; '
            }
        }

        It 'Reads the scope 192.168.250.0, its reservations, leases and options' {
            $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
            $Windows.Version | Should -BeLike 'Windows DHCP *'
            $Scope.Name | Should -Be 'OADUC Tests'
            $Scope.StartRange | Should -Be '192.168.250.100'
            $Scope.EndRange | Should -Be '192.168.250.200'
            "$($Scope.Exclusions)" | Should -Be '192.168.250.150 - 192.168.250.159'
            @($Scope | Get-PSGPODhcpReservation).IPAddress | Should -Contain '192.168.250.110'
            @($Scope | Get-PSGPODhcpLease).IPAddress | Should -Contain '192.168.250.120'
            @($Scope | Get-PSGPODhcpOption).OptionId | Should -Contain 3
        }

        It 'Adds, changes and deletes a reservation and an option, and puts its scope back' {
            $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
            $Before = @{ Description = $Scope.Description; LeaseDuration = $Scope.LeaseDuration; Exclusions = @($Scope.Exclusions | ForEach-Object { "$($_.StartAddress)-$($_.EndAddress)" }) }
            try {
                $Reservation = $Scope | Add-PSGPODhcpReservation -IPAddress 192.168.250.191 -ClientId 00-15-5d-00-fa-91 -Name oaduc-test-191 -Description 'HGPM test'
                $Reservation.Description | Should -Be 'HGPM test'
                $Moved = $Reservation | Set-PSGPODhcpReservation -IPAddress 192.168.250.192 -PassThru
                $Moved.IPAddress | Should -Be '192.168.250.192'
                $Moved | Set-PSGPODhcpOption -OptionId 15 -Value test192.oaduc-tests.lab
                ($Scope | Get-PSGPODhcpReservation 192.168.250.192 | Get-PSGPODhcpOption -OptionId 15).Value | Should -Be @('test192.oaduc-tests.lab')
                $Changed = $Scope | Set-PSGPODhcpScope -Description 'HGPM test' -LeaseDuration 2.00:00:00 -Exclusion ($Before.Exclusions + '192.168.250.185-192.168.250.186') -PassThru
                $Changed.LeaseDuration | Should -Be ([timespan]::FromDays(2))
                @($Changed.Exclusions).Count | Should -Be ($Before.Exclusions.Count + 1)
            } finally {
                $Windows | Get-PSGPODhcpScope 192.168.250.0 | Get-PSGPODhcpReservation | Where-Object IPAddress -In 192.168.250.191, 192.168.250.192 | Remove-PSGPODhcpReservation -Confirm:$false
                $null = $Windows | Get-PSGPODhcpScope 192.168.250.0 | Set-PSGPODhcpScope -Description $Before.Description -LeaseDuration $Before.LeaseDuration -Exclusion $Before.Exclusions
            }
            $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
            $Scope.LeaseDuration | Should -Be $Before.LeaseDuration
            @($Scope | Get-PSGPODhcpReservation).IPAddress | Should -Not -Contain '192.168.250.192'
        }

        It 'Adds classes and definitions, writes policies with every kind of condition and their options, changes and deletes them' {
            $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
            try {
                $Class = $Windows | Add-PSGPODhcpClass -Name 'HGPM Test Class' -Type User -Data HGPMTEST -Description 'HGPM test' -PassThru
                $Class.DataHex | Should -Be '4f-41-44-55-43-54-45-53-54'
                $null = $Windows | Add-PSGPODhcpClass -Name 'HGPM Test Vendor' -Type Vendor -DataHex 4f-41-44-55-43-56 -Description 'HGPM test'
                $Read = @($Windows | Get-PSGPODhcpClass | Where-Object Name -Like 'HGPM Test *' | Sort-Object Name | ForEach-Object { "$($_.Name)|$($_.Type)|$($_.Data)|$($_.Description)" })
                $Read | Should -Be @('HGPM Test Class|User|HGPMTEST|HGPM test', 'HGPM Test Vendor|Vendor|HGPMV|HGPM test')
                ($Class | Set-PSGPODhcpClass -Description 'HGPM test changed' -PassThru).Description | Should -Be 'HGPM test changed'

                $Definition = $Windows | Add-PSGPODhcpOptionDefinition -OptionId 249 -Name 'HGPM Test Option' -Type String -Description 'HGPM test' -PassThru
                $null = $Windows | Add-PSGPODhcpOptionDefinition -OptionId 248 -Name 'HGPM Test Array' -Type IPv4Address -Multiple -Description 'HGPM test'
                $null = $Windows | Add-PSGPODhcpOptionDefinition -OptionId 1 -VendorClass 'HGPM Test Vendor' -Name 'HGPM Test Vendor Option' -Type UInt32
                $Read = $Windows | Get-PSGPODhcpOptionDefinition -OptionId 249
                "$($Read.Name)|$($Read.Type)|$($Read.Description)|$($Read.IsStandard)" | Should -Be 'HGPM Test Option|String|HGPM test|False'
                "$(($Windows | Get-PSGPODhcpOptionDefinition -OptionId 248).Type)|$(($Windows | Get-PSGPODhcpOptionDefinition -OptionId 248).Multiple)" | Should -Be 'IPv4Address|True'
                ($Windows | Get-PSGPODhcpOptionDefinition -OptionId 1 -VendorClass 'HGPM Test Vendor').Type | Should -Be 'UInt32'
                $null = $Definition | Set-PSGPODhcpOptionDefinition -Description 'HGPM test changed' -DefaultValue oaduc
                ($Windows | Get-PSGPODhcpOptionDefinition -OptionId 249).DefaultValue | Should -Be @('oaduc')

                # The options of a vendor class and of a user class in the scope.
                $Scope | Set-PSGPODhcpOption -OptionId 1 -Value 7 -VendorClass 'HGPM Test Vendor'
                $Scope | Set-PSGPODhcpOption -OptionId 15 -Value userclass.oaduc-tests.lab -UserClass 'HGPM Test Class'
                $Scope | Set-PSGPODhcpOption -OptionId 248 -Value 192.168.250.1, 192.168.250.2
                # Windows keeps the options of a user class as a policy named as the class (as
                # Set-DhcpServerv4OptionValue -UserClass does).
                @($Scope | Get-PSGPODhcpOption | Where-Object { $_.VendorClass -like 'HGPM Test*' -or $_.UserClass -like 'HGPM Test*' -or $_.PolicyName -like 'HGPM Test*' -or $_.OptionId -eq 248 } | ForEach-Object { "$($_.OptionId)|$($_.VendorClass)|$($_.UserClass)|$($_.PolicyName)|$($_.Value -join ',')" } | Sort-Object) |
                    Should -Be @('1|HGPM Test Vendor|||7', '15|||HGPM Test Class|userclass.oaduc-tests.lab', '248||||192.168.250.1,192.168.250.2')
                Get-TestPolicyText ($Scope | Get-PSGPODhcpPolicy -Name 'HGPM Test Class') | Should -Be 'UserClass EQ HGPM Test Class'

                # A policy of the scope on what the client sends (AND), one on its relay and name (OR),
                # one of the server.
                $A = $Scope | New-PSGPODhcpPolicy -Name 'HGPM Test A' -VendorClass NE, 'Microsoft Windows 98 Options' -UserClass EQ, 'HGPM Test Class' -MacAddress EQ, 00-15-5d*, 00-1d-d8-00-00-01 -ClientId EQ, 01-00-15-5d-01-02-03 -Range 192.168.250.165-192.168.250.169 -LeaseDuration 1.00:00:00 -Description 'HGPM test A' -PassThru
                $A | Set-PSGPODhcpOption -OptionId 15 -Value a.oaduc-tests.lab
                $A | Set-PSGPODhcpOption -OptionId 249 -Value oaduc-a
                $null = $Scope | New-PSGPODhcpPolicy -Name 'HGPM Test B' -Condition OR -Fqdn EQ, *.oaduc-tests.lab, pc01.oaduc-tests.lab -RelayAgent EQ, 01-04-00-00-00-01 -CircuitId EQ, 00-04-00-01* -RemoteId NE, 00-15-5d-00-00-01 -SubscriberId EQ, 73-75-62-33 -Disabled -Description 'HGPM test B'
                $Server = $Windows | New-PSGPODhcpPolicy -Name 'HGPM Test Server' -VendorClass EQ, 'Microsoft Options' -Description 'HGPM test of the server' -PassThru
                $Server | Set-PSGPODhcpOption -OptionId 15 -Value server.oaduc-tests.lab

                $ReadA = $Scope | Get-PSGPODhcpPolicy -Name 'HGPM Test A'
                $ReadA.Condition | Should -Be 'AND'
                Get-TestPolicyText $ReadA | Should -Be (Get-TestPolicyText -Text 'VendorClass NE Microsoft Windows 98 Options', 'UserClass EQ HGPM Test Class', 'MacAddress EQ 00-15-5d*, 00-1d-d8-00-00-01', 'ClientId EQ 01-00-15-5d-01-02-03')
                "$($ReadA.Ranges)" | Should -Be '192.168.250.165 - 192.168.250.169'
                $ReadA.LeaseDuration | Should -Be ([timespan]::FromDays(1))
                $ReadA.Description | Should -Be 'HGPM test A'
                $ReadA.Enabled | Should -BeTrue
                @($ReadA | Get-PSGPODhcpOption | Sort-Object OptionId | ForEach-Object { "$($_.OptionId)=$($_.Value)" }) | Should -Be @('15=a.oaduc-tests.lab', '249=oaduc-a')
                $ReadB = $Scope | Get-PSGPODhcpPolicy -Name 'HGPM Test B'
                $ReadB.Condition | Should -Be 'OR'
                $ReadB.Enabled | Should -BeFalse
                Get-TestPolicyText $ReadB | Should -Be (Get-TestPolicyText -Text 'Fqdn EQ *.oaduc-tests.lab, pc01.oaduc-tests.lab', 'RelayAgent EQ 01-04-00-00-00-01', 'CircuitId EQ 00-04-00-01*', 'RemoteId NE 00-15-5d-00-00-01', 'SubscriberId EQ 73-75-62-33')
                $ReadServer = $Windows | Get-PSGPODhcpPolicy -Name 'HGPM Test Server'
                $ReadServer.ScopeId | Should -BeNullOrEmpty
                Get-TestPolicyText $ReadServer | Should -Be (Get-TestPolicyText -Text 'VendorClass EQ Microsoft Options')
                ($Windows | Get-PSGPODhcpOption -PolicyName 'HGPM Test Server').Value | Should -Be @('server.oaduc-tests.lab')
                { $Windows | Get-PSGPODhcpClass -Name 'HGPM Test Class' | Remove-PSGPODhcpClass -Confirm:$false -ErrorAction Stop } | Should -Throw '*policy*'

                # Its rank, its name, its lease duration, its ranges and conditions changed.
                $null = $ReadB | Set-PSGPODhcpPolicy -ProcessingOrder 1 -Enabled $true
                @($Scope | Get-PSGPODhcpPolicy | Sort-Object ProcessingOrder)[0].Name | Should -Be 'HGPM Test B'
                $C = $ReadA | Set-PSGPODhcpPolicy -NewName 'HGPM Test C' -LeaseDuration 0 -Range 192.168.250.165-192.168.250.166, 192.168.250.168-192.168.250.169 -MacAddress EQ, 00-15-5e* -ClientId @() -PassThru
                $ReadC = $Scope | Get-PSGPODhcpPolicy -Name 'HGPM Test C'
                $ReadC.LeaseDuration | Should -BeNullOrEmpty
                "$($ReadC.Ranges)" | Should -Be '192.168.250.165 - 192.168.250.166 192.168.250.168 - 192.168.250.169'
                Get-TestPolicyText $ReadC | Should -Be (Get-TestPolicyText -Text 'VendorClass NE Microsoft Windows 98 Options', 'UserClass EQ HGPM Test Class', 'MacAddress EQ 00-15-5e*')
                @($ReadC | Get-PSGPODhcpOption).OptionId | Sort-Object | Should -Be @(15, 249)
                $C.Name | Should -Be 'HGPM Test C'
            } finally {
                $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
                $Scope | Get-PSGPODhcpPolicy | Where-Object Name -Like 'HGPM Test *' | Remove-PSGPODhcpPolicy -Confirm:$false
                $Windows | Get-PSGPODhcpPolicy | Where-Object Name -Like 'HGPM Test *' | Remove-PSGPODhcpPolicy -Confirm:$false
                $Scope | Get-PSGPODhcpOption | Where-Object { $_.VendorClass -like 'HGPM Test*' -or $_.UserClass -like 'HGPM Test*' -or $_.OptionId -eq 248 } | Remove-PSGPODhcpOption -Confirm:$false
                $Windows | Get-PSGPODhcpOptionDefinition | Where-Object { $_.Name -like 'HGPM Test*' } | Remove-PSGPODhcpOptionDefinition -Confirm:$false
                $Windows | Get-PSGPODhcpClass | Where-Object Name -Like 'HGPM Test *' | Remove-PSGPODhcpClass -Confirm:$false
            }
            @($Scope | Get-PSGPODhcpPolicy).Name | Should -Not -Contain 'HGPM Test C'
            @($Windows | Get-PSGPODhcpClass).Name | Should -Not -Contain 'HGPM Test Class'
            @($Windows | Get-PSGPODhcpOptionDefinition -Custom).Name | Should -Not -Contain 'HGPM Test Option'
        }

        # What Windows wrote itself (the reference scopes, made on the server with its own tools) read
        # by HGPM; the same written by HGPM as mirrors, that the script compares as Windows reads
        # them (-Mode Show), kept with PSGPOTOOLS_TEST_DHCP_KEEP_MIRROR.
        It 'Reads the policies, classes and definitions Windows wrote, and writes the same as mirrors' -Skip:(-not $env:PSGPOTOOLS_TEST_DHCP_REFERENCE) {
            $Scope = $Windows | Get-PSGPODhcpScope 192.168.250.0
            $Policies = @($Scope | Get-PSGPODhcpPolicy) + @($Windows | Get-PSGPODhcpPolicy)
            $A = @($Policies | Where-Object Name -EQ 'OADUC Ref A')[0]
            $A | Should -Not -BeNullOrEmpty -Because 'win-dhcp-ref.ps1 -Mode Create writes the reference on the server first'
            $A.Condition | Should -Be 'AND'
            Get-TestPolicyText $A | Should -Be (Get-TestPolicyText -Text 'VendorClass NE Microsoft Windows 98 Options', 'UserClass EQ OADUC Ref User', 'MacAddress EQ 00-15-5d*, 00-1d-d8-00-00-01', 'ClientId EQ 01-00-15-5d-01-02-03')
            "$($A.Ranges)" | Should -Be '192.168.250.160 - 192.168.250.164'
            $A.LeaseDuration | Should -Be ([timespan]::FromDays(1))
            $A.Description | Should -Be 'OADUC reference A'
            ($A | Get-PSGPODhcpOption -OptionId 15).Value | Should -Be @('ref-a.oaduc-tests.lab')
            $B = @($Policies | Where-Object Name -EQ 'OADUC Ref B')[0]
            $B.Condition | Should -Be 'OR'
            $B.Enabled | Should -BeFalse
            Get-TestPolicyText $B | Should -Be (Get-TestPolicyText -Text 'Fqdn EQ *.oaduc-tests.lab, pc01.oaduc-tests.lab', 'RelayAgent EQ 01-04-00-00-00-01', 'CircuitId EQ 00-04-00-01*', 'RemoteId NE 00-15-5d-00-00-01', 'SubscriberId EQ 73-75-62-33')
            $Server = @($Policies | Where-Object Name -EQ 'OADUC Ref Server')[0]
            $Server.ScopeId | Should -BeNullOrEmpty
            Get-TestPolicyText $Server | Should -Be (Get-TestPolicyText -Text 'VendorClass EQ Microsoft Options')
            ($Windows | Get-PSGPODhcpOption -PolicyName 'OADUC Ref Server').Value | Should -Be @('ref-server.oaduc-tests.lab')
            @($Windows | Get-PSGPODhcpClass | Where-Object Name -Like 'OADUC Ref *' | Sort-Object Name | ForEach-Object { "$($_.Name)|$($_.Type)|$($_.Data)|$($_.DataHex)" }) |
                Should -Be @('OADUC Ref User|User|OADUCREF|4f-41-44-55-43-52-45-46', 'OADUC Ref Vendor|Vendor|OADUCVEN|4f-41-44-55-43-56-45-4e')
            $Definition = $Windows | Get-PSGPODhcpOptionDefinition -OptionId 250
            "$($Definition.Name)|$($Definition.Type)|$($Definition.DefaultValue)|$($Definition.Description)" | Should -Be 'OADUC Ref Option|String|ref-default|OADUC reference option'
            "$(($Windows | Get-PSGPODhcpOptionDefinition -OptionId 247).Type)|$(($Windows | Get-PSGPODhcpOptionDefinition -OptionId 247).Multiple)" | Should -Be 'IPv4Address|True'
            ($Windows | Get-PSGPODhcpOptionDefinition -OptionId 1 -VendorClass 'OADUC Ref Vendor').Type | Should -Be 'UInt32'
            @($Scope | Get-PSGPODhcpOption | Where-Object { -not $_.PolicyName -and ($_.VendorClass -like 'OADUC Ref*' -or $_.UserClass -like 'OADUC Ref*' -or $_.OptionId -eq 250) } | ForEach-Object { "$($_.OptionId)|$($_.VendorClass)|$($_.UserClass)|$($_.Value -join ',')" } | Sort-Object) |
                Should -Be @('1|OADUC Ref Vendor||7', '250|||ref-scope')
            # The option of a user class in a scope: Set-DhcpServerv4OptionValue -UserClass makes a policy
            # named as the class, on it.
            $User = @($Policies | Where-Object Name -EQ 'OADUC Ref User')[0]
            Get-TestPolicyText $User | Should -Be 'UserClass EQ OADUC Ref User'
            $User.Condition | Should -Be 'OR'
            ($Scope | Get-PSGPODhcpOption -PolicyName 'OADUC Ref User').Value | Should -Be @('userclass.oaduc-tests.lab')

            # The mirrors: the conditions of each reference written by HGPM, read back the same.
            $Platform = if ($IsWindows) { 'Windows' } else { 'Linux' }
            $Range = if ($IsWindows) { '192.168.250.170-192.168.250.172' } else { '192.168.250.173-192.168.250.175' }
            $Mirrors = foreach ($Ref in $A, $B, $Server) {
                $Name = $Ref.Name -replace '^OADUC Ref (\S+)$', "HGPM Mirror `$1 $Platform"
                $Level = if ($Ref.ScopeId) { $Scope } else { $Windows }
                $Level | Get-PSGPODhcpPolicy | Where-Object Name -EQ $Name | Remove-PSGPODhcpPolicy -Confirm:$false
                $Parameters = @{ Name = $Name; Condition = $Ref.Condition; Disabled = (-not $Ref.Enabled); PassThru = $true }
                foreach ($Each in $Ref.Conditions) { $Parameters[$Each.Type] = @($Each.Operator) + @($Each.Value) }
                if ($Ref.LeaseDuration) { $Parameters.LeaseDuration = $Ref.LeaseDuration }
                if ($Ref.Ranges) { $Parameters.Range = $Range }
                $Level | New-PSGPODhcpPolicy @Parameters
            }
            try {
                foreach ($Mirror in $Mirrors) {
                    $Ref = @($A, $B, $Server | Where-Object Name -EQ ($Mirror.Name -replace '^HGPM Mirror (\S+) .*$', 'OADUC Ref $1'))[0]
                    $Level = if ($Ref.ScopeId) { $Scope } else { $Windows }
                    $Read = $Level | Get-PSGPODhcpPolicy -Name $Mirror.Name
                    "$($Read.Condition)|$($Read.Enabled)|$($Read.LeaseDuration)|$(Get-TestPolicyText $Read)" |
                        Should -Be "$($Ref.Condition)|$($Ref.Enabled)|$($Ref.LeaseDuration)|$(Get-TestPolicyText $Ref)"
                }
            } finally {
                if (-not $env:PSGPOTOOLS_TEST_DHCP_KEEP_MIRROR) { $Mirrors | Remove-PSGPODhcpPolicy -Confirm:$false }
            }
        }
    }

    Describe 'ISC dhcpd of the lab' -Skip:(-not $IscHost) {
        BeforeAll {
            # Against a lab an error stops the test: its message is the one shown.
            $PSDefaultParameterValues['*-PSGPODhcp*:ErrorAction'] = 'Stop'
            $Secret = [System.IO.File]::ReadAllText(($env:PSGPOTOOLS_TEST_ISC_KEY_FILE -replace '^~', $HOME)).Trim()
            $Key = [pscredential]::new('omapi_key', (ConvertTo-SecureString -String $Secret -AsPlainText -Force))
            $Secret = $null
            $Isc = Get-PSGPODhcpServer -OmapiHost $env:PSGPOTOOLS_TEST_ISC_HOST -OmapiKey $Key -ConfigurationPath $env:PSGPOTOOLS_TEST_ISC_CONFIGURATION -LeasesPath $env:PSGPOTOOLS_TEST_ISC_LEASES
        }

        It 'Adds, changes and deletes a reservation over OMAPI, and frees a lease' {
            $Scope = @($Isc | Get-PSGPODhcpScope)[0]
            $Network = $Scope.ScopeId -replace '\.0$', ''
            try {
                $Added = $Scope | Add-PSGPODhcpReservation -IPAddress "$Network.193" -ClientId 00-15-5d-00-fa-93 -Name oaduc-test-193
                $Added.Description | Should -Be 'OMAPI'
                $Moved = $Added | Set-PSGPODhcpReservation -IPAddress "$Network.194" -PassThru
                $Moved.IPAddress | Should -Be "$Network.194"
            } finally {
                $Isc | Get-PSGPODhcpScope $Scope.ScopeId | Get-PSGPODhcpReservation | Where-Object Name -EQ oaduc-test-193 | Remove-PSGPODhcpReservation -Confirm:$false
            }
            @($Isc | Get-PSGPODhcpScope $Scope.ScopeId | Get-PSGPODhcpReservation).Name | Should -Not -Contain 'oaduc-test-193'
            $Lease = @($Isc | Get-PSGPODhcpScope $Scope.ScopeId | Get-PSGPODhcpLease -State Active) | Select-Object -First 1
            if ($Lease) {
                $Lease | Remove-PSGPODhcpLease -Confirm:$false
                @($Isc | Get-PSGPODhcpScope $Scope.ScopeId | Get-PSGPODhcpLease -State Active).IPAddress | Should -Not -Contain $Lease.IPAddress
            }
        }
    }

    Describe 'Authorization of a DHCP server in the domain of the lab' -Skip:(-not $LdapServer) {
        It 'Authorizes a DHCP server and takes its authorization out' {
            $Directory = Get-PSGPODirectory -SkipGpo -Server $env:PSGPOTOOLS_TEST_LDAP_SERVER
            $Name = "oaduc-test-dhcp.$($Directory.DomainName)".ToLowerInvariant()
            try {
                $Added = Add-PSGPODhcpAuthorizedServer -Directory $Directory -DnsName $Name -IPAddress 192.168.250.2 -PassThru
                $Added.DistinguishedName | Should -BeLike "CN=$Name,CN=NetServices,CN=Services,CN=Configuration,*"
                @(Get-PSGPODhcpAuthorizedServer -Directory $Directory).DnsName | Should -Contain $Name
            } finally {
                Get-PSGPODhcpAuthorizedServer -Directory $Directory | Where-Object DnsName -EQ $Name | Remove-PSGPODhcpAuthorizedServer -Directory $Directory -Confirm:$false
            }
            @(Get-PSGPODhcpAuthorizedServer -Directory $Directory).DnsName | Should -Not -Contain $Name
        }
    }
}
