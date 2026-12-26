function Show-PSOManagerAvalonia {
    <#
    .SYNOPSIS
        Opens the console of the fine-grained password policies (PSO) of a domain, as the Active
        Directory Administrative Center manages them, on Windows and Linux.
    .DESCRIPTION
        Two views, as the Administrative Center:

        - Password Settings: the PSOs of the domain by order of priority (the lowest precedence
          first), each with its settings in short, the number of users and groups it directly
          applies to, and a padlock when it is protected from accidental deletion; the details of
          the selected one; the password policy of the domain under them. A right-click on the list
          opens its menu: New Password Settings, Properties (or a double-click), Delete (once
          confirmed; a PSO protected from accidental deletion is kept). The window of a PSO has the
          fields of "Create Password Settings": its name and precedence, the password and lockout
          settings, the protection, the description, the users and groups it directly applies to.
        - Resultant Password Settings: a user or a group searched, every PSO that concerns it by
          order of priority, how it reaches the account (directly, through which groups), the one
          that applies and why the others do not; for a user, the domain controller has the last
          word (msDS-ResultantPSO).

        Refresh (F5) reads the domain again. Each change is written to the domain controller the
        domain is read from, then to the audit log; an add-on may refuse it. Windows and Samba AD
        (4.9 and later) domains alike; by default, only the administrators of the domain read and
        change the PSOs. When the computer is in no domain and no -Server is given, sample
        policies are shown (Samples/PasswordPolicy.sample.json), as a demonstration: their changes
        stay in memory.

        Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

        Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the
        window is closed.
    .PARAMETER Server
        Domain controller to read the domain from and write to: its DNS name. By default, the domain
        of the computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER View
        The view it opens on: Policies (Password Settings, by default) or Resultant (Resultant
        Password Settings).
    .PARAMETER Identity
        A user or a group whose resultant password settings are shown: an account name, a name or a
        distinguished name. The window opens on the Resultant Password Settings view.
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        language of the session, English when the module has no translation for it.
    .EXAMPLE
        Show-PSOManagerAvalonia
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Show-PSOManagerAvalonia -Server dc.hardenbox.labo
    .EXAMPLE
        # What applies to an account, and why
        Show-PSOManagerAvalonia -Identity adm-t0-amartin -Language fr-FR
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/show-psomanageravalonia/
    .LINK
        Get-PSGPOFineGrainedPasswordPolicy
    .LINK
        Get-PSGPOResultantPasswordPolicy
    .LINK
        Start-HGPM
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(Position = 0, ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(Position = 1, ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [Parameter(Position = 2)]
        [ValidateSet('Policies', 'Resultant')]
        [string]$View = 'Policies',

        [string]$Identity,

        [Parameter(Position = 3)]
        [string]$Language = [cultureinfo]::CurrentUICulture.Name
    )

    $Language = Set-PSGPOLanguage -Language $Language
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    $window = @{ Language = $Language; DomainParameters = $parameters; StartView = $View }
    if ($Identity) { $window.Identity = $Identity }
    if ($Directory) {
        $window.Directory = $Directory
    } elseif ($Server -or (Get-PSGPOPlatform).DomainName) {
        try {
            $window.Directory = Get-PSGPODirectory @parameters -SkipGpo -ErrorAction Stop
        } catch {
            $window.DirectoryError = $_.Exception.GetBaseException().Message
        }
    } else {
        # No domain: the sample policies, as a demonstration.
        $sample = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot 'Samples' 'PasswordPolicy.sample.json')
        $sample.IsDemonstration = $true
        $window.Directory = $sample
    }
    Open-PSGPOConsole -Name 'Start-PSGPOPasswordPolicyWindow' -Parameter $window
}
