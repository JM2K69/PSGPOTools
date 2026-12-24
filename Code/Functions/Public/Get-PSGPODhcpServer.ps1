function Get-PSGPODhcpServer {
    <#
    .SYNOPSIS
        The DHCP servers of a domain, or a DHCP server by its address: Windows Server, Kea or ISC
        dhcpd.
    .DESCRIPTION
        Without -ComputerName, -KeaUri or -OmapiHost, the DHCP servers of the domain: the DHCP
        servers of Windows authorized in it (Get-PSGPODhcpAuthorizedServer), then those of Kea and
        ISC dhcpd its configuration names (Register-PSGPODhcpServer); in memory, those of its
        description (Import-PSGPODirectory). Nothing is read from a server yet: Get-PSGPODhcpScope
        reads its scopes.

        A server by its address, of the domain or not:
        - -ComputerName: the DHCP server of Windows Server, over its RPC ([MS-DHCPM]) with the
          identity of the user: dhcpsapi.dll on Windows, the RPC client of Samba (python3-samba)
          with the Kerberos ticket of the user on Linux. Its administrators (DHCP Administrators)
          change it; its users (DHCP Users) read it.
        - -KeaUri: Kea, over the REST API of its control agent; -KeaCredential when the API asks a
          user and password (basic authentication). The hooks lease_cmds (leases) and, for the
          changes, config-write are used.
        - -OmapiHost: ISC dhcpd, its scopes and options read in dhcpd.conf (-ConfigurationPath),
          its leases in dhcpd.leases (-LeasesPath), its reservations added and deleted and its leases
          freed over OMAPI with its key (-OmapiKey). dhcpd.conf is never written.

        With -Domain or -Directory too, the changes of the server are asked to the add-ons of the
        domain and written to its audit log. The secrets are kept for the session only.
    .PARAMETER Name
        Only these servers of the domain, by their name (wildcards).
    .PARAMETER ComputerName
        The DNS name of a DHCP server of Windows Server.
    .PARAMETER KeaUri
        The address of the REST API of Kea: http://dhcp1.contoso.com:8000/.
    .PARAMETER KeaCredential
        The user and password of the REST API of Kea, when it has some; for a Kea of the
        configuration of the domain, of those -Name selects.
    .PARAMETER OmapiHost
        The DNS name or address of ISC dhcpd, for OMAPI.
    .PARAMETER OmapiPort
        The port of OMAPI: 7911 by default.
    .PARAMETER OmapiKey
        The key of OMAPI (omapi-key of dhcpd.conf): its name as the user, its secret in Base64 as
        the password; for an ISC dhcpd of the configuration of the domain, of those -Name selects.
    .PARAMETER ConfigurationPath
        dhcpd.conf of ISC dhcpd, on this computer or on a share: its scopes and options.
    .PARAMETER LeasesPath
        dhcpd.leases of ISC dhcpd, on this computer or on a share: its leases.
    .PARAMETER Domain
        The domain of the server (its changes to its add-ons and audit log): the DNS name of a
        domain controller; with no server named, the domain of the computer is read.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Get-PSGPODhcpServer -Domain dc.hardenbox.labo
    .EXAMPLE
        Get-PSGPODhcpServer -ComputerName dhcp1.contoso.com | Get-PSGPODhcpScope
    .EXAMPLE
        Get-PSGPODhcpServer -KeaUri http://10.0.0.51:8000/ -KeaCredential (Get-Credential kea-api)
    .EXAMPLE
        Get-PSGPODhcpServer -OmapiHost dhcp2 -OmapiKey (Get-Credential omapi_key) -ConfigurationPath \\dhcp2\dhcp\dhcpd.conf -LeasesPath \\dhcp2\dhcp\dhcpd.leases
    .OUTPUTS
        GPOToolsDhcpServer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-psgpodhcpserver/
    .LINK
        Get-PSGPODhcpScope
    .LINK
        Register-PSGPODhcpServer
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDhcpServer])]
    param(
        [Parameter(Position = 0, ParameterSetName = 'Domain')]
        [Parameter(Position = 0, ParameterSetName = 'Directory')]
        [string[]]$Name,

        [Parameter(Mandatory, ParameterSetName = 'Windows')]
        [string]$ComputerName,

        [Parameter(Mandatory, ParameterSetName = 'Kea')]
        [uri]$KeaUri,

        [Parameter(ParameterSetName = 'Kea')]
        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Directory')]
        [pscredential]$KeaCredential,

        [Parameter(Mandatory, ParameterSetName = 'Isc')]
        [string]$OmapiHost,

        [Parameter(ParameterSetName = 'Isc')]
        [ValidateRange(1, 65535)]
        [int]$OmapiPort = 7911,

        [Parameter(ParameterSetName = 'Isc')]
        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Directory')]
        [pscredential]$OmapiKey,

        [Parameter(ParameterSetName = 'Isc')]
        [string]$ConfigurationPath,

        [Parameter(ParameterSetName = 'Isc')]
        [string]$LeasesPath,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Windows')]
        [Parameter(ParameterSetName = 'Kea')]
        [Parameter(ParameterSetName = 'Isc')]
        [Alias('Server')]
        [string]$Domain,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [Parameter(ParameterSetName = 'Windows')]
        [Parameter(ParameterSetName = 'Kea')]
        [Parameter(ParameterSetName = 'Isc')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Windows')]
        [Parameter(ParameterSetName = 'Kea')]
        [Parameter(ParameterSetName = 'Isc')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [Parameter(ParameterSetName = 'Windows')]
        [Parameter(ParameterSetName = 'Kea')]
        [Parameter(ParameterSetName = 'Isc')]
        [switch]$UseSsl
    )

    try {
        if ($Domain -and $Directory) { throw '-Domain and -Directory are the same domain: give one of them.' }
        $read = @{}
        if ($Domain) { $read.Server = $Domain }
        foreach ($key in 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($key)) { $read[$key] = $PSBoundParameters[$key] } }
        $single = $PSCmdlet.ParameterSetName -in 'Windows', 'Kea', 'Isc'
        # A server by its address: of a domain only when one is given.
        if (-not $Directory -and (-not $single -or $read.Count)) { $Directory = Resolve-PSGPOCommandDirectory -Directory $null -BoundParameters $read }
        switch ($PSCmdlet.ParameterSetName) {
            'Windows' {
                $server = [GPOToolsWindowsDhcpServer]::new($ComputerName.Trim().TrimEnd('.'))
                $server.Directory = $Directory
                return $server
            }
            'Kea' {
                if ($KeaUri.Scheme -notin 'http', 'https') { throw "The address of the API of Kea is http:// or https://, not $KeaUri." }
                $server = [GPOToolsKeaDhcpServer]::new("$KeaUri", $KeaCredential)
                $server.Directory = $Directory
                if ($KeaCredential) { $script:PSGPODhcpCredential[$server.Name] = $KeaCredential }
                return $server
            }
            'Isc' {
                $server = [GPOToolsIscDhcpServer]::new($OmapiHost.Trim(), $OmapiPort, $OmapiKey, $ConfigurationPath, $LeasesPath)
                $server.Directory = $Directory
                if ($OmapiKey) { $script:PSGPODhcpCredential[$server.Name] = $OmapiKey }
                return $server
            }
        }
        $secrets = @{}
        if ($KeaCredential) { $secrets.Kea = $KeaCredential }
        if ($OmapiKey) { $secrets.Isc = $OmapiKey }
        foreach ($server in @(Get-PSGPODhcpServerList -Directory $Directory)) {
            if ($Name -and -not @($Name | Where-Object { $server.Name -like $_ }).Count) { continue }
            if ($secrets.ContainsKey($server.Kind)) { Set-PSGPODhcpServerCredential -DhcpServer $server -Credential $secrets[$server.Kind] }
            $server
        }
    } catch {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOGetDhcpServer', 'ReadError', $null))
    }
}
