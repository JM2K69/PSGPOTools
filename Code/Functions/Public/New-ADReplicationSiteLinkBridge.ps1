function New-ADReplicationSiteLinkBridge {
    <#
    .SYNOPSIS
        Makes a site link bridge, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a bridge between site links of the same transport. A bridge only counts when the site
        links are not all bridged, which is an option of the transport. The changes are written in
        order, and undone when one is refused. The change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the bridge, 64 characters at most. A site link of the same transport cannot have it.

    .PARAMETER Description
        Description of the bridge (description).

    .PARAMETER Instance
        An object Get-ADReplicationSiteLinkBridge returned whose properties are taken for the new
        one (a template). -Name and the other parameters come before it.

    .PARAMETER InterSiteTransportProtocol
        IP (or 0, the default), or SMTP (or 1), which does not replicate a domain.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER SiteLinksIncluded
        Site links the bridge joins, of its transport: names, distinguished names, GUIDs or objects.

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
        New-ADReplicationSiteLinkBridge -Name Lyon-Lille -SiteLinksIncluded Paris-Lyon, Paris-Lille

        Makes a bridge between two site links.

    .EXAMPLE
        New-ADReplicationSiteLinkBridge Lyon-Lille Paris-Lyon, Paris-Lille -Description 'By Paris' -PassThru

        Makes a bridge and returns it.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adreplicationsitelinkbridge/

    .LINK
        New-PSGPOReplicationSiteLinkBridge

    .LINK
        New-ADReplicationSiteLink
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSiteLinkBridge')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateSet('IP', 'SMTP', '0', '1')]
        [string]$InterSiteTransportProtocol,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(Position = 1, ValueFromPipelineByPropertyName)]
        [object[]]$SiteLinksIncluded,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type ReplicationSiteLinkBridge
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
