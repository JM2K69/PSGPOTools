function Register-PSGPODhcpServer {
    <#
    .SYNOPSIS
        Adds a Kea or ISC dhcpd server to the DHCP servers of a domain: every console of the domain
        lists it.
    .DESCRIPTION
        The server is written to the configuration of the domain (Dhcp.Servers of
        SYSVOL\<domain>\PSGPOTools\Configuration.psd1), which only the administrators of the domain can
        write; registered again under its name, it is replaced. Its secrets are never written: the
        user name of the API of Kea and the name of the key of OMAPI are, the console asks the
        password or the secret, Get-PSGPODhcpServer takes them (-KeaCredential, -OmapiKey). The DHCP
        servers of Windows are those authorized in the domain (Add-PSGPODhcpAuthorizedServer).

        The servers OADUC left in the domain are listed with those of HGPM: the first change copies
        them in the configuration of HGPM, with the roles of OADUC, and the one of OADUC is read no
        more.
    .PARAMETER Name
        The name the consoles show.
    .PARAMETER KeaUri
        Kea: the address of its REST API, http://dhcp1.contoso.com:8000/.
    .PARAMETER UserName
        Kea: the user of its API, when it asks one.
    .PARAMETER OmapiHost
        ISC dhcpd: its DNS name or address, for OMAPI.
    .PARAMETER OmapiPort
        ISC dhcpd: the port of OMAPI, 7911 by default.
    .PARAMETER KeyName
        ISC dhcpd: the name of the key of OMAPI (omapi-key of dhcpd.conf).
    .PARAMETER ConfigurationPath
        ISC dhcpd: its dhcpd.conf, on a share the consoles read.
    .PARAMETER LeasesPath
        ISC dhcpd: its dhcpd.leases, on a share the consoles read.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from and write to: its DNS name. By default, the
        domain of the computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        Register-PSGPODhcpServer -Name 'Kea lab' -KeaUri http://10.0.0.51:8000/ -UserName kea-api
    .EXAMPLE
        Register-PSGPODhcpServer -Name dhcp2 -OmapiHost dhcp2.contoso.com -KeyName omapi_key -ConfigurationPath \\dhcp2\dhcp\dhcpd.conf -LeasesPath \\dhcp2\dhcp\dhcpd.leases
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/register-psgpodhcpserver/
    .LINK
        Unregister-PSGPODhcpServer
    .LINK
        Get-PSGPODhcpServer
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'KeaDomain')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory, ParameterSetName = 'KeaDomain')]
        [Parameter(Mandatory, ParameterSetName = 'KeaDirectory')]
        [uri]$KeaUri,

        [Parameter(ParameterSetName = 'KeaDomain')]
        [Parameter(ParameterSetName = 'KeaDirectory')]
        [string]$UserName,

        [Parameter(Mandatory, ParameterSetName = 'IscDomain')]
        [Parameter(Mandatory, ParameterSetName = 'IscDirectory')]
        [string]$OmapiHost,

        [Parameter(ParameterSetName = 'IscDomain')]
        [Parameter(ParameterSetName = 'IscDirectory')]
        [ValidateRange(1, 65535)]
        [int]$OmapiPort = 7911,

        [Parameter(ParameterSetName = 'IscDomain')]
        [Parameter(ParameterSetName = 'IscDirectory')]
        [string]$KeyName = 'omapi_key',

        [Parameter(Mandatory, ParameterSetName = 'IscDomain')]
        [Parameter(Mandatory, ParameterSetName = 'IscDirectory')]
        [string]$ConfigurationPath,

        [Parameter(ParameterSetName = 'IscDomain')]
        [Parameter(ParameterSetName = 'IscDirectory')]
        [string]$LeasesPath,

        [Parameter(Mandatory, ParameterSetName = 'KeaDirectory')]
        [Parameter(Mandatory, ParameterSetName = 'IscDirectory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'KeaDomain')]
        [Parameter(ParameterSetName = 'IscDomain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'KeaDomain')]
        [Parameter(ParameterSetName = 'IscDomain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'KeaDomain')]
        [Parameter(ParameterSetName = 'IscDomain')]
        [switch]$UseSsl
    )

    try {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        # The servers as the domain has them now: another console may have changed them.
        Use-PSGPODomainConfiguration -Directory $Directory -Force
        $entry = if ($PSCmdlet.ParameterSetName -like 'Kea*') {
            [ordered]@{ Name = $Name.Trim(); Kind = 'Kea'; Uri = "$KeaUri"; UserName = $UserName }
        } else {
            [ordered]@{ Name = $Name.Trim(); Kind = 'Isc'; Host = $OmapiHost.Trim(); Port = $OmapiPort; KeyName = $KeyName; ConfigurationPath = $ConfigurationPath; LeasesPath = $LeasesPath }
        }
        $problems = @(Test-PSGPODhcpServerData -Server @($entry))
        if ($problems.Count) { throw ($problems -join ' ') }
        $entries = [System.Collections.Generic.List[object]]::new()
        foreach ($each in @(Get-PSGPODhcpServerEntry)) { if ("$($each['Name'])".Trim() -ne $entry.Name) { $entries.Add($each) } }
        $entries.Add($entry)
        if (-not $PSCmdlet.ShouldProcess($Directory.GetConfigurationPath(), "Register the DHCP server $($entry.Name) ($($entry.Kind))$(Get-PSGPOOaducTakeOverText)")) { return }
        Save-PSGPODhcpServerEntry -Directory $Directory -Entry $entries.ToArray()
    } catch {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPORegisterDhcpServer', 'WriteError', $Name))
    }
}
