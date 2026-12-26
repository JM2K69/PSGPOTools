function New-ADFineGrainedPasswordPolicy {
    <#
    .SYNOPSIS
        Makes a fine-grained password policy, as the command of the same name of the ActiveDirectory
        module.

    .DESCRIPTION
        Makes a password settings object (PSO) in the container of the domain. It applies to nobody
        yet: Add-ADFineGrainedPasswordPolicySubject says to whom.

        What is not given has the values of a new domain: 7 characters, 24 passwords remembered,
        complexity, 1 to 42 days, no lockout (30 minutes when a threshold is given), no reversible
        encryption. The settings are checked together before anything is written: a minimum age
        shorter than the maximum one, a count of failed logons reset before the end of the lockout.
        When an attribute of -OtherAttributes or -DisplayName is refused, the policy is deleted
        again. The change is written to the audit log of HGPM.

    .PARAMETER Name
        Name of the policy, 64 characters at most.

    .PARAMETER ComplexityEnabled
        The password must be complex: three kinds of characters of four at least, and no part of the
        name of the user.

    .PARAMETER Description
        Description of the policy (description).

    .PARAMETER DisplayName
        Display name of the policy (displayName).

    .PARAMETER Instance
        An object Get-ADFineGrainedPasswordPolicy returned whose properties are taken for the new
        one (a template). -Name and the other parameters come before it.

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

    .PARAMETER OtherAttributes
        Attributes that have no parameter, by their LDAP names: @{ extensionAttribute1 = 'a' }.

    .PARAMETER PassThru
        Returns the object. By default the command returns nothing.

    .PARAMETER PasswordHistoryCount
        Number of former passwords that cannot be used again.

    .PARAMETER Precedence
        Order of the policy, 1 or more: of two that apply to a user, the smaller one wins.

    .PARAMETER ProtectedFromAccidentalDeletion
        Protects the policy from accidental deletion, or no longer with $false.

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
        New-ADFineGrainedPasswordPolicy -Name Admins -Precedence 10 -MinPasswordLength 16 -LockoutThreshold 5 -ProtectedFromAccidentalDeletion $true

        Makes a policy of 16 characters that locks an account out after 5 failed logons.

    .EXAMPLE
        New-ADFineGrainedPasswordPolicy Services 20 -MinPasswordLength 30 -MaxPasswordAge 0; Add-ADFineGrainedPasswordPolicySubject Services 'Service accounts'

        Makes a policy whose passwords never expire, then applies it to a group.

    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-adfinegrainedpasswordpolicy/

    .LINK
        New-PSGPOFineGrainedPasswordPolicy

    .LINK
        Add-ADFineGrainedPasswordPolicySubject
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Microsoft.ActiveDirectory.Management.ADFineGrainedPasswordPolicy')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ComplexityEnabled,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$Description,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]$DisplayName,

        [object]$Instance,

        [Parameter(ValueFromPipelineByPropertyName)]
        [timespan]$LockoutDuration,

        [Parameter(ValueFromPipelineByPropertyName)]
        [timespan]$LockoutObservationWindow,

        [Parameter(ValueFromPipelineByPropertyName)]
        [int]$LockoutThreshold,

        [Parameter(ValueFromPipelineByPropertyName)]
        [timespan]$MaxPasswordAge,

        [Parameter(ValueFromPipelineByPropertyName)]
        [timespan]$MinPasswordAge,

        [Parameter(ValueFromPipelineByPropertyName)]
        [int]$MinPasswordLength,

        [hashtable]$OtherAttributes,

        [switch]$PassThru,

        [Parameter(ValueFromPipelineByPropertyName)]
        [int]$PasswordHistoryCount,

        [Parameter(Mandatory, Position = 1, ValueFromPipelineByPropertyName)]
        [int]$Precedence,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ProtectedFromAccidentalDeletion,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Nullable[bool]]$ReversibleEncryptionEnabled,

        [string]$Server,

        [System.Management.Automation.Credential()]
        [pscredential]$Credential,

        [ValidateSet('Negotiate', 'Basic', '0', '1')]
        [string]$AuthType
    )

    begin { $commandLine = [string[]]@($PSBoundParameters.Keys) }

    process {
        Use-PSGPOActiveDirectoryCallerPreference -Cmdlet $PSCmdlet
        $target = Resolve-PSGPOPasswordPolicyNewObject -Cmdlet $PSCmdlet -BoundParameters $PSBoundParameters
        if ($target -and $PSCmdlet.ShouldProcess($target.DistinguishedName, 'New')) { New-PSGPOPasswordPolicy -Cmdlet $PSCmdlet -Target $target -PassThru:$PassThru }
        Clear-PSGPOPipelineParameter -BoundParameters $PSBoundParameters -Keep $commandLine
    }
}
