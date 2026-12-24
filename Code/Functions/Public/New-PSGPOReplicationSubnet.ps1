function New-PSGPOReplicationSubnet {
    <#
    .SYNOPSIS
        Creates a subnet of the forest, in a site, as Active Directory Sites and Services does.
    .DESCRIPTION
        The subnet is created in CN=Subnets of the configuration partition: the computers whose
        address is in it belong to its site (they look for the domain controllers of that site
        first). Its name is the address of its network and the length of its prefix, IPv4 or IPv6.

        The change is asked first to the add-ons, then written to the audit log
        (NewReplicationSubnet). -WhatIf says what would be done. It reaches the other domain
        controllers by the replication of the configuration partition.
    .PARAMETER Name
        The subnet: 10.1.0.0/16, 2001:db8::/48.
    .PARAMETER Site
        Its site; none by default.
    .PARAMETER Description
        Its description.
    .PARAMETER Location
        Its location.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the forest from and write to: its DNS name. By default, the
        domain of the computer.
    .PARAMETER Credential
        Account to write with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        New-PSGPOReplicationSubnet -Name 10.0.3.0/24 -Site Lyon
    .OUTPUTS
        GPOToolsReplicationSubnet
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgporeplicationsubnet/
    .LINK
        Get-PSGPOReplicationSubnet
    .LINK
        Set-PSGPOReplicationSubnet
    .LINK
        Remove-PSGPOReplicationSubnet
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSubnet])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Position = 1)]
        [string]$Site,

        [string]$Description,

        [string]$Location,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    begin { $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters }
    process {
        try {
            $topology = $Directory.ReadReplicationTopology()
            $what = 'Create the subnet'
            $plan = Get-PSGPONewReplicationSubnetPlan -Topology $topology -Name $Name -Site $Site -Description $Description -Location $Location
            if ($PSCmdlet.ShouldProcess($plan.ObjectName, $what)) {
                Invoke-PSGPOReplicationPlan -Directory $Directory -Plan $plan
                Resolve-PSGPOReplicationItem -Topology $Directory.GetReplicationTopology() -Kind Subnet -Identity (Get-PSGPOReplicationPlanResult -Plan $plan)
            }
        } catch {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewReplicationSubnet', 'WriteError', $null))
        }
    }
}
