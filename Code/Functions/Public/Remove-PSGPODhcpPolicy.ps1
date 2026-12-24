function Remove-PSGPODhcpPolicy {
    <#
    .SYNOPSIS
        Deletes a policy of a DHCP server or of a scope, with its options.
    .DESCRIPTION
        As "Delete" on a policy in the DHCP console of Windows: its options go with it, its ranges
        are given to every client again, the ranks of the policies after it close up. The deletion
        is asked to the add-ons of the domain, made on the server and written to the audit log.
    .PARAMETER Policy
        The policy (Get-PSGPODhcpPolicy).
    .EXAMPLE
        $scope | Get-PSGPODhcpPolicy -Name Phones | Remove-PSGPODhcpPolicy
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/remove-psgpodhcppolicy/
    .LINK
        New-PSGPODhcpPolicy
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [GPOToolsDhcpPolicy]$Policy
    )

    process {
        try {
            $server = Get-PSGPODhcpObjectServer -InputObject $Policy
            $scope = if ($Policy.ScopeId) { Resolve-PSGPODhcpScope -DhcpServer $server -ScopeId $Policy.ScopeId }
            $old = @($server.ReadPolicies($scope) | Where-Object Name -EQ $Policy.Name)[0]
            if (-not $old) { throw "$(if ($scope) { "The scope $($scope.ScopeId)" } else { "The server $($server.Name)" }) has no policy $($Policy.Name)." }
            $where = if ($scope) { "$($server.Name) $($scope.ScopeId)" } else { $server.Name }
            if (-not $PSCmdlet.ShouldProcess($where, "Delete the policy $($old.Name) and its options")) { return }
            $null = $server.SetPolicy($scope, $old, $null)
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORemoveDhcpPolicy', 'WriteError', $Policy))
        }
    }
}
