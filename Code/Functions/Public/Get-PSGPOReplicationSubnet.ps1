function Get-PSGPOReplicationSubnet {
    <#
    .SYNOPSIS
        The subnets of the forest and their sites, as Active Directory Sites and Services shows them.
    .DESCRIPTION
        The subnets of the forest read over LDAP from CN=Subnets,CN=Sites of its configuration
        partition: the networks (10.1.0.0/16, 2001:db8::/48) whose computers belong to a site,
        their site, description and location. IPv4 first, then by address.

        Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives
        the changes made since.
    .PARAMETER Name
        Only these subnets, by their name (wildcards: 10.1.*).
    .PARAMETER Site
        Only the subnets of these sites, by their name (wildcards).
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the forest from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the forest with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Get-PSGPOReplicationSubnet | Format-Table Name, Site, Location, Description
    .EXAMPLE
        Get-PSGPOReplicationSubnet -Site Paris
    .OUTPUTS
        GPOToolsReplicationSubnet
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgporeplicationsubnet/
    .LINK
        Get-PSGPOReplicationSite
    .LINK
        Show-SitesAndServicesAvalonia
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSubnet])]
    param(
        [Parameter(Position = 0)]
        [string[]]$Name,

        [string[]]$Site,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    foreach ($subnet in $Directory.GetReplicationTopology().Subnets) {
        if ($Name -and -not @($Name | Where-Object { Test-PSGPONameMatch -Name $subnet.Name -Pattern $_ }).Count) { continue }
        if ($Site -and -not @($Site | Where-Object { Test-PSGPONameMatch -Name $subnet.Site -Pattern $_ }).Count) { continue }
        $subnet
    }
}
