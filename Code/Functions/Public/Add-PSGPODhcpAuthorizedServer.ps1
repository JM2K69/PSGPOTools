function Add-PSGPODhcpAuthorizedServer {
    <#
    .SYNOPSIS
        Authorizes a DHCP server in a domain, as Add-DhcpServerInDC and "Authorize" of the DHCP
        console of Windows do.
    .DESCRIPTION
        The object of the server is created in CN=NetServices,CN=Services of the configuration of
        the forest (CN=<its DNS name>, dHCPClass, its address in dhcpServers), or its address added
        to it; CN=DhcpRoot is created first when the forest has none (Samba AD). Only the
        administrators of the forest (Enterprise Admins) can write there. The change is asked to the
        add-ons of the domain and written to its audit log. The DHCP server of Windows starts giving
        addresses once it reads its authorization again (at its start, then every hour).
    .PARAMETER DnsName
        The DNS name of the server: dhcp1.contoso.com.
    .PARAMETER IPAddress
        Its IPv4 address.
    .PARAMETER PassThru
        Gives the server authorized.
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
        Add-PSGPODhcpAuthorizedServer -DnsName dhcp1.contoso.com -IPAddress 10.0.0.20
    .OUTPUTS
        GPOToolsDhcpAuthorizedServer
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/add-psgpodhcpauthorizedserver/
    .LINK
        Remove-PSGPODhcpAuthorizedServer
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Domain')]
    [OutputType([GPOToolsDhcpAuthorizedServer])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$DnsName,

        [Parameter(Mandatory, Position = 1)]
        [string]$IPAddress,

        [switch]$PassThru,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl
    )

    try {
        $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
        if (-not $PSCmdlet.ShouldProcess("$DnsName ($IPAddress)", 'Authorize the DHCP server')) { return }
        $written = Set-PSGPODhcpAuthorization -Directory $Directory -DnsName $DnsName -IPAddress $IPAddress
        if ($PassThru) { $written }
    } catch {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOAddDhcpAuthorizedServer', 'WriteError', $DnsName))
    }
}
