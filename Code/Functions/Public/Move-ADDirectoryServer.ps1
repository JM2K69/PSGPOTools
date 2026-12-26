function Move-ADDirectoryServer {
    <#
    .SYNOPSIS
        Moves a domain controller to another site, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Moves the server object of a domain controller, with its NTDS Settings and its connections,
        to another site. The computer account stays where it is. A server that is in the site
        already is left. The KCC then makes the connections again. The change is written to the
        audit log of HGPM.

    .PARAMETER Identity
        The domain controller: its name, its DNS name, the distinguished name or the GUID of its
        server object, of its NTDS Settings or of its computer, or what Get-ADDomainController
        returned.

    .PARAMETER Site
        Site to move it to: a name, a distinguished name, a GUID or an object.

    .PARAMETER Server
        Domain controller to work with, by its DNS name (dc1.example.com, dc1.example.com:636), or
        the name of its domain. By default, the domain controller HGPM finds for this computer.

    .PARAMETER Credential
        Account to connect with. By default, the one of the session (Kerberos). Outside Windows its
        password goes over LDAPS, which this parameter turns on.

    .PARAMETER AuthType
        Negotiate (or 0, the default: Kerberos first), or Basic (or 1: the password of -Credential,
        over LDAPS).

    .EXAMPLE
        Move-ADDirectoryServer -Identity DC2 -Site Lyon

        Moves a domain controller to another site.

    .EXAMPLE
        Get-ADDomainController -Filter 'Site -eq "Lyon"' | Move-ADDirectoryServer -Site Paris -WhatIf

        Says which domain controllers would be moved.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/move-addirectoryserver/

    .LINK
        Move-PSGPOReplicationServer

    .LINK
        Get-ADDomainController
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [object]$Site,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationMove -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Site $Site
        if (-not $target -or $target.DistinguishedName.EndsWith(",CN=Servers,$($target.Site)", [System.StringComparison]::OrdinalIgnoreCase)) { return }
        if ($PSCmdlet.ShouldProcess($target.DistinguishedName, "Move to $($target.Site)")) { Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -Command Move-PSGPOReplicationServer -Parameter @{ Site = $target.Site } }
    }
}
