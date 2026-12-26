function Set-ADDefaultDomainPasswordPolicy {
    <#
    .SYNOPSIS
        Changes the password policy of a domain, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Changes the password and lockout policy of a domain in the attributes of its head
        (minPwdLength, maxPwdAge, pwdProperties...), as Microsoft's command does. The settings are
        checked together before anything is written, and the other bits of pwdProperties are kept.

        On a Windows domain a group policy sets the same values: Default Domain Policy, or another
        one linked to the domain. The PDC emulator applies it again and puts its values back in the
        head: change that group policy too, or what this command writes does not last. HGPM says it
        in a warning.

        On a Samba domain the head is what counts: samba-tool domain passwordsettings writes the
        same attributes. A group policy only changes it when the domain controllers apply them
        (apply group policies = yes in smb.conf).

        The change is written to the audit log of HGPM.

    .PARAMETER Identity
        The domain: its DNS name, its NetBIOS name, its distinguished name, its SID or its GUID, or
        what Get-ADDomain returned.

    .PARAMETER ComplexityEnabled
        The password must be complex: three kinds of characters of four at least, and no part of the
        name of the user.

    .PARAMETER LockoutDuration
        How long an account stays locked out. Zero: until an administrator unlocks it.

    .PARAMETER LockoutObservationWindow
        Time after which the count of failed logons is reset. Not longer than the lockout duration.

    .PARAMETER LockoutThreshold
        Number of failed logons that locks the account out. 0: never.

    .PARAMETER MaxPasswordAge
        How long a password is valid. Zero: it never expires.

    .PARAMETER MinPasswordAge
        How long a password must be kept before it is changed. Shorter than the maximum age.

    .PARAMETER MinPasswordLength
        Number of characters of a password at least, 0 to 255.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER PasswordHistoryCount
        Number of former passwords that cannot be used again.

    .PARAMETER ReversibleEncryptionEnabled
        The passwords are kept with reversible encryption, which is as good as in clear: leave it to
        $false.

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
        Set-ADDefaultDomainPasswordPolicy -Identity example.com -MinPasswordLength 12 -PasswordHistoryCount 24

        Asks for 12 characters in the domain.

    .EXAMPLE
        Get-ADDefaultDomainPasswordPolicy | Set-ADDefaultDomainPasswordPolicy -LockoutThreshold 10 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00 -WhatIf

        Says what would be changed, and changes nothing.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-addefaultdomainpasswordpolicy/

    .LINK
        Set-PSGPOObject

    .LINK
        Get-ADDefaultDomainPasswordPolicy
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADDefaultDomainPasswordPolicy')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Nullable[bool]]$ComplexityEnabled,

        [timespan]$LockoutDuration,

        [timespan]$LockoutObservationWindow,

        [int]$LockoutThreshold,

        [timespan]$MaxPasswordAge,

        [timespan]$MinPasswordAge,

        [int]$MinPasswordLength,

        [switch]$PassThru,

        [int]$PasswordHistoryCount,

        [Nullable[bool]]$ReversibleEncryptionEnabled,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPODomainPasswordPolicyChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity
        if (-not $target -or -not $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { return }
        if ($target.Directory -is [GPOToolsLdapDirectory] -and $target.Directory.ServerType -ne 'Samba AD') {
            Write-Warning "A group policy of the domain (Default Domain Policy) sets the password policy too, and the PDC emulator puts its values back in $($target.DistinguishedName): change it there as well."
        }
        Invoke-PSGPOActiveDirectoryCommand -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru -Command {
            param($Target)
            if (Test-PSGPOActiveDirectoryChange -Change $Target.Change) { Set-PSGPOActiveDirectoryEntry -Target $Target -Change $Target.Change }
        }
    }
}
