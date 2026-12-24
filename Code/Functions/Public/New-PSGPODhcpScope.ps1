function New-PSGPODhcpScope {
    <#
    .SYNOPSIS
        Creates a scope on a DHCP server: a network it gives addresses in.
    .DESCRIPTION
        The scope is checked first (its network and mask, its range within the network, its
        exclusions within its range), then asked to the add-ons of the domain, written to the server
        and to the audit log of the domain. Windows: the scope, its range, its exclusions and its
        lease duration (option 51), the scope deleted again when a part fails. Kea: a subnet (the
        next id), its pools (the range without the exclusions) and its valid-lifetime, the
        configuration tested, set and written (config-write). ISC dhcpd: its scopes are those of
        dhcpd.conf, changed in the file.
    .PARAMETER DhcpServer
        The DHCP server (Get-PSGPODhcpServer).
    .PARAMETER ScopeId
        The network of the scope: 192.168.250.0.
    .PARAMETER SubnetMask
        Its mask: 255.255.255.0.
    .PARAMETER PrefixLength
        Its mask as a length (24), instead of -SubnetMask.
    .PARAMETER StartRange
        The first address it gives.
    .PARAMETER EndRange
        The last address it gives.
    .PARAMETER Name
        Its name.
    .PARAMETER Description
        Its description.
    .PARAMETER Exclusion
        The addresses of its range it does not give: "192.168.250.150-192.168.250.159", or one
        address.
    .PARAMETER LeaseDuration
        How long a client keeps its address: 8 days by default.
    .PARAMETER Inactive
        The scope created inactive, giving no address yet (Windows).
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | New-PSGPODhcpScope -ScopeId 192.168.250.0 -PrefixLength 24 -StartRange 192.168.250.100 -EndRange 192.168.250.200 -Name 'HGPM Tests' -Exclusion 192.168.250.150-192.168.250.159
    .OUTPUTS
        GPOToolsDhcpScope
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpodhcpscope/
    .LINK
        Set-PSGPODhcpScope
    .LINK
        Remove-PSGPODhcpScope
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Mask')]
    [OutputType([GPOToolsDhcpScope])]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [GPOToolsDhcpServer]$DhcpServer,

        [Parameter(Mandatory, Position = 0)]
        [string]$ScopeId,

        [Parameter(Mandatory, ParameterSetName = 'Mask')]
        [string]$SubnetMask,

        [Parameter(Mandatory, ParameterSetName = 'Prefix')]
        [ValidateRange(8, 30)]
        [int]$PrefixLength,

        [Parameter(Mandatory)]
        [string]$StartRange,

        [Parameter(Mandatory)]
        [string]$EndRange,

        [string]$Name,

        [string]$Description,

        [string[]]$Exclusion,

        [timespan]$LeaseDuration = [timespan]::FromDays(8),

        [switch]$Inactive
    )

    process {
        try {
            $scope = [GPOToolsDhcpScope]::new()
            $scope.ScopeId = $ScopeId.Trim()
            $scope.SubnetMask = if ($PSCmdlet.ParameterSetName -eq 'Prefix') { Get-PSGPODhcpSubnetMask -PrefixLength $PrefixLength } else { $SubnetMask.Trim() }
            $scope.PrefixLength = Get-PSGPODhcpPrefixLength -SubnetMask $scope.SubnetMask
            $scope.StartRange = $StartRange.Trim()
            $scope.EndRange = $EndRange.Trim()
            $scope.Name = $Name
            $scope.Description = $Description
            $scope.Exclusions = ConvertTo-PSGPODhcpRangeList -Value $Exclusion
            $scope.LeaseDuration = $LeaseDuration
            $scope.State = if ($Inactive) { 'Inactive' } else { 'Active' }
            $problem = Test-PSGPODhcpScope -Scope $scope
            if ($problem) { throw $problem }
            if ($DhcpServer.FindScope($scope.ScopeId)) { throw "The DHCP server $($DhcpServer.Name) has the scope $($scope.ScopeId) already." }
            if (-not $PSCmdlet.ShouldProcess("$($DhcpServer.Name) $($scope.ScopeId)/$($scope.PrefixLength)", "Create the scope $($scope.StartRange) - $($scope.EndRange)")) { return }
            $DhcpServer.NewScope($scope)
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewDhcpScope', 'WriteError', $DhcpServer))
        }
    }
}
