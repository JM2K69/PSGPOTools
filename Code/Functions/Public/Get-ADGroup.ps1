function Get-ADGroup {
    <#
    .SYNOPSIS
        Gets groups of the domain, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Finds the groups -Filter or -LDAPFilter describe, or the one -Identity names. HGPM reads the
        directory over LDAP: Active Directory Web Services are not used, and a Samba domain answers
        as a Windows one. The objects returned have the properties and the type names of Microsoft's
        (default properties, those of -Properties, * for all of them), but they are not instances of
        its classes.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

        The groups have no temporary members here: -ShowMemberTimeToLive is an error.

    .PARAMETER Filter
        What to find, in the filter language of the ActiveDirectory module: 'Surname -like "Mar*"
        -and Enabled -eq $true'. * finds everything. The variables it names are those of the caller;
        their values are escaped.

    .PARAMETER Identity
        The group: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

    .PARAMETER LDAPFilter
        What to find, as an LDAP filter: (&(sn=Mar*)(l=Paris)).

    .PARAMETER Properties
        Properties to read besides the default ones: names of the ActiveDirectory module
        (LastLogonDate, Office), LDAP names of attributes (extensionAttribute1), or * for all of
        them.

    .PARAMETER ResultPageSize
        Number of objects the domain controller gives at a time. By default, 500.

    .PARAMETER ResultSetSize
        Number of objects to return at most. By default ($null), all of them.

    .PARAMETER SearchBase
        Distinguished name of the container to search. By default, the domain.

    .PARAMETER SearchScope
        Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the
        default: all that is below it).

    .PARAMETER ShowMemberTimeToLive
        Shows the time left to the temporary members, which HGPM does not read: an error.

    .PARAMETER Partition
        Distinguished name of the naming context where -Identity is looked for when it is not a
        distinguished name. By default, the domain.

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
        Get-ADGroup -Filter 'GroupScope -eq "DomainLocal" -and Name -like "L-S-*"'

        The domain local groups whose name begins with L-S-.

    .EXAMPLE
        Get-ADGroup -Identity 'Domain Admins' -Properties Members

        The group Domain Admins and the distinguished names of its members.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adgroup/

    .LINK
        Get-PSGPOObject

    .LINK
        Get-ADGroupMember
    #>
    [CmdletBinding(DefaultParameterSetName = 'Filter')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADGroup')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Filter')]
        [ValidateNotNullOrEmpty()]
        [string]$Filter,

        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'LdapFilter')]
        [ValidateNotNullOrEmpty()]
        [string]$LDAPFilter,

        [Alias('Property')]
        [string[]]$Properties,

        [Parameter(ParameterSetName = 'Filter')]
        [Parameter(ParameterSetName = 'LdapFilter')]
        [int]$ResultPageSize,

        [Parameter(ParameterSetName = 'Filter')]
        [Parameter(ParameterSetName = 'LdapFilter')]
        [Nullable[int]]$ResultSetSize,

        [Parameter(ParameterSetName = 'Filter')]
        [Parameter(ParameterSetName = 'LdapFilter')]
        [AllowEmptyString()]
        [string]$SearchBase,

        [Parameter(ParameterSetName = 'Filter')]
        [Parameter(ParameterSetName = 'LdapFilter')]
        [ValidateSet('Base', 'OneLevel', 'Subtree', '0', '1', '2')]
        [string]$SearchScope,

        [switch]$ShowMemberTimeToLive,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        if ($ShowMemberTimeToLive) {
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -ErrorObject (New-PSGPOActiveDirectoryException -Type 'ADInvalidOperationException' -Message '-ShowMemberTimeToLive is not supported: HGPM does not read the temporary members of a group.')
            return
        }
        Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type Group -Identity $Identity
    }
}
