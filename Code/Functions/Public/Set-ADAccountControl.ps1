function Set-ADAccountControl {
    <#
    .SYNOPSIS
        Changes the options of an account, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Changes the options of a user, a computer or a service account: the flags of
        userAccountControl, in one change, and the permission to change its password. The change is
        written to the audit log of HGPM.

    .PARAMETER Identity
        The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of
        a computer ends with $), or an object another command returned.

    .PARAMETER AccountNotDelegated
        The account cannot be delegated (sensitive).

    .PARAMETER AllowReversiblePasswordEncryption
        The password is kept with reversible encryption.

    .PARAMETER CannotChangePassword
        The user cannot change its password: the permission is denied on the account, as Active
        Directory Users and Computers does.

    .PARAMETER DoesNotRequirePreAuth
        Kerberos preauthentication is not required.

    .PARAMETER Enabled
        The account is enabled.

    .PARAMETER HomedirRequired
        A home folder is required.

    .PARAMETER MNSLogonAccount
        The account is a majority node set (cluster) logon account.

    .PARAMETER PasswordNeverExpires
        The password never expires.

    .PARAMETER PasswordNotRequired
        No password is required.

    .PARAMETER TrustedForDelegation
        The account is trusted for Kerberos delegation to any service (unconstrained).

    .PARAMETER TrustedToAuthForDelegation
        The account may authenticate for delegation with any protocol (protocol transition).

    .PARAMETER UseDESKeyOnly
        The account uses only DES keys for Kerberos.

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
        Set-ADAccountControl -Identity svc-backup -PasswordNeverExpires $true -CannotChangePassword $true

        The usual options of a service account.

    .EXAMPLE
        Get-ADUser -Filter 'DoesNotRequirePreAuth -eq $true' | Set-ADAccountControl -DoesNotRequirePreAuth $false

        Asks for the Kerberos preauthentication again.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adaccountcontrol/

    .LINK
        Set-PSGPOObject

    .LINK
        Set-ADUser
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADAccount')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Nullable[bool]]$AccountNotDelegated,

        [Nullable[bool]]$AllowReversiblePasswordEncryption,

        [Nullable[bool]]$CannotChangePassword,

        [Nullable[bool]]$DoesNotRequirePreAuth,

        [Nullable[bool]]$Enabled,

        [Nullable[bool]]$HomedirRequired,

        [Nullable[bool]]$MNSLogonAccount,

        [Nullable[bool]]$PasswordNeverExpires,

        [Nullable[bool]]$PasswordNotRequired,

        [Nullable[bool]]$TrustedForDelegation,

        [Nullable[bool]]$TrustedToAuthForDelegation,

        [Nullable[bool]]$UseDESKeyOnly,

        [switch]$PassThru,

        [string]$Partition,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Account
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOActiveDirectoryChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
