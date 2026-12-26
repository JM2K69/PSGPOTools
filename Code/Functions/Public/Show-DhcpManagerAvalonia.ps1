function Show-DhcpManagerAvalonia {
    <#
    .SYNOPSIS
        Opens the console of the DHCP servers of a domain, as the DHCP console of Windows, on Windows and Linux.
    .DESCRIPTION
        The DHCP servers of the domain: those of Windows Server authorized in its Active Directory,
        and the servers of Kea and ISC dhcpd of Dhcp.Servers of its configuration (Register-
        GPOToolsDhcpServer). The tree: the servers, their scopes and server options; a scope its address
        pool, address leases, reservations (each with its options) and scope options. The list:
        what the node selected holds, its columns those of its kind (a double-click on a server, a
        scope, a folder or a reservation opens it).

        A right-click gives what can be done where it is clicked: New Scope, New Exclusion Range,
        New Reservation, Add to Reservation (a lease), Configure Options, Activate and Deactivate (a
        scope of Windows), Credentials (the password of the API of Kea, the key of OMAPI of ISC
        dhcpd, kept for the session), Authorize a DHCP Server and Unauthorize (Windows), Delete and
        Properties. Each change goes through the commands of HGPM: the add-ons of the domain are
        asked first, and the change is written to its audit log.

        Refresh (F5) reads the servers again. When the computer is in no domain and no -Server is
        given, the sample domain of HGPM is shown, as a demonstration.

        Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

        Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the
        window is closed.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER DhcpServer
        The DHCP servers to show instead of those of the domain (Get-PSGPODhcpServer): a server of
        Kea or ISC dhcpd outside a domain, for instance.
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        language of the session, English when the module has no translation for it.
    .EXAMPLE
        Show-DhcpManagerAvalonia
    .EXAMPLE
        # Linux, a DHCP server of Windows: a Kerberos ticket first
        kinit administrator@CONTOSO.COM
        Show-DhcpManagerAvalonia -Server dc1.contoso.com
    .EXAMPLE
        Show-DhcpManagerAvalonia -DhcpServer (Get-PSGPODhcpServer -KeaUri http://kea1:8000/ -KeaCredential (Get-Credential kea-api))
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/show-dhcpmanageravalonia/
    .LINK
        Get-PSGPODhcpServer
    .LINK
        Get-PSGPODhcpScope
    .LINK
        Start-HGPM
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(Mandatory, ParameterSetName = 'DhcpServer')]
        [GPOToolsDhcpServer[]]$DhcpServer,

        [string]$Language = [cultureinfo]::CurrentUICulture.Name
    )

    $Language = Set-PSGPOLanguage -Language $Language
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    $window = @{ Language = $Language; DomainParameters = $parameters }
    if ($DhcpServer) {
        $window.DhcpServer = $DhcpServer
        $window.Directory = @($DhcpServer | ForEach-Object { $_.Directory } | Where-Object { $_ })[0]
    } elseif ($Directory) {
        $window.Directory = $Directory
    } elseif ($Server -or (Get-PSGPOPlatform).DomainName) {
        try {
            $window.Directory = Get-PSGPODirectory @parameters -SkipGpo -ErrorAction Stop
        } catch {
            $window.DirectoryError = $_.Exception.GetBaseException().Message
        }
    } else {
        # No domain: the sample of HGPM, as a demonstration.
        $sample = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot 'Samples' 'UsersAndComputers.sample.json')
        $sample.IsDemonstration = $true
        $window.Directory = $sample
    }
    Open-PSGPOConsole -Name 'Start-PSGPODhcpManagerWindow' -Parameter $window
}
