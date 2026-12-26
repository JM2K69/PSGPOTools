function Get-ADReplicationSubnet {
    <#
    .SYNOPSIS
        Gets subnets, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Finds the subnets of the forest -Filter describes, or the one -Identity names. Site is the
        distinguished name of the site of the subnet. HGPM reads the directory over LDAP: Active
        Directory Web Services are not used, and a Samba domain answers as a Windows one. The
        objects returned have the properties and the type names of Microsoft's (default properties,
        those of -Properties, * for all of them), but they are not instances of its classes.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

    .PARAMETER Identity
        The subnet: its name (10.1.0.0/16), a distinguished name or a GUID, or an object another
        command returned.

    .PARAMETER Filter
        What to find, in the filter language of the ActiveDirectory module: 'Location -like
        "*Paris"', 'Site -eq "Lyon"'. * finds all of them.

    .PARAMETER Properties
        Properties to read besides the default ones: names of the ActiveDirectory module
        (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of
        them.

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
        Get-ADReplicationSubnet -Filter * | Select-Object Name, Site

        The subnets and their sites.

    .EXAMPLE
        Get-ADReplicationSubnet -Filter 'Site -notlike "*"'

        The subnets that are in no site.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adreplicationsubnet/

    .LINK
        Get-PSGPOReplicationSubnet

    .LINK
        New-ADReplicationSubnet
    #>
    [CmdletBinding(DefaultParameterSetName = 'Filter')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSubnet')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Filter')]
        [ValidateNotNullOrEmpty()]
        [string]$Filter,

        [Alias('Property')]
        [string[]]$Properties,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type ReplicationSubnet -Identity $Identity
    }
}
