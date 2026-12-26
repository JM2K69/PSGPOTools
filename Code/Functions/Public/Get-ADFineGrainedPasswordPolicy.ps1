function Get-ADFineGrainedPasswordPolicy {
    <#
    .SYNOPSIS
        Gets fine-grained password policies, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Finds the password settings objects (PSO) of the domain that -Filter or -LDAPFilter
        describe, or the one -Identity names. HGPM reads the directory over LDAP: Active Directory
        Web Services are not used, and a Samba domain answers as a Windows one. The objects returned
        have the properties and the type names of Microsoft's (default properties, those of
        -Properties, * for all of them), but they are not instances of its classes.

        An object that is not there is an error a script catches with try and catch
        (Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException), as with Microsoft's
        module; -ErrorAction SilentlyContinue gives nothing.

        A duration is a TimeSpan; zero means never for MaxPasswordAge (the password does not expire)
        and LockoutDuration (until an administrator unlocks the account). An account that cannot
        read the container of the policies gets nothing: by default only the administrators can.

    .PARAMETER Identity
        The password policy: a distinguished name, a GUID or a name, or an object another command
        returned.

    .PARAMETER Filter
        What to find, in the filter language of the ActiveDirectory module: 'Precedence -lt 100 -and
        MinPasswordLength -ge 12', 'MaxPasswordAge -gt "60.00:00:00"', 'AppliesTo -eq "Domain
        Admins"'. * finds all of them.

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
        Distinguished name of the container to search. By default, the container of the password
        settings.

    .PARAMETER SearchScope
        Base (or 0: -SearchBase only), OneLevel (or 1: what is directly in it) or Subtree (or 2, the
        default: all that is below it).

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
        Get-ADFineGrainedPasswordPolicy -Filter * | Sort-Object Precedence | Format-Table Name, Precedence, MinPasswordLength, AppliesTo

        The password policies of the domain, in their order.

    .EXAMPLE
        Get-ADFineGrainedPasswordPolicy -Identity Admins -Properties Description, whenChanged

        One policy by its name, with two more properties.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/get-adfinegrainedpasswordpolicy/

    .LINK
        Get-PSGPOFineGrainedPasswordPolicy

    .LINK
        Get-ADDefaultDomainPasswordPolicy
    #>
    [CmdletBinding(DefaultParameterSetName = 'Filter')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Filter')]
        [ValidateNotNullOrEmpty()]
        [string]$Filter,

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

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Invoke-PSGPOActiveDirectoryGet -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type FineGrainedPasswordPolicy -Identity $Identity
    }
}
