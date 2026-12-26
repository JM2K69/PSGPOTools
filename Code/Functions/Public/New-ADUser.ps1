function New-ADUser {
    <#
    .SYNOPSIS
        Makes a user, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Makes a user in -Path, by default in the container Users of the domain. Without
        -SamAccountName its account name is -Name. A user is disabled unless -Enabled $true and
        -AccountPassword are given.

        The object is made in one go: when one of its attributes is refused, it is deleted again and
        the command fails. The change is written to the audit log of HGPM. Microsoft's module leaves
        a disabled user when its password is refused; HGPM leaves nothing. An enabled user without a
        password is refused before anything is made, unless -PasswordNotRequired $true.

    .PARAMETER Name
        Name of the user (its cn), 64 characters at most.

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

    .PARAMETER City
        City (l).

    .PARAMETER Company
        Company (company).

    .PARAMETER CompoundIdentitySupported
        The account supports the authorization data of its device (compound identity).

    .PARAMETER Country
        Country, by its two letters (c).

    .PARAMETER Department
        Department (department).

    .PARAMETER Description
        Description (description).

    .PARAMETER DisplayName
        Display name (displayName).

    .PARAMETER Division
        Division (division).

    .PARAMETER EmailAddress
        E-mail address (mail).

    .PARAMETER EmployeeID
        Employee ID (employeeID).

    .PARAMETER EmployeeNumber
        Employee number (employeeNumber).

    .PARAMETER Enabled
        The account is enabled.

    .PARAMETER Fax
        Fax number (facsimileTelephoneNumber).

    .PARAMETER GivenName
        First name (givenName).

    .PARAMETER HomeDirectory
        Home folder, a path or a share (homeDirectory).

    .PARAMETER HomeDrive
        Letter the home folder is connected to, H: (homeDrive).

    .PARAMETER HomePage
        Web page (wWWHomePage).

    .PARAMETER HomePhone
        Home telephone number (homePhone).

    .PARAMETER Initials
        Initials (initials).

    .PARAMETER Instance
        An object whose properties are taken for the new one (a template): a user Get-ADUser
        returned. -Name and the other parameters come before it. The names of the template are not
        taken.

    .PARAMETER KerberosEncryptionType
        Encryption types Kerberos uses for the account: None, DES, RC4, AES128, AES256.

    .PARAMETER LogonWorkstations
        Computers the user may log on to, separated by commas (userWorkstations).

    .PARAMETER Manager
        Manager of the user: a distinguished name, a GUID, a SID, an account name or an object.

    .PARAMETER MobilePhone
        Mobile telephone number (mobile).

    .PARAMETER Office
        Office (physicalDeliveryOfficeName).

    .PARAMETER OfficePhone
        Telephone number (telephoneNumber).

    .PARAMETER Organization
        Organization (o).

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER OtherName
        Other name, a middle name for instance (middleName).

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER PasswordNeverExpires
        The password never expires.

    .PARAMETER PasswordNotRequired
        No password is required.

    .PARAMETER Path
        Distinguished name of the container of the user. By default, the container Users of the
        domain.

    .PARAMETER POBox
        Post office box (postOfficeBox).

    .PARAMETER PostalCode
        Postal code (postalCode).

    .PARAMETER PrincipalsAllowedToDelegateToAccount
        Accounts that may act on behalf of others to this one (resource-based constrained
        delegation). $null removes them all.

    .PARAMETER ProfilePath
        Path of the roaming profile (profilePath).

    .PARAMETER SamAccountName
        Account name before Windows 2000 (sAMAccountName), 20 characters at most. By default, -Name.

    .PARAMETER ScriptPath
        Logon script (scriptPath).

    .PARAMETER ServicePrincipalNames
        Service principal names of the account.

    .PARAMETER SmartcardLogonRequired
        A smart card is required for an interactive logon.

    .PARAMETER State
        State or province (st).

    .PARAMETER StreetAddress
        Street address (streetAddress for a user, street for an organizational unit).

    .PARAMETER Surname
        Last name (sn).

    .PARAMETER Title
        Job title (title).

    .PARAMETER TrustedForDelegation
        The account is trusted for Kerberos delegation to any service (unconstrained).

    .PARAMETER Type
        Class of the user: user (the default), or a class made from it (inetOrgPerson).

    .PARAMETER UserPrincipalName
        User logon name, name@suffix (userPrincipalName). None by default.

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
        New-ADUser -Name 'John Doe' -SamAccountName jdoe -Path 'OU=Users,OU=Paris,DC=example,DC=com' -AccountPassword (Read-Host -AsSecureString) -Enabled $true

        Makes an enabled user.

    .EXAMPLE
        Import-Csv users.csv | New-ADUser -OtherAttributes @{ extensionAttribute1 = 'import' }

        Makes a user for each line of a file, whose columns have the names of the parameters.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-aduser/

    .LINK
        New-PSGPOUser

    .LINK
        Set-ADUser
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingUsernameAndPasswordParams', '', Justification = 'The parameters of the command of Microsoft: the password is a SecureString, the other ones are options.')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADUser')]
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
        [string]$City,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Company,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$CompoundIdentitySupported,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Country,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Department,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Division,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$EmailAddress,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$EmployeeID,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$EmployeeNumber,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$Enabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Fax,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$GivenName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$HomeDirectory,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$HomeDrive,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$HomePage,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$HomePhone,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Initials,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [ValidateSet('None', 'DES', 'RC4', 'AES128', 'AES256')]
        [PSGPOFlagList()]
        [string[]]$KerberosEncryptionType,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$LogonWorkstations,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object]$Manager,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$MobilePhone,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Office,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$OfficePhone,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Organization,

        [hashtable]$OtherAttributes,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$OtherName,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$PasswordNeverExpires,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$PasswordNotRequired,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Path,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$POBox,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$PostalCode,

        [Parameter(ValueFromPipelineByPropertyName)]
        [object[]]$PrincipalsAllowedToDelegateToAccount,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$ProfilePath,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$SamAccountName,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$ScriptPath,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string[]]$ServicePrincipalNames,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$SmartcardLogonRequired,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$State,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$StreetAddress,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Surname,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Title,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$TrustedForDelegation,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Type,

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
        $target = Resolve-PSGPOActiveDirectoryNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Type User -Name $Name -Class $(if ($Type) { $Type } else { 'user' })
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { New-PSGPOActiveDirectoryObject -Cmdlet $PSCmdlet -Target $target -Password $AccountPassword -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
