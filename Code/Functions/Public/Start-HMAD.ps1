function Start-HMAD {
    <#
    .SYNOPSIS
        Opens HMAD: every tool of the module in one window.
    .DESCRIPTION
        One window with a navigation bar: Group Policy (the management of the GPOs, the WMI filter
        creator, Policy Analyzer), the users and computers, the password policies, the delegation,
        the DNS, the DHCP, the sites, the AD editor, the audit log and the configuration. A tool
        opens the first time it is chosen and stays as it was left when another one is chosen, so
        that nothing typed or selected is lost.

        The language and the theme are chosen in the header, for every tool, and kept for the next
        time; the button above the tools hides their names and keeps their icons. The keys Ctrl+1 to Ctrl+0 show the tools in their order. F5 reads the domain again in
        Group Policy Management and in the tools of the directory, except the audit log and the
        configuration; Ctrl+F searches in Group Policy Management and in the users and computers.

        When the domain has no central store, the Group Policy tool offers to create it and to
        download the ADMX files of Microsoft and of the products chosen.

        The window opens on the Group Policy tool, or on the one of -View. The command of a
        tool opens this same window on it, with its own parameters (Show-GPOManagerAvalonia,
        Show-UsersAndComputersAvalonia, Show-DnsManagerAvalonia...): HMAD has one window. About gives the version of HMAD
        installed and the folder it runs from, and links to its documentation, its source code and
        https://hardenad.net/: HMAD is a product of the Hardenad community.

        When the DNS partitions of the domain have no domain of reference for their permissions, which
        Samba leaves out when it makes a domain, a banner recommends Repair-PSGPODnsPartition to an
        account that may write it. It is optional: HMAD writes nothing by itself, and the banner can
        be closed for now (Later) or for good (Do not recommend again).

        The forms are those of the domain when it changes them (Forms.json in
        SYSVOL\<domain>\PSGPOTools, Import-PSGPOForm): the fields, their labels, those required, read only or
        hidden, the lists of values. Forms.json can have commands of PowerShell, which run with the
        account of this session.

        HMAD (Harden Box for Samba AD - Management Tools) was named HGPM up to 0.5.2: Start-HGPM is an
        alias of this command.

        Hosted on Avalonia UI under PowerShell 7.4+, on Windows and Linux; the call blocks until the
        window is closed. On Debian and Ubuntu, the package hmad has the command hmad, which runs this
        one with the same parameters.
    .PARAMETER View
        The tool shown first: Gpo, Users, Passwords, Delegation, Dns, Dhcp, Sites, Editor, Audit or
        Configuration.
    .PARAMETER Server
        Domain controller, or domain, to work on; by default, those of the computer.
    .PARAMETER Credential
        Account to connect with; by default, the account of the session (its Kerberos ticket on
        Linux: run kinit first).
    .PARAMETER UseSsl
        Connects with LDAPS (port 636).
    .PARAMETER Language
        Language of the interface: en-US or fr-FR; by default the one chosen last in the window, else
        the one of the session, English when the module has no translation for it.
    .PARAMETER FormPath
        A Forms.json of this computer, used instead of the one of the domain: to try it before
        Import-PSGPOForm. It is read again when it changes: close a form and open it again.
    .PARAMETER FormCommand
        Whether the commands of Forms.json run: Auto (by default: only those of the domain of this
        computer or of the account of the session, and those of -FormPath), Always (those of the domain of -Server too, which you
        trust) or Never (the forms are used without what their commands give).
    .EXAMPLE
        Start-HMAD

        Opens HMAD on the domain of the computer.
    .EXAMPLE
        Start-HMAD -View Users -Server dc1.corp.example -Credential (Get-Credential)

        Opens it on the users and computers of a domain the computer is not in.
    .EXAMPLE
        Start-HMAD -Language fr-FR

        The window in French, kept for the next time when it is chosen in its header.
    .EXAMPLE
        Start-HMAD -View Users -FormPath ./Forms.json

        Tries the forms of a file before the domain has them.
    .LINK
        https://jm2k69.github.io/HMAD/en/reference/commands/start-hmad/
    .LINK
        Get-PSGPOForm
    .LINK
        Show-GPOManagerAvalonia
    .LINK
        Show-WmiFilterCreatorAvalonia
    .LINK
        Show-PolicyAnalyzerAvalonia
    .LINK
        Show-UsersAndComputersAvalonia
    .LINK
        Show-PSOManagerAvalonia
    .LINK
        Show-DelegationAvalonia
    .LINK
        Show-DnsManagerAvalonia
    .LINK
        Show-DhcpManagerAvalonia
    .LINK
        Show-SitesAndServicesAvalonia
    .LINK
        Show-DirectoryEditorAvalonia
    .LINK
        Show-AuditLogAvalonia
    .LINK
        Show-ConfigurationAvalonia
    #>
    [CmdletBinding()]
    # The name of the command up to 0.5.2, when the module was HGPM.
    [Alias('Start-HGPM')]
    param(
        # Checked below, not by a ValidateSet: the language was the first argument before 0.4.1.
        [ArgumentCompletions('Gpo', 'Users', 'Passwords', 'Delegation', 'Dns', 'Dhcp', 'Sites', 'Editor', 'Audit', 'Configuration')]
        [string]$View,

        [string]$Server,

        [pscredential]$Credential,

        [switch]$UseSsl,

        [string]$Language,

        [string]$FormPath,

        [ValidateSet('Auto', 'Always', 'Never')] [string]$FormCommand = 'Auto'
    )

    if (-not $Language -and $View -match '^[a-z]{2}(-[a-z]{2})?$') { $Language, $View = $View, '' }
    $tools = 'Gpo', 'Users', 'Passwords', 'Delegation', 'Dns', 'Dhcp', 'Sites', 'Editor', 'Audit', 'Configuration'
    if ($View -and $View -notin $tools) {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.ArgumentException]::new("HMAD has no tool '$View': give one of $($tools -join ', ').", 'View'), 'ToolNotFound', 'InvalidArgument', $View))
    }
    if (-not $View) { $View = $tools[0] }
    if (-not $Language) {
        $Language = (Get-PSGPOUserSetting).Language
        if (-not $Language) { $Language = [cultureinfo]::CurrentUICulture.Name }
    }
    $parameters = @{}
    foreach ($name in 'Server', 'Credential', 'UseSsl') { if ($PSBoundParameters.ContainsKey($name)) { $parameters[$name] = $PSBoundParameters[$name] } }
    if ($FormPath) {
        $file = Get-Item -LiteralPath $FormPath -ErrorAction SilentlyContinue
        if ($file -isnot [System.IO.FileInfo]) {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new([System.IO.FileNotFoundException]::new("There is no file '$FormPath'."), 'FormsNotFound', 'ObjectNotFound', $FormPath))
        }
        $script:PSGPOFormPath = $file.FullName
    }
    $script:PSGPOFormCommandMode = $FormCommand
    Clear-PSGPOFormState
    try { Start-PSGPOMainWindow -View $View -DomainParameters $parameters -Language $Language } finally {
        $script:PSGPOFormPath = ''
        $script:PSGPOFormCommandMode = 'Auto'
    }
}
