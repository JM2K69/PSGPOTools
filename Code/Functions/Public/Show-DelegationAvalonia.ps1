function Show-DelegationAvalonia {
    <#
    .SYNOPSIS
        Opens the console of the delegation of control of a domain, its role-based access: the
        roles of the domain, who holds them and where, the tasks delegated, and their drift.
    .DESCRIPTION
        Two views:

        - Roles: the roles of the domain (Delegation.Roles of its configuration, the same for every
          console), each with its tasks and permissions in short and how often it is granted; the
          details of the selected one: its tasks (those of the Delegation of Control Wizard), its
          own permissions, and the accounts that hold it, on which container. A right-click on the
          list opens its menu: New role, Add the predefined roles (those of HGPM the domain has not
          yet: New-PSGPODelegationRole -Predefined), Edit role (or a double-click), Delete role, for
          an administrator of the domain; Delegate this role, on a container chosen in the tree of
          the domain, in the window Delegation of Control.
        - Who holds what: each role and each task the containers of the domain give, to which
          account, where, and whether all its entries are there; partial when some are missing (a
          role changed since it was granted, an entry removed by hand: the drift). A task of a role
          granted to the same account there is said by the role. A right-click on a row: Grant the
          missing entries again, Take back (once confirmed), Delegate Control; what the account
          does not manage is greyed, without these actions. The text typed above filters the rows.

        Refresh (F5) reads the domain again. Each change is written to the domain controller the
        domain is read from, then to the audit log; an add-on may refuse it. When the computer is in
        no domain and no -Server is given, the sample domain of HGPM is shown, as a demonstration:
        its changes stay in memory.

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
        The view it opens on: Roles (by default) or Assignments (Who holds what).
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        language of the session, English when the module has no translation for it.
    .EXAMPLE
        Show-DelegationAvalonia
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket first
        kinit administrator@HARDENBOX.LABO
        Show-DelegationAvalonia -Server dc.hardenbox.labo -View Assignments
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/show-delegationavalonia/
    .LINK
        Get-PSGPODelegationRole
    .LINK
        Get-PSGPORoleAssignment
    .LINK
        Grant-PSGPODelegation
    .LINK
        Start-HGPM
    #>
    [CmdletBinding(DefaultParameterSetName = 'Domain')]
    param(
        [Parameter(ParameterSetName = 'Domain')]
        [string]$Server,

        [Parameter(ParameterSetName = 'Domain')]
        [pscredential]$Credential,

        [Parameter(ParameterSetName = 'Domain')]
        [switch]$UseSsl,

        [Parameter(Mandatory, ParameterSetName = 'Directory')]
        [GPOToolsDirectory]$Directory,

        [ValidateSet('Roles', 'Assignments')]
        [string]$View = 'Roles',

        [string]$Language = [cultureinfo]::CurrentUICulture.Name
    )

    $Language = Set-PSGPOLanguage -Language $Language
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    $window = @{ Language = $Language; DomainParameters = $parameters; StartView = $View }
    if ($Directory) {
        $window.Directory = $Directory
    } elseif ($Server -or (Get-PSGPOPlatform).DomainName) {
        try {
            $window.Directory = Get-PSGPODirectory @parameters -SkipGpo -ErrorAction Stop
        } catch {
            $window.DirectoryError = $_.Exception.GetBaseException().Message
        }
    } else {
        # No domain: the sample of HGPM, as a demonstration.
        $sample = Import-PSGPODirectory -Path (Join-Path $PSScriptRoot 'Samples' 'UsersAndComputers.sample.json')
        $sample.IsDemonstration = $true
        $window.Directory = $sample
    }
    Open-PSGPOConsole -Name 'Start-PSGPODelegationConsole' -Parameter $window
}
