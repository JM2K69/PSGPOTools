function Get-ADUser {
    <#
    .SYNOPSIS
        Gets users of the domain, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Finds the users -Filter or -LDAPFilter describe, or the one -Identity names; never the
        computers. HGPM reads the directory over LDAP: Active Directory Web Services are not used,
        and a Samba domain answers as a Windows one. The objects returned have the properties and
        the type names of Microsoft's (default properties, those of -Properties, * for all of them),
        but they are not instances of its classes.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

        In a filter, LockedOut is read from lockoutTime, which stays until the next logon:
        Search-ADAccount -LockedOut gives the accounts locked out now. The LAPS passwords are not
        returned here.

    .PARAMETER Filter
        What to find, in the filter language of the ActiveDirectory module: 'Surname -like "Mar*"
        -and Enabled -eq $true'. * finds everything. The variables it names are those of the caller;
        their values are escaped.

    .PARAMETER Identity
        The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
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
        Get-ADUser -Filter 'Department -eq "IT" -and Enabled -eq $true' -Properties LastLogonDate

        The enabled users of the IT department, with their last logon.

    .EXAMPLE
        Get-ADUser -Identity jdoe -Properties *

        Everything the directory has on the user jdoe.

    .EXAMPLE
        try { Get-ADUser -Identity svc-backup } catch { New-ADUser -Name svc-backup }

        Makes the user when it is not there.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-aduser/

    .LINK
        Get-PSGPOObject

    .LINK
        New-ADUser
    #>
    [CmdletBinding(DefaultParameterSetName = 'Filter')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADUser')]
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

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type User -Identity $Identity
    }
}
