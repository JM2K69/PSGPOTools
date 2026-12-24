function Set-PSGPODhcpPolicy {
    <#
    .SYNOPSIS
        Changes a policy of a DHCP server or of a scope: its name, description, state, rank,
        conditions, ranges and lease duration.
    .DESCRIPTION
        As the properties of a policy in the DHCP console of Windows. A condition given replaces
        the condition of its kind (-MacAddress EQ, 00-15-5d*); given without values (-Fqdn @()), it
        is taken out. -Range replaces its ranges. The change is checked, asked to the add-ons of the
        domain, written to the server and to the audit log.
    .PARAMETER Policy
        The policy (Get-PSGPODhcpPolicy).
    .PARAMETER NewName
        Its new name.
    .PARAMETER Description
        Its new description.
    .PARAMETER Enabled
        Enabled ($true) or disabled ($false).
    .PARAMETER ProcessingOrder
        Its new rank among the policies of its level.
    .PARAMETER Condition
        How its conditions combine: AND, OR.
    .PARAMETER VendorClass
        The condition on the vendor class of the client.
    .PARAMETER UserClass
        The condition on the user class of the client.
    .PARAMETER MacAddress
        The condition on the MAC address of the client.
    .PARAMETER ClientId
        The condition on the client identifier.
    .PARAMETER Fqdn
        The condition on the name of the client.
    .PARAMETER RelayAgent
        The condition on the relay agent information.
    .PARAMETER CircuitId
        The condition on its circuit identifier.
    .PARAMETER RemoteId
        The condition on its remote identifier.
    .PARAMETER SubscriberId
        The condition on its subscriber identifier.
    .PARAMETER Range
        Its ranges, replaced; @() takes them out.
    .PARAMETER LeaseDuration
        How long its clients keep their address; 0 takes it out: its clients get that of the scope.
    .PARAMETER PassThru
        Gives the policy written.
    .EXAMPLE
        $scope | Get-PSGPODhcpPolicy -Name Phones | Set-PSGPODhcpPolicy -Enabled $false
    .EXAMPLE
        $server | Get-PSGPODhcpPolicy -Name 'Hyper-V' | Set-PSGPODhcpPolicy -MacAddress EQ, 00-15-5d*, 00-15-5e* -ProcessingOrder 1
    .OUTPUTS
        GPOToolsDhcpPolicy
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-psgpodhcppolicy/
    .LINK
        Get-PSGPODhcpPolicy
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([GPOToolsDhcpPolicy])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpPolicy]$Policy,

        [string]$NewName,

        [AllowEmptyString()]
        [string]$Description,

        [bool]$Enabled,

        [ValidateRange(1, 1000)]
        [int]$ProcessingOrder,

        [ValidateSet('AND', 'OR')]
        [string]$Condition,

        [AllowEmptyCollection()] [string[]]$VendorClass,
        [AllowEmptyCollection()] [string[]]$UserClass,
        [AllowEmptyCollection()] [string[]]$MacAddress,
        [AllowEmptyCollection()] [string[]]$ClientId,
        [AllowEmptyCollection()] [string[]]$Fqdn,
        [AllowEmptyCollection()] [string[]]$RelayAgent,
        [AllowEmptyCollection()] [string[]]$CircuitId,
        [AllowEmptyCollection()] [string[]]$RemoteId,
        [AllowEmptyCollection()] [string[]]$SubscriberId,

        [AllowEmptyCollection()]
        [string[]]$Range,

        [timespan]$LeaseDuration,

        [switch]$PassThru
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Policy
            $scope = if ($Policy.ScopeId) { Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Policy.ScopeId }
            $old = @($server.ReadPolicies($scope) | Where-Object Name -EQ $Policy.Name)[0]
            if (-not $old) { throw "$(if ($scope) { "The scope $($scope.ScopeId)" } else { "The server $($server.Name)" }) has no policy $($Policy.Name)." }
            $new = Copy-PSGPODhcpPolicy -Policy $old
            if ($PSBoundParameters.ContainsKey('NewName')) { $new.Name = $NewName.Trim() }
            if ($PSBoundParameters.ContainsKey('Description')) { $new.Description = "$Description" }
            if ($PSBoundParameters.ContainsKey('Enabled')) { $new.Enabled = $Enabled }
            if ($PSBoundParameters.ContainsKey('ProcessingOrder')) { $new.ProcessingOrder = $ProcessingOrder }
            if ($PSBoundParameters.ContainsKey('Condition')) { $new.Condition = $Condition.ToUpperInvariant() }
            $given = @(ConvertTo-PSGPODhcpPolicyConditionList -Bound $PSBoundParameters)
            if ($given.Count) {
                $kept = @($new.Conditions | Where-Object { $_.Type -notin $given.Type })
                $new.Conditions = [GPOToolsDhcpPolicyCondition[]]@($kept + @($given | Where-Object { @($_.Value).Count }))
            }
            if ($PSBoundParameters.ContainsKey('Range')) { $new.Ranges = ConvertTo-PSGPODhcpRangeList -Value $Range }
            if ($PSBoundParameters.ContainsKey('LeaseDuration')) { $new.LeaseDuration = if ($LeaseDuration -eq [timespan]::Zero) { $null } else { $LeaseDuration } }
            $where = if ($scope) { "$($server.Name) $($scope.ScopeId)" } else { $server.Name }
            if (-not $PSCmdlet.ShouldProcess($where, "Change the policy $($old.Name)")) { return }
            $written = $server.SetPolicy($scope, $old, $new)
            if ($PassThru) { $written }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOSetDhcpPolicy', 'WriteError', $Policy))
        }
    }
}
