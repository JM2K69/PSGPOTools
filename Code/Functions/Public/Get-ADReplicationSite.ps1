function Get-ADReplicationSite {
    <#
    .SYNOPSIS
        Gets sites, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Finds the sites of the forest -Filter describes, or the one -Identity names. Without either,
        the site of this computer: the one of the smallest subnet that has one of its addresses,
        else the site of the domain controller that answers. HGPM reads the directory over LDAP:
        Active Directory Web Services are not used, and a Samba domain answers as a Windows one. The
        objects returned have the properties and the type names of Microsoft's (default properties,
        those of -Properties, * for all of them), but they are not instances of its classes.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

        The options of the site, its schedule and its generator are read from its NTDS Site
        Settings. ReplicationSchedule is an ActiveDirectorySchedule on Windows; elsewhere there is
        none, and it is the schedule of HGPM (Hours, GetHour, SetHour). Both are in UTC, as the
        directory keeps them, and both can be given back to the commands.

    .PARAMETER Identity
        The site: a distinguished name, a GUID or a name, or an object another command returned.

    .PARAMETER Filter
        What to find, in the filter language of the ActiveDirectory module: 'Name -like "FR-*"',
        'UniversalGroupCachingEnabled -eq $true'. * finds all of them.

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
        Get-ADReplicationSite

        The site of this computer.

    .EXAMPLE
        Get-ADReplicationSite -Filter 'WindowsServer2003KCCSiteLinkBridgingEnabled -eq $true' -Properties *

        The sites with an option, with all their properties.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adreplicationsite/

    .LINK
        Get-PSGPOReplicationSite

    .LINK
        Set-ADReplicationSite
    #>
    [CmdletBinding(DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADReplicationSite')]
    param(
        [Parameter(ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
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
        if ($PSCmdlet.ParameterSetName -eq 'Filter' -or $null -ne $Identity) {
            Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type ReplicationSite -Identity $Identity
            return
        }
        try {
            $directory = Get-PSGPOActiveDirectory -BoundParameters $PSBoundParameters
            $result = Get-PSGPOActiveDirectoryObject -Directory $directory -Identity (Get-PSGPOLocalSite -Directory $directory) -Type ReplicationSite -Property $Properties
        } catch {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject $_
            return
        }
        $result
    }
}
