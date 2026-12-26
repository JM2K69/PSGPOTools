function New-ADComputer {
    <#
    .SYNOPSIS
        Makes a computer account, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a computer account in -Path, by default in the container Computers of the domain, for
        a computer that joins later. Its account name is -Name and a $ unless -SamAccountName says
        another one; 15 characters at most without the $.

        The account is enabled, as Microsoft's module makes it; -Enabled $false makes it disabled.
        The object is made in one go: when one of its attributes is refused, it is deleted again and
        the command fails. The change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the computer (its cn), 15 characters at most.

    .PARAMETER AccountExpirationDate
        When the account expires, in local time. On an account that exists, $null: never.

    .PARAMETER AccountNotDelegated
        The account cannot be delegated (sensitive).

    .PARAMETER AccountPassword
        Password of the account. The policy of the domain checks it: when it is refused, nothing is
        made.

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
        Certificates of the account.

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

    .PARAMETER Instance
        An object whose properties are taken for the new one (a template): a computer Get-ADComputer
        returned. -Name and the other parameters come before it. The names of the template are not
        taken.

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

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER PasswordNeverExpires
        The password never expires.

    .PARAMETER PasswordNotRequired
        No password is required.

    .PARAMETER Path
        Distinguished name of the container of the computer. By default, the container Computers of
        the domain.

    .PARAMETER PrincipalsAllowedToDelegateToAccount
        Accounts that may act on behalf of others to this one (resource-based constrained
        delegation). $null removes them all.

    .PARAMETER SamAccountName
        Account name (sAMAccountName); a $ is added when it has none. By default, -Name and a $.

    .PARAMETER ServicePrincipalNames
        Service principal names of the account.

    .PARAMETER TrustedForDelegation
        The account is trusted for Kerberos delegation to any service (unconstrained).

    .PARAMETER UserPrincipalName
        User logon name, name@suffix (userPrincipalName).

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
        New-ADComputer -Name SRV-FILE1 -Path 'OU=Servers,DC=example,DC=com' -Description 'File server'

        Makes the account of a server before it joins the domain.

    .EXAMPLE
        New-ADComputer -Name PC01 -ManagedBy jdoe -PassThru

        Makes a computer in the container Computers and returns it.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adcomputer/

    .LINK
        New-PSGPOComputer

    .LINK
        Set-ADComputer
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingUsernameAndPasswordParams', '', Justification = 'The parameters of the command of Microsoft: the password is a SecureString, the other ones are options.')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADComputer')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[datetime]]$AccountExpirationDate,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$AccountNotDelegated,

        [Parameter(ValueFromPipelineByPropertyName)]
        [securestring]$AccountPassword,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$AllowReversiblePasswordEncryption,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$AuthenticationPolicy,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$AuthenticationPolicySilo,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$CannotChangePassword,

        [Parameter(ValueFromPipelineByPropertyName)]
        [System.Security.Cryptography.X509Certificates.X509Certificate[]]$Certificates,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ChangePasswordAtLogon,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$CompoundIdentitySupported,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DNSHostName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$Enabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$HomePage,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateSet('None', 'DES', 'RC4', 'AES128', 'AES256')]
        [PSGPOFlagList()]
        [string[]]$KerberosEncryptionType,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Location,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$ManagedBy,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$OperatingSystem,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$OperatingSystemHotfix,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$OperatingSystemServicePack,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$OperatingSystemVersion,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$PasswordNeverExpires,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$PasswordNotRequired,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Path,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object[]]$PrincipalsAllowedToDelegateToAccount,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$SamAccountName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string[]]$ServicePrincipalNames,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$TrustedForDelegation,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$UserPrincipalName,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type Computer -Name $Name -Class 'computer'
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { New-PSGPOActiveDirectoryObject -Cmdlet $PSCmdlet -Target $target -Password $AccountPassword -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
