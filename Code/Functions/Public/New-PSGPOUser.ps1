function New-PSGPOUser {
    <#
    .SYNOPSIS
        Creates a user, as New User of Active Directory Users and Computers.
    .DESCRIPTION
        Makes a user in a container: its full name (-Name), first and last names, user logon name
        (-UserPrincipalName, name@domain by default) and pre-Windows 2000 logon name
        (-SamAccountName, made from the logon name or the full name by default); then its password,
        typed (-AccountPassword) or generated (-GeneratePassword, as long as the policy of the user
        asks once it is made, its PSO included: given once in the output). The user is enabled when
        it has a password, unless -Disabled; without a password, it is made disabled.

        Written to the domain controller the domain is read from, then to the audit log; an add-on
        may refuse it (BeforeChange). A password the policy refuses leaves nothing: the user is
        deleted again.
    .PARAMETER Name
        The full name of the user: the name of its object (CN) in the container.
    .PARAMETER Path
        The distinguished name of the container: an organizational unit, CN=Users...
    .PARAMETER GivenName
        First name.
    .PARAMETER Surname
        Last name.
    .PARAMETER DisplayName
        Display name; the full name by default.
    .PARAMETER SamAccountName
        Pre-Windows 2000 logon name (20 characters at most). By default, the part of
        -UserPrincipalName before @, else the full name without its spaces.
    .PARAMETER UserPrincipalName
        User logon name (name@suffix). By default, the pre-Windows 2000 logon name @ the domain.
    .PARAMETER Description
        Description.
    .PARAMETER EmailAddress
        E-mail.
    .PARAMETER AccountPassword
        The password.
    .PARAMETER GeneratePassword
        A password generated (New-PSGPOPassword -Identity), given in the output.
    .PARAMETER Kind
        With -GeneratePassword: Password or Passphrase (Password.Kind of the configuration by
        default).
    .PARAMETER ChangePasswordAtLogon
        The user must change the password at its next logon.
    .PARAMETER PasswordNeverExpires
        The password never expires.
    .PARAMETER Disabled
        The account is made disabled.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .EXAMPLE
        New-PSGPOUser -Path "OU=Users,OU=Paris,$($domain.Domain.DistinguishedName)" -Name 'Zoe Martin' -GivenName Zoe -Surname Martin -SamAccountName zmartin -GeneratePassword -ChangePasswordAtLogon
    .EXAMPLE
        New-PSGPOUser -Directory $domain -Path "CN=Users,$($domain.Domain.DistinguishedName)" -Name 'svc-backup' -AccountPassword (Read-Host -AsSecureString) -PasswordNeverExpires
    .OUTPUTS
        GPOToolsUser
        PSGPOTools.GeneratedPassword
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/new-psgpouser/
    .LINK
        Set-PSGPOAccountPassword
    .LINK
        New-PSGPOPassword
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Password')]
    [OutputType('GPOToolsUser', 'PSGPOTools.GeneratedPassword')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$Path,

        [string]$GivenName,
        [string]$Surname,
        [string]$DisplayName,
        [string]$SamAccountName,
        [string]$UserPrincipalName,
        [string]$Description,
        [string]$EmailAddress,

        [Parameter(ParameterSetName = 'Password')]
        [securestring]$AccountPassword,

        [Parameter(Mandatory, ParameterSetName = 'Generate')]
        [switch]$GeneratePassword,

        [Parameter(ParameterSetName = 'Generate')]
        [ValidateSet('Password', 'Passphrase')]
        [string]$Kind,

        [switch]$ChangePasswordAtLogon,
        [switch]$PasswordNeverExpires,
        [switch]$Disabled,

        [GPOToolsDirectory]$Directory,
        [string]$Server,
        [pscredential]$Credential,
        [switch]$UseSsl
    )

    if ($Directory -and ($Server -or $Credential -or $UseSsl)) { throw 'Give the domain (-Directory), or where to read it (-Server, -Credential, -UseSsl), not both.' }
    $Directory = Resolve-PSGPOCommandDirectory -Directory $Directory -BoundParameters $PSBoundParameters
    Use-PSGPODomainConfiguration -Directory $Directory
    $account = if ($SamAccountName) { $SamAccountName } elseif ($UserPrincipalName) { ($UserPrincipalName -split '@')[0] } else { ($Name -replace '\s', '') }
    if (-not $SamAccountName -and $account.Length -gt 20) { $account = $account.Substring(0, 20) }
    $user = [GPOToolsUser]@{
        Name = $Name.Trim(); ObjectClass = 'user'; GivenName = $GivenName; Surname = $Surname
        DisplayName = $(if ($DisplayName) { $DisplayName } else { $Name.Trim() }); SamAccountName = $account
        UserPrincipalName = $(if ($UserPrincipalName) { $UserPrincipalName } else { "$account@$($Directory.DomainName)" })
        Description = $Description; Mail = $EmailAddress; PasswordNeverExpires = [bool]$PasswordNeverExpires
        IsDisabled = [bool]$Disabled -or [bool]$GeneratePassword
    }
    $target = 'CN={0},{1}' -f [GPOToolsDirectory]::EscapeRdnValue($user.Name), $Path
    if (-not $PSCmdlet.ShouldProcess($target, 'Create the user')) { return }
    try {
        $made = $Directory.NewObject($Path, $user, $AccountPassword, [bool]$ChangePasswordAtLogon)
        if (-not $GeneratePassword) { return $made }
        # Made first, disabled: its policy, its PSO included, is the one of the domain controller.
        $options = @{ Directory = $Directory; Identity = $made.DistinguishedName; AsSecureString = $true }
        if ($Kind) { $options.Kind = $Kind }
        $password = New-PSGPOPassword @options
        $Directory.ResetPassword($made, $password, [bool]$ChangePasswordAtLogon, $false)
        if (-not $Disabled) { $Directory.SetAccountEnabled($made, $true) }
        [pscustomobject]@{
            PSTypeName = 'PSGPOTools.GeneratedPassword'
            Name = $made.Name
            SamAccountName = $made.SamAccountName
            Password = [System.Net.NetworkCredential]::new('', $password).Password
            MustChangePassword = [bool]$ChangePasswordAtLogon
            DistinguishedName = $made.DistinguishedName
        }
    } catch {
        $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new($_.Exception.GetBaseException().Message, $_.Exception), 'PSGPONewUser', 'WriteError', $target))
    }
}
