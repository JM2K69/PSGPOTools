function Get-PSGPODhcpPolicy {
    <#
    .SYNOPSIS
        Gets the policies of a DHCP server or of a scope.
    .DESCRIPTION
        As the Policies of the DHCP console of Windows show them: the clients the conditions of a
        policy choose (their vendor or user class, MAC address, client identifier, name, relay
        agent) get its options, and in a scope the addresses of its ranges. By their processing
        order. Kea: its client classes, as policies; ISC dhcpd: its classes of dhcpd.conf, read only.
    .PARAMETER DhcpServer
        The policies of the server, for every scope (Get-PSGPODhcpServer).
    .PARAMETER Scope
        The policies of a scope (Get-PSGPODhcpScope).
    .PARAMETER Name
        Only the policies of these names (wildcards accepted).
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpPolicy
    .EXAMPLE
        $scope | Get-PSGPODhcpPolicy -Name Phones | Get-PSGPODhcpOption
    .OUTPUTS
        GPOToolsDhcpPolicy
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodhcppolicy/
    .LINK
        New-PSGPODhcpPolicy
    #>
    [CmdletBinding(DefaultParameterSetName = 'Server')]
    [OutputType([GPOToolsDhcpPolicy])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ParameterSetName = 'Server')]
        [GPOToolsDhcpServer]$DhcpServer,

        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ParameterSetName = 'Scope')]
        [GPOToolsDhcpScope]$Scope,

        [string[]]$Name
    )

    process {
        try {
            $policies = if ($PSCmdlet.ParameterSetName -eq 'Server') { $DhcpServer.ReadPolicies($null) } else { (Get-PSGPODhcpObjectServer -InputObject $Scope).ReadPolicies($Scope) }
            foreach ($policy in @($policies)) {
                if ($Name -and -not @($Name | Where-Object { $policy.Name -like $_ }).Count) { continue }
                $policy
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetDhcpPolicy', 'ReadError', $null))
        }
    }
}
