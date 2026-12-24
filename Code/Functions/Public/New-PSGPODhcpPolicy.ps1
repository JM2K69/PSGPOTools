function New-PSGPODhcpPolicy {
    <#
    .SYNOPSIS
        Creates a policy on a DHCP server or in a scope: the clients its conditions choose get its
        options, and in a scope the addresses of its ranges.
    .DESCRIPTION
        As "New Policy" of the DHCP console of Windows. Each condition is given as the cmdlets of
        Windows take it: its operator (EQ, the default, or NE) then its values; a value ending
        with * takes what starts so (00-15-5d*), a name starting with * what ends so
        (*.contoso.com). The conditions combine with AND (the default) or OR. Its options are then
        given with Set-PSGPODhcpOption -Policy. The policy is checked, asked to the add-ons of the
        domain, written to the server and to the audit log. Windows: the classes are named by
        their name (Get-PSGPODhcpClass). Kea: a client class, its conditions as its test, the
        values of the classes being what the clients send; its ranges are pools of its scope kept
        for its clients. ISC dhcpd: its classes are those of dhcpd.conf, changed in the file.
    .PARAMETER DhcpServer
        A policy of the server, for every scope (Get-PSGPODhcpServer).
    .PARAMETER Scope
        A policy of a scope (Get-PSGPODhcpScope).
    .PARAMETER Name
        Its name.
    .PARAMETER Condition
        How its conditions combine: AND, OR.
    .PARAMETER VendorClass
        The vendor class of the client (option 60): EQ, 'Microsoft Windows 2000 Options'.
    .PARAMETER UserClass
        The user class of the client (option 77).
    .PARAMETER MacAddress
        The MAC address of the client: EQ, 00-15-5d*.
    .PARAMETER ClientId
        The client identifier (option 61), in hexadecimal.
    .PARAMETER Fqdn
        The name of the client (option 81): EQ, *.contoso.com.
    .PARAMETER RelayAgent
        The relay agent information (option 82), in hexadecimal.
    .PARAMETER CircuitId
        Its circuit identifier (sub-option 1), in hexadecimal.
    .PARAMETER RemoteId
        Its remote identifier (sub-option 2), in hexadecimal.
    .PARAMETER SubscriberId
        Its subscriber identifier (sub-option 6), in hexadecimal.
    .PARAMETER Description
        What it is for.
    .PARAMETER Disabled
        Created disabled.
    .PARAMETER ProcessingOrder
        Its rank among the policies of its level; the last when not given.
    .PARAMETER Range
        A policy of a scope: the addresses it gives (192.168.250.120-192.168.250.129), in the range
        of the scope.
    .PARAMETER LeaseDuration
        How long its clients keep their address (Windows); that of the scope when not given.
    .PARAMETER PassThru
        Gives the policy written.
    .EXAMPLE
        $scope | New-PSGPODhcpPolicy -Name Phones -VendorClass EQ, 'IP Phones' -Range 192.168.250.120-192.168.250.129
    .EXAMPLE
        $server | New-PSGPODhcpPolicy -Name 'Hyper-V' -MacAddress EQ, 00-15-5d* -Description 'The virtual machines'
    .OUTPUTS
        GPOToolsDhcpPolicy
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpodhcppolicy/
    .LINK
        Get-PSGPODhcpPolicy
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Server')]
    [OutputType([GPOToolsDhcpPolicy])]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Server')]
        [GPOToolsDhcpServer]$DhcpServer,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Scope')]
        [GPOToolsDhcpScope]$Scope,

        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [ValidateSet('AND', 'OR')]
        [string]$Condition = 'AND',

        [string[]]$VendorClass,
        [string[]]$UserClass,
        [string[]]$MacAddress,
        [string[]]$ClientId,
        [string[]]$Fqdn,
        [string[]]$RelayAgent,
        [string[]]$CircuitId,
        [string[]]$RemoteId,
        [string[]]$SubscriberId,

        [string]$Description,

        [switch]$Disabled,

        [ValidateRange(1, 1000)]
        [int]$ProcessingOrder,

        [string[]]$Range,

        [timespan]$LeaseDuration,

        [switch]$PassThru
    )

    process {
        try {
            $policy = [GPOToolsDhcpPolicy]@{
                Name = $Name.Trim()
                Description = "$Description"
                Enabled = -not $Disabled
                ProcessingOrder = $ProcessingOrder
                Condition = $Condition.ToUpperInvariant()
                Conditions = [GPOToolsDhcpPolicyCondition[]]@(ConvertTo-PSGPODhcpPolicyConditionList -Bound $PSBoundParameters)
                Ranges = ConvertTo-PSGPODhcpRangeList -Value $Range
            }
            if ($PSBoundParameters.ContainsKey('LeaseDuration')) { $policy.LeaseDuration = $LeaseDuration }
            if ($PSCmdlet.ParameterSetName -eq 'Server') { $server = $DhcpServer; $found = $null; $where = $server.Name } else {
                $server = Get-PSGPODhcpObjectServer -InputObject $Scope
                $found = Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Scope.ScopeId
                $where = "$($server.Name) $($found.ScopeId)"
            }
            if (-not $PSCmdlet.ShouldProcess($where, "Create the policy $Name")) { return }
            $written = $server.SetPolicy($found, $null, $policy)
            if ($PassThru) { $written }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewDhcpPolicy', 'WriteError', $null))
        }
    }
}
