function Set-ADComputer {
    <#
    .SYNOPSIS
        Changes a computer account, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes the properties of a computer account: its description, its manager, its service
        principal names, its permissions to be delegated.

        What has a parameter is changed by it; the other attributes by their LDAP names with -Add,
        -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its
        attribute.

        -Instance takes an object a Get-AD command returned whose properties were changed, and
        writes only those: a property that was not read is not on the object, and cannot be set
        there. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The computer: a distinguished name, a GUID, a SID or an account name (with or without its
        $), or an object another command returned.

    .PARAMETER Instance
        An object Get-ADComputer returned, with its properties changed: those changed are written.

    .PARAMETER AccountExpirationDate
        When the account expires, in local time. On an account that exists, $null: never.

    .PARAMETER AccountNotDelegated
        The account cannot be delegated (sensitive).

    .PARAMETER AllowReversiblePasswordEncryption
        The password is kept with reversible encryption.

    .PARAMETER AuthenticationPolicy
        Authentication policy of the account, by its name or its distinguished name.

    .PARAMETER AuthenticationPolicySilo
        Authentication policy silo of the account, by its name or its distinguished name.

    .PARAMETER CannotChangePassword
        The user cannot change its password: the permission is denied on the account, as Active
        Directory Users and Computers does.

    .PARAMETER Certificates
        Certificates, by what to do: @{ Add = $certificate }, @{ Remove = $certificate }, @{ Replace
        = $certificate }. $null removes them all.

    .PARAMETER ChangePasswordAtLogon
        The password must be changed at the next logon ($false: no longer). Not with
        -PasswordNeverExpires.

    .PARAMETER CompoundIdentitySupported
        The account supports the authorization data of its device (compound identity).

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER DNSHostName
        DNS name of the computer (dNSHostName).

    .PARAMETER Enabled
        The account is enabled.

    .PARAMETER HomePage
        Web page (wWWHomePage).

    .PARAMETER KerberosEncryptionType
        Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

    .PARAMETER Location
        Location of the computer (location).

    .PARAMETER ManagedBy
        User or group that manages the object: a distinguished name, a GUID, a SID, an account name
        or an object.

    .PARAMETER OperatingSystem
        Operating system (operatingSystem).

    .PARAMETER OperatingSystemHotfix
        Hotfix of the operating system (operatingSystemHotfix).

    .PARAMETER OperatingSystemServicePack
        Service pack of the operating system (operatingSystemServicePack).

    .PARAMETER OperatingSystemVersion
        Version of the operating system (operatingSystemVersion).

    .PARAMETER PasswordNeverExpires
        The password never expires.

    .PARAMETER PasswordNotRequired
        No password is required.

    .PARAMETER PrincipalsAllowedToDelegateToAccount
        Accounts that may act on behalf of others to this one (resource-based constrained
        delegation). $null removes them all.

    .PARAMETER SamAccountName
        Account name before Windows 2000 (sAMAccountName).

    .PARAMETER ServicePrincipalNames
        Service principal names, by what to do: @{ Add = 'HTTP/web1' }, @{ Remove = 'HTTP/web1' },
        @{ Replace = 'HTTP/web1', 'HTTP/web1.example.com' }. $null removes them all.

    .PARAMETER TrustedForDelegation
        The account is trusted for Kerberos delegation to any service (unconstrained).

    .PARAMETER UserPrincipalName
        User logon name, name@suffix (userPrincipalName).

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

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
        Set-ADComputer -Identity SRV-WEB1 -ServicePrincipalNames @{ Add = 'HTTP/www.example.com' }

        Adds a service principal name.

    .EXAMPLE
        Set-ADComputer SRV-SQL1 -PrincipalsAllowedToDelegateToAccount SRV-WEB1

        Lets SRV-WEB1 act on behalf of its users to SRV-SQL1.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adcomputer/

    .LINK
        Set-PSGPOObject

    .LINK
        Get-ADComputer
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingUsernameAndPasswordParams', '', Justification = 'The parameters of the command of Microsoft: the password is a SecureString, the other ones are options.')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADComputer')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(Mandatory, ParameterSetName = 'Instance')]
        [ValidateNotNullOrEmpty()]
        [object]$Instance,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[datetime]]$AccountExpirationDate,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$AccountNotDelegated,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$AllowReversiblePasswordEncryption,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$AuthenticationPolicy,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$AuthenticationPolicySilo,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$CannotChangePassword,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Certificates,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ChangePasswordAtLogon,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$CompoundIdentitySupported,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$DNSHostName,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$Enabled,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$HomePage,

        [Parameter(ParameterSetName = 'Identity')]
        [ValidateSet('None', 'DES', 'RC4', 'AES128', 'AES256')]
        [PSGPOFlagList()]
        [string[]]$KerberosEncryptionType,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Location,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$ManagedBy,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$OperatingSystem,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$OperatingSystemHotfix,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$OperatingSystemServicePack,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$OperatingSystemVersion,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$PasswordNeverExpires,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$PasswordNotRequired,

        [Parameter(ParameterSetName = 'Identity')]
        [object[]]$PrincipalsAllowedToDelegateToAccount,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$SamAccountName,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$ServicePrincipalNames,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$TrustedForDelegation,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$UserPrincipalName,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [string[]]$Clear,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Computer
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
