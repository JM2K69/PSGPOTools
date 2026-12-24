function Get-PSGPOReplicationSite {
    <#
    .SYNOPSIS
        The sites of the forest, as Active Directory Sites and Services shows them.
    .DESCRIPTION
        The sites of the forest read over LDAP from its configuration partition (CN=Sites), for
        Windows and Samba AD domains alike: for each one its description and location, its subnets,
        its servers, the site links it is in, and what its NTDS Site Settings say (the server that
        computes the connections between sites, the caching of the universal groups). By name.

        Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives
        the changes made since.
    .PARAMETER Name
        Only these sites, by their name (wildcards).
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
        Get-PSGPOReplicationSite | Format-Table Name, Description, Subnets, Servers, SiteLinks
    .EXAMPLE
        Get-PSGPOReplicationSite -Name Lyon -Server dc.hardenbox.labo
    .OUTPUTS
        GPOToolsReplicationSite
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgporeplicationsite/
    .LINK
        Get-PSGPOReplicationSubnet
    .LINK
        Get-PSGPOReplicationSiteLink
    .LINK
        Show-SitesAndServicesAvalonia
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationSite])]
    param(
        [Parameter(Position = 0)]
        [string[]]$Name,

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
    foreach ($site in $Directory.GetReplicationTopology().Sites) {
        if ($Name -and -not @($Name | Where-Object { Test-PSGPONameMatch -Name $site.Name -Pattern $_ }).Count) { continue }
        $site
    }
}
