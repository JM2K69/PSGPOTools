function Unregister-PSGPODhcpServer {
    <#
    .SYNOPSIS
        Takes a Kea or ISC dhcpd server out of the DHCP servers of a domain.
    .DESCRIPTION
        The server is removed from the configuration of the domain (Dhcp.Servers of
        SYSVOL\<domain>\PSGPOTools\Configuration.psd1), which only the administrators of the domain can
        write. The server itself is not changed. A server OADUC left in the domain is removed the same
        way: the others are copied in the configuration of HGPM, with the roles of OADUC, whose
        configuration is left as it is and read no more.
    .PARAMETER Name
        The name of the server, as Register-PSGPODhcpServer wrote it.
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
        Unregister-PSGPODhcpServer -Name 'Kea lab'
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/unregister-psgpodhcpserver/
    .LINK
        Register-PSGPODhcpServer
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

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
        # The servers as the domain has them now: another console may have changed them.
        Use-PSGPODomainConfiguration -Directory $Directory -Force
        $all = @(Get-PSGPODhcpServerEntry)
        $kept = @($all | Where-Object { "$($_['Name'])".Trim() -ne $Name.Trim() })
        if ($kept.Count -eq $all.Count) { throw "No DHCP server '$Name' in the configuration of the domain$(if ($all.Count) { ": $(@($all | ForEach-Object { $_['Name'] }) -join ', ')" } else { ' (Dhcp.Servers is empty)' })." }
        if (-not $PSCmdlet.ShouldProcess($Directory.GetConfigurationPath(), "Unregister the DHCP server $Name$(Get-PSGPOOaducTakeOverText)")) { return }
        Save-PSGPODhcpServerEntry -Directory $Directory -Entry $kept
    } catch {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPOUnregisterDhcpServer', 'WriteError', $Name))
    }
}
