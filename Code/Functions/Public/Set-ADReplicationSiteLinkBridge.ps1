function Set-ADReplicationSiteLinkBridge {
    <#
    .SYNOPSIS
        Changes a site link bridge, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes the site links and the description of a bridge. A bridge only counts when the site
        links are not all bridged, which is an option of the transport. What has a parameter is
        changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and
        -Clear. An empty value ('' or $null) empties an attribute.

        -Instance takes an object the Get command returned whose properties were changed, and writes
        only those. The changes are written in order, and undone when one is refused. The change is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The site link bridge: a distinguished name, a GUID or a name, or an object another command
        returned.

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER Description
        Description of the bridge (description).

    .PARAMETER Instance
        An object Get-ADReplicationSiteLinkBridge returned, with its properties changed: those
        changed are written.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

    .PARAMETER SiteLinksIncluded
        Site links the bridge joins, of its transport, by what to do: @{ Add = 'Paris-Lyon' }, @{
        Remove = 'Paris-Lyon' } or @{ Replace = 'Paris-Lyon', 'Paris-Lille' }. One at least stays.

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
        Set-ADReplicationSiteLinkBridge -Identity Lyon-Lille -SiteLinksIncluded @{ Add = 'Paris-Nantes' }

        Adds a site link to a bridge.

    .EXAMPLE
        Set-ADReplicationSiteLinkBridge Lyon-Lille -Description $null -PassThru

        Empties the description of a bridge.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adreplicationsitelinkbridge/

    .LINK
        Set-PSGPOReplicationSiteLinkBridge

    .LINK
        Get-ADReplicationSiteLinkBridge
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSiteLinkBridge')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [Parameter(ParameterSetName = 'Identity')]
        [string[]]$Clear,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Instance')]
        [object]$Instance,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$SiteLinksIncluded,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationSiteLinkBridge
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
