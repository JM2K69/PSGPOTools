function Get-PSGPOReplicationServer {
    <#
    .SYNOPSIS
        The servers of the sites of the forest: the domain controllers and their NTDS Settings.
    .DESCRIPTION
        The servers of the sites of the forest read over LDAP from the CN=Servers container of each
        site: their DNS name, their computer object, whether they are domain controllers (their NTDS
        Settings), global catalogs or read-only, and the transports they are preferred bridgehead
        servers for. By site, then by name.

        Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives
        the changes made since.
    .PARAMETER Name
        Only these servers, by their name (wildcards).
    .PARAMETER Site
        Only the servers of these sites, by their name (wildcards).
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
        Get-PSGPOReplicationServer | Format-Table Name, Site, DnsHostName, IsGlobalCatalog, IsReadOnly
    .OUTPUTS
        GPOToolsReplicationServer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgporeplicationserver/
    .LINK
        Get-PSGPOReplicationConnection
    .LINK
        Get-PSGPOReplicationSite
    .LINK
        Show-SitesAndServicesAvalonia
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationServer])]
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
    foreach ($each in $Directory.GetReplicationTopology().Servers) {
        if ($Name -and -not @($Name | Where-Object { Test-PSGPONameMatch -Name $each.Name -Pattern $_ }).Count) { continue }
        if ($Site -and -not @($Site | Where-Object { Test-PSGPONameMatch -Name $each.Site -Pattern $_ }).Count) { continue }
        $each
    }
}
