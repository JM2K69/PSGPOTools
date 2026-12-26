function Set-ADUser {
    <#
    .SYNOPSIS
        Changes a user, as the command of the same name of the ActiveDirectory module.

    .DESCRIPTION
        Changes the properties of a user: its names, its organization, its options, its permissions
        to be delegated.

        What has a parameter is changed by it; the other attributes by their LDAP names with -Add,
        -Remove, -Replace and -Clear. An empty value ('' or $null) of a parameter empties its
        attribute.

        -Instance takes an object a Get-AD command returned whose properties were changed, and
        writes only those: a property that was not read is not on the object, and cannot be set
        there. The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The user: a distinguished name, a GUID, a SID or an account name (sAMAccountName), or an
        object another command returned.

    .PARAMETER Instance
        An object Get-ADUser returned, with its properties changed: those changed are written.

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

    .PARAMETER OtherName
        Other name, a middle name for instance (middleName).

    .PARAMETER PasswordNeverExpires
        The password never expires.

    .PARAMETER PasswordNotRequired
        No password is required.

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
        Account name before Windows 2000 (sAMAccountName).

    .PARAMETER ScriptPath
        Logon script (scriptPath).

    .PARAMETER ServicePrincipalNames
        Service principal names, by what to do: @{ Add = 'HTTP/web1' }, @{ Remove = 'HTTP/web1' },
        @{ Replace = 'HTTP/web1', 'HTTP/web1.example.com' }. $null removes them all.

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
        Set-ADUser -Identity jdoe -Department IT -Manager asmith -Clear fax

        Changes the department and the manager of a user, and empties an attribute.

    .EXAMPLE
        Get-ADUser -Filter 'City -eq "Lyon"' | Set-ADUser -Replace @{ extensionAttribute1 = 'south' }

        Writes an attribute of each user of a city.

    .EXAMPLE
        $user = Get-ADUser jdoe -Properties Title; $user.Title = 'Engineer'; Set-ADUser -Instance $user

        Changes a user by its object.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-aduser/

    .LINK
        Set-PSGPOObject

    .LINK
        Get-ADUser
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingUsernameAndPasswordParams', '', Justification = 'The parameters of the command of Microsoft: the password is a SecureString, the other ones are options.')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADUser')]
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
        [string]$City,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Company,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$CompoundIdentitySupported,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Country,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Department,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Division,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$EmailAddress,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$EmployeeID,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$EmployeeNumber,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$Enabled,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Fax,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$GivenName,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$HomeDirectory,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$HomeDrive,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$HomePage,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$HomePhone,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Initials,

        [Parameter(ParameterSetName = 'Identity')]
        [ValidateSet('None', 'DES', 'RC4', 'AES128', 'AES256')]
        [PSGPOFlagList()]
        [string[]]$KerberosEncryptionType,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$LogonWorkstations,

        [Parameter(ParameterSetName = 'Identity')]
        [object]$Manager,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$MobilePhone,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Office,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$OfficePhone,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Organization,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$OtherName,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$PasswordNeverExpires,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$PasswordNotRequired,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$POBox,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$PostalCode,

        [Parameter(ParameterSetName = 'Identity')]
        [object[]]$PrincipalsAllowedToDelegateToAccount,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$ProfilePath,

        [string]$SamAccountName,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$ScriptPath,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$ServicePrincipalNames,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$SmartcardLogonRequired,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$State,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$StreetAddress,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Surname,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Title,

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
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type User
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
