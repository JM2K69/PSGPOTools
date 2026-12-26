function Show-ConfigurationAvalonia {
    <#
    .SYNOPSIS
        Opens the window of the configuration of HGPM for the domain: its settings, changed and
        saved in SYSVOL, on Windows and Linux.
    .DESCRIPTION
        The configuration of the domain (Configuration.psd1 in SYSVOL\<domain>\HGPM, read by every
        console of the domain) in a window, as Get-PSGPOConfiguration gives it:

        - The list: each setting (NewGpo, Backup, Workflow, Audit, Log, Password, View, Console)
          with its value, its default and where the value comes from: Set for the domain, or
          Default; the search finds a setting by its name, its value or its description.
        - The setting selected: its description, its default and its value. Add groups... chooses
          groups of the domain for a setting that holds names of groups (the approvers and the
          creators of the workflow, the groups of the tiers of the audit log,
          View.HideUnmanagedFor: the groups whose members see only what they manage).
        - Set the value keeps the value once the whole configuration is checked; Remove takes the
          setting out of the configuration of the domain, its default applies; Save writes it.
          Closing with changes not saved asks once more.

        It is the window the Settings button of Show-GPOManagerAvalonia opens.

        Only the administrators of the domain write its configuration; the other accounts see it.
        The roles of the delegation and the DHCP servers are not listed (Show-DelegationAvalonia and
        Show-DhcpManagerAvalonia define them) and are kept as they are, as the settings of the add-ons. The consoles open take the configuration saved
        when they read the domain again (Refresh).

        The domain is read before the window opens (-Server, else the domain of the computer, from
        its PDC emulator); -Directory gives one already read. When the computer is in no domain and
        no -Server is given, the sample domain of HGPM is shown, as a demonstration: its changes
        stay in memory.

        Opens the window of HGPM (Start-HGPM) on this tool, the others beside it.

        Hosted on Avalonia UI under PowerShell 7.4+, as Start-HGPM; the call blocks until the
        window is closed.
    .PARAMETER Server
        Domain controller to read the domain from: its DNS name. By default, the domain of the
        computer.
    .PARAMETER Credential
        Account to read the domain with, instead of the current identity (Kerberos).
    .PARAMETER UseSsl
        LDAPS (port 636): the certificate of the server must be trusted by the system.
    .PARAMETER Directory
        The domain (Get-PSGPODirectory, Import-PSGPODirectory), already read.
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        language of the session, English when the module has no translation for it.
    .EXAMPLE
        Show-ConfigurationAvalonia
    .EXAMPLE
        # Linux, Samba AD: a Kerberos ticket of an administrator of the domain first
        kinit administrator@HARDENBOX.LABO
        Show-ConfigurationAvalonia -Server dc.hardenbox.labo
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/show-configurationavalonia/
    .LINK
        Get-PSGPOConfiguration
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

        [string]$Language = [cultureinfo]::CurrentUICulture.Name
    )

    $Language = Set-PSGPOLanguage -Language $Language
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    $window = @{ Language = $Language; DomainParameters = $parameters }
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
    Open-PSGPOConsole -Name 'Start-PSGPOConfigurationConsole' -Parameter $window
}
