function Set-ADFineGrainedPasswordPolicy {
    <#
    .SYNOPSIS
        Changes a fine-grained password policy, as the command of the same name of the
        ActiveDirectory module.

    .DESCRIPTION
        Changes the settings of a password settings object (PSO). They are checked together before
        anything is written, as New-ADFineGrainedPasswordPolicy does. What has a parameter is
        changed by it; the other attributes by their LDAP names with -Add, -Remove, -Replace and
        -Clear. An empty value ('' or $null) empties an attribute.

        -Instance takes an object the Get command returned whose properties were changed, and writes
        only those. Who the policy applies to is changed by Add-ADFineGrainedPasswordPolicySubject
        and Remove-ADFineGrainedPasswordPolicySubject. The change is written to the audit log of
        HGPM.

    .PARAMETER Identity
        The password policy: a distinguished name, a GUID or a name, or an object another command
        returned.

    .PARAMETER Add
        Values to add to attributes, by their LDAP names.

    .PARAMETER Clear
        LDAP names of the attributes to empty.

    .PARAMETER ComplexityEnabled
        The password must be complex: three kinds of characters of four at least, and no part of the
        name of the user.

    .PARAMETER Description
        Description of the policy (description).

    .PARAMETER DisplayName
        Display name of the policy (displayName).

    .PARAMETER Instance
        An object Get-ADFineGrainedPasswordPolicy returned, with its properties changed: those
        changed are written.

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

    .PARAMETER Precedence
        Order of the policy, 1 or more: of two that apply to a user, the smaller one wins.

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the policy from accidental deletion, or no longer with $false.

    .PARAMETER Remove
        Values to remove from attributes, by their LDAP names.

    .PARAMETER Replace
        Attributes to replace, by their LDAP names: @{ extensionAttribute1 = 'a'; otherTelephone =
        '01', '02' }. An empty value is an error: use -Clear.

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
        Set-ADFineGrainedPasswordPolicy -Identity Admins -MinPasswordLength 20 -MaxPasswordAge 180.00:00:00

        Asks for 20 characters, changed every 180 days.

    .EXAMPLE
        Get-ADFineGrainedPasswordPolicy -Filter 'LockoutThreshold -eq 0' | Set-ADFineGrainedPasswordPolicy -LockoutThreshold 10 -WhatIf

        Says which policies would get a lockout.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/set-adfinegrainedpasswordpolicy/

    .LINK
        Set-PSGPOFineGrainedPasswordPolicy

    .LINK
        Get-ADFineGrainedPasswordPolicy
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Identity')]
    [OutputType('Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy')]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Identity', Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [object]$Identity,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Add,

        [Parameter(ParameterSetName = 'Identity')]
        [string[]]$Clear,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ComplexityEnabled,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$Description,

        [Parameter(ParameterSetName = 'Identity')]
        [string]$DisplayName,

        [Parameter(Mandatory, ParameterSetName = 'Instance')]
        [ValidateNotNullOrEmpty()]
        [object]$Instance,

        [Parameter(ParameterSetName = 'Identity')]
        [timespan]$LockoutDuration,

        [Parameter(ParameterSetName = 'Identity')]
        [timespan]$LockoutObservationWindow,

        [Parameter(ParameterSetName = 'Identity')]
        [int]$LockoutThreshold,

        [Parameter(ParameterSetName = 'Identity')]
        [timespan]$MaxPasswordAge,

        [Parameter(ParameterSetName = 'Identity')]
        [timespan]$MinPasswordAge,

        [Parameter(ParameterSetName = 'Identity')]
        [int]$MinPasswordLength,

        [switch]$PassThru,

        [Parameter(ParameterSetName = 'Identity')]
        [int]$PasswordHistoryCount,

        [Parameter(ParameterSetName = 'Identity')]
        [int]$Precedence,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Remove,

        [Parameter(ParameterSetName = 'Identity')]
        [hashtable]$Replace,

        [Parameter(ParameterSetName = 'Identity')]
        [Nullable[bool]]$ReversibleEncryptionEnabled,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOPasswordPolicyChange -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters -Identity $Identity
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'Set')) { Write-PSGPOPasswordPolicyChange -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
    }
}
