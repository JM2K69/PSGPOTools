function Get-PSGPOReplicationConnection {
    <#
    .SYNOPSIS
        The replication connections of the domain controllers of the forest.
    .DESCRIPTION
        The connections of the domain controllers read over LDAP below their NTDS Settings: for
        each one the domain controller that replicates (Server) and the one it replicates from
        (FromServer), their sites, the transport between sites (none within a site), whether the
        Knowledge Consistency Checker (KCC) made it or it was made by hand, whether it is enabled, and
        its schedule (UTC). By site, then by server.

        Read once by directory: -Directory with a directory read again (Get-PSGPODirectory) gives
        the changes made since.
    .PARAMETER Name
        Only these connections, by their name (wildcards).
    .PARAMETER ReplicatingServer
        Only the connections of these domain controllers (those that replicate), by name (wildcards).
    .PARAMETER FromServer
        Only the connections from these domain controllers, by name (wildcards).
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
        Get-PSGPOReplicationConnection | Format-Table Server, FromServer, FromSite, Transport, IsGenerated, Enabled
    .EXAMPLE
        Get-PSGPOReplicationConnection -ReplicatingServer DC02
    .OUTPUTS
        GPOToolsReplicationConnection
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgporeplicationconnection/
    .LINK
        Get-PSGPOReplicationServer
    .LINK
        Show-SitesAndServicesAvalonia
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsReplicationConnection])]
    param(
        [Parameter(Position = 0)]
        [string[]]$Name,

        [Alias('DomainController')]
        [string[]]$ReplicatingServer,

        [string[]]$FromServer,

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
    foreach ($connection in $Directory.GetReplicationTopology().Connections) {
        if ($Name -and -not @($Name | Where-Object { Test-PSGPONameMatch -Name $connection.Name -Pattern $_ }).Count) { continue }
        if ($ReplicatingServer -and -not @($ReplicatingServer | Where-Object { Test-PSGPONameMatch -Name $connection.Server -Pattern $_ }).Count) { continue }
        if ($FromServer -and -not @($FromServer | Where-Object { Test-PSGPONameMatch -Name $connection.FromServer -Pattern $_ }).Count) { continue }
        $connection
    }
}
