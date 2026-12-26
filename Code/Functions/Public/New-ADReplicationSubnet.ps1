function New-ADReplicationSubnet {
    <#
    .SYNOPSIS
        Makes a subnet, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a subnet, in a site or in none. The changes are written in order, and undone when one
        is refused. The change is written to the audit log of HGPM.

    .PARAMETER Name
        The subnet: its address and the length of its prefix, 10.1.0.0/16 or 2001:db8::/32. An
        address of a computer in it is refused.

    .PARAMETER Description
        Description of the subnet (description).

    .PARAMETER Instance
        An object Get-ADReplicationSubnet returned whose properties are taken for the new one (a
        template). -Name and the other parameters come before it.

    .PARAMETER Location
        Location of the subnet (location): the printers near it are found by it.

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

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
        New-ADReplicationSubnet -Name 10.1.0.0/16 -Site Lyon -Location 'France/Lyon'

        Makes a subnet in a site.

    .EXAMPLE
        Import-Csv subnets.csv | New-ADReplicationSubnet

        Makes the subnets of a file whose columns are Name, Site and Location.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adreplicationsubnet/

    .LINK
        New-PSGPOReplicationSubnet

    .LINK
        Get-ADReplicationSubnet
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSubnet')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Location,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(Position = 1, ValueFromPipelineByPropertyName)]
        [object]$Site,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOReplicationNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type ReplicationSubnet
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { Write-PSGPOReplicationChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
