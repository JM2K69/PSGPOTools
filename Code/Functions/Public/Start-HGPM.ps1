function Start-HGPM {
    <#
    .SYNOPSIS
        Opens the launcher of HGPM: its graphical consoles by group, and a search.
    .DESCRIPTION
        A window with the consoles of HGPM by group, a line for each one: the Group Policies (Group
        Policy Management, Policy Analyzer, WMI Filter Creator), the directory (Users and
        Computers, Delegation and Roles, Password Settings, Directory Editor), the network (DNS
        Manager, DHCP, Sites and Services), the audit log and the configuration. The tooltip of a
        console says what it does, and its command. The search keeps the consoles whose name,
        acronym or description has the words typed; Enter opens the one highlighted.

        A click opens the console with its default parameters, in the language of the launcher,
        chosen in its menu (EN, FR) and kept for the next time. Each console runs in a PowerShell
        process of its own (the same pwsh and HGPM, without the profile): several consoles can be
        open at once, one that fails does not close the others, and they stay open once the
        launcher is closed; the line of an open console is disabled until its window is closed. The
        theme (Dark mode / Light mode) is kept in the settings of the user, and the open consoles
        follow it. To give a console parameters (-Server, -Credential, -PolicyDefinitions...), run
        its command instead. About gives the version of HGPM installed and the folder it runs from,
        and links to its documentation, its source code and https://hardenad.net/: HGPM is a product
        of the Hardenad community.

        Hosted on Avalonia UI under PowerShell 7+, as Show-GPOManagerAvalonia; the call blocks
        until the launcher is closed.
    .PARAMETER Language
        Language of the interface: en-US, or a language of Resources/Strings (fr-FR); by default the
        one last chosen in the launcher, else the language of the session, English when the module
        has no translation for it.
    .EXAMPLE
        Start-HGPM
    .EXAMPLE
        Start-HGPM -Language fr-FR
    .LINK
        https://jm2k69.github.io/PSGPOTools/en/reference/commands/start-hgpm/
    .LINK
        Show-GPOManagerAvalonia
    .LINK
        Show-PolicyAnalyzerAvalonia
    .LINK
        Show-WmiFilterCreatorAvalonia
    .LINK
        Show-UsersAndComputersAvalonia
    .LINK
        Show-DelegationAvalonia
    .LINK
        Show-PSOManagerAvalonia
    .LINK
        Show-DirectoryEditorAvalonia
    .LINK
        Show-DnsManagerAvalonia
    .LINK
        Show-DhcpManagerAvalonia
    .LINK
        Show-SitesAndServicesAvalonia
    .LINK
        Show-AuditLogAvalonia
    .LINK
        Show-ConfigurationAvalonia
    #>
    [CmdletBinding()]
    param(
        [string]$Language
    )

    if (-not $PSBoundParameters.ContainsKey('Language')) {
        $Language = (Get-PSGPOUserSetting).Language
        if (-not $Language) { $Language = [cultureinfo]::CurrentUICulture.Name }
    }
    $Language = Set-PSGPOLanguage -Language $Language
    Start-PSGPOLauncherWindow -Tools (Get-PSGPOLauncherTool) -Language $Language
}
