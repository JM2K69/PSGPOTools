function Set-ADAccountPassword {
    <#
    .SYNOPSIS
        Sets the password of an account, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Resets the password of an account (-Reset -NewPassword, the right of an administrator), or
        changes it from the old one (-OldPassword -NewPassword, what the user itself may do). The
        domain controller checks the new one against the policy of the account.

        Nothing is asked: without -Reset nor -OldPassword, or without -NewPassword, Microsoft's
        module asks for the passwords, this command is an error. -Reset does not make the user
        change it at its next logon: Set-ADUser -ChangePasswordAtLogon $true does. The password is
        never written to the audit log, only that it was set.

    .PARAMETER Identity
        The account: a distinguished name, a GUID, a SID or an account name (sAMAccountName; that of
        a computer ends with $), or an object another command returned.

    .PARAMETER NewPassword
        The new password.

    .PARAMETER OldPassword
        The present password, to change it without the right to reset it.

    .PARAMETER Reset
        Resets the password: the old one is not needed.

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
        Set-ADAccountPassword -Identity jdoe -Reset -NewPassword (Read-Host -AsSecureString)

        Resets the password of a user.

    .EXAMPLE
        Set-ADAccountPassword jdoe -OldPassword (Read-Host -AsSecureString) -NewPassword (Read-Host -AsSecureString)

        Changes a password from the old one.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adaccountpassword/

    .LINK
        Set-PSGPOAccountPassword

    .LINK
        Unlock-ADAccount
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADAccount')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [securestring]$NewPassword,

        [securestring]$OldPassword,

        [switch]$Reset,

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
        if (-not $NewPassword -or (-not $Reset -and -not $OldPassword)) {
            $message = if (-not $NewPassword) { 'The new password is required: -NewPassword.' } else { 'Give -Reset, to reset the password, or -OldPassword, to change it from the present one.' }
            Write-PSGPOActiveDirectoryError -Cmdlet $PSCmdlet -TargetObject $Identity -ErrorObject ([System.ArgumentException]::new($message, 'NewPassword'))
            return
        }
        $target = Resolve-PSGPOActiveDirectoryTarget -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity -Type Account
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, $(if ($Reset) { 'Reset password' } else { 'Change password' }))) {
            $target.NewPassword = $NewPassword
            $target.OldPassword = if (-not $Reset) { $OldPassword }
            Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru -Command { param($Account) Set-PSGPOActiveDirectoryPassword -Target $Account -NewPassword $Account.NewPassword -OldPassword $Account.OldPassword }
        }
    }
}
