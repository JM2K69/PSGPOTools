function Set-ADReplicationSubnet {
    <#
    .SYNOPSIS
        Changes a subnet, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes a subnet: its site, its description, its location. What has a parameter is changed
        by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and -Clear. An
        empty value ('' or $null) empties an attribute.

        -Instance takes an object the Get command returned whose properties were changed, and writes
        only those. The changes are written in order, and undone when one is refused. The change is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The subnet: its name (10.1.0.0/16), a distinguished name or a GUID, or an object another
        command returned.

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER Description
        Description of the subnet (description).

    .PARAMETER Instance
        An object Get-ADReplicationSubnet returned, with its properties changed: those changed are
        written.

    .PARAMETER Location
        Location of the subnet (location): the printers near it are found by it.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

    .PARAMETER Site
        Site of the subnet: a name, a distinguished name, a GUID or an object. $null: none.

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
        Set-ADReplicationSubnet -Identity 10.1.0.0/16 -Site Paris

        Puts a subnet in another site.

    .EXAMPLE
        Get-ADReplicationSubnet -Filter 'Site -eq "Lyon"' | Set-ADReplicationSubnet -Location 'France/Lyon'

        Sets the location of the subnets of a site.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adreplicationsubnet/

    .LINK
        Set-PSGPOReplicationSubnet

    .LINK
        Get-ADReplicationSubnet
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSubnet')]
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

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Location,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$Site,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type ReplicationSubnet
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
